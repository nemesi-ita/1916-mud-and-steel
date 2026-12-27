// Suoni dell'acqua, sintetizzati: "acqua" = colpo o sasso nella pozza, "tonfo" = un corpo che ci cade dentro.
// Schiocco d'ingresso, corona di schizzi (rumore filtrato) e bolle d'aria che risuonano (seno che sale mentre si spegne)
import {spawn} from 'child_process';const SR=44100,O='godot/sfx/';
let sd=7;const R=()=>{sd|=0;sd=sd+0x6D2B79F5|0;let t=Math.imul(sd^sd>>>15,1|sd);t=t+Math.imul(t^t>>>7,61|t)^t;return((t^t>>>14)>>>0)/4294967296},rnd=(a,b)=>a+R()*(b-a);
const save=(n,x,g)=>new Promise(r=>{let m=0;for(const v of x)m=Math.max(m,Math.abs(v));const y=Float32Array.from(x,(v,i)=>Math.tanh(v/m*1.1)*g*Math.min(1,i/40,(x.length-i)/2500));const p=spawn('ffmpeg',['-v','error','-y','-f','f32le','-ar',SR,'-ac','1','-i','-','-c:a','libvorbis','-q:a','5',O+n+'.ogg']);p.stdin.end(Buffer.from(y.buffer));p.on('close',r)});
const band=(x,lo,hi)=>{const a=1-Math.exp(-2*Math.PI*hi/SR),b=1-Math.exp(-2*Math.PI*lo/SR);let l=0,h=0;return x.map(v=>{l+=a*(v-l);h+=b*(l-h);return l-h})};
const noise=(n,env)=>Float32Array.from({length:n},(_,i)=>(R()*2-1)*env(i/SR));
const add=(y,x,t,g)=>{const o=t*SR|0;for(let i=0;i<x.length&&o+i<y.length;i++)y[o+i]+=x[i]*g};
const bolla=(f,d)=>Float32Array.from({length:d*4*SR|0},(_,i)=>{const t=i/SR;return Math.sin(2*Math.PI*(f*t+f*.9*t*t/d*.25))*Math.exp(-t/d)*Math.min(1,t*900)});
const J=[];
for(let k=0;k<5;k++){const y=new Float32Array(.75*SR|0);add(y,band(noise(.05*SR,t=>Math.exp(-t*140)),900,7000),0,1.6);add(y,band(noise(.4*SR,t=>Math.min(1,t*60)*Math.exp(-t*rnd(11,13))),500,5200),.008,1.0);for(let i=0;i<9;i++)add(y,bolla(rnd(420,1500),rnd(.018,.05)),.03+R()*.28,rnd(.15,.5));for(let i=0;i<14;i++)add(y,band(noise(.02*SR,t=>Math.exp(-t*300)),1500,8000),.16+R()*.45,rnd(.1,.35));J.push(save('acqua'+k,y,.8))}
for(let k=0;k<4;k++){const y=new Float32Array(1.5*SR|0);add(y,Float32Array.from({length:.3*SR|0},(_,i)=>{const t=i/SR;return Math.sin(2*Math.PI*(95*t-110*t*t))*Math.exp(-t*16)}),0,1.1);add(y,band(noise(.9*SR,t=>Math.min(1,t*30)*Math.exp(-t*5.2)),220,3600),.01,1.3);for(let i=0;i<26;i++)add(y,bolla(rnd(170,780),rnd(.03,.09)),.06+R()*.75,rnd(.12,.45));for(let i=0;i<30;i++)add(y,band(noise(.025*SR,t=>Math.exp(-t*240)),1000,7000),.25+R()*.9,rnd(.08,.3));J.push(save('tonfo'+k,y,.85))}
await Promise.all(J);console.log('fatti',J.length);
