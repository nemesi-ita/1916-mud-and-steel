// Scheletro a punti: la stessa struttura serve per animazione, ragdoll e smembramento
import {clamp,lerp} from './sdf.js';import SD from './soldiers.json';
export const J={PEL:0,NECK:1,HEAD:2,LS:3,LE:4,LH:5,RS:6,RE:7,RH:8,LHIP:9,LK:10,LA:11,RHIP:12,RK:13,RA:14,LT:15,RT:16};
export const NJ=17,NB=16;
export const BIND=new Float32Array(SD.bind);const HB=[SD.hand['1'],SD.hand['-1']];
// ossa: 0 bacino 1 torace 2 testa 3-4 braccio sx 5-6 braccio dx 7-9 gamba sx 10-12 gamba dx 13 elmo
export const B={PEL:0,TOR:1,HEAD:2,LUA:3,LFA:4,RUA:5,RFA:6,LTH:7,LSH:8,LFT:9,RTH:10,RSH:11,RFT:12,HELM:13,LHA:14,RHA:15};
const PAR={4:3,6:5,8:7,9:8,11:10,12:11,13:2,14:4,15:6};
export const BONE_ORIGIN=[0,1,1,3,4,6,7,9,10,11,12,13,14,2,5,8];
const F=new Float32Array(NB*12),IB=new Float32Array(NB*12);
function fr(o,ox,oy,oz,yx,yy,yz,hx,hy,hz,zfirst){ // y asse principale, h suggerimento per z
  let l=Math.hypot(yx,yy,yz)||1;yx/=l;yy/=l;yz/=l;
  let d=hx*yx+hy*yy+hz*yz;let zx=hx-d*yx,zy=hy-d*yy,zz=hz-d*yz;l=Math.hypot(zx,zy,zz);
  if(l<1e-5){zx=yy;zy=-yx;zz=0;l=Math.hypot(zx,zy,zz);if(l<1e-5){zx=0;zy=0;zz=1;l=1}}zx/=l;zy/=l;zz/=l;
  let xx=yy*zz-yz*zy,xy=yz*zx-yx*zz,xz=yx*zy-yy*zx;
  if(zfirst){const t=[yx,yy,yz];yx=zx;yy=zy;yz=zz;zx=t[0];zy=t[1];zz=t[2];xx=yy*zz-yz*zy;xy=yz*zx-yx*zz;xz=yx*zy-yy*zx}
  F.set([xx,yx,zx,ox,xy,yy,zy,oy,xz,yz,zz,oz],o*12)}
function frames(P,look,H=null){
  const p=i=>i*3,q=(a,b,k)=>P[a*3+k]-P[b*3+k];
  const body=(o,at,l,r)=>{const ux=q(1,0,0),uy=q(1,0,1),uz=q(1,0,2),sx=q(l,r,0),sy=q(l,r,1),sz=q(l,r,2);
    const fx=sy*uz-sz*uy,fy=sz*ux-sx*uz,fz=sx*uy-sy*ux;fr(o,P[at*3],P[at*3+1],P[at*3+2],ux,uy,uz,fx,fy,fz);return[fx,fy,fz]};
  const nf=v=>{const l=Math.hypot(...v)||1;return[v[0]/l,v[1]/l,v[2]/l]};
  const pf=nf(body(0,0,9,12)),tf=nf(body(1,1,3,6));
  const lk=look||tf;fr(2,P[3],P[4],P[5],q(2,1,0),q(2,1,1),q(2,1,2),lk[0],lk[1],lk[2]);
  const limb=(o,a,b,c,sg,f)=>{const h=[0,1,2].map(k=>sg*((P[a*3+k]+P[c*3+k])*.5-P[b*3+k])+.02*f[k]);
    fr(o,P[a*3],P[a*3+1],P[a*3+2],q(a,b,0),q(a,b,1),q(a,b,2),...h);fr(o+1,P[b*3],P[b*3+1],P[b*3+2],q(b,c,0),q(b,c,1),q(b,c,2),...h)};
  limb(3,3,4,5,1,tf);limb(5,6,7,8,1,tf);limb(7,9,10,11,-1,pf);limb(10,12,13,14,-1,pf);
  fr(9,P[33],P[34],P[35],q(15,11,0),q(15,11,1),q(15,11,2),q(10,11,0),q(10,11,1),q(10,11,2),1);
  fr(12,P[42],P[43],P[44],q(16,14,0),q(16,14,1),q(16,14,2),q(13,14,0),q(13,14,1),q(13,14,2),1);
  F.copyWithin(13*12,2*12,3*12);
  for(const[o,w,h]of[[14,5,0],[15,8,6]])if(H&&H[h]===H[h])fr(o,P[w*3],P[w*3+1],P[w*3+2],-H[h],-H[h+1],-H[h+2],H[h+3],H[h+4],H[h+5]);else rigid(o,o===14?4:6)}
