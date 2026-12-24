// Armi del 1916 modellate sulle misure reali (metri). Canna verso -Z, origine all'impugnatura.
import * as THREE from 'three';
import {mergeGeometries} from 'three/addons/utils/BufferGeometryUtils.js';
import {cap,ell,box,uni,smin,smax,noise3,polygonize} from './sdf.js';
import {detailGLSL,detailFrag,normalFrag,sssFrag,noiseU,texA,texN,wrapSun} from './surface.js';import {geom,HANDS,PS,sunK} from './soldier.js';
const WOOD='#6b4023',STEEL='#3c3e40',DARK='#1f2021',BRASS='#8c7030',BRIGHT='#8b8d8c';
export function paint(g,color,kind,rough,metal=kind===2?.85:0){g=g.index?g.toNonIndexed():g;for(const n of Object.keys(g.attributes))if(n!=='position'&&n!=='normal')g.deleteAttribute(n);
  const n=g.attributes.position.count,c=new THREE.Color(color),C=new Float32Array(n*3),M=new Float32Array(n*3);for(let i=0;i<n;i++){C.set([c.r,c.g,c.b],i*3);M.set([kind,rough,metal],i*3)}
  g.setAttribute('color',new THREE.BufferAttribute(C,3));g.setAttribute('aMat',new THREE.BufferAttribute(M,3));return g}
export const cyl=(r1,r2,z1,z2,x=0,y=0,seg=14)=>{const L=Math.abs(z2-z1);return new THREE.CylinderGeometry(r1,r2,L,seg).rotateX(Math.PI/2).translate(x,y,(z1+z2)/2)}; // r1 = lato +z
export const bx=(w,h,l,x,y,z,rx=0)=>new THREE.BoxGeometry(w,h,l).rotateX(rx).translate(x,y,z);
export const tube=(pts,r,seg=6,n=24)=>new THREE.TubeGeometry(new THREE.CatmullRomCurve3(pts.map(p=>new THREE.Vector3(...p))),n,r,seg);
function loft(sec,n=16,e=2.6){const P=[],I=[];sec.forEach(([z,t,b,w])=>{for(let i=0;i<n;i++){const a=i/n*Math.PI*2,c=Math.cos(a),s=Math.sin(a);P.push(Math.sign(c)*Math.abs(c)**(2/e)*w,(t+b)/2+Math.sign(s)*Math.abs(s)**(2/e)*(t-b)/2,z)}});
  for(let k=0;k<sec.length-1;k++)for(let i=0;i<n;i++){const a=k*n+i,b=k*n+(i+1)%n,c=a+n,d=b+n;I.push(a,c,b,b,c,d)}
  for(const[k,f]of[[0,0],[sec.length-1,1]]){const c=P.length/3,[z,t,b]=sec[k];P.push(0,(t+b)/2,z);for(let i=0;i<n;i++){const a=k*n+i,q=k*n+(i+1)%n;f?I.push(c,q,a):I.push(c,a,q)}}
  const g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(P,3));g.setIndex(I);g.computeVertexNormals();return g}
const guard=(y=-.045)=>tube([[0,y+.012,.035],[0,y-.022,.022],[0,y-.028,-.012],[0,y-.018,-.042],[0,y+.01,-.05]],.0028,6,18);
const trig=y=>tube([[0,y+.012,-.004],[0,y-.004,-.006],[0,y-.016,-.013]],.0028,5,8);

