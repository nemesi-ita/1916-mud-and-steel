// Ritocchi al generatore condiviso validi solo per Godot: trincee intatte all'inizio, oggetti appoggiati davvero, campo di tiro libero
export default [
[",steep=(x,z0,d=.5)",",steep=(x,z0,d=.5)"],
["||r()<.09)continue;planks",")continue;planks"],
["Math.max(this.h(bx0,bz0),top-.05)+.06+l*.17","this.h(bx0,bz0)+.055+l*.165"],
["ang+(r()-.5)*.25,(r()-.5)*.16,(r()-.5)*.12,.95+r()*.15]","ang+(r()-.5)*.18,(r()-.5)*.05,(r()-.5)*.05,.95+r()*.12]"],
// puntelli solo nei camminamenti, con le due testate posate sui cigli
["if(Math.round(arc/st)%(o.ct?9:15)===4&&r()<.8)struts.push([x,top+(o.ct?.10:.30),z,ang+Math.PI/2+(r()-.5)*.1,0,(r()-.5)*.05,[o.w,1,1]]);","if(o.ct&&Math.round(arc/st)%11===4&&r()<.7){const A=[x+nx*1.42,z+nz*1.42],B=[x-nx*1.42,z-nz*1.42],ha=this.h(...A),hb=this.h(...B);if(Math.abs(ha-hb)<.45&&Math.min(ha,hb)-fl>1.45){const a2=Math.atan2(-(A[1]-B[1]),A[0]-B[0]);struts.push([x,(ha+hb)/2+.05,z,a2,0,Math.atan2(ha-hb,2.84),[1.22,1,1]])}}"],
["if(o.cover&&o.cover(arc))logs.push([x,top+.13,z,","if(o.cover&&o.cover(arc))logs.push([x,Math.max(this.h(x+nx*1.3,z+nz*1.3),this.h(x-nx*1.3,z-nz*1.3))+.10,z,"],
// gli ambienti li costruisce Godot
["this.lampPos=[];for(const q of this.rooms){","this.lampPos=[];for(const q of[]){"],
["o.push([x,this.floor[z0](x)-1.56,tc(x,z0)-s*.78,r()*6.3])","o.push([x,this.h(x,tc(x,z0)-s*.92),tc(x,z0)-s*.92,r()*6.3])"],
["this.inst(fg,wood,frames,{dyn:false})","this.inst(fg,wood,frames,{kind:'frame'})"],["inner,{dyn:false,cast:false}","inner,{kind:'door',cast:false}"],
["wattle,{k:.8,","wattle,{kind:'wattle',k:.8,"],["iron,{k:.8,","iron,{kind:'iron',k:.8,"],["struts,{k:.9,","struts,{kind:'strut',k:.9,"],["logs,{k:.7,","logs,{kind:'log',k:.7,"],["ladders,{k:.8}","ladders,{kind:'ladder',k:.8}"],
// corridoi piu' larghi: linee da 2,1 a 2,5 metri, camminamenti da 1,8 a 2,1
["smooth(1.05,1.35,q)*smooth(3.8,1.7,q)","smooth(1.24,1.54,q)*smooth(3.9,1.9,q)"],
["smooth(1.16+e,.96+e,q)","smooth(1.36+e,1.14+e,q)"],
["let step=lo*smooth(.36,.44,sg)","let step=lo*smooth(.50,.58,sg)"],
["lo*smooth(.36,.44,-sg)","lo*smooth(.50,.58,-sg)"],
["lo*smooth(.40,.48,-sg)","lo*smooth(.54,.62,-sg)"],
["w=smooth(1.02,.74,d)","w=smooth(1.20,.92,d)"],
["smooth(.95,1.3,d)*smooth(3.3,1.6,d)","smooth(1.13,1.48,d)*smooth(3.3,1.75,d)"],
["dress(this.polys[k],{s,w:1,","dress(this.polys[k],{s,w:1.17,"],
["s:P[0][1]>0?-1:1,w:.78,ct:1,id:++id,bags:.5","s:P[0][1]>0?-1:1,w:.94,ct:1,id:++id,bags:.5"],
["s:P[0][1]>0?-1:1,w:.78,ct:1,id:++id,bags:.85","s:P[0][1]>0?-1:1,w:.94,ct:1,id:++id,bags:.85"],
["duck.push([x+nx*front*.7,this.h(x+nx*front*.7,z+nz*front*.7)+.035,z+nz*front*.7","duck.push([x+nx*front*.88,this.h(x+nx*front*.88,z+nz*front*.88)+.035,z+nz*front*.88"],
// scale appoggiate davvero: piede sul gradino, cima che sporge di poco dal ciglio; dove la parete non c'e' niente scala
["ladders.push([X,L-1.25,c+s*.86,s>0?Math.PI:0,-.17]);if(k===ZA)this.ladders.push([X,c+s*.86])","const lf=Math.max(this.h(X,c+s*.72),this.h(X,c+s*.95)),lg=Math.min(this.h(X-.35,c+s*1.75),this.h(X+.35,c+s*1.75)),dy=lg+.30-lf;if(dy>.95&&dy<2.6&&Math.abs(this.h(X-.35,c+s*1.75)-this.h(X+.35,c+s*1.75))<.35){const th=Math.atan2(.52,dy),sy=Math.hypot(.52,dy)/2.5;ladders.push([X,lf+.7*sy*Math.cos(th),c+s*(.78+.7*sy*Math.sin(th)),s>0?Math.PI:0,-th,0,[1,sy,1]]);if(k===ZA)this.ladders.push([X,c+s*.86])}"],
// niente porte finte: i ricoveri sono veri, qui resta solo l'elenco degli imbocchi
["frames.push([X,lev(X)-1.62,c-s*1.02,s>0?0:Math.PI]);inner.push([X,lev(X)-.9,c-s*1.02,s>0?0:Math.PI]);this.dug.push([X,c-s*.4,k])}}","}}for(const q of this.rooms)if(q.t)this.dug.push([q.x,q.zt,q.k]);"],
["run([[q.x,q.z-q.s*4.1],[q.x,q.z]],6)","run([[q.x,q.zt],[q.x,q.z]],6)"]];
