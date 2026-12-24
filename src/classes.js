// Tipi di soldato giocabili. y: anno di comparsa quando l'arma e' successiva al 1916
export const CLASSES={fante:{n:'Fanteria',d:'Fucile a ripetizione e baionetta. Preciso da lontano.',nades:3,v:1},assalto:{n:'Assaltatore',d:'Arma automatica o a pompa, sei granate. Fatto per i camminamenti.',nades:6,v:1.06},fiamme:{n:'Lanciafiamme',d:'Getto fino a 20 metri per 20 secondi in tutto. Lento, e il serbatoio può incendiarsi.',nades:1,v:.86}};
export const ARMS={shotgun:{n:'Fucile a pompa',m:'Winchester M1897',y:1917},smg:{n:'Mitraglietta',m:'MP 18/I',y:1918}};
const FL={de:'Kleinflammenwerfer',uk:'Lanciafiamme portatile',fr:'Lanciafiamme Schilt'};
export function weapon(sc,cls,arm){const a=sc.att;if(cls==='fiamme')return{id:'flame',name:FL[a.kit.startsWith('de')?'de':a.kit],mag:0,pool:0,cd:.1,kick:.1,rot:0,slide:.0,fuel:20};
  if(cls==='assalto')return arm==='smg'?{id:'smg',name:'MP 18/I',mag:32,pool:192,cd:.135,auto:1,rel:3.2,sp:.030,spA:.0075,snd:'smg',kick:.34,rot:0,slide:.0}:{id:'shotgun',name:'Winchester M1897',mag:6,pool:48,cd:.74,cyc:1,one:.55,sp:.034,spA:.029,snd:'buck',kick:1.7,rot:0,slide:.10,pump:1,bay:1};
  return{id:'rifle',gun:a.gun,name:a.rifle,mag:a.mag,pool:a.gun==='smle'?120:88,cd:a.gun==='smle'?1.05:1.35,cyc:1,sp:.022,spA:.0012,snd:'rifle',kick:1,rot:a.gun==='smle'?1.05:1.5,slide:.085,bay:1}}