export function rifle(type,bayo=true,lite=false){
  const G=[],BOLT=[],w=g=>G.push(paint(g,WOOD,3,.55)),m=(g,c=STEEL,r=.38)=>G.push(paint(g,c,2,r)),n=lite?8:18;let muzzle,boltPos=[0,.018,.0],sight,bay,left=-.36;
  const butt=[[.345,.0,-.125,.019],[.30,.003,-.118,.021],[.2,.008,-.092,.0205],[.12,.010,-.066,.0195],[.07,.006,-.052,.0185],[.035,.0,-.045,.0195]];
  if(type==='smle'){
    w(loft([...butt,[0,.008,-.040,.024],[-.05,.012,-.036,.026],[-.16,.012,-.034,.026],[-.2,.030,-.028,.0245],[-.45,.030,-.020,.0225],[-.752,.028,-.016,.0205]],n));
    m(loft([[-.745,.033,-.022,.0225],[-.785,.033,-.022,.0225],[-.792,.028,-.018,.019]],n),STEEL);muzzle=-.80;m(cyl(.0085,.0085,-.79,muzzle,0,.012));m(cyl(.0075,.0075,-.79,-.806,0,-.008));
    for(const s of[-1,1])m(bx(.003,.026,.03,s*.0165,.044,-.775));m(bx(.0022,.016,.008,0,.040,-.775));
    m(cyl(.017,.017,.0,-.19,0,.016),DARK);m(bx(.03,.016,.20,0,.012,-.08),STEEL);m(bx(.004,.022,.055,-.021,.022,-.06));
    m(loft([[-.032,-.03,-.082,.0125],[-.10,-.03,-.098,.0125],[-.112,-.03,-.094,.011]],n),DARK);
    m(bx(.03,.013,.10,0,.043,-.245),DARK);for(const s of[-1,1])m(bx(.0062,.008,.006,s*.0062,.0545,-.205),DARK);for(const z of[-.42,-.60])m(cyl(.0268,.0265,z,z-.014,0,.005,n));
    sight=.0585;bay=[0,-.012,-.795];left=-.35;
    BOLT.push(paint(cyl(.0095,.0095,.055,-.10,0,0),BRIGHT,2,.28),paint(cyl(.013,.013,.075,.05,0,0),STEEL,2,.35),paint(tube([[.008,0,.038],[.026,-.004,.038],[.036,-.022,.036],[.037,-.036,.035]],.0048,6,10),BRIGHT,2,.3),paint(new THREE.SphereGeometry(.0105,12,9).translate(.037,-.041,.035),BRIGHT,2,.3));
  }else if(type==='g98'){
    w(loft([...butt,[0,.008,-.038,.0235],[-.05,.012,-.038,.025],[-.17,.012,-.040,.0255],[-.21,.012,-.034,.024],[-.45,.010,-.022,.0215],[-.70,.007,-.014,.0185]],n));
    w(loft([[-.30,.034,.008,.0185],[-.50,.031,.006,.0175]],n));m(loft([[-.03,-.03,-.062,.0145],[-.115,-.03,-.058,.0145]],n),DARK);
    m(cyl(.0165,.0165,.0,-.20,0,.017),STEEL);m(cyl(.0125,.0088,-.2,-.92,0,.018));muzzle=-.925;m(bx(.027,.014,.19,0,.012,-.08));
    m(loft([[-.205,.052,.028,.012],[-.225,.066,.028,.012],[-.25,.064,.028,.012],[-.285,.044,.028,.012],[-.30,.036,.028,.012]],n),DARK);for(const s of[-1,1])m(bx(.0062,.008,.006,s*.0062,.069,-.222),DARK);m(bx(.0022,.018,.01,0,.036,-.895));
    m(loft([[-.665,.032,-.024,.0195],[-.68,.032,-.024,.0195]],n));m(loft([[-.50,.036,-.026,.021],[-.515,.036,-.026,.021]],n));m(bx(.012,.018,.12,0,-.012,-.75));
    G.push(paint(cyl(.012,.012,.0,.004,0,0,12).rotateY(Math.PI/2).translate(.021,-.055,.19),BRIGHT,2,.35));
    sight=.073;bay=[0,-.012,-.80];left=-.38;
    BOLT.push(paint(cyl(.0095,.0095,.06,-.11,0,0),BRIGHT,2,.28),paint(cyl(.0125,.009,.06,.105,0,0),STEEL,2,.35),paint(cyl(.005,.005,.0,.055,0,0,10).rotateY(Math.PI/2).translate(.008,0,.035),BRIGHT,2,.3),paint(new THREE.SphereGeometry(.0115,12,9).translate(.068,0,.035),BRIGHT,2,.3),paint(bx(.004,.018,.022,0,.017,.07),STEEL,2,.4));
  }else{ // Lebel Mle 1886 M93
    w(loft([...butt,[.012,.004,-.042,.021]],n));w(loft([[-.205,.012,-.034,.0225],[-.45,.012,-.028,.0215],[-.715,.012,-.022,.019]],n));
    m(loft([[.02,.022,-.048,.0195],[-.02,.026,-.052,.0195],[-.19,.026,-.050,.0195],[-.21,.026,-.036,.020]],n),STEEL,.34);m(cyl(.0135,.0095,-.2,-.93,0,.020));m(cyl(.0075,.0075,-.7,-.80,0,-.006));muzzle=-.945;
    m(loft([[-.45,.036,-.031,.0225],[-.468,.036,-.031,.0225]],n));m(loft([[-.70,.036,-.026,.020],[-.73,.034,-.024,.0195]],n));
    m(bx(.017,.012,.075,0,.042,-.27),DARK);for(const s of[-1,1])m(bx(.0062,.013,.005,s*.0062,.0535,-.238),DARK);m(bx(.0026,.014,.012,0,.037,-.915));
    sight=.060;bay=[0,-.004,-.90];left=-.40;boltPos=[0,.020,0];
    BOLT.push(paint(cyl(.0105,.0105,.06,-.10,0,0),BRIGHT,2,.28),paint(cyl(.0125,.0125,.09,.055,0,0),STEEL,2,.35),paint(cyl(.0055,.0045,.0,.05,0,0,10).rotateY(Math.PI/2).translate(.008,0,-.02),BRIGHT,2,.3),paint(new THREE.SphereGeometry(.012,12,9).translate(.064,0,-.02),BRIGHT,2,.3));
  }
  m(guard());m(trig(-.045),STEEL);G.push(paint(bx(.036,.122,.004,0,-.0625,.347),type==='smle'?BRASS:STEEL,2,.4));
  G.push(paint(tube([[-.004,-.105,.27],[-.006,-.135,.1],[-.004,-.125,-.12],[-.002,-.085,-.33],[0,-.035,-.50]],.005,5,lite?8:24),type==='smle'?'#7f7650':'#3d2514',type==='smle'?0:1,.8,0));
  if(bayo){const B=[],[X,y,z]=bay;const p=(g,c,k,r)=>B.push(paint(g,c,k,r));
    if(type==='lebel'){p(cyl(.010,.0095,z+.09,z-.02,X,y-.012),'#8e8b80',2,.35);const L=.52;for(const a of[0,Math.PI/2]){const g=new THREE.CylinderGeometry(.0008,.0058,L,4).scale(1,1,.28).rotateX(-Math.PI/2);p(g.rotateZ(a).translate(X,y-.012,z-.02-L/2),BRIGHT,2,.25)}p(bx(.012,.05,.008,0,y+.008,z-.022),STEEL,2,.4)}
    else{const L=type==='smle'?.43:.37,wd=type==='smle'?.0115:.0125;p(loft([[z+.11,y-.004,y-.030,.010],[z+.0,y-.004,y-.028,.0095]],8),WOOD,3,.5);p(bx(.012,.062,.008,0,y-.004,z-.002),STEEL,2,.4);
      const s=type==='smle'?[[z-.004,y-.004,y-.004-2*wd,.0032],[z-L*.86,y-.005,y-.003-2*wd,.0026],[z-L,y-.012,y-.0125,.0006]]:[[z-.004,y-.003,y-.024,.0034],[z-L*.55,y-.003,y-.026,.003],[z-L*.80,y-.003,y-.034,.0026],[z-L,y-.017,y-.018,.0006]];p(loft(s,8,1.6),'#8f9190',2,.24)}
    G.push(...B)}
  const bolt=mergeGeometries(BOLT);const body=mergeGeometries(G);
  return{body,bolt,boltPos,muzzle,sight,left,tip:bay[2]-(type==='lebel'?.54:.42),full:()=>mergeGeometries([body,bolt.clone().translate(...boltPos)])}}

