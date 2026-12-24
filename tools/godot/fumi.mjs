// Fumo, fuoco e terra scagliata: fluidi 3D simulati qui, poi ripresi in atlanti 8x8 di fotogrammi.
// Ogni atlante ha due texture: _a = luce da destra, sinistra, sopra + opacita'; _b = luce da sotto, davanti, dietro + calore.
// Uso: node tools/godot/fumi.mjs [nome...]   Uscita: godot/tex/fx_<nome>_a.png e _b.png
import {Worker,isMainThread,workerData,parentPort} from 'worker_threads';import {createRequire} from 'module';
const ALL={
 // s seme, r raggio, exp espansione dei gas, imp spinta radiale, up verticale, buo galleggiamento, cool raffreddamento, dis dissoluzione, jets getti, zm ingrandimento
 fumo1:{s:3,r:.16,exp:3.0,imp:.8,up:.25,buo:.32,cool:.22,dis:.05,vort:.95,T:.55,cy:.38,den:1.0,k:17,steps:3,zm:1.62,lump:9},
 fumo2:{s:11,r:.13,exp:3.4,imp:.7,up:.35,buo:.42,cool:.20,dis:.06,vort:1.05,T:.6,cy:.33,den:1.0,k:16,steps:3,zm:1.62,lump:13},
 fuoco1:{s:5,r:.12,exp:6.5,imp:1.6,up:.6,buo:.95,cool:.42,dis:.16,vort:1.2,T:1.7,cy:.21,den:1.0,k:18,steps:3,zm:1.22,lump:6},
 fuoco2:{s:21,r:.10,exp:6.0,imp:1.2,up:1.3,buo:1.25,cool:.48,dis:.18,vort:1.3,T:1.7,cy:.15,den:1.0,k:18,steps:3,zm:1.30,lump:8},
 terra1:{s:9,bal:28,e0:.62,k:9,zm:1},
 terra2:{s:31,bal:17,e0:.34,k:9,zm:1},
 vampa:{s:13,r:.07,exp:9,imp:3.0,up:0,buo:.2,cool:1.3,dis:.9,vort:.9,T:1.8,cy:.5,den:.7,k:15,steps:3,zm:1.15,lump:9}};