const RL=[new Float32Array(12),new Float32Array(12)];let ready=false;
// mano solidale con l'avambraccio quando non impugna nulla
function rigid(o,a){if(!ready)return;const L=RL[o-14],A=a*12,O=o*12;for(let r=0;r<3;r++)for(let c=0;c<4;c++)F[O+r*4+c]=F[A+r*4]*L[c]+F[A+r*4+1]*L[4+c]+F[A+r*4+2]*L[8+c]+(c===3?F[A+r*4+3]:0)}
frames(BIND,[0,0,1],new Float32Array([...HB[0].dir,...HB[0].pn,...HB[1].dir,...HB[1].pn]));
for(let b=0;b<NB;b++){const m=F.subarray(b*12,b*12+12),o=IB.subarray(b*12,b*12+12);
  o[0]=m[0];o[1]=m[4];o[2]=m[8];o[4]=m[1];o[5]=m[5];o[6]=m[9];o[8]=m[2];o[9]=m[6];o[10]=m[10];
  for(let r=0;r<3;r++)o[r*4+3]=-(o[r*4]*m[3]+o[r*4+1]*m[7]+o[r*4+2]*m[11])}
for(const[o,a]of[[14,4],[15,6]]){const I=IB.subarray(a*12,a*12+12),M=F.subarray(o*12,o*12+12),L=RL[o-14];for(let r=0;r<3;r++)for(let c=0;c<4;c++)L[r*4+c]=I[r*4]*M[c]+I[r*4+1]*M[4+c]+I[r*4+2]*M[8+c]+(c===3?I[r*4+3]:0)}ready=true;
export function writeBones(P,look,out,off,hidden=0,helmetOff=null,H=null){
  frames(P,look,H);
  for(let b=0;b<NB;b++){const o=off+b*12;
    if(hidden>>b&1){let q=b;while(PAR[q]!==undefined&&(hidden>>PAR[q]&1))q=PAR[q];const j=BONE_ORIGIN[q];
      out.fill(0,o,o+12);const c=helmetOff&&b!==13?helmetOff:j;out[o+3]=P[c*3];out[o+7]=P[c*3+1];out[o+11]=P[c*3+2];continue}
    const f=b*12;
    for(let r=0;r<3;r++){const a=F[f+r*4],e=F[f+r*4+1],g=F[f+r*4+2];
      for(let c=0;c<4;c++)out[o+r*4+c]=a*IB[f+c]+e*IB[f+4+c]+g*IB[f+8+c]+(c===3?F[f+r*4+3]:0)}}}
// posizione mondo -> spazio di posa (per dipingere le ferite)
export function toBind(P,look,b,x,y,z){frames(P,look);const f=b*12;x-=F[f+3];y-=F[f+7];z-=F[f+11];
  const a=F[f]*x+F[f+4]*y+F[f+8]*z,e=F[f+1]*x+F[f+5]*y+F[f+9]*z,g=F[f+2]*x+F[f+6]*y+F[f+10]*z;
  // inverso di IB
  const m=IB,o=f;const X=a-m[o+3],Y=e-m[o+7],Z=g-m[o+11];
  return[m[o]*X+m[o+4]*Y+m[o+8]*Z,m[o+1]*X+m[o+5]*Y+m[o+9]*Z,m[o+2]*X+m[o+6]*Y+m[o+10]*Z]}