export function machinegun(type){ // MG 08 su slitta, Vickers, Hotchkiss Mle 1914: origine a terra
  const G=[],B=[],p=(g,c=STEEL,k=2,r=.5)=>G.push(paint(g,c,k,r)),q=(g,c=STEEL,k=2,r=.5)=>B.push(paint(g,c,k,r));const y=.52;const GREY='#555a4c';
  if(type==='hotchkiss'){p(cyl(.012,.010,.0,-.78,0,y));for(let i=0;i<5;i++)p(cyl(.04,.04,-.10-i*.05,-.112-i*.05,0,y,18),DARK);p(bx(.075,.11,.42,0,y,.16));p(cyl(.022,.022,-.05,-.7,0,y-.045));p(bx(.24,.006,.05,-.14,y+.02,.02),BRASS);p(tube([[0,y-.02,.37],[0,y-.09,.42],[0,y-.13,.40]],.014,6,8),DARK);
    for(const[a,b]of[[-.38,-.5],[.38,-.5],[0,.62]])q(tube([[0,y-.1,.05],[a*.5,.25,b*.5],[a,.02,b]],.019,7,8),GREY)}
  else{p(cyl(.054,.054,.0,-.70,0,y,20),GREY,2,.6);if(type==='vickers')for(let i=0;i<9;i++)p(cyl(.058,.058,-.05-i*.07,-.075-i*.07,0,y,20),GREY,2,.6);p(cyl(.026,.036,-.70,-.79,0,y),DARK);p(bx(.105,.17,.42,0,y-.03,.21),GREY,2,.6);p(bx(.05,.045,.10,0,y+.07,.1));
    for(const s of[-1,1]){p(cyl(.013,.013,.42,.50,s*.045,y-.02));p(cyl(.017,.017,.0,.1,0,0).rotateX(Math.PI/2).translate(s*.045,y-.02,.50),WOOD,3,.6)}
    q(bx(.13,.13,.30,.26,y-.18,.1),'#4d5040',2,.7);p(tube([[.06,y,.09],[.14,y+.01,.09],[.22,y-.1,.1]],.012,6,8),'#a39a78',0,.9);for(let i=0;i<7;i++)p(cyl(.005,.005,.05,.13,.07+i*.022,y+.01-i*i*.002,6),BRASS);
    if(type==='mg08'){for(const s of[-1,1]){q(tube([[s*.24,.05,.75],[s*.24,.05,-.2],[s*.27,.12,-.65]],.024,7,14),GREY);q(tube([[s*.24,.06,-.1],[s*.12,.3,.0],[s*.07,y-.12,.12]],.018,6,8),GREY);q(tube([[s*.24,.06,.6],[s*.12,.26,.4],[s*.07,y-.12,.3]],.018,6,8),GREY)}for(const z of[.7,.1,-.4])q(bx(.5,.03,.04,0,.06,z),GREY)}
    else for(const[a,b]of[[-.36,-.45],[.36,-.45],[0,.7]])q(tube([[0,y-.13,.1],[a*.6,.28,b*.6],[a,.02,b]],.019,7,8),GREY)}
  // tacca e mirino
  const h=type==='hotchkiss'?.062:.098;for(const s of[-1,1])p(bx(.0075,.026,.006,s*.0085,y+h+.002,.22),DARK);p(bx(.034,.012,.03,0,y+h-.016,.215),DARK);p(bx(.012,h-.02,.012,0,y+h/2,.215),DARK);
  if(type!=='hotchkiss'){p(cyl(.014,.014,.0,.035,0,0,14).rotateY(Math.PI/2).translate(.052,y-.02,.30),STEEL,2,.4);p(tube([[.082,y-.02,.30],[.090,y+.03,.31],[.086,y+.075,.33]],.007,6,10),STEEL,2,.4);p(cyl(.013,.013,.0,.024,0,0,12).rotateY(Math.PI/2).translate(.080,y+.08,.332),WOOD,3,.5);for(const z of[.03,.12,.21,.30,.39])for(const s of[-1,1])for(const q of[-.09,.03])p(cyl(.0052,.0052,.0,.004,0,0,8).rotateY(s*Math.PI/2).translate(s*.0525,y+q,z),'#6b7060',2,.5);p(bx(.110,.004,.425,0,y+.056,.21),'#43483c',2,.55);p(bx(.09,.13,.006,0,y-.03,.423),'#3a3f35',2,.5);p(bx(.05,.018,.012,0,y-.005,.432),STEEL,2,.35);p(bx(.014,.05,.03,.058,y-.06,.10),STEEL,2,.4)}else{p(tube([[.045,y-.01,.30],[.075,y-.01,.31],[.088,y-.01,.31]],.007,6,8),STEEL,2,.4);for(const z of[.0,.1,.2,.3])for(const s of[-1,1])p(cyl(.005,.005,.0,.004,0,0,8).rotateY(s*Math.PI/2).translate(s*.0375,y+.03,z),'#5a5c5e',2,.4)}p(bx(.0025,.022,.006,0,y+h+.008,type==='hotchkiss'?-.72:-.62),STEEL);p(bx(.012,h,.01,0,y+h/2,type==='hotchkiss'?-.72:-.62),DARK);
  return{gun:mergeGeometries(G).translate(0,-y,0),base:mergeGeometries(B),h:y,sight:h+.017,grip:type==='hotchkiss'?[[0,-.10,.41],[-.04,-.04,.30]]:[[.045,-.02,.50],[-.045,-.02,.50]]}}

