// Aspetto delle superfici, condiviso fra soldati, armi e mani: stoffa, cuoio, metallo, legno, pelle, carne, occhi, peli
import * as THREE from 'three';
const nd=new Uint8Array(32768).map(()=>Math.random()*256);const n3=new THREE.Data3DTexture(nd,32,32,32);n3.format=THREE.RedFormat;n3.minFilter=n3.magFilter=THREE.LinearFilter;n3.wrapS=n3.wrapT=n3.wrapR=THREE.RepeatWrapping;n3.unpackAlignment=1;n3.needsUpdate=true;
export const noiseU={value:n3},texA={value:null},texN={value:null},wrapSun={value:new THREE.Vector3(0,1,0)};
export const detailGLSL=`
uniform highp sampler3D tN3;uniform highp sampler2DArray tSA,tSN;uniform vec3 uSunV;
float dn(vec3 x){vec3 i=floor(x),f=fract(x);f=f*f*(3.-2.*f);return texture(tN3,(i+f+.5)/32.).r;}
float df(vec3 p){return dn(p)*.55+dn(p*2.1)*.28+dn(p*4.3)*.17;}
vec3 lin(vec3 c){return c*(c*(c*.305306011+.682171111)+.012522878);}
`;
// vLay: strato texture (255 = nessuno); vUv2; skinL: pelle dell'individuo
export const detailFrag=`
 float kd=floor(vMat.x+.5);float rgh=vMat.y,met=vMat.z;vec3 bp=vBp;float bmp=0.;vec3 tnm=vec3(0.,0.,1.);float lay=floor(vLay+.5);
 if(kd<.5||kd==8.){float n=df(bp*26.);float wv=sin(bp.x*1700.)*sin(bp.y*1700.)+sin(bp.z*1700.+bp.y*900.);
#ifdef NOWEAVE
 wv=0.;
#endif

   if(lay<200.){float t=texture(tSA,vec3(vUv2,lay)).r;diffuseColor.rgb*=pow(t*2.,1.35);tnm=texture(tSN,vec3(vUv2,1.)).xyz*2.-1.;tnm.xy*=1.35;}
   if(kd==8.){float th=atan(bp.z+.01,abs(bp.x)-.175);float h=fract(bp.y*15.5+th*.159*(bp.x>0.?1.:-1.));float e=smoothstep(0.,.10,h);bmp=(h*.0045+e*.003);diffuseColor.rgb*=.55+.45*smoothstep(0.,.22,h);}
   float wear=smoothstep(.5,.8,df(bp*7.+9.));diffuseColor.rgb*=(.74+.46*n)*(1.+wear*.18);diffuseColor.rgb*=1.+wv*.04*exp(-vDist*.55);bmp+=df(bp*46.)*.0016+wv*.00018*exp(-vDist*.8);}
 else if(kd<1.5||kd==9.){float n=df(bp*60.);if(lay<200.){diffuseColor.rgb*=.35+texture(tSA,vec3(vUv2,lay)).r*1.5;tnm=texture(tSN,vec3(vUv2,2.)).xyz*2.-1.;}float cr=smoothstep(.55,.62,dn(bp*vec3(90.,210.,90.)));diffuseColor.rgb*=.6+.8*n;diffuseColor.rgb+=cr*.006;rgh=clamp(rgh+(n-.5)*.5+cr*.08,.2,1.);bmp=n*.0011-cr*.0002;}
 else if(kd<2.5){float n=df(bp*34.);float rust=smoothstep(.62,.85,df(bp*17.+4.));float sc=smoothstep(.7,.8,dn(bp*vec3(260.,260.,30.)))*.5;float chip=smoothstep(.70,.74,df(bp*48.+2.));diffuseColor.rgb*=.75+.5*n;diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.16,.075,.035),max(rust*.45,chip*.6));diffuseColor.rgb+=sc*.04;rgh=clamp(rgh+rust*.35+(n-.5)*.3+chip*.2,.18,1.);met*=1.-max(rust*.7,chip*.5);bmp=n*.0008-chip*.0009;}
 else if(kd<3.5){float g=df(vec3(bp.x*70.,bp.y*70.,bp.z*5.)+df(bp*9.)*3.);float d=df(bp*12.);diffuseColor.rgb*=.45+1.0*g*(.6+.6*d);rgh=clamp(rgh+(g-.5)*.35,.25,1.);bmp=g*.0008;}
 else if(kd<4.5){vec3 t=lin(texture(tSA,vec3(vUv2,vSkin.x)).rgb);diffuseColor.rgb*=t*vec3(.92,.86,.80);tnm=texture(tSN,vec3(vUv2,0.)).xyz*2.-1.;tnm.xy*=1.2;
   float n=df(bp*75.),d=df(bp*13.+vSkin.y*30.),st=smoothstep(.05,-.05,distance(bp,vec3(0.,1.585,.12))-.085)*smoothstep(1.625,1.59,bp.y);
   diffuseColor.rgb*=mix(1.,.62+.3*n,st*vSkin.z);float soot=smoothstep(.36,.68,d)*.8+smoothstep(.62,.7,dn(bp*160.))*.25;diffuseColor.rgb=mix(diffuseColor.rgb,diffuseColor.rgb*vec3(.36,.31,.26),soot*vSkin.w);rgh=.46+.26*n+soot*.15;bmp=n*.0005;}
 else if(kd<5.5){float n=df(bp*80.),v=smoothstep(.52,.6,dn(bp*vec3(120.,60.,120.)+df(bp*40.)*4.));diffuseColor.rgb*=.35+1.2*n;diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.30,.16,.07),smoothstep(.66,.78,df(bp*52.+7.))*.6);diffuseColor.rgb*=1.-.45*v;bmp=n*.004+v*.001;rgh=.10+.25*n;}
 else if(kd<6.5){vec4 t=texture(tSA,vec3(vUv2,5.));diffuseColor.rgb=lin(t.rgb)*.62;rgh=.07;}
 else if(kd==10.||kd==12.){vec4 t=texture(tSA,vec3(vUv2,5.));if(t.a<.42)discard;diffuseColor.rgb*=kd==12.?.5+.9*t.g:.7;rgh=.75;}
 else if(kd==11.){vec4 t=texture(tSA,vec3(vUv2,5.));diffuseColor.rgb*=lin(t.rgb)*vec3(.62,.55,.45);rgh=.22;}
`;
// normale di dettaglio (texture tangente ricavata dalle derivate + rilievo)
export const normalFrag=(range,flip='')=>`{vec3 dx=dFdx(vViewPosition),dy=dFdy(vViewPosition);
 if(abs(tnm.x)+abs(tnm.y)>.004){vec2 ux=dFdx(vUv2),uy=dFdy(vUv2);vec3 N=normal;vec3 q0=cross(-dy,N),q1=cross(N,-dx);vec3 T=q0*ux.x+q1*uy.x,B=q0*ux.y+q1*uy.y;float m=max(dot(T,T),dot(B,B));if(m>0.){float is=inversesqrt(m);normal=normalize(T*is*tnm.x+B*is*tnm.y+N*max(tnm.z,.2));}}
 float bx=dFdx(bmp),by=dFdy(bmp);vec3 r1=cross(dy,normal),r2=cross(normal,dx);float dt=dot(dx,r1);if(vDist<${range}.)normal=normalize(abs(dt)*normal-sign(dt)*(bx*r1+by*r2)*(1.-vDist/${range}.));}`;
