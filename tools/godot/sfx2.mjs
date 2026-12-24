// Seconda generazione di suoni: spari per arma e per distanza, esplosioni per calibro, proiettili in arrivo, motori.
// Parte dalle registrazioni CC0 gia' in godot/sfx (vedi CREDITI.md) e aggiunge strati sintetici ed eco di campo aperto.
import {spawnSync,spawn} from 'child_process';import fs from 'fs';
const D='godot/sfx/',SR=44100,TAU=Math.PI*2;
let seed=1916;const R=()=>{seed=(seed*16807)%2147483647;return seed/2147483647},rn=(a,b)=>a+R()*(b-a),pick=a=>a[R()*a.length|0];
const dec=n=>{const r=spawnSync('ffmpeg',['-v','error','-i',D+n+'.ogg','-ac','1','-ar',SR,'-f','f32le','-'],{maxBuffer:3e8});return new Float32Array(r.stdout.buffer.slice(r.stdout.byteOffset,r.stdout.byteOffset+r.stdout.length))};
const all=p=>fs.readdirSync(D).filter(f=>new RegExp('^'+p+'\\d+\\.ogg$').test(f)).map(f=>dec(f.slice(0,-4)));
const len=s=>new Float32Array(s*SR|0),peak=x=>{let m=1e-9;for(const v of x)m=Math.max(m,Math.abs(v));return m},norm=x=>{const m=peak(x);return x.map(v=>v/m)};
const noise=s=>len(s).map(()=>R()*2-1);
const lp1=(x,f)=>{const a=1-Math.exp(-TAU*f/SR),y=new Float32Array(x.length);let s=0;for(let i=0;i<x.length;i++){s+=a*(x[i]-s);y[i]=s}return y};
const lp=(x,f)=>lp1(lp1(x,f),f),hp=(x,f)=>{const l=lp(x,f);return x.map((v,i)=>v-l[i])},bp=(x,a,b)=>hp(lp(x,b),a);
const rate=(x,r)=>{const y=new Float32Array(x.length/r|0);for(let i=0;i<y.length;i++){const p=i*r,k=p|0,f=p-k;y[i]=x[k]*(1-f)+(x[k+1]||0)*f}return y};
const env=(x,a,d)=>x.map((v,i)=>v*Math.min(1,i/(a*SR+1))*Math.exp(-i/(d*SR)));
const mix=(L,d)=>{const y=len(d);for(const[x,g,at=0]of L){const o=at*SR|0;for(let i=0;i<x.length&&o+i<y.length;i++)y[o+i]+=x[i]*g}return y};
const thump=(f0,f1,tau,d)=>{const y=len(d);let p=0;for(let i=0;i<y.length;i++){const t=i/SR,f=f1+(f0-f1)*Math.exp(-t/(tau*.35));p+=TAU*f/SR;y[i]=Math.sin(p)*Math.exp(-t/tau)*Math.min(1,t/.0008)}return y};
const drive=(x,k)=>{const m=peak(x),q=Math.tanh(k);return x.map(v=>Math.tanh(v/m*k)/q)};
// convoluzione veloce
const fft=(re,im,inv)=>{const n=re.length;for(let i=1,j=0;i<n;i++){let b=n>>1;for(;j&b;b>>=1)j^=b;j^=b;if(i<j){[re[i],re[j]]=[re[j],re[i]];[im[i],im[j]]=[im[j],im[i]]}}
 for(let l=2;l<=n;l<<=1){const a=TAU/l*(inv?-1:1),wr=Math.cos(a),wi=Math.sin(a);for(let i=0;i<n;i+=l){let cr=1,ci=0;for(let k=0;k<l/2;k++){const p=i+k,q=p+l/2,xr=re[q]*cr-im[q]*ci,xi=re[q]*ci+im[q]*cr;re[q]=re[p]-xr;im[q]=im[p]-xi;re[p]+=xr;im[p]+=xi;const t=cr*wr-ci*wi;ci=cr*wi+ci*wr;cr=t}}}
 if(inv)for(let i=0;i<n;i++){re[i]/=n;im[i]/=n}};