// armi delle altre classi: stessa struttura del fucile (corpo, parte mobile, mire)
export function shotgun(lite=false){const G=[],P=[],m=(g,c=STEEL,r=.34,L=G)=>L.push(paint(g,c,2,r)),w=(g,L=G)=>L.push(paint(g,'#5e3a20',3,.5)),n=lite?8:18; // Winchester M1897 "trench gun"
  w(loft([[.345,-.004,-.128,.020],[.30,.0,-.121,.0215],[.2,.004,-.094,.0205],[.12,.004,-.068,.0190],[.07,.0,-.056,.0180],[.03,-.004,-.048,.0185]],n));m(bx(.037,.128,.005,0,-.066,.348),DARK,.5);
  m(loft([[.045,.020,-.048,.0165],[.01,.032,-.050,.0175],[-.20,.034,-.046,.0175],[-.215,.030,-.036,.0165]],n),STEEL,.3);m(bx(.0035,.020,.075,.0178,.008,-.095),DARK,.4);m(tube([[0,.020,.048],[0,.040,.062],[0,.046,.074]],.0045,6,8),STEEL,.35);
  m(cyl(.0125,.0105,-.21,-.725,0,.017,n));m(cyl(.0122,.0122,-.21,-.60,0,-.014,n));m(cyl(.0145,.0145,-.60,-.615,0,-.014,n));m(bx(.012,.040,.014,0,.001,-.585),STEEL,.4);
  // paracalore forato
  {const k=lite?2:6;for(let i=0;i<=k*2;i++){const z=-.235-i*(.315/(k*2));const q=new THREE.TorusGeometry(.0205,.0016,4,lite?6:12,Math.PI*1.15).rotateZ(-.24).translate(0,.017,z);m(q,DARK,.45)}for(let j=0;j<5;j++){const g=.15+j*.71;m(bx(.0055,.0018,.315,Math.cos(g)*.0205,.017+Math.sin(g)*.0205,-.392),DARK,.45)}}
  m(bx(.024,.034,.045,0,-.004,-.665),STEEL,.4);m(new THREE.SphereGeometry(.0028,8,6).translate(0,.031,-.715),BRASS,.3);m(guard(-.050));m(trig(-.050));
  w(loft([[.095,.012,-.018,.0175],[.085,.013,-.020,.0195],[-.075,.013,-.020,.0195],[-.085,.012,-.018,.0175]],n),P);for(let i=0;i<(lite?0:9);i++)w(cyl(.0208,.0208,.066-i*.0165,.0585-i*.0165,0,-.0035,n),P);m(bx(.004,.010,.17,.0185,-.004,.12),STEEL,.35,P);
  {const B=(g,c,k,r)=>G.push(paint(g,c,k,r)),y=-.030,z=-.70,L=.43,wd=.0115;B(loft([[z+.10,y-.004,y-.030,.010],[z,y-.004,y-.028,.0095]],8),WOOD,3,.5);B(bx(.012,.066,.008,0,y+.002,z-.002),STEEL,2,.4);B(loft([[z-.004,y-.004,y-.004-2*wd,.0032],[z-L*.86,y-.005,y-.003-2*wd,.0026],[z-L,y-.012,y-.0125,.0006]],8,1.6),'#8f9190',2,.24)}
  const body=mergeGeometries(G),bolt=mergeGeometries(P),boltPos=[0,-.010,-.45];return{body,bolt,boltPos,muzzle:-.73,sight:.037,front:.034,left:-.45,full:()=>mergeGeometries([body,bolt.clone().translate(...boltPos)])}}