export function ik(P,a,b,c,L1,L2,px,py,pz){ // P[c] obiettivo gia' scritto; polo = direzione del gomito/ginocchio
  let dx=P[c*3]-P[a*3],dy=P[c*3+1]-P[a*3+1],dz=P[c*3+2]-P[a*3+2],d=Math.hypot(dx,dy,dz)||1e-4;
  const m=(L1+L2)*.995;dx/=d;dy/=d;dz/=d;if(d>m){d=m;P[c*3]=P[a*3]+dx*d;P[c*3+1]=P[a*3+1]+dy*d;P[c*3+2]=P[a*3+2]+dz*d}
  if(d<.12)d=.12;
  const x=(L1*L1-L2*L2+d*d)/(2*d),h=Math.sqrt(Math.max(0,L1*L1-x*x));let k=px*dx+py*dy+pz*dz;px-=k*dx;py-=k*dy;pz-=k*dz;k=Math.hypot(px,py,pz)||1;
  P[b*3]=P[a*3]+dx*x+px/k*h;P[b*3+1]=P[a*3+1]+dy*x+py/k*h;P[b*3+2]=P[a*3+2]+dz*x+pz/k*h}

const DS=(a,b)=>Math.hypot(BIND[a*3]-BIND[b*3],BIND[a*3+1]-BIND[b*3+1],BIND[a*3+2]-BIND[b*3+2]);export const UA=DS(3,4),FA=DS(4,5),TH=DS(9,10),SH=DS(10,11);
export const POSE_KEYS=['crouch','lean','aim','charge','stab','thrw','reload','climb','stride','lift'];
// s: {x,y,z,yaw,pitch,phase,speed,a:{pesi},P,look,gun:{p,d,u}}
export function pose(s,height){
  const P=s.P,a=s.a,cy=Math.cos(s.yaw),sy=Math.sin(s.yaw); // avanti = (sin,cos)
  const W=(i,x,y,z)=>{P[i*3]=s.x+x*cy+z*sy;P[i*3+1]=s.y+y;P[i*3+2]=s.z-x*sy+z*cy};
  const ph=s.phase,run=a.stride,b=Math.sin(ph*2)*.035*run;
  const ph0=.915-.36*a.crouch+b,lean=a.lean+a.stab*.25+Math.sin(ph*2+.6)*.03*run,tw=Math.sin(ph)*.16*run*(1-a.aim);
  const br=Math.sin(s.t*2.1+s.seed)*.006,bz=-.05*a.crouch-.02+a.stab*.18;
  const T=.52,ux=Math.sin(ph)*.03*run,uy=Math.cos(lean),uz=Math.sin(lean);
  W(0,ux*.5,ph0,bz);const nx=ux,ny=ph0+T*uy+br,nz=bz+T*uz;W(1,nx,ny,nz);
  const turn=tw-.45*a.aim-.25*a.charge,ct=Math.cos(turn),st=Math.sin(turn),sh=.19;
  W(3,nx+sh*ct,ny-.055*uy,nz-.055*uz-sh*st+.02);W(6,nx-sh*ct,ny-.055*uy,nz-.055*uz+sh*st+.02);
  const hip=-tw*.6,ch=Math.cos(hip),ss=Math.sin(hip);
  W(9,ux*.5+.11*ch,ph0-.003,bz-.1*ss);W(12,ux*.5-.11*ch,ph0-.003,bz+.1*ss);
  const hp=s.pitch;const hl=lean*.45+a.aim*.12;W(2,nx-a.aim*.05,ny+.28*Math.cos(hl),nz+.28*Math.sin(hl)+.045);
  const cp=Math.cos(hp-.12*run),sp=Math.sin(hp-.12*run);s.look[0]=sy*cp;s.look[1]=sp;s.look[2]=cy*cp;
  // piedi
  for(const[k,A,To,hj,off]of[[10,11,15,9,0],[13,14,16,12,Math.PI]]){
    const g=ph+off,sgn=k===10?1:-1,sw=Math.sin(g),li=Math.max(0,Math.cos(g));
    let fz=sw*.42*run*(s.back?-1:1)+(a.aim+a.charge+a.stab*1.6)*(1-run)*sgn*.17,fx=sgn*(.11+.04*a.crouch),fy=li*(.10+.16*a.lift)*run;
    if(a.climb>.01){fz=lerp(fz,.18,a.climb);fy+=a.climb*(.25+.25*Math.sin(s.t*6+off))}
    const wx=s.x+fx*cy+fz*sy,wz=s.z-fx*sy+fz*cy,gh=clamp(height(wx,wz)-s.y,-.5,.55);
    W(A,fx,gh+.075+fy,fz-.01);P[A*3+1]=Math.max(P[A*3+1],s.y+gh+.075);
    const toe=li*run*-.5*(sw<0?1:-.3);W(To,fx+sgn*.03,gh+.028+fy+Math.max(-.0,toe*-.12),fz+.135);
    ik(P,hj,k,A,TH,SH,sy+sgn*.12*cy,.25,cy-sgn*.12*sy)}
  // fucile
  const g=s.gun;let gx=-.14,gy=ny-.33,gz=nz+.16,dx=.62,dy=.45,dz=.62; // portat'arm
  const mix=(w,X,Y,Z,DX,DY,DZ)=>{gx=lerp(gx,X,w);gy=lerp(gy,Y,w);gz=lerp(gz,Z,w);dx=lerp(dx,DX,w);dy=lerp(dy,DY,w);dz=lerp(dz,DZ,w)};
  mix(a.charge,-.17,ny-.40+Math.sin(ph*2)*.02*run,nz+.10,.10,.10,1);
  mix(a.aim,-.13,ny+.045,nz+.21,0.0,Math.tan(clamp(s.pitch,-1,1)),1);
  mix(a.reload,-.12,ny-.22,nz+.26,.35,.35,1);
  mix(a.stab,-.12,ny-.26,nz+.38+.12*a.stab,.05,-.02,1);
  mix(a.thrw,.2,ny-.45,nz+.12,.3,.9,.3);mix(a.climb,-.2,ny-.3,nz+.2,.1,.95,.2);
  gz-=(s.kick||0)*.06;let l=Math.hypot(dx,dy,dz);dx/=l;dy/=l;dz/=l;
  const wv=(x,y,z)=>[x*cy+z*sy,y,-x*sy+z*cy];const gp=wv(gx,gy,gz),gd=wv(dx,dy,dz);
  g.p[0]=s.x+gp[0];g.p[1]=s.y+gp[1];g.p[2]=s.z+gp[2];g.d[0]=gd[0];g.d[1]=gd[1];g.d[2]=gd[2];
  // le mani avvolgono il fucile: palmo destro contro l'impugnatura, sinistro sotto l'astina
  const H=s.hnd||(s.hnd=new Float32Array(12));let rx=-gd[2],rz=gd[0];const rl=Math.hypot(rx,rz)||1;rx/=rl;rz/=rl;const ux2=-rz*gd[1],uy2=rz*gd[0]-rx*gd[2],uz2=rx*gd[1];const uu=uy2<0?-1:1;
  const st2=(o,D,N)=>{let l=Math.hypot(...N);N=N.map(v=>v/l);let k=D[0]*N[0]+D[1]*N[1]+D[2]*N[2];D=D.map((v,i)=>v-k*N[i]);l=Math.hypot(...D);for(let i=0;i<3;i++){H[o+i]=D[i]/l;H[o+3+i]=N[i]}};const U2=[ux2*uu,uy2*uu,uz2*uu],Rr=[rx,0,rz];
  st2(6,[0,1,2].map(k=>gd[k]*.55+U2[k]*.78-Rr[k]*.1),[0,1,2].map(k=>-Rr[k]+U2[k]*.12));st2(0,[0,1,2].map(k=>Rr[k]*.80+gd[k]*.62),[0,1,2].map(k=>U2[k]-Rr[k]*.15));
  for(let k=0;k<3;k++){P[24+k]=g.p[k]+gd[k]*-.02-U2[k]*.035-H[6+k]*.082-H[9+k]*.034;P[15+k]=g.p[k]+gd[k]*.36-U2[k]*.022-H[k]*.082-H[3+k]*.034}
  if(a.reload>.05){const r=Math.sin(s.t*7)*.07;for(let k=0;k<3;k++)P[24+k]+=a.reload*(gd[k]*(.06+r)+(k===1?.09:0))}
  if(a.thrw>.25)H[6]=NaN;if(a.thrw>.02){const w=a.thrw,q=s.thr||0,an=lerp(-2.2,.6,q);const h=wv(-.26,ny+.02+.42*Math.cos(an*.7),nz+.5*Math.sin(an));for(let k=0;k<3;k++)P[24+k]=lerp(P[24+k],(k===0?s.x:k===1?s.y:s.z)+h[k],w)}
  if(s.flail>0){const f=s.flail,T=s.t*9;H[0]=H[6]=NaN;for(const[o,q]of[[15,1],[24,-1]]){const h=wv(q*(.42+.16*Math.sin(T+q)),ny+.05+.34*Math.sin(T*.83+q*1.9),nz+.18+.22*Math.cos(T*1.1+q));P[o]=lerp(P[o],s.x+h[0],f);P[o+1]=lerp(P[o+1],s.y+h[1],f);P[o+2]=lerp(P[o+2],s.z+h[2],f)}}
  ik(P,3,4,5,UA,FA,cy*.6-sy*.1,-1,-sy*.6-cy*.1);ik(P,6,7,8,UA,FA,-cy*(.6+a.aim*.6)-sy*.3,-1+a.aim*.5,sy*(.6+a.aim*.6)-cy*.3)}

