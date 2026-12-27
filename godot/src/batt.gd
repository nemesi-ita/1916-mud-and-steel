extends RefCounted
# Squadra d'artiglieria, una per fazione. I colpi sono gli stessi che vede il comandante: qui stanno quelli veri.
# Se nessun giocatore e' artigliere la batteria la serve il gioco e risponde alle chiamate; con un giocatore gli ordini
# arrivano a lui, che sceglie il proietto, punta con gli strumenti e tira la cordicella.
# PER IL MULTIPLAYER: "man" e' l'unico artigliere umano della fazione (null = squadra guidata dal gioco); shells, queue, single,
# az, el, k e ready sono tutto lo stato da trasmettere; il seme delle dispersioni va deciso dal server. Vedi MULTIPLAYER.md
const DIST:=3200.0 # distanza vera di una batteria del 1916 dalla prima linea; sul campo la vedi piu' vicina
const G9:=9.81
# per nazione: pezzo da campagna (shrapnel) e obice pesante (granata). V e' la velocita' con la carica usata a questa distanza
const PZ:={
	"uk":{"unit":"gradi","dist":"iarde","sight":"Cannocchiale panoramico No. 7","field":{"t":"q18","n":"18 libbre QF","V":372.0,"rl":4.0,"crew":6,"mx":.279},"how":{"t":"h6","n":"Obice da 6 pollici 26 cwt","V":190.0,"rl":13.0,"crew":10,"mx":.785}},
	"fr":{"unit":"mill","dist":"metri","sight":"Collimatore e livello","field":{"t":"m75","n":"75 Mle 1897","V":378.0,"rl":3.2,"crew":6,"mx":.314},"how":{"t":"c155","n":"155 C Mle 1915 Schneider","V":192.0,"rl":11.0,"crew":8,"mx":.733}},
	"de":{"unit":"strich","dist":"metri","sight":"Rundblickfernrohr","field":{"t":"fk","n":"7,7 cm FK 96 n.A.","V":365.0,"rl":3.8,"crew":5,"mx":.264},"how":{"t":"sfh13","n":"15 cm sFH 13","V":188.0,"rl":11.0,"crew":8,"mx":.785}}}
const SH:=[
	{"n":"Shrapnel a tempo","d":"scoppia in aria e scaglia pallette: uomini allo scoperto","p":"field"},
	{"n":"Granata a percussione","d":"spoletta istantanea: trincee e postazioni","p":"how"},
	{"n":"Granata a scoppio ritardato","d":"entra nel terreno e poi scoppia: ricoveri, bunker, carri","p":"how"}]
const ROLE:={"uk":["Capopezzo (No. 1)","Otturatore (No. 2)","Puntatore (No. 3)","Calcatoio (No. 4)","Coda (No. 5)"],"fr":["Chef de pièce","Tireur","Pointeur","Chargeur","Pourvoyeur"],"de":["Geschützführer","Verschlusswart","Richtkanonier","Ladekanonier","Munitionskanonier"]}
var g:Game
var tm:=0
var kit:="uk"
var P:Dictionary
var shells:=[0,0,0]
var man=null # giocatore artigliere
var queue:Array=[] # ordini ricevuti: {"x","z","k","n","who","t"}
var az:=0.0
var el:=.3
var k:=1
var single:=true
var ready:=0.0 # secondi al pezzo pronto
var bL:=0.0 # vento, usura della canna, temperatura delle polveri: errore costante che l'osservatore fa correggere
var bD:=0.0
var log:Array=[] # ultime voci al telefono
var last=null
var auto:=false # la squadra punta da sola sui dati dell'ordine
static func rnd(a:float,b:float)->float: return a+randf()*(b-a)
func _init(game:Game,team:int)->void:
	g=game
	tm=team
	var q:String=(g.sc.def if tm else g.sc.att).kit
	kit="de" if q.begins_with("de") else q
	P=PZ[kit]
	refill()
	bL=rnd(-55,55)
	bD=rnd(-16,16)
func refill()->void:
	# le quantita' di sempre: 5, 4 e 2 tiri per i tuoi, 3, 3 e 1 per loro
	shells=[50,36,6] if tm==0 else [30,27,3]
	queue.clear()
func pz(i:=-1)->Dictionary: return P[SH[k if i<0 else i].p]
# --- geometria del tiro
func org()->Vector2: return Vector2(0,DIST if tm==0 else -DIST)
func _axes()->Array:
	var f:=-org().normalized()
	return [f,Vector2(-f.y,f.x)]
func range_of(a:float,V:float)->float: return V*V*sin(2.0*a)/G9
func tof(a:float,V:float)->float: return 2.0*V*sin(a)/G9
func lay(x:float,z:float,i:int)->Array: # [direzione, alzo, distanza]
	var A:=_axes()
	var d:=Vector2(x,z)-org()
	var V:float=pz(i).V
	return [atan2(d.dot(A[1]),d.dot(A[0])),.5*asin(clampf(d.length()*G9/(V*V),0,1)),d.length()]