export function smg(lite=false){const G=[],P=[],m=(g,c=STEEL,r=.4,L=G)=>L.push(paint(g,c,2,r)),w=g=>G.push(paint(g,WOOD,3,.55)),n=lite?8:18; // Bergmann MP 18/I con caricatore a chiocciola
  w(loft([[.345,-.008,-.128,.0185],[.30,-.004,-.120,.0205],[.2,.0,-.090,.020],[.12,.002,-.066,.0190],[.07,-.002,-.054,.0185],[.03,-.004,-.046,.0205],[-.10,-.002,-.040,.0235],[-.17,-.004,-.034,.0225],[-.19,-.008,-.028,.0190]],n));m(bx(.036,.122,.005,0,-.068,.348),STEEL,.5);
  m(cyl(.0205,.0205,.115,-.175,0,.020,n));m(cyl(.0225,.0225,.125,.105,0,.020,n));m(cyl(.0205,.0205,-.175,-.415,0,.020,n),'#35373a');m(cyl(.0085,.0085,-.40,-.445,0,.020,12),BRIGHT,.35);
  if(!lite)for(let a=0;a<6;a++)for(let i=0;i<7;i++){const g=a*Math.PI/3+(i%2)*.52;m(new THREE.CylinderGeometry(.0052,.0052,.0012,8).rotateZ(-Math.PI/2).rotateZ(g).translate(Math.cos(g)*.0206,.020+Math.sin(g)*.0206,-.195-i*.031),'#050505',.9)}
  m(bx(.012,.012,.012,0,.044,-.395),DARK);m(bx(.0022,.012,.005,0,.047,-.395),STEEL);for(const s of[-1,1])m(bx(.005,.010,.006,s*.0055,.049,-.085),DARK);m(bx(.018,.010,.040,0,.043,-.085),DARK);
  m(bx(.075,.030,.036,-.055,.016,-.105),STEEL,.45);m(bx(.050,.034,.030,-.112,.014,-.105),DARK,.45);m(cyl(.050,.050,-.085,-.128,-.150,.004,lite?10:24),'#46494b',.5);m(cyl(.053,.053,-.103,-.110,-.150,.004,lite?10:24),STEEL,.4);m(cyl(.012,.012,-.128,-.140,-.150,.004,10),BRIGHT,.35);
  m(bx(.004,.007,.12,.0205,.026,.02),'#0a0a0a',.8);m(cyl(.0052,.0052,0,.034,0,0,8).rotateY(Math.PI/2).translate(.020,0,0),STEEL,.35,P);m(new THREE.SphereGeometry(.0078,10,8).translate(.056,0,0),STEEL,.35,P);m(guard(-.046));m(trig(-.046));
  const body=mergeGeometries(G),bolt=mergeGeometries(P),boltPos=[0,.026,-.02];return{body,bolt,boltPos,muzzle:-.45,sight:.054,front:.053,left:-.235,full:()=>mergeGeometries([body,bolt.clone().translate(...boltPos)])}}