// --- ragdoll (Verlet) ---
const d=(a,b)=>Math.hypot(BIND[a*3]-BIND[b*3],BIND[a*3+1]-BIND[b*3+1],BIND[a*3+2]-BIND[b*3+2]);
const C=[[0,1],[1,2],[3,4],[4,5],[6,7],[7,8],[9,10],[10,11],[12,13],[13,14],[11,15],[14,16],[1,3],[1,6],[3,6],[0,9],[0,12],[9,12],[3,9],[6,12],[3,12],[6,9],[2,3],[2,6],[10,15],[13,16]].map(([a,b])=>[a,b,d(a,b)]);
const LIM=[[9,11,.34],[12,14,.34],[3,5,.18],[6,8,.18],[2,0,.66],[10,3,.38],[13,6,.38],[10,13,.13],[11,14,.12],[4,0,.2],[7,0,.2],[5,1,.14],[8,1,.14]];
const RAD=[.12,.1,.09,.08,.05,.045,.08,.05,.045,.1,.065,.06,.1,.065,.06,.035,.035];
const CB={2:[1,2],4:[4,5],6:[7,8],8:[10,11,15],11:[13,14,16],3:[3,4,5],5:[6,7,8],7:[9,10,11,15],10:[12,13,14,16]};
export const CHILD={2:[2,13],4:[4,14],6:[6,15],8:[8,9],11:[11,12],3:[3,4,14],5:[5,6,15],7:[7,8,9],10:[10,11,12]};
export class Ragdoll{
  constructor(P,vx,vy,vz,only=null){this.P=P;this.Q=new Float32Array(P);this.t=0;this.still=0;this.sleep=false;this.agony=0;this.only=only?CB[only]:null;this.sd=Math.random()*99;
    for(let i=0;i<NJ;i++){this.Q[i*3]-=vx/60;this.Q[i*3+1]-=vy/60;this.Q[i*3+2]-=vz/60}}
  push(i,x,y,z){this.Q[i*3]-=x/60;this.Q[i*3+1]-=y/60;this.Q[i*3+2]-=z/60;this.sleep=false;this.still=0}
  collide(o){const P=this.P,Q=o.P;for(let i=0;i<NJ;i++)for(let j=0;j<NJ;j++){const a=i*3,b=j*3,r=(RAD[i]+RAD[j])*1.05;let x=P[a]-Q[b];if(x>r||x<-r)continue;let z=P[a+2]-Q[b+2];if(z>r||z<-r)continue;let y=P[a+1]-Q[b+1];const l=Math.hypot(x,y,z);if(l>=r||l<1e-4)continue;const f=Math.min(.05,(r-l)*.5)/l;P[a]+=x*f*.6;P[a+1]+=Math.abs(y)*f+.002;P[a+2]+=z*f*.6;if(!o.sleep){Q[b]-=x*f*.4;Q[b+2]-=z*f*.4}}}
  step(dt,height){if(this.sleep)return;const P=this.P,Q=this.Q,on=this.only,has=i=>!on||on.includes(i);let mv=0;this.t+=dt;
    if(this.agony>0){this.agony-=dt;const t=this.t,k=Math.min(1,this.agony),w=(f,o)=>Math.sin(t*f+this.sd+o);
      const pull=(i,j,f,oy=0)=>{for(let c=0;c<3;c++)P[i*3+c]+=(P[j*3+c]+(c===1?oy:0)-P[i*3+c])*f*k};
      if(!this.crawl){pull(5,0,.05,.14);pull(8,0,.05,.14)}if(w(.9,0)>0)pull(10,1,.012);if(w(1.1,2)>0)pull(13,1,.012);
      P[34]+=Math.max(0,w(3.1,1))*.012*k;P[43]+=Math.max(0,w(2.7,4))*.012*k;P[6]+=w(1.7,3)*.004*k;P[7]+=Math.max(0,w(1.3,2))*.01*k;if(this.crawl){const[cx,cz,v]=this.crawl,ph=Math.sin(t*2.1+this.sd),l=Math.hypot(cx,cz)||1,dx=cx/l,dz=cz/l,go=Math.max(0,ph)*v*dt*1.9*k;for(const i of[0,1,3,6,2]){P[i*3]+=dx*go;P[i*3+2]+=dz*go}const h=ph>0?5:8,a=h*3;P[a]+=(P[3]+dx*.5-P[a])*.09;P[a+2]+=(P[5]+dz*.5-P[a+2])*.09;P[7]+=.006*k;P[4]+=.0045*k}this.still=0}
    for(let i=0;i<NJ;i++){if(!has(i))continue;const o=i*3;for(let c=0;c<3;c++){let v=(P[o+c]-Q[o+c])*.985;v=clamp(v,-.4,.4);if(c!==1)mv=Math.max(mv,Math.abs(v));Q[o+c]=P[o+c];P[o+c]+=v}P[o+1]-=9.8*dt*dt}
    for(let it=0;it<5;it++){
      for(const[a,b,L]of C){if(on&&!(on.includes(a)&&on.includes(b)))continue;const A=a*3,B=b*3;let x=P[B]-P[A],y=P[B+1]-P[A+1],z=P[B+2]-P[A+2];const l=Math.hypot(x,y,z)||1e-4,f=(l-L)/l*.5;x*=f;y*=f;z*=f;P[A]+=x;P[A+1]+=y;P[A+2]+=z;P[B]-=x;P[B+1]-=y;P[B+2]-=z}
      if(!on)for(const[a,b,L]of LIM){const A=a*3,B=b*3;let x=P[B]-P[A],y=P[B+1]-P[A+1],z=P[B+2]-P[A+2];const l=Math.hypot(x,y,z)||1e-4;if(l>=L)continue;const f=(l-L)/l*.4;x*=f;y*=f;z*=f;P[A]+=x;P[A+1]+=y;P[A+2]+=z;P[B]-=x;P[B+1]-=y;P[B+2]-=z}
      for(let i=0;i<NJ;i++){if(!has(i))continue;const o=i*3,e=.12,h=height(P[o],P[o+2]),r=RAD[i];if(P[o+1]<h+r){const p=h+r-P[o+1];
        const gx=(height(P[o]+e,P[o+2])-height(P[o]-e,P[o+2]))/(2*e),gz=(height(P[o],P[o+2]+e)-height(P[o],P[o+2]-e))/(2*e),n=1/(1+gx*gx+gz*gz);
        P[o]-=clamp(gx*p*n,-.06,.06);P[o+2]-=clamp(gz*p*n,-.06,.06);P[o+1]+=Math.min(p*n,.25);
        Q[o]=lerp(Q[o],P[o],.35);Q[o+2]=lerp(Q[o+2],P[o+2],.35);if(Q[o+1]>P[o+1])Q[o+1]=P[o+1];else Q[o+1]=lerp(Q[o+1],P[o+1],.6)}}}
    if(mv<.0035)this.still+=dt;else this.still=Math.max(0,this.still-dt);if(this.still>.6||(this.t>14&&this.agony<=0))this.sleep=true}}
