// Particelle morbide, zolle e brandelli
import * as THREE from 'three';import {noise3,clamp,lerp} from './sdf.js';
const R=Math.random,N=2600;
function atlas(){const S=1024,c=S/4,d=new Uint8Array(S*S*4);const fb=(x,y,s)=>{let a=.5,v=0;for(let i=0;i<5;i++){v+=a*noise3(x,y,s+i*9);x*=2.1;y*=2.1;a*=.5}return v};
  for(let t=0;t<16;t++){const ox=(t%4)*c,oy=(t>>2)*c;const pts=t>3&&t<10?[...Array(t<8?90:70)].map(()=>{const a=t<8?-1.57+(R()-.5)*1.5:R()*6.3,l=(t<8?R()**.7:R()**1.6)*.86;return[Math.cos(a)*l,(t<8?.75:0)+Math.sin(a)*l*(t<8?1.7:1),(t<8?.012+R()**3*.07:.012+R()**4*.12)*(1.15-l),1+R()*2,a]}):null;
    for(let y=0;y<c;y++)for(let x=0;x<c;x++){const u=(x+.5)/c*2-1,v=(y+.5)/c*2-1,r=Math.hypot(u,v),o=((oy+y)*S+ox+x)*4;let a=0,b=.5;
      if(t<4){const n=fb(u*2+t*7,v*2,t*3.1);a=clamp((1-r*1.02+n*.95)*1.5,0,1)*clamp((1-r)*4,0,1);b=clamp(.55+n*1.1+fb(u*5+t,v*5,4)*.3,0,1)}
      else if(t<10){for(const p of pts){const dx=u-p[0],dy=v-p[1],ca=Math.cos(p[4]),sa=Math.sin(p[4]),X=(dx*ca+dy*sa)/p[3],Y=-dx*sa+dy*ca,q=Math.hypot(X,Y)/p[2];if(q<1.3)a=Math.max(a,clamp((1.3-q)*3,0,1))}a*=clamp((1-r)*8,0,1);if(t<8)a=Math.max(a,clamp((.7-Math.hypot(u*1.6,(v-.35)*.9)+fb(u*5,v*5,t)*.9)*1.2,0,.85)*clamp((1-r)*5,0,1));b=.5+fb(u*8,v*8,t)*.6}
      else if(t<12){const g=Math.atan2(v,u),s=.35+.6*Math.abs(noise3(Math.cos(g)*3,Math.sin(g)*3,t*5));a=clamp((s-r)*3,0,1)+clamp(.45-r,0,1)*2;a=clamp(a,0,1);b=1}
      else{a=clamp((.9-r)*(t===12?1.3:6),0,1);b=1}
      d[o]=d[o+1]=d[o+2]=b*255;d[o+3]=a*255}}
  const x=new THREE.DataTexture(d,S,S);x.magFilter=THREE.LinearFilter;x.minFilter=THREE.LinearMipmapLinearFilter;x.generateMipmaps=true;x.needsUpdate=true;return x}
