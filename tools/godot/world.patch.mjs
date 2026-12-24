// Ritocchi al generatore condiviso validi solo per Godot: trincee intatte all'inizio, oggetti appoggiati davvero, campo di tiro libero
export default [
["||r()<.09)continue;planks",")continue;planks"],
["Math.max(this.h(bx0,bz0),top-.05)+.06+l*.17","this.h(bx0,bz0)+.055+l*.165"],
["ang+(r()-.5)*.25,(r()-.5)*.16,(r()-.5)*.12,.95+r()*.15]","ang+(r()-.5)*.18,(r()-.5)*.05,(r()-.5)*.05,.95+r()*.12]"],
// puntelli solo nei camminamenti, con le due testate posate sui cigli
["if(Math.round(arc/st)%(o.ct?9:15)===4&&r()<.8)struts.push([x,top+(o.ct?.10:.30),z,ang+Math.PI/2+(r()-.5)*.1,0,(r()-.5)*.05,[o.w,1,1]]);","if(o.ct&&Math.round(arc/st)%11===4&&r()<.7){const A=[x+nx*1.22,z+nz*1.22],B=[x-nx*1.22,z-nz*1.22],ha=this.h(...A),hb=this.h(...B);if(Math.abs(ha-hb)<.45&&Math.min(ha,hb)-fl>1.45){const a2=Math.atan2(-(A[1]-B[1]),A[0]-B[0]);struts.push([x,(ha+hb)/2+.05,z,a2,0,Math.atan2(ha-hb,2.44),[1.06,1,1]])}}"],
["if(o.cover&&o.cover(arc))logs.push([x,top+.13,z,","if(o.cover&&o.cover(arc))logs.push([x,Math.max(this.h(x+nx*1.05,z+nz*1.05),this.h(x-nx*1.05,z-nz*1.05))+.10,z,"],
// gli ambienti li costruisce Godot
["this.lampPos=[];for(const q of this.rooms){","this.lampPos=[];for(const q of[]){"],
["o.push([x,this.floor[z0](x)-1.56,tc(x,z0)-s*.78,r()*6.3])","o.push([x,this.h(x,tc(x,z0)-s*.74),tc(x,z0)-s*.74,r()*6.3])"],
["frames.push([X,lev(X)-1.62,","frames.push([X,this.h(X,c-s*.8),"],
["this.inst(fg,wood,frames,{dyn:false})","this.inst(fg,wood,frames,{kind:'frame'})"],["inner,{dyn:false,cast:false}","inner,{kind:'door',cast:false}"],
["wattle,{k:.8,","wattle,{kind:'wattle',k:.8,"],["iron,{k:.8,","iron,{kind:'iron',k:.8,"],["struts,{k:.9,","struts,{kind:'strut',k:.9,"],["logs,{k:.7,","logs,{kind:'log',k:.7,"],["ladders,{k:.8}","ladders,{kind:'ladder',k:.8}"]];