func impact(a:float,e:float,i:int,sp:=1.0)->Vector2:
	var A:=_axes()
	var V:float=pz(i).V
	var how:bool=SH[i].p=="how"
	var R:=range_of(e,V)+bL+randfn(0,1)*(13.0 if how else 15.0)*sp
	var D:=bD+randfn(0,1)*(4.5 if how else 4.0)*sp
	return org()+(A[0]*cos(a)+A[1]*sin(a))*R+A[1]*D
# --- scritture degli strumenti, ognuno con le sue unita'
func t_az(a:float)->String:
	match P.unit:
		"gradi":
			var m:=roundi(absf(rad_to_deg(a))*60.0)
			return "%d° %02d′ %s"%[m/60,m%60,"D" if a>=0 else "S"]
		"mill": return "%s %d mill."%["D" if a>=0 else "S",roundi(absf(a)*1000.0)]
	return "%d Strich"%roundi(3200+a/TAU*6400.0)
func t_el(a:float)->String:
	match P.unit:
		"gradi":
			var m:=roundi(rad_to_deg(a)*60.0)
			return "%d° %02d′"%[m/60,m%60]
		"mill": return "%d mill."%roundi(a*1000.0)
	return "%d Strich"%roundi(a/TAU*6400.0)
func t_d(d:float)->String: return "%d iarde"%(roundi(d/.9144/10.0)*10) if P.dist=="iarde" else "%d m"%(roundi(d/10.0)*10)
# --- ordini
func order(x:float,z:float,i:int,n:int,who:String)->void:
	queue.append({"x":x,"z":z,"k":i,"n":n,"who":who,"t":0.0,"fired":0})
	if queue.size()==1: _announce()
func _announce()->void:
	if queue.is_empty() or man==null: return
	var o:Dictionary=queue[0]
	k=o.k
	say("%s: %s sul quadrato %s, %d colpi"%[o.who,SH[o.k].n.to_lower(),Cmd._grid(o.x,o.z),o.n])
	g.snd.play("phone",null,.7)
func say(t:String)->void:
	log.append([t,g.t])
	if log.size()>5: log.pop_front()
# --- fuoco
func fire()->bool:
	if ready>0 or shells[k]<=0: return false
	var p:=pz()
	if el>p.mx+.001 or el<.02: return false
	var n:=1 if single else mini(4,shells[k])
	ready=p.rl
	for i in n:
		_send(k,az+(randfn(0,.0008) if i else 0.0),el,i*rnd(.35,.8))
	if not queue.is_empty():
		var o:Dictionary=queue[0]
		if o.k==k: o.fired+=n
		o.t=0.0
	return true
func _send(i:int,a:float,e:float,dl:float)->void:
	if shells[i]<=0: return
	if not (man!=null and g.ui.ammo): shells[i]-=1
	var V:float=pz(i).V
	var q:=impact(a,e,i)
	var b:Dictionary=Art.GUN[["field","how","heavy"][i]].duplicate()
	b.side=tm
	b.k=["field","how","heavy"][i]
	b.brg=0.0
	var A:=_axes()
	g.art.coda.append({"t":tof(e,V)+dl,"b":b,"x":q.x,"z":q.y,"shr":1 if i==0 else 0,"ob":self if man!=null else null,"n":i})
# l'osservatore al periscopio o in trincea telefona dove e' caduto
func observed(x:float,z:float)->void:
	last=Vector2(x,z)
	if queue.is_empty():
		say("Osservatore: colpo sul quadrato %s"%Cmd._grid(x,z) if absf(x)<100 and absf(z)<200 else "Osservatore: colpo fuori dal settore")
		return
	var o:Dictionary=queue[0]
	var A:=_axes()
	var d:=Vector2(x-o.x,z-o.z)
	var l:=roundi(d.dot(A[0])/10.0)*10
	var s:=roundi(d.dot(A[1])/5.0)*5
	if absf(l)<=15 and absi(s)<=10: say("Osservatore: bersaglio centrato!")
	else: say("Osservatore: %s%s"%["buono in distanza" if absi(l)<=15 else ("%s %d m"%["lungo" if l>0 else "corto",absi(l)]),"" if absi(s)<=5 else ", %s %d m"%["destra" if s>0 else "sinistra",absi(s)]])
func update(dt:float)->void:
	ready=maxf(0,ready-dt)
	if queue.is_empty(): return
	var o:Dictionary=queue[0]
	o.t+=dt
	if man==null:
		# il giocatore ha lasciato il pezzo: la squadra prosegue da sola
		queue.pop_front()
		g.cm.auto(tm,o.x,o.z,o.k,o.n-o.fired,6.0)
		return
	if o.fired>=o.n or shells[o.k]<=0 and o.fired>0:
		say("%s: tiro eseguito"%o.who)
		queue.pop_front()
		_announce()
	elif o.t>95:
		say("%s: ordine annullato, troppo tardi"%o.who)
		queue.pop_front()
		_announce()
	elif o.t>45 and o.t-dt<=45: say("%s: sollecita il fuoco!"%o.who)
