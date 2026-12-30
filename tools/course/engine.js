/* ---- ルール（画面とは別。人間役のテストでも同じものを使う） ---- */
const W=390,R=6,LAST=50;
const lerp=(a,b,t)=>a+(b-a)*t,clamp=(n,a,b)=>Math.max(a,Math.min(b,n));
function seeded(h){return()=>{h=h+0x6D2B79F5|0;let t=Math.imul(h^h>>>15,1|h);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296}}
/* ステージごとに出てくる壁。10ステージごとに新しい壁が1つ増え、最後の1つはまとめ */
const KINDS=[['gate'],['gate','blocks','blocks'],['gate','move','move','blocks'],['gate','spin','spin','move','blocks'],['gate','tunnel','tunnel','spin','move','blocks']];
/* n:ステージ(1〜50) seed:道の種 k:むずかしさ(0〜1) slow:おたすけの速さ */
function makeStage(n,seed,k,H,slow=1){
  const rnd=seeded(seed),world=Math.ceil(n/10)-1,boss=n%10===0,kinds=KINDS[world],count=Math.round(lerp(9,30,(n-1)/49))+(boss?5:0);
  const w={n,H,t:0,y:0,x:W/2,sy:H*.62,rows:[],dots:[],line:[],speed:lerp(190,440,k)*slow,got:0,dead:null,clear:false,near:0,passed:0,ev:[]};
  let wy=760,last=W/2;
  for(let i=0;i<count;i++){
    const gap=lerp(200,108,k),reach=lerp(100,235,k);let gx=clamp(last+(rnd()*2-1)*reach,gap/2+16,W-gap/2-16);
    /* まっすぐ進むだけで抜けられる壁が続かないようにする */
    if(Math.abs(gx-last)<reach*.3)gx=clamp(last+(last>W/2?-1:1)*reach*(.45+rnd()*.5),gap/2+16,W-gap/2-16);
    const kind=i<1?'gate':i===1&&n%10===1?kinds.at(-1)==='blocks'&&world!==1?kinds[1]:kinds[1]||'gate':kinds[Math.floor(rnd()*kinds.length)];
    let r={wy,h:22,kind,gx,gw:gap,min:1e9};
    if(kind==='move'){const amp=lerp(24,56,k);r={...r,gw:gap*1.14,amp,sp:lerp(1,1.9,k),ph:rnd()*6.28};r.gx=clamp(gx,r.gw/2+amp+4,W-r.gw/2-amp-4)}
    if(kind==='spin')r={...r,h:150,cx:clamp(gx,125,W-125),len:lerp(58,76,k),sp:(rnd()<.5?-1:1)*lerp(1,1.9,k),ph:rnd()*6.28};
    if(kind==='tunnel')r={...r,h:150,gw:gap*1.04};
    if(kind==='blocks')r={...r,h:150,b:[[clamp(gx-gap/2-58,-30,W-90),-62],[clamp(gx+gap/2-14,20,W-50),12]]};
    const pad=r.h>100?64:0;r.wy+=pad;w.rows.push(r);const from=last;last=kind==='spin'?r.cx:r.gx;
    const space=lerp(330,258,k);wy=r.wy+r.h/2+space-11;
    if([.25,.55,.85].some(q=>Math.round(q*count)===i))w.dots.push({x:clamp(last+(rnd()<.5?-1:1)*lerp(50,105,rnd()),34,W-34),wy:r.wy+r.h/2+space*lerp(.42,.72,k)})}
  w.goal=wy+60;
  /* 丸は、寄り道しても次の壁に間に合う所まで、道に近づける */
  const need=(d,t)=>.12+(.16+.16*Math.log2(2*d/t+1)),out=r=>r.kind==='spin'?r.cx+(r.cx<W/2?1:-1)*(r.len+48):r.gx;
  for(const d of w.dots){const j=w.rows.findIndex(r=>r.wy>d.wy),a=w.rows[(j<0?w.rows.length:j)-1],b=w.rows[j]||{wy:w.goal,h:0,gx:d.x},v=lerp(190,440,k),xa=out(a),xb=out(b),mid=(xa+xb)/2,x0=d.x,t1=(d.wy-a.wy-a.h/2)/v,t2=(b.wy-b.h/2-d.wy)/v;
    for(let q=0;q<=40;q++){d.x=q<=20?lerp(x0,mid,q/20):lerp(mid,xb,(q-20)/20);if(need(Math.abs(d.x-xa),50)<t1&&need(Math.abs(d.x-xb),90)<t2)break}}
  w.shapes=(r,t)=>{const a=r.wy-r.h/2;
    if(r.kind==='spin'){const g=r.ph+t*r.sp,c=Math.cos(g)*r.len,s=Math.sin(g)*r.len;return[{cap:[r.cx-c,r.wy-s,r.cx+c,r.wy+s],w:11}]}
    if(r.kind==='blocks')return r.b.map(b=>({rect:[b[0],r.wy+b[1],80,50]}));
    const g=r.gx+(r.kind==='move'?Math.sin(r.ph+t*r.sp)*r.amp:0);return[{rect:[-60,a,g-r.gw/2+60,r.h]},{rect:[g+r.gw/2,a,W+60,r.h]}]};
  w.gap=(s,x,y)=>{if(s.rect){const[a,b,c,d]=s.rect;return Math.hypot(Math.max(a-x,0,x-a-c),Math.max(b-y,0,y-b-d))}
    const[a,b,c,d]=s.cap,u=clamp(((x-a)*(c-a)+(y-b)*(d-b))/((c-a)**2+(d-b)**2),0,1);return Math.hypot(x-a-(c-a)*u,y-b-(d-b)*u)-s.w};
  w.world=sy=>w.y+w.H-sy;w.progress=()=>clamp((w.world(w.sy)-300)/(w.goal-300),0,1);
  w.step=(dt,tx,ty)=>{if(w.dead||w.clear)return;w.ev=[];const m=Math.max(1,Math.ceil(Math.max(Math.hypot(tx-w.x,ty-w.sy),w.speed*dt)/4)),x0=w.x,y0=w.sy;
    for(let i=1;i<=m;i++){w.t+=dt/m;w.y+=w.speed*dt/m;w.x=lerp(x0,tx,i/m);w.sy=lerp(y0,ty,i/m);const p=w.world(w.sy);
      for(const r of w.rows){if(Math.abs(r.wy-p)>r.h/2+40)continue;for(const s of w.shapes(r,w.t)){const g=w.gap(s,w.x,p);r.min=Math.min(r.min,g);if(g<R-2){w.dead='hit';break}}if(w.dead)break}
      for(const d of w.dots)if(!d.got&&Math.hypot(d.x-w.x,d.wy-p)<26){d.got=true;w.got++;w.ev.push(['dot',d.x,d.wy])}
      const L=w.line.at(-1);if(!L||Math.hypot(L[0]-w.x,L[1]-p)>5)w.line.push([w.x,p]);if(w.dead)break;if(p>=w.goal){w.clear=true;w.ev.push(['clear']);break}}
    const p=w.world(w.sy);for(const r of w.rows)if(!r.done&&p>r.wy+r.h/2+16){r.done=true;w.passed++;w.ev.push(['pass',w.passed]);if(r.min<R+6){w.near++;w.ev.push(['near',w.x,p])}}};
  return w}
/* 次の壁の、いちばん安全な横位置 */
function safeX(w,r,lag=0){const wy=w.world(w.sy);let best=-1e9,tx=w.x;for(let x=14;x<W-10;x+=6){let g=60;for(let o=-r.h/2;o<=r.h/2;o+=20){const at=r.wy+o;if(at<wy-8)continue;const t=w.t+lag+Math.max(0,(at-wy)/w.speed);if(r.kind==='spin')g=Math.min(g,Math.abs(x-r.cx)-r.len-11);else for(const s of w.shapes(r,t))g=Math.min(g,w.gap(s,x,at))}
  const q=Math.min(g,40)*3-Math.abs(x-w.x)*.06;if(q>best){best=q;tx=x}}return tx}
const nextRow=w=>{const wy=w.world(w.sy);return w.rows.find(r=>r.wy+r.h/2+14>wy)};
