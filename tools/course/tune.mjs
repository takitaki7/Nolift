// 人間役：反応の遅れ・指のブレ・動かす時間（フィッツの法則）・うっかりを入れて、各ステージの成功率をはかる
import fs from 'fs';import{Worker,isMainThread,parentPort,workerData}from'worker_threads';import os from'os';
const E=new Function(fs.readFileSync('engine.js','utf8')+';return{makeStage,safeX,nextRow,seeded,W}')();
export function human(n,seed,k,rs,skill=1,slow=1){const w=E.makeStage(n,seed,k,844,slow),r=E.seeded(rs),N=()=>Math.sqrt(-2*Math.log(r()+1e-9))*Math.cos(6.283*r());let cur=null,a=w.x,b=w.x,t0=0,T=.3,next=0;const dt=1/60;
  while(!w.dead&&!w.clear&&w.t<120){const q=E.nextRow(w);if(q&&(q!==cur||(w.t>next&&w.t>t0+T&&q.kind==='move'))){const fresh=q!==cur;cur=q;next=w.t+.28;const tx=Math.max(10,Math.min(380,E.safeX(w,q,N()*.07)+N()*10*skill)),D=Math.abs(tx-w.x);if(fresh||D>14){a=w.x;b=tx;t0=w.t+(fresh?.09:.17)*skill+(r()<.012*skill?.3:0);T=(.12+.12*Math.log2(2*D/60+1))*skill}}
    const u=Math.max(0,Math.min(1,(w.t-t0)/T)),x=a+(b-a)*(u*u*u*(10-15*u+6*u*u))+N()*.8;w.step(dt,Math.max(8,Math.min(382,x)),w.H*.62)}
  return[w.clear,w.t]}
export const rate=(n,s,k,runs,off=0,skill=1,slow=1)=>{let c=0,t=0;for(let i=0;i<runs;i++){const[a,b]=human(n,s,k,off+i*7919+1,skill,slow);c+=a;t+=b}return[c/runs,t/runs]};
export const base=n=>{const p=(n-1)/49;let q=.04+.82*Math.pow(p,.92);if(n%10===1&&n>1)q-=.05;if(n%10===2&&n>10)q-=.02;if(n%10===0&&n<50)q+=.03;return q};
export const target=n=>{const p=(n-1)/49;let v=.97-.12*p-.62*Math.pow(p,4);if(n%10===0)v-=.05;return v};
if(process.argv[1].endsWith('tune.mjs')){
if(isMainThread){const out=[],C=os.cpus().length;await Promise.all([...Array(C)].map((_,i)=>new Promise(r=>{const w=new Worker(new URL(import.meta.url),{workerData:{i,C},argv:[]});w.on('message',m=>out.push(m));w.on('exit',r)})));out.sort((a,b)=>a[0]-b[0]);
  fs.writeFileSync('stages.json',JSON.stringify(out.map(o=>[o[1],o[2]])));let tot=0,tries=0;for(const o of out){tot+=(o[4]+1.8)/o[3];tries+=1/o[3];if(o[0]%5===0||o[0]===1||o[0]>44)console.log(String(o[0]).padStart(2),'k',o[2],'長さ',o[4].toFixed(0)+'秒','普通',(o[3]*100).toFixed(0)+'%','上手い',(o[5]*100).toFixed(0)+'%','苦手',(o[6]*100).toFixed(0)+'%','→おたすけ',(o[7]*100).toFixed(0)+'%')}console.log('合計の挑戦',tries.toFixed(0)+'回','時間',(tot/3600).toFixed(2)+'時間')}
else{const{i,C}=workerData;for(let n=1+i;n<=50;n+=C){const T=target(n),r=E.seeded(n*977);let best=null;
  // 普通の腕前(1.35)でねらいに近く、上手い人(1.1)なら無理なく通れる道を選ぶ
  for(let s=0;s<9;s++){const seed=Math.floor(r()*1e9);for(const o of n>30?[-.02,.0,.02]:[0]){const k=base(n)+o,[p]=rate(n,seed,k,70,0,1.35),d=Math.abs(p-T);if(!best||d<best.d)best={d,seed,k}}}
  const k=+best.k.toFixed(3),[p,t]=rate(n,best.seed,k,400,5e6,1.35),[a]=rate(n,best.seed,k,200,9e6,1.1),[z]=rate(n,best.seed,k,200,9e6,1.7),[zs]=rate(n,best.seed,k,200,9e6,1.7,.72);parentPort.postMessage([n,best.seed,k,p,t,a,z,zs])}}}