const conv=(x,h)=>{let n=1;while(n<x.length+h.length)n<<=1;const a=new Float64Array(n),b=new Float64Array(n),c=new Float64Array(n),d=new Float64Array(n);a.set(x);c.set(h);fft(a,b);fft(c,d);for(let i=0;i<n;i++){const r=a[i]*c[i]-b[i]*d[i];b[i]=a[i]*d[i]+b[i]*c[i];a[i]=r}fft(a,b,true);return Float32Array.from(a.subarray(0,x.length+h.length-1))};
// risposta dell'ambiente: le frequenze alte muoiono prima; eco staccati da ciglio, bosco e versante
const ir=(T,early,slaps,br=1)=>{const n=T*1.6;let y=len(n);for(const[a,b,t,g]of[[30,300,1,1.1],[300,1200,.68,.9],[1200,4000,.34,.55*br],[4000,12000,.13,.32*br]]){const q=norm(bp(noise(n),a,b));for(let i=0;i<y.length;i++)y[i]+=q[i]*g*Math.exp(-i/SR/(T*t)*6.9)*Math.min(1,i/(.012*SR))}
 y=norm(y).map(v=>v*.5);for(let k=0;k<early;k++){const i=rn(.004,.09)*SR|0;y[i]+=(R()<.5?-1:1)*rn(.2,.6)*Math.exp(-i/SR/.05)}
 for(let k=0;k<slaps;k++){const o=rn(.16,.75)*SR|0,e=env(lp(noise(.22),rn(900,2600)),.012,.06),m=peak(e),g=rn(.18,.42)*Math.exp(-o/SR/.7);for(let i=0;i<e.length&&o+i<y.length;i++)y[o+i]+=e[i]/m*g}return y};
const wet=(x,h,g,keep=false)=>{if(!keep){const b=x.length*.35|0;x=x.map((v,i)=>v*Math.min(1,(x.length-i)/b))}const c=norm(conv(x,h)),m=peak(x),y=new Float32Array(c.length);for(let i=0;i<y.length;i++)y[i]=(x[i]||0)+c[i]*m*g;return y};
const fade=(x,a,b)=>x.map((v,i)=>v*Math.min(1,i/(a*SR+1),(x.length-i)/(b*SR)));
const jobs=[];const save=(n,x,g=.92,fi=.0005,fo=.12,y=null,q=5)=>{let m=peak(x);if(y)m=Math.max(m,peak(y));const L=y?Math.min(x.length,y.length):x.length,o=new Float32Array(L*(y?2:1)),a=fi*SR+1,b=fo*SR;for(let i=0;i<L;i++){const e=g*Math.min(1,i/a,(L-i)/b)/m;if(y){o[i*2]=x[i]*e;o[i*2+1]=y[i]*e}else o[i]=x[i]*e}
 jobs.push(()=>new Promise(r=>{const p=spawn('ffmpeg',['-v','error','-y','-f','f32le','-ar',SR,'-ac',y?'2':'1','-i','-','-c:a','libvorbis','-q:a',q,D+n+'.ogg']);p.stdin.end(Buffer.from(o.buffer));p.on('close',r)}))};
const cut=(x,a,b)=>x.slice(a*SR|0,Math.min(x.length,b*SR|0));
const want=process.argv[2]||'';const on=k=>!want||want.includes(k);
const rf=all('rifle'),mg0=all('mg'),sm=all('smg'),bk=all('buck'),bolt=all('bolt'),dirt=all('dirt'),step=all('step'),wood=all('wood');
// --- SPARI. Ogni arma: sorgente, velocita', corpo, colpo d'aria, schiocco, coda
const G={smle:[rf,.97,82,42,1.0,.85,5],gew:[rf,1.07,92,46,.8,1.25,5],leb:[rf,.88,74,36,1.2,.8,5],pis:[sm,.80,120,70,.6,.7,4],mp:[sm,1.02,130,75,.5,.8,5],pump:[bk,.95,70,34,1.4,.6,4],
 vic:[mg0,.96,95,52,.85,.9,6],max:[mg0,1.08,100,56,.75,1.1,6],hot:[mg0,.86,84,44,1.05,.8,6],lew:[mg0,1.0,104,58,.8,.8,6],cha:[mg0,.80,78,40,1.15,.7,5]};
const shot=(k,i)=>{const[S,r,f0,f1,b,c]=G[k],a=S===mg0||S===sm,s0=norm(rate(S[i%S.length],r*rn(.975,1.025))),s=a?env(s0,.0002,.10):s0;
 const crack=env(hp(noise(.03),3000),.00015,.0035),blast=env(bp(noise(.25),110,850),.0006,a?.022:.034),th=thump(f0*rn(.95,1.05),f1,a?.045:.07,.35);
 const act=k==='pis'||a?[[norm(hp(cut(bolt[i%bolt.length],0,.10),1800)),.05,.028]]:[];
 return drive(mix([[s,.95],[norm(crack),.42*c],[norm(blast),.62*b],[th,.62*b],...act],a?.45:1.4),a?1.9:2.4)};
