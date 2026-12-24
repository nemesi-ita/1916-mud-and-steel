// Scarica il modello del terreno LiDAR HD (IGN, Licence Ouverte 2.0)
import fs from 'fs';
export const l93=(la,lo)=>{const r=Math.PI/180,e=0.0818191910428158,n=0.7256077650532670,C=11754255.426096,xs=700000,ys=12655612.049876;la*=r;const L=Math.log(Math.tan(Math.PI/4+la/2)*((1-e*Math.sin(la))/(1+e*Math.sin(la)))**(e/2)),g=n*(lo*r-3*r),R=C*Math.exp(-n*L);return[xs+R*Math.sin(g),ys-R*Math.cos(g)]};
export async function dem(cx,cy,w,h,res=.5){const W=w/res,H=h/res,u=`https://data.geopf.fr/wms-r?SERVICE=WMS&VERSION=1.3.0&REQUEST=GetMap&LAYERS=IGNF_LIDAR-HD_MNT_ELEVATION.ELEVATIONGRIDCOVERAGE.LAMB93&STYLES=normal&CRS=EPSG:2154&BBOX=${cx-w/2},${cy-h/2},${cx+w/2},${cy+h/2}&WIDTH=${W}&HEIGHT=${H}&FORMAT=image/x-bil;bits=32`;
  for(let k=0;k<4;k++){const r=await fetch(u);const b=Buffer.from(await r.arrayBuffer());if(r.ok&&b.length===W*H*4)return{W,H,d:new Float32Array(b.buffer,b.byteOffset,W*H)};if(k===3)throw Error(r.status+' '+b.length+' '+b.toString('utf8',0,200));await new Promise(r=>setTimeout(r,800))}}
export const SITES={thiepval:[50.0598,2.6770],caures:[49.2790,5.4075],douaumont:[49.2205,5.4345]};