export class FX{
  constructor(scene,world,look,A){this.w=world;this.scene=scene;this.p=[];this.scn=new THREE.Scene();const g=new THREE.InstancedBufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute([-1,-1,0,1,-1,0,1,1,0,-1,1,0],3));g.setIndex([0,1,2,0,2,3]);
    this.a=['A','B','C'].map(n=>{const a=new THREE.InstancedBufferAttribute(new Float32Array(N*4),4).setUsage(THREE.DynamicDrawUsage);g.setAttribute('i'+n,a);return a});this.g=g;
    this.u={tM:{value:FX.at??=atlas()},tD:{value:null},res:{value:new THREE.Vector2()},sunV:{value:new THREE.Vector3()},sunC:{value:new THREE.Color(look.sunC).multiplyScalar(look.sunI)},amb:{value:new THREE.Color(look.fog).multiplyScalar(look.env*1.15)},fog:{value:new THREE.Color(look.fog)},fogD:{value:look.fogD},nf:{value:new THREE.Vector2(.05,900)},flash:{value:0}};
    const m=new THREE.ShaderMaterial({uniforms:this.u,transparent:true,depthTest:false,depthWrite:false,blending:THREE.CustomBlending,blendSrc:THREE.OneFactor,blendDst:THREE.OneMinusSrcAlphaFactor,
      vertexShader:`attribute vec4 iA,iB,iC;varying vec2 vU,vQ;varying vec4 vC;varying float vD,vE,vR;void main(){float c=cos(iC.x),s=sin(iC.x);vec4 v=viewMatrix*vec4(iA.xyz,1.);vec2 q=position.xy*vec2(1.,iC.w);v.xy+=mat2(c,s,-s,c)*q*iA.w;vQ=mat2(c,s,-s,c)*position.xy;vD=-v.z;vR=iA.w;float f=floor(iC.y+.5);vU=(vec2(mod(f,4.),floor(f/4.))+position.xy*vec2(.49,-.49)+.5)/4.;vC=iB;vE=iC.z;gl_Position=projectionMatrix*v;}`,
      fragmentShader:`uniform sampler2D tM,tD;uniform vec2 res,nf;uniform vec3 sunV,sunC,amb,fog;uniform float fogD,flash;varying vec2 vU,vQ;varying vec4 vC;varying float vD,vE,vR;void main(){vec4 t=texture2D(tM,vU);float z=texture2D(tD,gl_FragCoord.xy/res).x;float d=nf.x*nf.y/(nf.y-z*(nf.y-nf.x));if(z<.057)d=vD>.6?0.:d;float so=clamp((d-vD)/max(vR*.45,.03),0.,1.)*smoothstep(.12,.7,vD);
        float a=t.a*vC.a*so;if(a<.003)discard;vec3 n=normalize(vec3(vQ,sqrt(max(0.,1.-dot(vQ,vQ)))+.15)+vec3((t.r-.5)*.8));float l=.35+.65*max(0.,dot(n,sunV)*.6+.4);vec3 c=vC.rgb*(sunC*l*.42+amb*(.6+.4*n.y)+flash*vec3(1.,.6,.3))*(.55+.75*t.r);
        if(vE>0.)c=vC.rgb*vE;else{float f=1.-exp(-vD*fogD);c=mix(c,fog*.85,f);}float fl=step(.01,vE)*step(vE,3.4);if(fl>.5){float q=clamp(t.r*1.25-.12,0.,1.);c=mix(vC.rgb*vec3(.55,.22,.12),vC.rgb*vec3(1.,1.12,1.3),q*q)*vE*(.35+1.1*q);}gl_FragColor=vec4(c*a,vE>0.?a*(fl>.5?.82:.25):a);}`});
    this.m=new THREE.Mesh(g,m);this.m.frustumCulled=false;this.scn.add(this.m);
    this.cl=[];const mk=(c,r)=>{const i=new THREE.InstancedMesh(world.clod,new THREE.MeshStandardMaterial({color:c,roughness:r}),260);i.frustumCulled=false;i.castShadow=true;i.count=0;scene.add(i);return i};
    this.clM=[mk(world.g.chalk>.5?'#8f8468':'#33271b',.95),mk('#4a0a07',.25),mk('#5f4a30',.8),mk('#c9b592',.45)];this.o=new THREE.Object3D();
    this.lights=[...Array(4)].map(()=>{const l=new THREE.PointLight('#ffb060',0,45,1.6);scene.add(l);return{l,t:0,k:1}});this.dc=world.g.chalk>.5?[.30,.275,.235]:world.g.snow>.3?[.16,.135,.115]:[.13,.105,.08]}
  // f: fotogramma, e: emissione, g: gravita, d: attrito
  add(x,y,z,vx,vy,vz,s,s1,life,c,al,f,o={}){if(this.p.length>=N)this.p.splice(0,1);this.p.push({x,y,z,vx,vy,vz,s,s1,life,t:0,c,al,f,e:o.e||0,g:o.g||0,d:o.d??1.5,r:o.r??R()*6.3,vr:o.vr??(R()-.5)*.5,as:o.as||1,fi:o.fi??.06,st:o.st})}
  light(x,y,z,i,t,c='#ffb060'){const L=this.lights.reduce((a,b)=>a.t<b.t?a:b);L.l.position.set(x,y,z);L.l.color.set(c);L.i=i;L.t=L.T=t}
  clod(x,y,z,vx,vy,vz,s,k=0){if(this.cl.length>420)this.cl.splice(0,1);this.cl.push({x,y,z,vx,vy,vz,s,k,rx:R()*6,rz:R()*6,w:(R()-.5)*18,t:0})}
  explode(x,y,z,p=1,wet=0){const D=this.dc.map(v=>v*(1-.3*wet)),q=(a,b)=>a+R()*(b-a);this.ring(x,y,z,p);this.light(x,y+1.2,z,260*p,.22);
    for(let i=0;i<3;i++)this.add(x+q(-.4,.4),y+.5*p,z+q(-.4,.4),0,1,0,.5*p,1.7*p,.075,[1,.62,.25],1,10+i%2,{e:14,fi:0});
    for(let i=0;i<14*p;i++){const a=R()*6.3,h=q(.0,1);this.add(x,y+.3,z,Math.cos(a)*q(1,5)*(1-h*.6),q(6,19)*Math.sqrt(p)*(.4+h),Math.sin(a)*q(1,5)*(1-h*.6),q(.5,1)*p,q(2.1,3.8)*p,q(.9,2.1),D.map(v=>v*q(.6,1.1)),.95,4+(R()*4|0),{g:11,d:.7,r:q(-.35,.35),as:1.5,vr:0,fi:.02})}
    for(let i=0;i<13*p;i++){const a=R()*6.3;this.add(x+Math.cos(a)*q(0,1.3)*p,y+q(.2,2.6)*p,z+Math.sin(a)*q(0,1.3)*p,Math.cos(a)*q(.3,2.2),q(1.2,5),Math.sin(a)*q(.3,2.2),q(.8,1.5)*p,q(3.2,6.2)*p,q(3.5,8.5),i%3?[.085,.078,.07]:D.map(v=>v*.8),.7,R()*4|0,{d:1.15,fi:.05})}
    for(let i=0;i<9*p;i++){const a=R()*6.3;this.add(x,y+.25,z,Math.cos(a)*q(5,11),q(.2,1.2),Math.sin(a)*q(5,11),.7*p,q(2,3.4)*p,q(1.5,3.5),D.map(v=>v*1.15),.5,R()*4|0,{d:2.6})}
    for(let i=0;i<22;i++){const a=R()*6.3,s=q(8,34);this.add(x,y+.4,z,Math.cos(a)*s,q(4,26),Math.sin(a)*s,.035,.012,q(.25,.8),[1,.6,.25],1,13,{e:18,g:14,d:.8,fi:0})}
    for(let i=0;i<46*p;i++){const a=R()*6.3,s=q(1,11);this.clod(x,y+.4,z,Math.cos(a)*s,q(4,17)*Math.sqrt(p),Math.sin(a)*s,.25+R()**3*2.1*p,0)}
    for(let i=0;i<6;i++){const a=R()*6.3,s=q(2,8);this.clod(x,y+.4,z,Math.cos(a)*s,q(5,13),Math.sin(a)*s,q(.3,.8),2)}}
  ring(x,y,z,p){for(let i=0;i<18*p;i++){const a=i/(18*p)*6.28+R()*.3,v=16+R()*9;this.add(x+Math.cos(a)*.5,y+.12,z+Math.sin(a)*.5,Math.cos(a)*v,.3,Math.sin(a)*v,.4,1.9*p,.55+R()*.4,this.dc.map(v=>v*1.25),.35,R()*4|0,{d:4.2,fi:.02})}}
  air(x,y,z,side){const q=(a,b)=>a+R()*(b-a),c=side?[.20,.21,.17]:[.62,.61,.58];this.light(x,y,z,170,.12);for(let i=0;i<3;i++)this.add(x,y,z,0,0,0,.4,1.3,.07,[1,.7,.35],1,10+i%2,{e:12,fi:0});for(let i=0;i<11;i++)this.add(x+q(-.6,.6),y+q(-.5,.5),z+q(-.6,.6),q(-2.5,2.5),q(-1.5,1.6),q(-2.5,2.5),.7,q(2,3.6),q(4,9),c,.72,R()*4|0,{d:2.2,fi:.03})}
  dudHit(x,y,z){const D=this.dc,q=(a,b)=>a+R()*(b-a);for(let i=0;i<7;i++)this.add(x,y,z,q(-1,1),q(4,9),q(-1,1),.25,q(.8,1.5),q(.6,1.2),D,.9,4+(R()*4|0),{g:10,d:1,r:q(-.3,.3),as:1.5,vr:0,fi:.01});for(let i=0;i<12;i++)this.clod(x,y+.1,z,q(-3,3),q(3,8),q(-3,3),q(.2,.8),0)}
  spurt(x,y,z,dx,dy,dz,k){const q=(a,b)=>a+R()*(b-a);for(let i=0;i<3;i++)this.add(x,y,z,dx*q(1.6,3.4)*k+q(-.2,.2),dy*q(1.6,3)*k+q(.2,.9),dz*q(1.6,3.4)*k+q(-.2,.2),q(.010,.026),.014,1.5,[.17,.006,.004],1,13,{g:9.8,d:.2,fi:0,st:q(.06,.17)})}
  blood(x,y,z,dx,dy,dz,k=1){const q=(a,b)=>a+R()*(b-a);for(let i=0;i<5*k;i++)this.add(x,y,z,dx*q(1,4)+q(-.8,.8),dy*q(1,3)+q(0,1.3),dz*q(1,4)+q(-.8,.8),q(.05,.12),q(.25,.55)*Math.sqrt(k),q(.3,.65),[.20,.008,.005],.8,8+(R()*2|0),{g:5,d:3,fi:.01});
    for(let i=0;i<3*k;i++)this.add(x,y,z,dx*q(.5,2),q(.1,.6),dz*q(.5,2),.1,q(.35,.8),q(.35,.8),[.26,.02,.015],.33,R()*4|0,{d:3,fi:.02});
    for(let i=0;i<9*k;i++)this.add(x,y,z,dx*q(1,7)+q(-1.4,1.4),dy*q(1,4)+q(-.3,2.8),dz*q(1,7)+q(-1.4,1.4),q(.009,.03),.012,1.6,[.16,.006,.004],1,13,{g:9.8,d:.3,fi:0,st:q(.05,.17)})}
  gore(x,y,z,n,s=5){const q=(a,b)=>a+R()*(b-a);for(let i=0;i<n;i++){const a=R()*6.3,v=q(.5,s);this.clod(x+q(-.2,.2),y+q(-.3,.3),z+q(-.2,.2),Math.cos(a)*v,q(1,s*1.5),Math.sin(a)*v,.18+R()**2.4*.95,R()<.16?3:1)}}
  impact(x,y,z,nx=0,ny=1,nz=0){const D=this.dc,q=(a,b)=>a+R()*(b-a);for(let i=0;i<3;i++)this.add(x,y,z,nx*2+q(-.6,.6),ny*q(2,5),nz*2+q(-.6,.6),.08,q(.3,.7),q(.35,.8),D,.85,4+(R()*4|0),{g:9,d:1.4,r:q(-.3,.3),as:1.5,vr:0,fi:.01});this.add(x,y+.1,z,q(-.3,.3),.6,q(-.3,.3),.15,q(.6,1.1),q(.8,1.7),D.map(v=>v*1.2),.4,R()*4|0);for(let i=0;i<4;i++)this.clod(x,y+.05,z,q(-1.5,1.5),q(1.5,4.5),q(-1.5,1.5),q(.08,.28),0)}
  muzzle(x,y,z,dx,dy,dz,big=1){this.add(x+dx*.12,y+dy*.12,z+dz*.12,dx,dy,dz,.10*big,.26*big,.045,[1,.7,.35],1,10+(R()*2|0),{e:9,fi:0});for(let i=0;i<3;i++)this.add(x+dx*.2,y+dy*.2,z+dz*.2,dx*(1+R()*4),dy*2+.3,dz*(1+R()*4),.06,.35+R()*.4,.5+R()*.9,[.5,.49,.46],.26,R()*4|0,{d:3.5});this.light(x,y,z,9*big,.06)}
  update(dt,cam,w){const W=this.w;let n=0;const P=this.p;for(let i=0;i<P.length;i++){const p=P[i];p.t+=dt;if(p.t>=p.life)continue;const k=Math.exp(-p.d*dt);p.vx=p.vx*k+(w[0]*(1-k))*(p.g?0:1);p.vz=p.vz*k+(w[1]*(1-k))*(p.g?0:1);p.vy=p.vy*k-p.g*dt+(p.g||p.e?0:.10*dt);p.x+=p.vx*dt;p.y+=p.vy*dt;p.z+=p.vz*dt;p.r+=p.vr*dt;
        if(p.st&&p.y<W.h(p.x,p.z)){W.stain(p.x,p.z,p.st,0,.8,0,.6+R()*1.2);continue}P[n++]=p}P.length=n;
    const c=cam.position,K=P.map(p=>[(p.x-c.x)**2+(p.y-c.y)**2+(p.z-c.z)**2,p]).sort((a,b)=>b[0]-a[0]);const[A,B,C]=this.a.map(a=>a.array);
    K.forEach(([,p],i)=>{const t=p.t/p.life,o=i*4,s=lerp(p.s,p.s1,1-(1-t)**2.2);A[o]=p.x;A[o+1]=p.y;A[o+2]=p.z;A[o+3]=s;B[o]=p.c[0];B[o+1]=p.c[1];B[o+2]=p.c[2];B[o+3]=p.al*Math.min(1,p.fi?t/p.fi:1)*(1-t)**(p.e?.5:1.2);C[o]=p.r;C[o+1]=p.f;C[o+2]=p.e;C[o+3]=p.as});
    this.a.forEach(a=>{a.clearUpdateRanges();a.addUpdateRange(0,K.length*4);a.needsUpdate=true});this.g.instanceCount=K.length;
    n=0;const q=[0,0,0,0],O=this.o;for(const b of this.cl){b.t+=dt;if(!b.r){b.vy-=9.8*dt;b.x+=b.vx*dt;b.y+=b.vy*dt;b.z+=b.vz*dt;b.rx+=b.w*dt;b.rz+=b.w*.7*dt;const h=W.h(b.x,b.z)+b.s*.05;if(b.y<h){b.y=h;if(b.vy<-3){b.vy*=-.22;b.vx*=.4;b.vz*=.4;if(b.k===1||b.k===3)W.stain(b.x,b.z,.12+b.s*.25,0,.7)}else b.r=1}}
      if(b.t>(b.k&1?90:26))continue;this.cl[n++]=b;const M=this.clM[b.k];if(q[b.k]>=260)continue;O.position.set(b.x,b.y,b.z);O.rotation.set(b.rx,0,b.rz);const s=b.s*Math.min(1,((b.k&1?90:26)-b.t));O.scale.set(s,s*(b.k===1?.6:1)*(b.k>1?.35:1),s*(b.k>1?2.6:1));O.updateMatrix();M.setMatrixAt(q[b.k]++,O.matrix)}this.cl.length=n;this.clM.forEach((m,i)=>{m.count=q[i];m.instanceMatrix.needsUpdate=true});
    let fl=0;for(const L of this.lights){L.t-=dt;L.l.intensity=L.t>0?L.i*(L.t/L.T):0;if(L.t>0&&L.i>100)fl=Math.max(fl,L.t/L.T)}this.u.flash.value=fl*.5}
  dispose(){for(const m of this.clM)this.scene.remove(m);for(const l of this.lights)this.scene.remove(l.l);this.g.dispose()}}