if(isMainThread){const {default:sharp}=await import('sharp');const want=process.argv.slice(2).length?process.argv.slice(2):Object.keys(ALL);
 await Promise.all(want.map(n=>new Promise((ok,no)=>{const w=new Worker(new URL(import.meta.url),{workerData:{n,p:ALL[n]}});w.on('message',async m=>{for(const k of ['a','b'])await sharp(Buffer.from(m[k]),{raw:{width:m.W,height:m.W,channels:4}}).png({compressionLevel:9}).toFile(`godot/tex/fx_${n}_${k}.png`);console.log(n,(m.ms/1000|0)+' s');ok()});w.on('error',no)})));
}else{
const {p}=workerData,t0=Date.now(),NX=92,NY=110,NZ=92,N=NX*NY*NZ,SX=1,SY=NX,SZ=NX*NY,TILE=256,G=8,FR=G*G;
let sd=p.s*7919+1;const R=()=>{sd=(sd*16807)%2147483647;return sd/2147483647},F=()=>new Float32Array(N);
let u=F(),v=F(),w=F(),d=F(),T=F(),cx=F(),cy=F(),cz=F(),tmp=F(),pr=F(),dv=F();const wx=F(),wy=F(),wz=F(),wm=F();
const id=(x,y,z)=>x+y*SY+z*SZ;const h3=(x,y,z)=>{let n=Math.imul(x,374761393)^Math.imul(y,668265263)^Math.imul(z,1440662683);n=Math.imul(n^n>>>13,1274126177);return((n^n>>>16)>>>0)/4294967296};
const n3=(x,y,z)=>{const i=Math.floor(x),j=Math.floor(y),k=Math.floor(z);let a=x-i,b=y-j,c=z-k;a=a*a*(3-2*a);b=b*b*(3-2*b);c=c*c*(3-2*c);const q=(I,J,K)=>h3(i+I,j+J,k+K);return((q(0,0,0)*(1-a)+q(1,0,0)*a)*(1-b)+(q(0,1,0)*(1-a)+q(1,1,0)*a)*b)*(1-c)+((q(0,0,1)*(1-a)+q(1,0,1)*a)*(1-b)+(q(0,1,1)*(1-a)+q(1,1,1)*a)*b)*c};
const fbm=(x,y,z)=>n3(x,y,z)*.5+n3(x*2.03+7,y*2.03,z*2.03)*.26+n3(x*4.1,y*4.1+3,z*4.1)*.15+n3(x*8.3,y*8.3,z*8.3+9)*.09;
// stato iniziale
const jets=[];for(let i=0;i<(p.jets||0);i++){const a=R()*6.283,e=.10+.62*R()**.8;jets.push([Math.cos(a)*e,1,Math.sin(a)*e,.045+.05*R(),.55+.65*R()])}
const lumps=[];for(let i=0;i<(p.lump||0);i++){const a=R()*6.283,b=Math.acos(R()*2-1);lumps.push([Math.sin(b)*Math.cos(a)*p.r*.75,Math.cos(b)*p.r*.55,Math.sin(b)*Math.sin(a)*p.r*.75,p.r*(.45+.35*R())])}
for(let z=0;z<NZ;z++)for(let y=0;y<NY;y++)for(let x=0;x<NX;x++){const i=id(x,y,z),X=x/NX-.5,Y=y/NX-p.cy,Z=z/NZ-.5,l=Math.hypot(X,Y,Z)+1e-5;cx[i]=X;cy[i]=Y;cz[i]=Z;let q=Math.max(0,1-(l+(fbm(X*9+p.s,Y*9,Z*9)-.5)*.13)/p.r);for(const L of lumps)q=Math.max(q,1-(Math.hypot(X-L[0],Y-L[1],Z-L[2])+(fbm(X*14,Y*14+p.s,Z*14)-.5)*.07)/L[3]);
 q=Math.min(1,Math.max(0,q)*3);
 if(jets.length){q=0;for(const J of jets){const m=Math.hypot(J[0],1,J[2]),t=(X*J[0]+Y+Z*J[2])/m;if(t<-.02||t>.17*J[4])continue;const e=Math.hypot(X-J[0]/m*t,Y-t/m,Z-J[2]/m*t),c=1-e/(J[3]*(.35+t*2.2));if(c>0){q=Math.max(q,Math.min(1,c*2));const s=p.up*J[4]*(.4+4.2*Math.max(0,t));u[i]+=J[0]/m*s*c;v[i]+=s/m*c;w[i]+=J[2]/m*s*c}}}
 d[i]=q*p.den;T[i]=q*p.T;if(!jets.length){const s=q*p.imp*(.55+.9*n3(X*13+3,Y*13,Z*13+p.s));u[i]=X/l*s;v[i]=Y/l*s*.8+q*p.up;w[i]=Z/l*s}}
const adv=(q,dt,o)=>{const k=dt*NX*.22;for(let z=0;z<NZ;z++)for(let y=0;y<NY;y++)for(let x=0;x<NX;x++){const i=id(x,y,z);let X=x-u[i]*k,Y=y-v[i]*k,Z=z-w[i]*k;X=X<.01?.01:X>NX-1.01?NX-1.01:X;Y=Y<.01?.01:Y>NY-1.01?NY-1.01:Y;Z=Z<.01?.01:Z>NZ-1.01?NZ-1.01:Z;const a=X|0,b=Y|0,c=Z|0,f=X-a,g=Y-b,h=Z-c,j=a+b*SY+c*SZ;o[i]=((q[j]*(1-f)+q[j+1]*f)*(1-g)+(q[j+SY]*(1-f)+q[j+SY+1]*f)*g)*(1-h)+((q[j+SZ]*(1-f)+q[j+SZ+1]*f)*(1-g)+(q[j+SZ+SY]*(1-f)+q[j+SZ+SY+1]*f)*g)*h}return o};
const inner=f=>{for(let z=1;z<NZ-1;z++)for(let y=1;y<NY-1;y++){let i=id(1,y,z);for(let x=1;x<NX-1;x++,i++)f(i)}};
const step=dt=>{inner(i=>{v[i]+=dt*(T[i]*p.buo*3-d[i]*(p.grav||0))});
 // vorticita': riaccende i ricci che la griglia consuma
 inner(i=>{const a=(w[i+SY]-w[i-SY]-v[i+SZ]+v[i-SZ])*.5,b=(u[i+SZ]-u[i-SZ]-w[i+1]+w[i-1])*.5,c=(v[i+1]-v[i-1]-u[i+SY]+u[i-SY])*.5;wx[i]=a;wy[i]=b;wz[i]=c;wm[i]=Math.sqrt(a*a+b*b+c*c)});
 inner(i=>{const a=wm[i+1]-wm[i-1],b=wm[i+SY]-wm[i-SY],c=wm[i+SZ]-wm[i-SZ],l=p.vort*dt*9/(Math.sqrt(a*a+b*b+c*c)+1e-4),s=Math.min(1,(d[i]+T[i])*3);u[i]+=l*s*(b*wz[i]-c*wy[i]);v[i]+=l*s*(c*wx[i]-a*wz[i]);w[i]+=l*s*(a*wy[i]-b*wx[i])});
 // proiezione
 const src=p.exp*.052*Math.exp(-FRM/(p.jets?2.2:3.4));inner(i=>{dv[i]=(u[i+1]-u[i-1]+v[i+SY]-v[i-SY]+w[i+SZ]-w[i-SZ])*.5-src*Math.min(1,d[i]*1.5)*(.5+T[i]*.35)});pr.fill(0);for(let k=0;k<26;k++)for(let c=0;c<2;c++)for(let z=1;z<NZ-1;z++)for(let y=1;y<NY-1;y++){let i=id(1+((y+z+c)&1),y,z);for(let x=1+((y+z+c)&1);x<NX-1;x+=2,i+=2)pr[i]+=1.55*((pr[i+1]+pr[i-1]+pr[i+SY]+pr[i-SY]+pr[i+SZ]+pr[i-SZ]-dv[i])/6-pr[i])}
 const ex=0;inner(i=>{u[i]-=(pr[i+1]-pr[i-1])*.5*(1-ex*.55);v[i]-=(pr[i+SY]-pr[i-SY])*.5*(1-ex*.55);w[i]-=(pr[i+SZ]-pr[i-SZ])*.5*(1-ex*.55)});
 const a=adv(u,dt,F()),b=adv(v,dt,F()),c=adv(w,dt,F());for(const q of ['d','T','cx','cy','cz']){const S={d,T,cx,cy,cz}[q];adv(S,dt,tmp);S.set(tmp)}
 const dg=Math.exp(-dt*(.35+(p.jets?1.0:.5)));for(let i=0;i<N;i++){u[i]=a[i]*dg;v[i]=b[i]*dg;w[i]=c[i]*dg;d[i]*=Math.exp(-dt*p.dis);T[i]=Math.max(0,T[i]-dt*p.cool*(.25+T[i]))}};
const W=TILE*G,A=new Uint8Array(W*W*4),B=new Uint8Array(W*W*4);let FRM=0;
// terra scagliata: getti di zolle con attrito diverso secondo la grossezza; la polvere resta in aria, il resto ricade
function balistica(){const g=1.9,Q=[];for(let j=0;j<p.bal;j++){const a=R()*6.283,e=(.03+p.e0*R()**.75),sp=1.25+.75*R()-.45*e/p.e0,n=1200+1500*R()|0,wd=.012+.045*R();for(let i=0;i<n;i++){const k=.22+.78*R()**.6,s=R()**5,da=(R()+R()-1)*wd*3,db=(R()+R()-1)*wd*3;Q.push({x:(R()-.5)*.05,y:0,z:(R()-.5)*.05,u:(Math.cos(a)*e+da)*sp*k,v:sp*k*(1-.25*e),w:(Math.sin(a)*e+db)*sp*k,s,dr:s<.02?2.6+2.4*R():s<.2?1.1:.25,r:.32+s*2.1,o:s<.02?.12:s<.2?.45:.95,h:.75+.5*R()})}}
 for(let i=0;i<9000;i++){const a=R()*6.283,e=R()**.5;Q.push({x:0,y:0,z:0,u:Math.cos(a)*e*.95,v:.10+.55*R()*(1-e*.6),w:Math.sin(a)*e*.95,s:0,dr:3.6+2*R(),r:1.6+2.4*R(),o:.07,h:.9+.2*R()})}
 const buf=new Float32Array(TILE*TILE*8);const L2=(q,x,y,z)=>q[id(Math.min(NX-1,Math.max(0,(x+.5)*NX|0)),Math.min(NY-1,Math.max(0,y*NX+2|0)),Math.min(NZ-1,Math.max(0,(z+.5)*NZ|0)))];
 for(FRM=0;FRM<FR;FRM++){const dt=FRM<14?.016:.040;d.fill(0);for(const q of Q){const X=(q.x+.5)*NX|0,Y=q.y*NX+2|0,Z=(q.z+.5)*NZ|0;if(X<0||X>=NX||Y<0||Y>=NY||Z<0||Z>=NZ||q.g)continue;d[id(X,Y,Z)]+=q.o*q.r*q.r*.020}
  cum(L[0],SX,NY,NZ,SY,SZ,NX,-1);cum(L[1],SX,NY,NZ,SY,SZ,NX,1);cum(L[2],SY,NX,NZ,SX,SZ,NY,-1);cum(L[3],SY,NX,NZ,SX,SZ,NY,1);cum(L[4],SZ,NX,NY,SX,SY,NZ,-1);cum(L[5],SZ,NX,NY,SX,SY,NZ,1);for(const q of L)for(let i=0;i<N;i++)q[i]=.22+.78*Math.exp(-q[i]*p.k*.35);
  buf.fill(0);const T=FRM/FR,S=Q.filter(q=>!q.g).sort((a,b)=>a.z-b.z);const TS=TILE*.94;
  for(const q of S){const px=(q.x+.5-.5)*TS+TILE/2,py=TILE-6-q.y*TS,vx=q.u*dt*TS*.55,vy=-q.v*dt*TS*.55,len=Math.min(9,Math.hypot(vx,vy)),st=Math.max(1,Math.ceil(len/Math.max(.7,q.r*.7)));const l=[];for(let k=0;k<6;k++)l.push(L2(L[k],q.x,q.y,q.z)*q.h);const grow=q.s<.02?1+FRM*.055:1,rr=q.r*grow,fa=q.s<.02?Math.max(0,1-T*1.15)/(grow**.7):Math.min(1,(1-T)*5),oa=q.o*fa/ Math.sqrt(st);
   for(let k=0;k<st;k++){const cx0=px-vx*k/st,cy0=py-vy*k/st;for(let y=Math.max(0,Math.floor(cy0-rr));y<=Math.min(TILE-1,cy0+rr);y++)for(let x=Math.max(0,Math.floor(cx0-rr));x<=Math.min(TILE-1,cx0+rr);x++){const e=Math.hypot(x+.5-cx0,y+.5-cy0)/rr;if(e>=1.15)continue;const al=Math.min(1,oa*Math.min(1,(1.15-e)*(q.s<.02?1:2.4))),o=(y*TILE+x)*8;for(let c=0;c<6;c++)buf[o+c]=buf[o+c]*(1-al)+l[c]*al;buf[o+6]=buf[o+6]*(1-al)+al}}}
  const bx=FRM%G*TILE,by=(FRM/G|0)*TILE;for(let y=0;y<TILE;y++)for(let x=0;x<TILE;x++){const i=(y*TILE+x)*8,o=((by+y)*W+bx+x)*4,h=buf[i+6];if(h<.003)continue;for(let c=0;c<3;c++){A[o+c]=Math.min(255,buf[i+c]/h*255);B[o+c]=Math.min(255,buf[i+c+3]/h*255)}A[o+3]=h*255*Math.min(1,Math.min(x,TILE-1-x,y)/7)}
  for(const q of Q){if(q.g)continue;const k=Math.exp(-q.dr*dt);q.u*=k;q.w*=k;q.v=q.v*k-(q.s<.02?.10:g)*dt;q.x+=q.u*dt;q.y+=q.v*dt;q.z+=q.w*dt;if(q.y<0){if(q.s<.02){q.y=0;q.v=0}else q.g=1}}}}

// trasmittanza lungo i sei assi, poi un po' di sfocatura per la luce diffusa dentro la nube
const L=[...Array(6)].map(F);const cum=(o,st,n1,n2,a1,a2,len,sg)=>{for(let i=0;i<n1;i++)for(let j=0;j<n2;j++){let s=0;for(let k=0;k<len;k++){const q=i*a1+j*a2+(sg>0?k:len-1-k)*st;o[q]=s;s+=d[q]}}};
const render=()=>{const K=p.k/NX*1.15;cum(L[0],SX,NY,NZ,SY,SZ,NX,-1);cum(L[1],SX,NY,NZ,SY,SZ,NX,1);cum(L[2],SY,NX,NZ,SX,SZ,NY,-1);cum(L[3],SY,NX,NZ,SX,SZ,NY,1);cum(L[4],SZ,NX,NY,SX,SY,NZ,-1);cum(L[5],SZ,NX,NY,SX,SY,NZ,1);
 for(const q of L)for(let i=0;i<N;i++){const s=q[i]*K;q[i]=.72*Math.exp(-s)+.28*Math.exp(-s*.22)}
 const bx=FRM%G*TILE,by=(FRM/G|0)*TILE,vis=1-Math.min(1,Math.max(0,(FRM-FR*.72)/(FR*.28)));
 for(let py=0;py<TILE;py++)for(let px=0;px<TILE;px++){const X=((px+.5)/TILE-.5)/p.zm*NX+NX/2,Y=(1-(py+.5)/TILE)*NX/p.zm+NX*(p.cy>.3?(p.cy-.5/p.zm):(p.cy-.17/p.zm));if(Y>=NY-1.01||Y<0)continue;const o=((by+py)*W+bx+px)*4;let tr=1,h=0,ht=0,g=[0,0,0,0,0,0];const a=Math.min(NX-1.01,Math.max(0,X-.5)),b=Math.max(0,Y-.5),ia=a|0,ib=b|0,f=a-ia,e=b-ib;
  for(let k=NZ-2;k>0&&tr>.01;k--){const j=ia+ib*SY+k*SZ,m=(q)=>(q[j]*(1-f)+q[j+1]*f)*(1-e)+(q[j+SY]*(1-f)+q[j+SY+1]*f)*e;let D=m(d);if(D<.004)continue;
   // dettaglio fine trascinato dal moto
   const nn=p.str?fbm(m(cx)*46+p.s,m(cy)*9,m(cz)*46):fbm(m(cx)*19+p.s,m(cy)*19,m(cz)*19);const er=.62+.55*FRM/FR;D=Math.max(0,D*1.7-(nn*1.25)*er*Math.min(1,D*1.8+.22))*vis;if(D<=0)continue;const al=1-Math.exp(-D*p.k/NZ*2.6);const s=tr*al;for(let q=0;q<6;q++)g[q]+=s*m(L[q])*Math.max(.12,1.95-2.1*nn);const t=m(T)*(1.25-nn*.6);ht+=s*t;tr*=1-al;h+=s}
  if(h<=.002)continue;const ed=Math.min(1,Math.min(px,TILE-1-px,py,TILE-1-py)/9);const al=h*ed;for(let q=0;q<3;q++){A[o+q]=Math.min(255,g[q]/h*255);B[o+q]=Math.min(255,g[q+3]/h*255)}A[o+3]=al*255;B[o+3]=Math.min(255,ht/h/1.6*255)}
};
if(p.bal)balistica();else for(FRM=0;FRM<FR;FRM++){render();const dt=(FRM<10?.055:.085)*1.0/p.steps*(p.jets?.8:1);for(let s=0;s<p.steps;s++)step(dt)}
parentPort.postMessage({a:A,b:B,W,ms:Date.now()-t0});
}