export function lance(lite=false){const G=[],P=[],m=(g,c=STEEL,r=.45,L=G)=>L.push(paint(g,c,2,r)),n=lite?7:14; // lancia di un Kleif
  m(cyl(.0145,.0145,.16,-.76,0,.0,n),'#4a4d44',.55);m(cyl(.021,.021,.075,-.075,0,.0,n),'#2a211a',.8);m(cyl(.020,.020,-.30,-.44,0,.0,n),'#2a211a',.8);m(cyl(.022,.017,-.76,-.83,0,.0,n),DARK,.5);m(cyl(.010,.012,-.83,-.855,0,0,n),BRASS,.4);m(cyl(.028,.028,-.735,-.75,0,0,n),STEEL,.5);
  m(cyl(.0095,.0095,-.70,-.86,0,.031,10),DARK,.6);m(cyl(.013,.013,-.835,-.87,0,.031,10),'#5a4a30',.8);m(bx(.010,.032,.014,0,.016,-.72),STEEL);m(bx(.030,.034,.050,0,-.004,.118),BRASS,.4);G.push(paint(tube([[0,0,.15],[.01,-.04,.25],[.05,-.20,.34],[.12,-.42,.42],[.16,-.62,.55]],.0155,7,lite?8:22),'#1c1814',1,.75,0));for(const z of[-.10,-.27,-.46])m(cyl(.0175,.0175,z,z-.012,0,0,n),STEEL,.4);
  m(bx(.007,.010,.085,0,.020,.02),STEEL,.35,P);m(cyl(.005,.005,-.006,.006,0,0,8).rotateY(Math.PI/2).translate(0,.0,.062),BRASS,.4,P);
  const body=mergeGeometries(G),bolt=mergeGeometries(P),boltPos=[0,.008,.0];return{body,bolt,boltPos,muzzle:-.87,sight:.075,front:.075,left:-.37,full:()=>mergeGeometries([body,bolt.clone().translate(...boltPos)])}}
export function flameTank(){const G=[],c=(r,h,x,y,z,col='#565b4c')=>{G.push(paint(new THREE.CylinderGeometry(r,r,h,18).translate(x,y,z),col,2,.6,.3));for(const s of[1,-1])G.push(paint(new THREE.SphereGeometry(r,16,6,0,Math.PI*2,0,Math.PI/2).scale(1,.35*s,1).translate(x,y+s*h/2,z),col,2,.6,.3))};
  c(.125,.40,0,-.02,0);for(const y of[-.17,.0,.14])G.push(paint(new THREE.TorusGeometry(.127,.005,6,20).rotateX(Math.PI/2).translate(0,y,0),'#3b3f35',2,.6,.3));c(.042,.30,.155,.02,.015,'#4a4e42');G.push(paint(tube([[0,.24,0],[.04,.29,.01],[.12,.28,.015],[.155,.21,.015]],.010,6,14),BRASS,2,.4),paint(tube([[.0,-.26,.0],[.10,-.33,.03],[.20,-.26,.10],[.24,-.10,.22]],.015,7,16),'#1c1814',1,.75,0),paint(new THREE.CylinderGeometry(.022,.022,.012,12).rotateX(Math.PI/2).translate(0,.27,-.03),BRASS,2,.4));return mergeGeometries(G)}

