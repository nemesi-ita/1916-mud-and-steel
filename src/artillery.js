// Artiglieria simulata. Nessun colpo e' deciso in base al giocatore: le batterie eseguono missioni,
// gli osservatori devono vedere il bersaglio, aggiustano il tiro e sbagliano; le schegge seguono la geometria.
import {ZA,ZE,tc,line,W,D} from './world.js';import {clamp,lerp} from './sdf.js';
const R=Math.random,rnd=(a,b)=>a+R()*(b-a),G2=()=>Math.sqrt(-2*Math.log(1-R()))*Math.cos(6.2832*R());
// p: potenza relativa (1 = 105 mm); ang: angolo di caduta; warn: secondi di fischio udibile; sl/sw: dispersione in gittata e direzione (m)
export const GUN={field:{p:.72,ang:.33,warn:.35,sl:15,sw:4,rof:4.5,shr:.55},how:{p:1.05,ang:.85,warn:1.5,sl:11,sw:5,rof:8,shr:.12},heavy:{p:1.55,ang:.95,warn:2.1,sl:17,sw:7,rof:15,shr:0},mortar:{p:1.25,ang:1.25,warn:1.1,sl:6,sw:5,rof:11,shr:0}};
export class Artillery{
  constructor(g){this.g=g;const s=g.sc,id=s.id;this.dud=[id==='somme_uk'?.30:.14,.12];const B=(side,k,n)=>[...Array(n)].map((_,i)=>({side,k,...GUN[k],brg:rnd(-.35,.35),cd:rnd(0,GUN[k].rof),busy:null}));
    this.bat=[...B(0,'field',4),...B(0,'how',2),...B(0,'heavy',id.startsWith('verdun')?2:1),...B(0,'mortar',1),...B(1,'field',id==='somme_uk'?4:3),...B(1,'how',2),...B(1,'heavy',1)];
    this.sh=[];this.mis=[];this.sos=-1;this.sosT=0;this.obsT=6;this.flT=0;this.creep=s.field.creep||0;this.lift=0;this.log={sos:0,mis:0,rounds:0,duds:0,air:0}}
  get creepZ(){const g=this.g,t=g.t-g.zero;return this.creep&&t>-4?-this.creep*Math.max(0,t):null} // spostamento della cortina mobile rispetto alla partenza
  curtain(x){const z=this.creepZ;if(z===null)return null;return Math.max(line(x,ZA)-62+z,line(x,ZE)-96)}
  // un proiettile: punto mirato + dispersione reale, poi traiettoria finale fino al primo ostacolo
  fire(b,x,z,k=1){const s=b.side?1:-1;const L=G2()*b.sl*k,Q=G2()*b.sw*k,dx=Math.sin(b.brg),dz=s*Math.cos(b.brg);this.launch(b,x+dx*L+dz*Q,z+dz*L-dx*Q,dx,dz)}
  launch(b,ax,az,dx,dz){const g=this.g;this.log.rounds++;const ca=Math.cos(b.ang),sa=Math.sin(b.ang),shr=R()<b.shr*(g.sc.ground.wet>.7?.6:1);const V=[dx*ca,-sa,dz*ca],y0=g.h(ax,az);let X=ax,Z=az,Y=y0;
    // la granata puo' colpire prima un parapetto, un argine o un tronco
    for(let t=70;t>-14;t-=.5){const x=ax-V[0]*t,y=y0-V[1]*t,z=az-V[2]*t;if(y<g.h(x,z)){X=x;Z=z;Y=y;break}}
    const o={b,x:X,y:Y,z:Z,V,t:b.warn+.12,shr,dud:R()<this.dud[b.side]};if(shr){const back=rnd(24,42);o.x=ax-V[0]*back;o.z=az-V[2]*back;o.y=Math.max(g.h(o.x,o.z)+4,y0-V[1]*back*.55+rnd(-1.5,2.5));o.dud=R()<.06}this.sh.push(o);if(Math.abs(X)<W&&Math.abs(Z)<D)g.snd.play('inc',[X-V[0]*40,Y+14,Z-V[2]*40],b.p*(b.k==='field'?.6:1),b.k==='heavy'?.78:b.k==='field'?1.5:1,15)}
  mission(o){this.mis.push({t:0,...o});this.log.mis++}
  update(dt){const g=this.g,T=g.t,Z0=g.zero,after=T-Z0;for(const b of this.bat)b.cd-=dt;const ready=(side,f)=>this.bat.filter(b=>b.side===side&&b.cd<=0&&!b.busy&&(!f||f(b)));
    // --- preparazione dell'assalitore, poi allungamento del tiro all'ora zero
    if(after<0){const hur=after>-9?2.1:1;for(const b of ready(0)){b.cd=b.rof/hur*rnd(.75,1.35)*(b.k==='field'?.9:1);const x=rnd(-92,92),onWire=b.k==='field'&&R()<.45;this.fire(b,x,line(x,ZE)+(onWire?rnd(14,30):R()<.3?rnd(-34,-20):rnd(-6,5)),1.1)}}
    else{this.lift=Math.floor(after/50);for(const b of ready(0,b=>b.k!=='mortar')){b.cd=b.rof*rnd(1.3,2.6);const x=rnd(-90,90);if(this.creep&&b.k!=='heavy')this.fire(b,x,this.curtain(x)-rnd(0,8),.55);else this.fire(b,x,line(x,ZE)-66-this.lift*28-rnd(0,40))}}
    // --- difensore: razzi rossi, poi sbarramento sulle linee pre-registrate
    const nm=g.sol.filter(s=>!s.team&&(s.st==='adv')&&s.z<tc(s.x,ZA)-3),obs=g.sol.filter(s=>s.team&&s.up>0&&!s.down);
    if(after>0&&this.sos<0&&nm.length>=4&&obs.length&&(this.sosT-=dt)<0){const o=obs[R()*obs.length|0];g.flare(o.x,g.h(o.x,o.z)+1.6,o.z-1);this.sos=rnd(13,27);this.log.sos++}
    if(this.sos>=0){this.sos-=dt;if(this.sos<0){this.sosT=rnd(50,85);const x0=rnd(-55,55);this.mission({kind:'sos',side:1,x:x0,w:75,dist:rnd(38,95),end:rnd(38,60)})}}
    // --- osservatori: cercano assembramenti che vedono davvero
    if(after>0&&(this.obsT-=dt)<0){this.obsT=rnd(7,15);if(obs.length&&!this.mis.some(m=>m.kind==='obs')){const o=obs[R()*obs.length|0],P=nm.map(s=>[s.x,s.z,s.y]);const p=g.player;if(p.alive&&p.z<tc(p.x,ZA)-3)P.push([p.x,p.z,p.y]);let best=null,bn=1;for(const q of P){const n=P.filter(e=>Math.hypot(e[0]-q[0],e[1]-q[1])<13).length;if(n>bn&&Math.abs(q[1]-tc(q[0],ZE))>32&&g.los([o.x,o.y+1.55,o.z],[q[0],q[2]+1.2,q[1]])){bn=n;best=q}}
        const b=ready(1,b=>b.k!=='heavy')[0]||this.bat.find(b=>b.side===1&&!b.busy&&b.k==='how');if(best&&b){const a=rnd(0,6.28),e=rnd(22,48);b.busy=1;this.mission({kind:'obs',b,obs:o,x:best[0],z:best[1],ex:Math.cos(a)*e,ez:Math.sin(a)*e,step:0,cd:rnd(3,7)})}}}
    for(const m of this.mis){m.t+=dt;if(m.kind==='sos'){if(m.t>m.end){m.done=1;continue}for(const b of ready(1)){b.cd=b.rof*rnd(.85,1.35);const x=m.x+rnd(-m.w,m.w);if(Math.abs(x)<100)this.fire(b,x,line(x,ZE)+m.dist)}}
      else if((m.cd-=dt)<0){const b=m.b;const lost=m.obs.hp<=0;if(m.step<3){this.fire(b,m.x+m.ex,m.z+m.ez,.5);m.step++;m.cd=rnd(6,9);if(lost){if(R()<.6){m.done=1;b.busy=null;b.cd=rnd(5,12)}}else{m.ex*=rnd(.15,.55);m.ez*=rnd(.15,.55)}}else if(m.step<3+(b.k==='field'?9:6)){m.step++;this.fire(b,m.x+m.ex,m.z+m.ez,.85);if(b.k==='field'&&R()<.6)this.fire(b,m.x+m.ex,m.z+m.ez,.95);m.cd=b.k==='field'?rnd(.9,2.2):rnd(2.2,4)}else{m.done=1;b.busy=null;b.cd=b.rof*2}}}
    this.mis=this.mis.filter(m=>!m.done);
    for(const s of this.sh){s.t-=dt;if(s.t>0)continue;s.d=1;if(Math.abs(s.x)>W/2-2||Math.abs(s.z)>D/2-2){g.snd.play('far',[s.x,0,s.z],1.6,1,60);continue}if(s.dud){this.log.duds++;g.dud(s)}else if(s.shr){this.log.air++;g.airburst(s)}else g.boom(s.x,s.z,s.b.p)}this.sh=this.sh.filter(s=>!s.d)}}
