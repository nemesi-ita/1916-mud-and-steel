// Fanteria del 1916: corpi MakeHuman (CC0) con uniformi ricostruite, disegnati in instancing
import * as THREE from 'three';import SD from './soldiers.json';import {NB,writeBones} from './skeleton.js';
import {detailGLSL,detailFrag,normalFrag,sssFrag,noiseU,texA,texN,wrapSun} from './surface.js';
let BIN=null;export async function loadSoldiers(u){const s=(await fetch(u)).body.pipeThrough(new DecompressionStream('deflate'));BIN=await new Response(s).arrayBuffer()}
export const KITS={uk:0,deP:1,deS:2,fr:3};export const HANDS={L:SD.fp1,R:SD['fp-1'],KL:SD.fk1,KR:SD['fk-1'],hand:SD.hand};
export function geom(m,inst=true){const g=inst?new THREE.InstancedBufferGeometry():new THREE.BufferGeometry(),n=m.nv,b=BIN.slice(m.v[0],m.v[0]+m.v[1]),d=new DataView(b),R=36;const A=(name,T,k,off,norm,get)=>{const a=new T(n*k);const src=new T(b);const st=R/T.BYTES_PER_ELEMENT,o=off/T.BYTES_PER_ELEMENT;for(let i=0;i<n;i++)for(let j=0;j<k;j++)a[i*k+j]=src[i*st+o+j];g.setAttribute(name,new THREE.BufferAttribute(a,k,norm))};
  A('position',Int16Array,4,0,true);A('normal',Int8Array,4,8,true);A('uv',Uint16Array,2,12,true);A('color',Uint8Array,4,16,true);A('aMat',Uint8Array,4,20,false);A('aBi',Uint8Array,4,24,false);A('aBw',Uint8Array,4,28,true);
  if(m.m){const q=new THREE.InterleavedBuffer(new Int8Array(BIN.slice(m.m[0],m.m[0]+m.m[1])),16);for(let i=0;i<4;i++)g.setAttribute('aM'+i,new THREE.InterleavedBufferAttribute(q,3,i*4,true))}
  g.setIndex(new THREE.BufferAttribute(new Uint32Array(BIN.slice(m.i[0],m.i[0]+m.i[1])),1));g.boundingSphere=new THREE.Sphere(new THREE.Vector3(0,.9,0),2);return g}