// coltelli da trincea: lama verso -Z, origine al centro dell'impugnatura
export function knife(kit){const G=[],m=(g,c=BRIGHT,r=.26)=>G.push(paint(g,c,2,r)),w=(g,c=WOOD,k=3,r=.55)=>G.push(paint(g,c,k,r));
  if(kit==='uk'){m(loft([[-.062,.0045,-.0045,.0125],[-.12,.0045,-.0045,.0125],[-.17,.0036,-.0036,.0100],[-.205,.0006,-.0006,.0006]],8,1.4));m(bx(.052,.012,.009,0,0,-.058),STEEL,.4);w(loft([[-.052,.013,-.013,.0125],[-.02,.0155,-.0155,.014],[.025,.0155,-.0155,.014],[.056,.013,-.013,.0125]],12,2),'#8d8f8c',2,.42);for(let i=0;i<4;i++)m(new THREE.TorusGeometry(.0145,.0038,6,14).rotateY(Math.PI/2).translate(0,-.027,-.036+i*.0235),'#7c7f7c',.45)}
  else if(kit==='fr'){m(loft([[-.060,.0042,-.0042,.0110],[-.14,.0042,-.0042,.0105],[-.19,.003,-.003,.0075],[-.222,.0005,-.0005,.0005]],8,1.4));m(bx(.050,.010,.008,0,0,-.057),STEEL,.4);w(loft([[-.052,.0125,-.0125,.012],[-.015,.016,-.016,.0145],[.03,.0145,-.0145,.0135],[.060,.017,-.017,.0155],[.068,.010,-.010,.010]],12,2),'#5a3820')}
  else{m(loft([[-.060,.013,-.012,.0022],[-.13,.013,-.012,.0021],[-.175,.010,-.012,.0017],[-.208,-.010,-.0115,.0004]],8,1.6));m(bx(.010,.046,.007,0,0,-.057),STEEL,.4);w(loft([[-.052,.0135,-.0135,.0115],[.0,.0155,-.0155,.0125],[.055,.0150,-.0150,.0125],[.062,.010,-.010,.009]],12,2.6),'#6b4a2a');for(let i=0;i<5;i++)w(bx(.0265,.0012,.0035,0,.0,-.03+i*.018),'#2a1a10',3,.7)}
  return mergeGeometries(G)}

export function grenade(type){const G=[],add=(f,a,b,r,c,k,ro)=>{const m=polygonize(f,a,b,r),g=new THREE.BufferGeometry();g.setAttribute('position',new THREE.Float32BufferAttribute(m.P,3));g.setAttribute('normal',new THREE.Float32BufferAttribute(m.N,3));g.setIndex(m.I);G.push(paint(g,c,k,ro))};
  if(type==='stick'){G.push(paint(new THREE.CylinderGeometry(.0125,.0145,.225,12).translate(0,-.06,0),'#8a6a42',3,.7),paint(new THREE.CylinderGeometry(.037,.037,.10,18).translate(0,.10,0),'#4d5246',2,.55),paint(new THREE.CylinderGeometry(.031,.037,.006,18).translate(0,.153,0),'#3f4339',2,.55),paint(new THREE.BoxGeometry(.012,.085,.006).translate(.039,.10,0),STEEL,2,.5))}
  else{const e=ell([0,0,0],type==='f1'?[.027,.042,.027]:[.030,.046,.030]);add((x,y,z)=>{const a=Math.atan2(z,x),g=Math.max(Math.cos(a*8),0)**12*.0025+Math.max(Math.cos(y*2*Math.PI/.0135),0)**10*.0022;return e(x,y,z)+g*(Math.abs(y)<.036?1:0)},[-.036,-.052,-.036],[.036,.052,.036],.0022,'#33352f',2,.6);
    G.push(paint(new THREE.CylinderGeometry(.009,.013,.024,12).translate(0,.053,0),type==='f1'?BRASS:'#6d6e68',2,.45));if(type!=='f1')G.push(paint(tube([[.008,.060,0],[.026,.052,0],[.034,.02,0],[.034,-.02,0]],.0032,5,14),'#777870',2,.45),paint(new THREE.TorusGeometry(.011,.0013,5,16).translate(-.02,.056,0),STEEL,2,.4))}
  return mergeGeometries(G)}

