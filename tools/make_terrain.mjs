// Campi di battaglia dal LiDAR HD dell'IGN (0,5 m), ruotati: -Z e' la direzione dell'assalto
import fs from 'fs';import zlib from 'zlib';import {l93,dem} from './geo.mjs';import sharp from 'sharp';
export const W=200,D=400;
// centro (Lambert-93) e azimut dell'attacco in gradi da nord
export const FIELD={
 somme_uk:{c:[676847+(470-400)*1.125,6995760+(400-272)*1.125],az:59},
 somme_de:{c:[676847+(735-400)*1.125,6995760+(400-120)*1.125],az:247},
 verdun_de:{c:[875187+(335-400)*1.125,6911489+(400-192)*1.125],az:180},
 verdun_fr:{c:(()=>{const c=l93(49.2142,5.4432),a=20*Math.PI/180,x=108,z=92;return[c[0]-z*Math.sin(a)+x*Math.cos(a),c[1]-z*Math.cos(a)-x*Math.sin(a)]})(),az:20}};
const samp=(g,x,y)=>{x=Math.max(0,Math.min(g.W-1.001,x));y=Math.max(0,Math.min(g.H-1.001,y));const i=x|0,j=y|0,u=x-i,v=y-j,o=j*g.W+i;return(g.d[o]*(1-u)+g.d[o+1]*u)*(1-v)+(g.d[o+g.W]*(1-u)+g.d[o+g.W+1]*u)*v};
async function one(id){const{c,az}=FIELD[id],a=az*Math.PI/180,fx=Math.sin(a),fy=Math.cos(a);const S=480,g=await dem(c[0],c[1],S,S,.5),B=2880,b=await dem(c[0],c[1],B,B,6);
  const at=(x,z)=>{const e=-z*fx+x*fy,n=-z*fy-x*fx;return[e,n]};const nx=W*2+1,nz=D*2+1,h=new Float32Array(nx*nz);for(let j=0;j<nz;j++)for(let i=0;i<nx;i++){const[e,n]=at(i*.5-W/2,j*.5-D/2);h[j*nx+i]=samp(g,(e+S/2)/.5-.5,(S/2-n)/.5-.5)}
  const m=161,far=new Float32Array(m*m);for(let j=0;j<m;j++)for(let i=0;i<m;i++){const[e,n]=at((i-80)*16,(j-80)*16);far[j*m+i]=samp(b,(e+B/2)/6-.5,(B/2-n)/6-.5)}
  const h0=h[(nz>>1)*nx+(nx>>1)];return{id,nx,nz,h,far,m,h0}}
const R=await Promise.all(Object.keys(FIELD).map(one));const im=[];
for(const r of R){let mn=1e9,mx=-1e9;for(const v of r.h){mn=Math.min(mn,v);mx=Math.max(mx,v)}console.log(r.id,'quota',r.h0.toFixed(1),'dislivello',(mx-mn).toFixed(1));
  const q=Buffer.alloc(r.h.length*2),f=Buffer.alloc(r.far.length*2);let p=0;for(let j=0;j<r.nz;j++){for(let i=0;i<r.nx;i++){const v=Math.round((r.h[j*r.nx+i]-r.h0)*200);q.writeInt16LE(((v-p+32768)&65535)-32768,(j*r.nx+i)*2);p=v}}r.far.forEach((v,i)=>f.writeInt16LE(Math.max(-32000,Math.min(32000,Math.round((v-r.h0)*50))),i*2));
  const z=zlib.deflateSync(Buffer.concat([q,f]),{level:9});fs.writeFileSync('build/terr_'+r.id+'.bin',z);console.log(' KB',z.length>>10);
  const o=Buffer.alloc(r.nx*r.nz);for(let y=1;y<r.nz-1;y++)for(let x=1;x<r.nx-1;x++){const i=y*r.nx+x,gx=r.h[i+1]-r.h[i-1],gy=r.h[i+r.nx]-r.h[i-r.nx],l=Math.hypot(gx,gy,.45);o[i]=Math.max(0,Math.min(255,190*(.42+(-gx*.6-gy*.6+.35*.4)/l)))}im.push(await sharp(o,{raw:{width:r.nx,height:r.nz,channels:1}}).resize(560,1120).png().toBuffer())}
if(process.env.OUT){const svg=Buffer.from('<svg width="560" height="1120">'+[...Array(9)].map((_,i)=>`<line x1="0" x2="14" y1="${i*140}" y2="${i*140}" stroke="yellow"/><text x="16" y="${i*140+12}" fill="yellow" font-size="13">${i*50-200}</text>`).join('')+[...Array(5)].map((_,i)=>`<text x="${i*140+2}" y="1114" fill="cyan" font-size="13">${i*50-100}</text>`).join('')+'</svg>');
 await sharp({create:{width:2270,height:1120,channels:3,background:'#000'}}).composite(im.flatMap((b,i)=>[{input:b,left:i*570,top:0},{input:svg,left:i*570,top:0}])).jpeg({quality:90}).toFile(process.env.OUT+'/fields.jpg')}
