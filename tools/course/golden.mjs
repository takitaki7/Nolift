// Swift版が同じコース・同じ判定になるかを比べるための答え
import fs from'fs';const E=new Function(fs.readFileSync('engine.js','utf8')+';return{makeStage,safeX,nextRow,seeded}')(),S=JSON.parse(fs.readFileSync('stages.json'));
const f=v=>+v.toFixed(4),out=S.map(([s,k],i)=>{const w=E.makeStage(i+1,s,k,844),sum=w.rows.reduce((a,r)=>a+r.wy+(r.kind==='spin'?r.cx+r.len+r.sp+r.ph:r.gx+r.gw)+(r.kind==='move'?r.amp+r.sp+r.ph:0)+(r.b?r.b[0][0]+r.b[1][0]:0),0);
 // 決まった動き：安全な所へ、毎コマ決まった割合で近づく
 let n=0;while(!w.dead&&!w.clear&&n<6000){const r=E.nextRow(w),t=r?E.safeX(w,r):195;w.step(1/60,w.x+(t-w.x)*.16,844*.62);n++}
 return[w.rows.length,f(sum),f(w.goal),f(w.dots.reduce((a,d)=>a+d.x+d.wy,0)),n,w.clear?1:0,f(w.x),w.got,w.near]});
fs.writeFileSync('golden.json',JSON.stringify(out));console.log(out[0],out[49],'自動でクリア',out.filter(o=>o[5]).length);