// luce che attraversa la pelle e la stoffa in controluce
export const sssFrag=`#include <emissivemap_fragment>
 if(kd==4.){float w=max(0.,dot(normal,uSunV)*.5+.5);totalEmissiveRadiance+=diffuseColor.rgb*vec3(.30,.075,.03)*w*w*uSunK;}`;
export async function loadSoldierTextures(D){const N=1024,im=async u=>{const b=await createImageBitmap(await(await fetch(u)).blob());const c=new OffscreenCanvas(N,N),x=c.getContext('2d',{willReadFrequently:true});x.drawImage(b,0,0,N,N);return x.getImageData(0,0,N,N).data};
  const mk=async(l)=>{const d=new Uint8Array(N*N*4*l.length);const a=await Promise.all(l.map(im));a.forEach((q,i)=>{for(let y=0;y<N;y++)d.set(q.subarray((N-1-y)*N*4,(N-y)*N*4),(i*N+y)*N*4)});const t=new THREE.DataArrayTexture(d,N,N,l.length);t.format=THREE.RGBAFormat;t.wrapS=t.wrapT=THREE.RepeatWrapping;t.minFilter=THREE.LinearMipmapLinearFilter;t.magFilter=THREE.LinearFilter;t.generateMipmaps=true;t.anisotropy=8;t.needsUpdate=true;return t};
  [texA.value,texN.value]=await Promise.all([mk(['a0','a1','a2','a3','a4','a5'].map(k=>D[k])),mk(['n0','n1','n2'].map(k=>D[k]))])}