if(on('spari')){const own=[ir(.55,16,0,1.2),ir(.55,16,0,1.2)],open=[0,1,2,3].map(()=>ir(1.7,5,3)),far=[0,1,2].map(()=>ir(2.6,2,4,.5));
 for(const k in G){const a=G[k][0]===mg0||G[k][0]===sm,n=G[k][6];for(let i=0;i<n;i++){const s=shot(k,i),op=open[i%4];
  save(k+'_n'+i,cut(wet(s,op,.26),0,a?.95:2.1),.93,.0002,.35);
  // in prima persona: stereo, piu' massa, pareti della trincea attorno
  const l=wet(wet(s,own[0],.30),op,.20),r2=wet(wet(s,own[1],.30),open[(i+1)%4],.20);save(k+'_p'+i,cut(l,0,a?1.0:2.3),.95,.0002,.4,cut(r2,0,a?1.0:2.3));
  if(i<4){const m=lp(hp(s,60),2600);save(k+'_m'+i,cut(wet(m,op,.62),0,a?1.0:2.2),.9,.0012,.5);
   const f=lp(hp(s,70),a?1050:880);save(k+'_f'+i,cut(wet(f,far[i%3],1.15),0,a?1.3:2.8),.88,.004,.8)}}}
 // scaramucce lontane: fucileria e raffiche dei settori vicini
 const sh=k=>lp(hp(shot(k,R()*5|0),80),rn(480,950));for(let i=0;i<8;i++){const L=[],d=rn(5,7.5);const base=rn(.35,.8);for(let j=0;j<rn(5,15);j++)L.push([sh(pick(['smle','gew','leb'])),base*rn(.25,.8),rn(0,d-1.2)]);
  if(i%2||R()<.4){const k=pick(['vic','max','hot']),ss=[0,1,2].map(()=>sh(k)),g=rn(.4,.75);let t=rn(.2,1.6);for(let b=0;b<1+R()*2.4;b++){for(let q=0,N=rn(6,26);q<N&&t<d-1;q++){L.push([ss[q%3],g*rn(.85,1),t]);t+=k==='hot'?.135:.125}t+=rn(.5,1.6)}}
  save('skirm'+i,wet(mix(L,d),far[i%3],1.1),.85,.05,1.6,null,4)}
}
// --- ESPLOSIONI per calibro: A campagna 75-77, B obici 105-150, C pesanti e bombarde
const bsrc=[...all('boom'),...all('gren')],bmid=all('boomm');
const debris=(t0,d,n,g,wetm)=>{const L=[];for(let i=0;i<n;i++){const u=R()**1.5;L.push([rate(pick(R()<.2?wood:R()<.6?dirt:step),rn(.6,1.5)),g*(1-u*.7)*rn(.25,1),t0+u*d])}let y=mix(L,t0+d+1);return wetm?lp(y,1500):y};
const blast=(sz,o={})=>{const w=!!o.wet,A=norm(rate(pick(bsrc),rn(.86,1.18)/(.72+sz*.30))),B=norm(rate(pick(bsrc.concat(bmid)),rn(.75,1.25)/(.75+sz*.35)));
 const front=env(hp(noise(.02),1200),.0001,.0022),body=env(bp(noise(1.6),60,rn(700,1700)/(.6+sz*.5)),.0012,rn(.07,.13)*(.6+sz*.9)),sub=thump(rn(88,125)/(.7+sz*.4),rn(30,42)/(.75+sz*.3),rn(.16,.26)*(.7+sz*.8),2.2);
 const rum=norm(lp(noise(3+sz*2),rn(90,170))).map((v,i)=>{const t=i/SR;return v*Math.exp(-t/(.5+sz*.6))*(.6+.4*Math.sin(t*rn(6,6.4)+sz))*Math.min(1,t/.03)});
 const tear=env(bp(noise(1.2),900,5200),.02,rn(.10,.28));
 let x=mix([[A,rn(.7,1)],[B,rn(.35,.7),rn(.004,.035)],[norm(front),w?.25:rn(.5,.9)],[norm(body),rn(.7,1)],[sub,rn(.8,1.1)],[rum,.32+sz*.16,.02],[norm(tear),w?.08:rn(.10,.28),rn(.01,.05)]],3.2+sz*1.4);
 x=drive(w?lp(x,2400):x,2.6);x=mix([[x,1],[norm(debris(rn(.35,.7),1.6+sz,18+sz*16|0,1,w)),w?.34:.24]],4+sz*1.6);return x};
