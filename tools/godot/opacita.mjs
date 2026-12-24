// Quanto coprono vecchi e nuovi fumi: opacita' media per particella, pesata su vita e area
import sharp from 'sharp';const al=async f=>{const{data,info}=await sharp(f).ensureAlpha().raw().toBuffer({resolveWithObject:true});return{d:data,W:info.width}};
const cover=(m,G,fr)=>{const T=m.W/G,x0=(fr%G)*T,y0=(fr/G|0)*T;let s=0;for(let y=0;y<T;y++)for(let x=0;x<T;x++)s+=m.d[((y0+y)*m.W+x0+x)*4+3]/255;return s/T/T};
const o=await al('godot/tex/smoke.png');let a=0;for(let i=0;i<16;i++)a+=cover(o,4,i)/16;let so=0;for(let k=0;k<50;k++){const u=(k+.5)/50;so+=a*(1-u)**1.15/50}
for(const n of ['fumo1','fumo2']){const m=await al(`godot/tex/fx_${n}_a.png`);let s=0;for(let k=0;k<50;k++){const u=(k+.5)/50;s+=cover(m,8,Math.min(63,(.10+.90*u**.82)*62|0))*(1-u)**.75*1.12*1.42**2/50}console.log(n,'nuova copertura',s.toFixed(3),'vecchia',so.toFixed(3),'rapporto',(s/so).toFixed(2))}
