// Comandi associabili: ogni azione ha un tasto o un pulsante del mouse, salvati nel browser
export const ACTIONS=[
 ['Movimento',[['fwd','Avanti','KeyW'],['back','Indietro','KeyS'],['left','Sinistra','KeyA'],['right','Destra','KeyD'],['run','Corri','ShiftLeft'],['jump','Scavalca, arrampicati','Space'],['crouch','Accovacciati','KeyC'],['prone','Sdraiati, rialzati','KeyZ']]],
 ['Combattimento',[['fire','Spara, colpisci','Mouse0'],['aim','Mira','Mouse2'],['reload','Ricarica','KeyR'],['melee','Baionetta','KeyF'],['knife','Coltello o fucile','KeyX'],['nade','Granata (tieni e rilascia)','KeyG']]],
 ['Altro',[['use','Usa la mitragliatrice','KeyE'],['heal','Fascia la ferita','KeyH']]]];
const ALL=ACTIONS.flatMap(g=>g[1]),DEF=Object.fromEntries(ALL.map(a=>[a[0],a[2]]));
export let map={...DEF},sens=1;let lay=null;
try{const s=JSON.parse(localStorage.keys1916||'{}');for(const k in DEF)if(typeof s[k]==='string')map[k]=s[k];sens=Math.min(3,Math.max(.2,+localStorage.sens1916||1))}catch{}
const save=()=>{try{localStorage.keys1916=JSON.stringify(map);localStorage.sens1916=sens}catch{}};
export const setSens=v=>{sens=v;save()},reset=()=>{map={...DEF};sens=1;save()};
export const label=id=>ALL.find(a=>a[0]===id)?.[1];
// se il tasto e' gia' occupato le due azioni si scambiano: nessun comando resta senza tasto
export function bind(id,code){const o=Object.keys(map).find(k=>k!==id&&map[k]===code);const old=map[id];map[id]=code;if(o)map[o]=old;save();return o||null}
export const action=code=>{for(const k in map)if(map[k]===code)return k;return null};
navigator.keyboard?.getLayoutMap?.().then(m=>lay=m).catch(()=>{});
const N={Space:'Spazio',ShiftLeft:'Maiusc sinistro',ShiftRight:'Maiusc destro',ControlLeft:'Ctrl sinistro',ControlRight:'Ctrl destro',AltLeft:'Alt',AltRight:'Alt Gr',Tab:'Tab',Enter:'Invio',Backspace:'Cancella',CapsLock:'Bloc Maiusc',ArrowUp:'Freccia su',ArrowDown:'Freccia giù',ArrowLeft:'Freccia sinistra',ArrowRight:'Freccia destra',Mouse0:'Clic sinistro',Mouse1:'Clic centrale',Mouse2:'Clic destro',Mouse3:'Mouse 4',Mouse4:'Mouse 5',WheelUp:'Rotella su',WheelDown:'Rotella giù',Delete:'Canc',Insert:'Ins',Home:'Inizio',End:'Fine',PageUp:'Pag su',PageDown:'Pag giù'};
export const name=code=>N[code]||(lay?.get(code)||'').toUpperCase()||(/^Key/.test(code)?code.slice(3):/^Digit/.test(code)?code.slice(5):/^Numpad/.test(code)?'Tast. num. '+code.slice(6):code);
export const key=id=>name(map[id]);