if(on('boati')){const op=[0,1,2,3].map(()=>ir(2.4,4,4)),fa=[0,1,2,3].map(()=>ir(4.2,1,6,.35));
 for(const[k,sz,n]of[['bma',.45,7],['bmb',.95,8],['bmc',1.7,7]])for(let i=0;i<n;i++){const s=blast(sz*rn(.88,1.14),{wet:i%4===3});save(k+'_n'+i,cut(wet(s,op[i%4],.24),0,3.4+sz*1.5),.96,.0003,1.2);
  if(i<6){const s2=blast(sz*rn(.85,1.2),{wet:i%3===2}),m=lp(s2,rn(900,1700)/(.75+sz*.3));save(k+'_m'+i,cut(wet(m,op[(i+2)%4],.55),0,3.6+sz*1.5),.93,.004,1.5);const f=lp(blast(sz*rn(.85,1.2)),rn(210,430)/(.8+sz*.25));save(k+'_f'+i,cut(wet(f,fa[i%4],1.2),0,4.6+sz*1.6),.92,.02,2.2,null,4)}}
 // shrapnel in aria: schianto secco e sibilo delle pallette
 for(let i=0;i<6;i++){const s=drive(mix([[norm(rate(pick(bsrc),rn(1.35,1.75))),.8],[norm(env(hp(noise(.05),1800),.0001,.005)),.9],[thump(150,70,.08,.4),.6]],1.4),2.2);const L=[[s,1]];for(let j=0;j<16;j++){const f=rn(1700,4300),d=rn(.12,.35),z=len(d);let p=0;for(let q=0;q<z.length;q++){const u=q/z.length;p+=TAU*f*(1-.35*u)/SR;z[q]=(Math.sin(p)*.5+(R()*2-1)*.5)*Math.sin(Math.PI*u)**2}L.push([z,rn(.03,.09),rn(.03,.5)])}save('airb'+i,cut(wet(mix(L,1.6),op[i%4],.3),0,3),.94,.0003,1)}
 // partenze lontane dei nostri cannoni e dei loro
 for(let i=0;i<10;i++){const s=drive(mix([[norm(lp(pick(bsrc),rn(260,700))),.7],[thump(rn(70,105),rn(36,50),rn(.09,.2),.9),1],...(R()<.4?[[thump(80,44,.12,.6),.6,rn(.16,.34)]]:[])],1.8),1.7);save('gunf'+i,cut(wet(lp(s,rn(420,900)),fa[i%4],.95),0,4.2),.9,.004,1.8,null,4)}
 // pezzi del gioco: 37 mm, cannone da carro, campagna da 75-77-18 libbre
 for(const[k,r,f0,f1,t,n]of[['c37',1.45,150,62,.07,4],['c57',1.18,118,50,.10,4],['c77',.95,96,38,.17,5]])for(let i=0;i<n;i++){const s=drive(mix([[norm(rate(pick(bsrc),r*rn(.95,1.05))),.8],[norm(env(hp(noise(.03),1500),.0001,.003)),.7],[norm(env(bp(noise(.6),90,900),.0008,t*.7)),.8],[thump(f0,f1,t,1),1]],2),2.6);save(k+'_n'+i,cut(wet(s,op[i%4],.34),0,3),.96,.0003,1);save(k+'_p'+i,cut(wet(s,op[i%4],.28),0,3),.96,.0003,1,cut(wet(s,op[(i+1)%4],.28),0,3));save(k+'_m'+i,cut(wet(lp(s,1500),op[(i+1)%4],.65),0,3.2),.92,.002,1.2);save(k+'_f'+i,cut(wet(lp(s,520),fa[i%4],1.1),0,4),.9,.006,1.8)}
 // deposito: cartucce che scoppiano nel fuoco, poi tutto insieme
 for(let i=0;i<4;i++){const L=[];for(let j=0;j<46;j++)L.push([norm(rate(pick(sm.concat(mg0)),rn(.9,1.9))),rn(.12,.7),2.6*R()**.7]);save('cook'+i,wet(mix(L,3),op[i%4],.3),.9,.02,.6)}
 for(let i=0;i<2;i++){const L=[[blast(2.6),1],[blast(1.9),.8,rn(.16,.3)],[blast(1.5),.65,rn(.5,.8)],[blast(1.1),.5,rn(1.1,1.5)],[blast(.7),.42,rn(1.8,2.3)],[debris(1.2,5,130,.32),1],[thump(58,19,1.3,4),1.2]];for(let j=0;j<40;j++)L.push([norm(rate(pick(sm),rn(.9,1.6))),rn(.03,.12),1.4+4*R()]);const x=drive(mix(L,9.5),2.4);save('mega'+i,cut(wet(x,fa[i],.3),0,12),.98,.0003,3.5,cut(wet(x,fa[i+2],.3),0,12));save('megam'+i,cut(wet(lp(x,900),fa[i],.7),0,12),.96,.004,3.5)}
}
// --- PROIETTILI IN ARRIVO. Il suono vero e' aria strappata: rumore stretto attorno a una nota che scende, con tremolio
const res=(x,fq,q)=>{const y=new Float32Array(x.length);let l=0,b=0;for(let i=0;i<x.length;i++){const f=2*Math.sin(Math.PI*Math.min(.22,fq(i/x.length,i/SR)/SR)),h=x[i]-l-b/q;b+=f*h;l+=f*b;y[i]=b}return y};
const walk=(d,sp,am)=>{const n=Math.ceil(d*sp)+3,p=[...Array(n)].map(()=>rn(-1,1));return t=>{const u=t*sp,i=u|0,f=u-i,s=f*f*(3-2*f);return am*(p[i]*(1-s)+(p[i+1]||0)*s)}};
const arrive=(d,f0,f1,q,o={})=>{const w1=walk(d,7,.035),w2=walk(d,23,.35),n=noise(d),fq=(u,t)=>f0*(f1/f0)**(u**1.35)*(1+w1(t));let a=norm(res(res(n,fq,q),fq,q*.6)),h=norm(res(noise(d),(u,t)=>fq(u,t)*2.02,q*.8)),br=norm(bp(noise(d),o.lo||250,o.hi||3200));const y=len(d);let ph=0;for(let i=0;i<y.length;i++){const u=i/y.length,t=i/SR,am=1+w2(t);const e=(.05+.95*u**(o.pw||2.4))*Math.min(1,i/(.06*SR));ph+=TAU*fq(u,t)/SR;let v=a[i]*(o.tone??.62)*am+h[i]*.16*am+br[i]*(o.br??.38)*(.35+.65*u*u)+Math.sin(ph+1.4*Math.sin(TAU*5.3*t))*(o.sin??.10);if(o.fl){const c=o.fl[0]+(o.fl[1]-o.fl[0])*u;v*=.35+.65*Math.abs(Math.sin(Math.PI*c*t+Math.sin(t*3)))}y[i]=v*e}
 return drive(y,1.5)};