// mani e avambracci in prima persona: gli stessi dei soldati, orientati sull'arma
export function hands(sleeve){const mk=(m,E,N,off)=>{const g=geom(m,false),V=a=>new THREE.Vector3(...a),el=V(m.elbow).normalize();const f=(e,p)=>{const P=V(p).normalize(),D=V(e).addScaledVector(P,-V(e).dot(P)).normalize();return new THREE.Matrix4().makeBasis(D,P,new THREE.Vector3().crossVectors(D,P))};
    const M=f(E,N).multiply(f(m.elbow,m.pn).transpose()).setPosition(...off);g.userData.M=M;const c=new THREE.Color(sleeve).convertLinearToSRGB(),C=g.attributes.color,P=g.attributes.position,p=new THREE.Vector3(),k=2.0479375;for(let i=0;i<C.count;i++)if(g.attributes.aMat.getX(i)===0){C.setXYZ(i,c.r,c.g,c.b);p.set(P.getX(i),P.getY(i),P.getZ(i)).multiplyScalar(k);const t=p.dot(el);if(t>.12){p.addScaledVector(el,(t-.12)*1.5);P.setXYZ(i,p.x/k,p.y/k,p.z/k)}}return g};
  return{right:mk(HANDS.R,[.24,-.40,.88],[-.90,.42,-.05],[.016,-.052,.030]),left:mk(HANDS.L,[-.42,-.42,.80],[-.10,1,.12],[0,-.024,0]),kn:mk(HANDS.KR,[.26,-.42,.87],[-1,.22,-.05],[0,0,0]),mgR:mk(HANDS.KR,[.22,-.40,.88],[-1,.05,-.32],[0,0,0]),mgL:mk(HANDS.KL,[-.22,-.40,.88],[1,.05,-.32],[0,0,0])}}

export function detailMaterial({viewmodel=false,blood=null,mud=0,hand=false}={}){
  const m=new THREE.MeshStandardMaterial({vertexColors:true,side:hand?THREE.DoubleSide:THREE.FrontSide});const u={tN3:noiseU,tSA:texA,tSN:texN,uSunV:wrapSun,uSunK:sunK,uBlood:blood||{value:0},uMudA:{value:mud}};
  m.onBeforeCompile=s=>{Object.assign(s.uniforms,u);
    s.vertexShader=`attribute ${hand?'vec4':'vec3'} aMat;varying vec3 vMat,vBp;varying vec2 vUv2;varying float vDist;flat varying float vLay;flat varying vec4 vSkin;\n`+s.vertexShader.replace('#include <begin_vertex>',hand?`vec3 transformed=position*${PS};vMat=vec3(aMat.x,aMat.y/255.,color.a);vLay=aMat.z;vUv2=uv;vBp=transformed;vSkin=vec4(0.,.4,.2,.75);`:`#include <begin_vertex>\nvMat=aMat;vBp=position;vLay=255.;vUv2=vec2(0.);vSkin=vec4(0.);`)
      .replace('#include <color_vertex>',hand?'vColor=vec4(color.rgb*(color.rgb*(color.rgb*.305306+.682171)+.0125229),1.);':'#include <color_vertex>')
      .replace('#include <project_vertex>',`#include <project_vertex>\nvDist=length(mvPosition.xyz);${viewmodel?'gl_Position.z=gl_Position.z*.08-.915*gl_Position.w;':''}`);
    s.fragmentShader=`uniform float uBlood,uMudA,uSunK;varying vec3 vMat,vBp;varying vec2 vUv2;varying float vDist;flat varying float vLay;flat varying vec4 vSkin;\n`+(hand?'#define NOWEAVE\n':'')+detailGLSL+s.fragmentShader.replace('#include <color_fragment>',`diffuseColor.rgb*=vColor.rgb;\n${detailFrag}
      float mn=df(vBp*21.+3.),mud=smoothstep(.66,.8,mn+uMudA*.3)*min(1.,uMudA*2.);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.075,.052,.032)*(.5+df(vBp*90.)),mud*.85);rgh=mix(rgh,.75,mud);met*=1.-mud;bmp+=mud*.0012;
      float bl=smoothstep(1.04-uBlood,1.12-uBlood,df(vBp*31.)+.18*uBlood+(vBp.z<-.3?.12:0.))*step(.01,uBlood);diffuseColor.rgb=mix(diffuseColor.rgb,vec3(.10,.005,.003)*(.5+df(vBp*70.)),bl*.93);rgh=mix(rgh,.22,bl);met*=1.-bl;`)
      .replace('#include <roughnessmap_fragment>','float roughnessFactor=rgh;').replace('#include <metalnessmap_fragment>','float metalnessFactor=met;')
      .replace('#include <normal_fragment_maps>',normalFrag(8)).replace('#include <emissivemap_fragment>',sssFrag)};
  m.customProgramCacheKey=()=>'det'+viewmodel+hand;return m}
