// Fuoco liquido: il getto e' fatto di gocce che volano, ricadono, si spargono e restano a bruciare sul terreno
import {clamp,lerp} from './sdf.js';
const R=Math.random,rnd=(a,b)=>a+R()*(b-a);const HOT=[[1,.56,.17],[1,.40,.085],[1,.27,.045],[.85,.17,.025]];
export class Fire{
  constructor(g){this.g=g;this.go=[];this.pat=[];this.ls=0;this.acc=0}
  jet(o,d,own,dt){own.fa=(own.fa||0)+dt*30;while(own.fa>1){own.fa--;const v=rnd(18.5,22),s=.045;this.go.push({x:o[0],y:o[1],z:o[2],v:[d[0]*v+rnd(-s,s)*v,d[1]*v+rnd(-s,s)*v,d[2]*v+rnd(-s,s)*v],t:R()*.02,own})}
    // tratto continuo in uscita dalla lancia
    for(let i=0,n=Math.max(3,Math.round(dt*230));i<n;i++){const t=R()**1.3*.24,L=t*20,z=.035+t*.75;this.g.fx.add(o[0]+d[0]*L+rnd(-z,z)*.35,o[1]+d[1]*L-3.1*t*t+rnd(-z,z)*.35,o[2]+d[2]*L+rnd(-z,z)*.35,d[0]*4,d[1]*4,d[2]*4,z*.8,z*1.5,rnd(.05,.10),HOT[t<.07?0:1+(R()*2|0)],.9,R()*4|0,{e:lerp(2.7,2.0,t*4),d:1,fi:0})}
    if((own.fs=(own.fs||0)-dt)<0){own.fs=.42;this.g.snd.play('flame',own===this.g.player?null:o,own===this.g.player?.75:1.3,rnd(.92,1.08),14)}
    if((own.fl2=(own.fl2||0)-dt)<0){own.fl2=.09;this.g.fx.light(o[0]+d[0]*5,o[1]+1,o[2]+d[2]*5,38*rnd(.8,1.2),.14,'#ff8a35')}}
  // scoppio del serbatoio
  burst(x,y,z,own){for(let i=0;i<34;i++){const a=R()*6.28,v=rnd(3,9.5);this.go.push({x,y,z,v:[Math.cos(a)*v,rnd(1,8),Math.sin(a)*v],t:.05,own:null})}const g=this.g;g.fx.light(x,y+1,z,330,.4,'#ff9a45');g.snd.play('boom',[x,y,z],.8,1.35,14);g.snd.play('flame',[x,y,z],1.4,.8,14);for(const s of[...g.sol])if(s.hp>0&&Math.hypot(s.x-x,s.z-z)<2.6)this.ignite(s,own);const p=g.player;if(p.alive&&Math.hypot(p.x-x,p.z-z)<2.6)this.igniteP(3)}
  patch(x,z,k=1){for(const q of this.pat)if((q.x-x)**2+(q.z-z)**2<.42){q.t=Math.min(q.t,q.life*.35);q.r=Math.min(1.15,q.r+.05);return}if(this.pat.length>80)this.pat.shift();this.pat.push({x,z,y:this.g.h(x,z),t:0,life:rnd(6,12)*(1-.35*this.g.sc.ground.wet)*k,r:rnd(.45,.75)});this.g.w.stain(x,z,rnd(.7,1.2),.45,0,0)}
  ignite(s,own){const g=this.g;if(s.burn>0||s.hp<=0||s.team&&g.t<g.zero+1.5)return;s.burn=s.b0=rnd(2.4,5.2);s.down=0;s.lr=null;if(s.mg){s.mg.gun=null;s.mg=null}if(!s.nogun){g.dropGun(s,[0,0,0]);s.nogun=1}s.thr=0;s.stT=0;s.bd=R()*6.28;s.by=own;g.snd.play('scream',[s.x,s.y+1.5,s.z],1.2,rnd(.95,1.25));
    for(const q of g.sol)if(q.team===s.team&&q!==s&&Math.hypot(q.x-s.x,q.z-s.z)<9){q.supp=Math.max(q.supp,rnd(1,3));if(q.team&&q.ln===-1&&!q.gar&&R()<.45)q.fb=-1,q.scared=1}}
  igniteP(t){const p=this.g.player;if(!p.alive)return;if(!(p.burn>0)){this.g.snd.play('scream',null,.55,1.05);this.g.ui.sub('Stai bruciando! Buttati a terra')}p.burn=Math.max(p.burn||0,t)}
  flames(x,y,z,k,up=1){const f=this.g.fx,c=HOT[R()*3|0];f.add(x,y,z,rnd(-.3,.3),rnd(.8,2)*up,rnd(-.3,.3),.10*k,rnd(.28,.5)*k,rnd(.22,.5),c,.85,R()*4|0,{e:rnd(1.5,2.9),d:.6,fi:.03});if(R()<.16)f.add(x,y+.4*k,z,rnd(-.2,.2)+.3,rnd(1,1.8),rnd(-.2,.2),.25*k,rnd(1,1.9)*k,rnd(1.6,3.2),[.035,.032,.03],.55,R()*4|0,{d:.7,fi:.12})}
  update(dt){const g=this.g,f=g.fx,p=g.player;let n=0;
    for(const q of this.go){q.t+=dt;q.v[1]-=6.2*dt;const k=Math.exp(-.42*dt);q.v[0]*=k;q.v[2]*=k;const px=q.x,pz=q.z;q.x+=q.v[0]*dt;q.y+=q.v[1]*dt;q.z+=q.v[2]*dt;const r=.10+q.t*.75,c=HOT[Math.min(3,q.t*3.2|0)];
      if(q.t>.015){const w=1;f.add(q.x+rnd(-r,r)*.3,q.y+rnd(-r,r)*.3,q.z+rnd(-r,r)*.3,q.v[0]*.42,q.v[1]*.4+q.t*1.5,q.v[2]*.42,r*.42*w,r*1.05+.05,rnd(.14,.34)+q.t*.12,c,.85*w,R()*4|0,{e:lerp(2.5,1.35,Math.min(1,q.t*1.1)),d:1.4,fi:.0})}if(q.t>.28&&R()<.17)f.add(q.x,q.y+.3,q.z,q.v[0]*.12+.3,1.3,q.v[2]*.12,.3,rnd(1.2,2.4),rnd(1.6,3.2),[.022,.020,.019],.72,R()*4|0,{d:.8,fi:.1});
      const h=g.h(q.x,q.z);if(q.y<h+.06){if(h-q.y>.55){q.x=px;q.z=pz}this.patch(q.x,q.z);continue}
      if(q.t>.04){for(const s of g.sol){if(s===q.own||s.hp<=0||s.burn>0)continue;const dx=s.x-q.x,dz=s.z-q.z;if(dx*dx+dz*dz<(r+.34)**2&&q.y>s.y-.1&&q.y<s.y+1.95&&R()<.55)this.ignite(s,q.own)}if(p.alive&&q.own!==p&&!p.mgx&&(p.x-q.x)**2+(p.z-q.z)**2<(r+.3)**2&&q.y>p.y-.1&&q.y<g.eye()[1]+.35)this.igniteP(2.6)}
      if(q.t<1.7)this.go[n++]=q}this.go.length=n;n=0;
    let near=null,nd=1e9;for(const q of this.pat){q.t+=dt;if(q.t>q.life)continue;this.pat[n++]=q;const a=1-q.t/q.life,d=Math.hypot(q.x-g.cam.position.x,q.z-g.cam.position.z);if(R()<dt*(d<30?26:9)*a*(.6+q.r))this.flames(q.x+rnd(-q.r,q.r)*.8,q.y+.08,q.z+rnd(-q.r,q.r)*.8,.55+.6*a*q.r);if(d<nd){nd=d;near=q}
      for(const s of g.sol)if(!(s.burn>0)&&(s.x-q.x)**2+(s.z-q.z)**2<q.r*q.r*.8&&Math.abs(s.y-q.y)<.9&&R()<dt*2.6*a)this.ignite(s,null);if(p.alive&&(p.x-q.x)**2+(p.z-q.z)**2<q.r*q.r*.8&&Math.abs(p.y-q.y)<.9&&R()<dt*3.2*a)this.igniteP(1.6)}this.pat.length=n;
    if((this.ls-=dt)<0){this.ls=.11;if(near&&nd<40)f.light(near.x,near.y+.7,near.z,34*rnd(.7,1.2),.16,'#ff7d2a');if(near&&nd<22&&(this.bs=(this.bs||0)-.11)<0){this.bs=1.1;g.snd.play('burn',[near.x,near.y,near.z],.7,1,6)}}
    // cadaveri che bruciano e anneriscono
    for(const r of g.rag){if(!(r.burn>0))continue;r.burn-=dt;if(R()<dt*20*Math.min(1,r.burn*.25)){const j=(R()*15|0)*3;this.flames(r.P[j],r.P[j+1]+.05,r.P[j+2],.6)}}
    if(p.alive&&p.burn>0){p.burn-=dt*(p.prone>.6?3.2:1);p.hp-=dt*17;p.hitT=0;p.shake=Math.max(p.shake||0,.3);const e=g.eye();for(let i=0;i<2;i++){const a=p.yaw+rnd(-1,1);f.add(e[0]+Math.sin(a)*.65,e[1]-rnd(.2,.65),e[2]+Math.cos(a)*.65,0,rnd(.6,1.6),0,.12,.42,.3,HOT[R()*3|0],.5,R()*4|0,{e:2.2,fi:.03})}if(p.hp<=0)g.hurt(1,[p.x,0,p.z+1])}}
  // un uomo in fiamme corre alla cieca, poi cade
  burning(s,dt){const g=this.g;s.burn-=dt;s.t+=dt;const k=clamp(s.burn/s.b0,0,1);s.bd+=rnd(-3.2,3.2)*dt*2.4;let X=s.x+Math.sin(s.bd)*3.4*dt,Z=s.z+Math.cos(s.bd)*3.4*dt;if(g.h(s.x+Math.sin(s.bd)*.45,s.z+Math.cos(s.bd)*.45)-s.y>.8){s.bd+=rnd(1.4,3.6);X=s.x;Z=s.z}s.x=X;s.z=Z;const y=g.h(X,Z);s.y=y<s.y-.3?Math.max(y,s.y-5*dt):lerp(s.y,y,Math.min(1,dt*12));s.yaw+=Math.atan2(Math.sin(s.bd-s.yaw),Math.cos(s.bd-s.yaw))*Math.min(1,dt*8);s.phase+=dt*8.2;for(const q in s.a)s.a[q]*=1-Math.min(1,dt*8);s.a.stride=1;s.a.lean=.30+.22*Math.sin(s.t*5);s.flail=1;s.scr=1;g.army.face(s.row,1,.5);g.army.setExtra(s.row,s.v,.5,.05,lerp(.95,.1,k));
    for(let i=0;i<2;i++)if(R()<dt*44){const j=[0,1,2,3,4,5,6,7,8,10,13][R()*11|0]*3;this.flames(s.P[j]+rnd(-.1,.1),s.P[j+1]+rnd(-.1,.15),s.P[j+2]+rnd(-.1,.1),.85)}
    if((s.bs=(s.bs||.9)-dt)<0){s.bs=rnd(.8,1.5);g.snd.play('scream',[s.x,s.y+1.5,s.z],1,rnd(.95,1.3))}if(R()<dt*1.1)this.patch(s.x,s.z,.35);
    if(s.burn<=0){const r=g.kill(s,[Math.sin(s.yaw)*1.6,0,Math.cos(s.yaw)*1.6],R()<.6?rnd(4,13):0,0,1);if(r){r.burn=rnd(9,24);r.rd.crawl=null}g.army.setExtra(s.row,s.v,.55,.08,.97)}}}