if(on('fischi')){const op=ir(1.2,4,2);
 // campagna: piu' veloce del suono, si sente solo uno strappo un istante prima
 for(let i=0;i<5;i++){const d=rn(.40,.62);save('inca'+i,arrive(d,rn(3000,3900),rn(1300,1700),7,{br:.75,lo:900,hi:7000,tone:.45,sin:.03,pw:3.2}),.88,.02,.004)}
 for(let i=0;i<6;i++)save('incb'+i,mix([[wet(arrive(rn(2.3,2.9),rn(1500,2150),rn(430,640),rn(14,24),{sin:rn(.05,.16)}),op,.10,true),1]],2.9).slice(0,2.5*SR|0),.9,.12,.004);
 // pesanti: treno merci, rombo largo che trema
 for(let i=0;i<5;i++){const d=rn(3.0,3.5),a=arrive(d,rn(760,980),rn(190,270),rn(5,8),{br:.7,lo:90,hi:1300,tone:.7,sin:.05,pw:2.0}),b=norm(lp(noise(d),190)),w=walk(d,11,.5);save('incc'+i,mix([[a,.8],[b.map((v,k)=>v*(k/b.length)**1.7*(1+w(k/SR))),.55]],d),.93,.25,.004)}
 // bombarda: la bomba si capovolge in aria, il fischio pulsa
 for(let i=0;i<4;i++)save('incm'+i,arrive(rn(2.0,2.5),rn(620,820),rn(300,390),rn(8,13),{fl:[rn(4,5.5),rn(7,10)],br:.45,lo:200,hi:1800,sin:.05,pw:1.6}),.88,.2,.004);
 // passaggi alti: si avvicinano, scavalcano, si perdono dietro
 for(let i=0;i<7;i++){const d=rn(3.2,4.6),big=i%2,f=big?rn(330,470):rn(700,1050),w=walk(d,6,.04),n=norm(res(res(noise(d),(u,t)=>f*(1.22-.44/(1+Math.exp(-(u-.5)*11)))*(1+w(t)),big?6:13),(u,t)=>f*(1.22-.44/(1+Math.exp(-(u-.5)*11))),big?5:9)),b=norm(lp(noise(d),big?500:1500)),w2=walk(d,big?9:16,.35);save('over'+i,n.map((v,k)=>{const u=k/n.length;return(v*.75+b[k]*.35)*Math.exp(-(((u-.5)/.21)**2))*(1+w2(k/SR))}),.85,.3,.5)}
}
// --- METALLO, MOTORI, TELEFONO
const modal=(f,d,n,br)=>{const y=len(d);for(let k=0;k<n;k++){const q=f*(1+k*rn(.55,.95)+R()*.3),a=rn(.3,1)/(1+k*.35),t=d*rn(.12,.4)/(1+k*.25),p=R()*6;for(let i=0;i<y.length;i++)y[i]+=Math.sin(TAU*q*i/SR+p)*a*Math.exp(-i/SR/t)}return mix([[norm(y),.7],[norm(env(hp(noise(.06),br),.0002,.008)),.7]],d)};
if(on('metallo')){for(let i=0;i<7;i++)save('clang'+i,modal(rn(260,620),rn(.7,1.3),9,2200),.85,.0003,.25);for(let i=0;i<4;i++)save('bong'+i,mix([[modal(rn(95,170),1.8,10,900),1],[thump(110,48,.16,.8),.8]],1.8),.92,.0003,.5);
 const loop=(n,x,f=.5,g=.85)=>{const k=f*SR|0,y=x.slice(0,x.length-k);for(let i=0;i<k;i++){const u=i/k;y[i]=x[i]*Math.sqrt(u)+x[x.length-k+i]*Math.sqrt(1-u)}save(n,y,g,0,.00003);fs.writeFileSync(D+n+'.ogg.import','[remap]\n\nimporter="oggvorbisstr"\ntype="AudioStreamOggVorbis"\n\n[params]\n\nloop=true\nloop_offset=0\nbpm=0\nbeat_count=0\nbar_beats=4\n')};
 // sei cilindri lenti: scoppi irregolari, valvole, lamiera che vibra
 {const d=5.5,L=[],pf=[1,.82,.93,.76,1,.86].map((g,k)=>[norm(mix([[thump(74+k*5,40,.022,.09),1],[norm(env(bp(noise(.09),120,1500),.001,.013)),.55]],.09)),g]);let t=0,k=0;while(t<d-.1){const[p,g]=pf[k++%6];L.push([p,g*rn(.85,1.1),t]);t+=1/49*rn(.965,1.035)}const x=mix(L,d);loop('eng',mix([[norm(x),1],[norm(bp(noise(d),300,2600)).map((v,i)=>v*(.6+.4*Math.sin(TAU*24.5*i/SR))),.16],[norm(lp(noise(d),90)),.3]],d))}
 {const d=5,L=[];let t=0;while(t<d-.4){L.push([modal(rn(380,900),.22,5,2600),rn(.35,.9),t]);if(R()<.35)L.push([modal(rn(1400,2300),.35,3,4000),rn(.04,.12),t+rn(.02,.09)]);t+=rn(.105,.15)}loop('trk',mix([[mix(L,d),1],[norm(bp(noise(d),200,1600)),.16]],d))}
 {const y=len(1.7);for(let i=0;i<y.length;i++){const t=i/SR,r=t%.062,e=t<1.15?Math.exp(-r/.05):Math.exp(-(t-1.15)/.16);y[i]=e*(Math.sin(TAU*2210*t)*.6+Math.sin(TAU*2790*t)*.4+Math.sin(TAU*5120*t)*.15)}save('phone0',y,.5,.002,.2)}
}
let k=0;await Promise.all([...Array(8)].map(async()=>{while(k<jobs.length)await jobs[k++]()}));console.log(jobs.length,'suoni nuovi')