export const MAXROW=420,TW=56,PS='2.0479375';
export const sunK={value:0};
const COLFIX=`
#undef USE_COLOR_ALPHA
`;
export class Army{
  constructor(scene,kits){this.scene=scene;this.data=new Float32Array(TW*4*MAXROW);
    this.tex=new THREE.DataTexture(this.data,TW,MAXROW,THREE.RGBAFormat,THREE.FloatType);this.tex.needsUpdate=true;
    this.free=[...Array(MAXROW).keys()].reverse();this.rows=new Array(MAXROW).fill(null);this.sets=[];
    const u={tN3:noiseU,tSA:texA,tSN:texN,uSunV:wrapSun,uSunK:sunK,uB:{value:this.tex},uMud:{value:new THREE.Color('#4a3c2a')},uSnow:{value:0},uWetA:{value:0}};this.u=u;
    const BM=`mat4 bm(float b){int r=int(aRow+.5),c=int(b+.5)*3;vec4 a=texelFetch(uB,ivec2(c,r),0),d=texelFetch(uB,ivec2(c+1,r),0),e=texelFetch(uB,ivec2(c+2,r),0);return transpose(mat4(a,d,e,vec4(0,0,0,1)));}\n`;
    const SK=`mat4 sk=bm(aBi.x)*aBw.x+bm(aBi.y)*aBw.y+bm(aBi.z)*aBw.z;ivec2 rw=ivec2(48,int(aRow+.5));vec4 fc=texelFetch(uB,ivec2(54,rw.y),0),fe=texelFetch(uB,ivec2(55,rw.y),0);int hm=int(fc.x+.5);vec3 bpos=position*${PS};
      int rv=int(aMat.w+.5);if(rv>0&&((hm>>(rv-1))&1)==0)bpos=vec3(0.,-60.,0.);if(aMat.x>11.5&&aMat.x<12.5&&fe.z<.5)bpos=vec3(0.,-60.,0.);`;
    const mat=new THREE.MeshStandardMaterial({vertexColors:true,side:THREE.DoubleSide});
    mat.onBeforeCompile=s=>{Object.assign(s.uniforms,u);
      s.vertexShader=`attribute float aRow;attribute vec4 aMat,aBi,aBw;attribute vec3 aM0,aM1,aM2,aM3;uniform highp sampler2D uB;varying vec3 vMat,vBp,vWn;varying vec2 vUv2;varying float vGore,vDist;flat varying float vLay;flat varying vec4 vEx,vSkin,vFc;flat varying int vRow;\n`+BM+s.vertexShader.replace('#include <color_vertex>','vColor=vec4(color.rgb,1.);vColor.rgb=vColor.rgb*(vColor.rgb*(vColor.rgb*.305306+.682171)+.0125229);')
       .replace('#include <beginnormal_vertex>',SK+`vec3 objectNormal=normalize(mat3(sk)*normal+1e-5);`)
       .replace('#include <begin_vertex>',`bpos+=(aM0*fc.y+aM1*fc.z+aM2*fc.w+aM3*fe.x)*.045;vec3 transformed=(sk*vec4(bpos,1.)).xyz;vMat=vec3(aMat.x,aMat.y/255.,color.a*.95);vLay=aMat.z;vUv2=uv;vBp=position*${PS};vRow=rw.y;vEx=texelFetch(uB,rw,0);vFc=fc;vSkin=vec4(floor(fe.y+.5),vEx.x,.35+.65*fract(vEx.x*13.7),clamp(vEx.y*1.1+.15,0.,1.));
         vGore=0.;if(((hm>>int(aBi.x+.5))&1)==1)vGore+=aBw.x;if(((hm>>int(aBi.y+.5))&1)==1)vGore+=aBw.y;if(((hm>>int(aBi.z+.5))&1)==1)vGore+=aBw.z;vWn=objectNormal;vDist=distance(transformed,cameraPosition);`);
      s.fragmentShader=`uniform highp sampler2D uB;uniform vec3 uMud;uniform float uSnow,uWetA,uSunK;varying vec3 vMat,vBp,vWn;varying vec2 vUv2;varying float vGore,vDist;flat varying float vLay;flat varying vec4 vEx,vSkin,vFc;flat varying int vRow;\n`+detailGLSL+s.fragmentShader
       .replace('#include <color_fragment>',`diffuseColor.rgb*=vColor.rgb;
        int hm=int(vFc.x+.5);float ragg=(df(vBp*70.)-.5)*.045;
        if(vMat.x<4.6||vMat.x>5.4){if(((hm>>17)&1)==1&&vBp.y>1.45&&distance(vBp,vec3(.045+.05*(vEx.x-.5),1.70,.055))+ragg<.082)discard;if(((hm>>16)&1)==1&&distance(vBp*vec3(1.,1.15,.75),vec3(0.,1.18,.09))+ragg*1.4<.088)discard;}
        ${detailFrag}
        if(kd<.5||kd==8.)diffuseColor.rgb*=.80+vEx.x*.40;if(kd==4.)diffuseColor.rgb*=mix(vec3(.80,.74,.70),vec3(1.10,1.06,1.03),fract(vEx.x*7.3));if(kd==10.||kd==12.)diffuseColor.rgb*=mix(.35,2.2,fract(vEx.x*5.1));
        float mn=df(vBp*11.+vEx.x*40.);float mud=smoothstep(.95,.1,vBp.y+mn*.9-vEx.y*1.1)+smoothstep(.60,.78,mn+vEx.y*.12)*.8;mud=clamp(mud*vEx.y*1.5,0.,.94);if(kd==6.||kd==11.||kd==5.)mud=0.;if(kd==4.||kd==10.||kd==12.)mud*=.45;
        float cake=smoothstep(.45,.8,mud*(.6+.8*df(vBp*44.)));diffuseColor.rgb=mix(diffuseColor.rgb,uMud*(.42+.75*df(vBp*70.)),mud*(.55+.45*cake));rgh=mix(rgh,.80-.40*mn*(.4+uWetA),mud);met*=1.-mud;bmp+=cake*.0035;tnm.xy*=1.-cake*.6;
        diffuseColor.rgb*=1.-.28*uWetA*(1.-mud);rgh*=1.-.22*uWetA;
        // ferite: foro, strappo della stoffa, imbibizione, colatura
        float bl=0.,hole=0.;for(int i=0;i<5;i++){vec4 w=texelFetch(uB,ivec2(49+i,vRow),0);if(w.w<=0.)continue;vec3 q=vBp-w.xyz;float rr=length(q)+(df(vBp*90.)-.5)*.022;hole=max(hole,smoothstep(w.w*.34,w.w*.16,rr));q.y*=q.y<0.?.42:1.25;float r=length(q)+(df(vBp*38.)-.5)*.08;bl=max(bl,smoothstep(w.w,w.w*.5,r));float dr=smoothstep(.62,.7,dn(vec3(vBp.x*85.,vBp.y*7.,vBp.z*85.)))*smoothstep(.0,.05,w.y-vBp.y)*smoothstep(w.w*2.6,w.w*.6,length((vBp-w.xyz)*vec3(1.4,.36,1.4)));bl=max(bl,dr*.9);}
        bl=max(bl,smoothstep(1.-vEx.z,1.06-vEx.z,df(vBp*9.+vEx.x*20.)*.8+df(vBp*34.)*.3));bl=max(bl,smoothstep(.02,.20,vGore+(df(vBp*60.)-.5)*.12*step(.001,vGore)));
        float fr=df(vBp*60.),clot=smoothstep(.5,.68,df(vBp*95.));if(kd==5.)bl=max(bl,.0);
        vec3 bc=mix(vec3(.105,.006,.004),vec3(.030,.003,.002),clamp(clot*.7+vEx.w,0.,1.))*(.5+1.*fr);diffuseColor.rgb=mix(diffuseColor.rgb,bc,bl*.94);rgh=mix(rgh,mix(.36,.72,clot)+.12*fr,bl);met*=1.-bl;bmp+=bl*clot*.0005;
        if(hole>.01){diffuseColor.rgb=mix(diffuseColor.rgb,mix(vec3(.16,.012,.008),vec3(.012,.001,.001),smoothstep(.45,1.,hole))*(.5+fr),hole);rgh=mix(rgh,.12,hole);bmp-=hole*.012;}
        float ash=vEx.w;float bn=ash*smoothstep(.25,.6,mn+.1);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.014,.012,.011)*(.5+fr),bn);rgh=mix(rgh,.88,bn*.8);if(kd<.5&&ash>.35&&df(vBp*13.+3.)>.70+.25*(1.-ash))discard;
        float sn=uSnow*smoothstep(.45,.85,normalize(vWn).y+.25*(mn-.5));diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.78,.82,.88),sn*.7*(1.-bl));`)
       .replace('#include <roughnessmap_fragment>','float roughnessFactor=clamp(rgh,.05,1.);').replace('#include <metalnessmap_fragment>','float metalnessFactor=met;')
       .replace('#include <normal_fragment_maps>',normalFrag(16)).replace('#include <emissivemap_fragment>',sssFrag)};
    const dep=new THREE.MeshDepthMaterial();
    dep.onBeforeCompile=s=>{Object.assign(s.uniforms,u);s.vertexShader=`attribute float aRow;attribute vec4 aMat,aBi,aBw;uniform highp sampler2D uB;\n`+BM+s.vertexShader.replace('#include <begin_vertex>',SK+`vec3 transformed=(sk*vec4(bpos,1.)).xyz;`)};
    const ghost=new THREE.ShaderMaterial({vertexShader:'void main(){gl_Position=vec4(2.,2.,2.,1.);}',fragmentShader:'void main(){discard;}',depthWrite:false,colorWrite:false});
    for(const k of kits)this.sets.push([0,1,2,3].map(l=>{const g=geom(SD.kits[k][l]),at=new THREE.InstancedBufferAttribute(new Float32Array(MAXROW),1).setUsage(THREE.DynamicDrawUsage);g.setAttribute('aRow',at);g.instanceCount=0;
      const m=new THREE.Mesh(g,l===3?ghost:mat);m.customDepthMaterial=dep;m.frustumCulled=false;m.castShadow=l===3;m.receiveShadow=true;scene.add(m);return{g,at,m}}))}
  alloc(kit){const r=this.free.pop();if(r===undefined)return-1;this.rows[r]={kit,x:0,y:0,z:0};this.data.fill(0,r*TW*4,(r+1)*TW*4);const o=(r*TW+54)*4,R=Math.random;this.data.set([0,R()*1.1-.1,R()*1.1-.1,0],o);this.data.set([0,R()*2.999|0,R()<.42?1:0,0],o+4);return r}
  copyFace(a,b){this.data.copyWithin((b*TW+54)*4+1,(a*TW+54)*4+1,(a*TW+56)*4)}
  release(r){if(r<0||!this.rows[r])return;this.rows[r]=null;this.free.push(r)}
  setExtra(r,v,mud,blood,ash){this.data.set([v,mud,blood,ash],(r*TW+48)*4)}
  setWound(r,i,p,rad){this.data.set([p[0],p[1],p[2],rad],(r*TW+49+i)*4)}
  face(r,scream,closed){const o=(r*TW+54)*4;this.data[o+3]=scream;this.data[o+4]=closed}
  write(r,P,look,hidden=0,center=0,H=null){writeBones(P,look,this.data,r*TW*4,hidden,center,H);this.data[(r*TW+54)*4]=hidden;const q=this.rows[r],c=center||0;q.x=P[c*3];q.y=P[c*3+1];q.z=P[c*3+2]}
  update(cam,near=6,mid=22,far=260){const fr=new THREE.Frustum().setFromProjectionMatrix(new THREE.Matrix4().multiplyMatrices(cam.projectionMatrix,cam.matrixWorldInverse)),sp=new THREE.Sphere(new THREE.Vector3(),1.3),n=this.sets.map(()=>[0,0,0,0]),zoom=cam.fov<60?1.5:1;
    for(let r=0;r<MAXROW;r++){const q=this.rows[r];if(!q)continue;const d=Math.hypot(q.x-cam.position.x,q.y-cam.position.y,q.z-cam.position.z);if(d>far)continue;if(d<48){const z=this.sets[q.kit][3];z.at.array[n[q.kit][3]++]=r}sp.center.set(q.x,q.y,q.z);if(d>4&&!fr.intersectsSphere(sp))continue;
      const e=d/zoom,l=e<near?0:e<mid?1:2;this.sets[q.kit][l].at.array[n[q.kit][l]++]=r}
    this.sets.forEach((s,i)=>s.forEach((o,l)=>{o.g.instanceCount=n[i][l];o.m.visible=n[i][l]>0;o.at.needsUpdate=true}));this.tex.needsUpdate=true}
  dispose(){for(const s of this.sets)for(const o of s){this.scene.remove(o.m);o.g.dispose()}this.tex.dispose()}}
