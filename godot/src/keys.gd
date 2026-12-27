class_name Keys
# Comandi associabili: "K" = tasto fisico, "M" = pulsante del mouse, salvati in user://1916.cfg
const ACT:=[["Movimento",[["fwd","Avanti","K87"],["back","Indietro","K83"],["left","Sinistra","K65"],["right","Destra","K68"],["run","Corri","K4194325"],["jump","Salta, scavalca","K32"],["crouch","Accovacciati, scivola","K67"],["prone","Sdraiati, tuffati","K90"],["leanl","Sporgiti a sinistra","K81"],["leanr","Sporgiti a destra","K84"]]],["Combattimento",[["fire","Spara, colpisci","M1"],["aim","Mira","M2"],["reload","Ricarica (tieni: conta i colpi)","K82"],["melee","Baionetta (di corsa: carica)","K70"],["knife","Coltello o fucile","K88"],["nade","Granata (tieni e rilascia)","K71"]]],["Altro",[["use","Usa, cura, taglia il filo","K69"],["heal","Fascia la ferita","K72"],["map","Carta: comandante, artigliere","K66"],["spot","Comandante: fuoco sul punto che guardi","K78"],["pezzo","Comandante: guarda il pezzo che spara","K86"],["mask","Maschera antigas","K77"],["give","Arrenditi (tieni premuto)","K4194326"],["look","Mostra l'obiettivo (tieni premuto)","K4194306"],["hud","Mostra o nascondi le scritte","K74"]]],["In fin di vita",[["endself","Sparati","K4194309"]]]]
const N:={"Space":"Spazio","Shift":"Maiusc","Ctrl":"Ctrl","Enter":"Invio","Backspace":"Cancella","CapsLock":"Bloc Maiusc","Up":"Freccia su","Down":"Freccia giù","Left":"Freccia sinistra","Right":"Freccia destra","Delete":"Canc","Insert":"Ins","Home":"Inizio","End":"Fine","PageUp":"Pag su","PageDown":"Pag giù"}
static var map:={}
static var sens:=1.0
static var cfg:=ConfigFile.new()
static func load_cfg()->void:
	cfg.load("user://1916.cfg")
	for a in all():
		map[a[0]]=cfg.get_value("tasti",a[0],a[2])
	sens=cfg.get_value("gioco","sens",1.0)
static func all()->Array:
	var o:=[]
	for g in ACT:
		o.append_array(g[1])
	return o
static func save()->void:
	for k in map:
		cfg.set_value("tasti",k,map[k])
	cfg.set_value("gioco","sens",sens)
	cfg.save("user://1916.cfg")
static func reset()->void:
	for a in all():
		map[a[0]]=a[2]
	sens=1.0
	save()
static func label(id:String)->String:
	for a in all():
		if a[0]==id:
			return a[1]
	return ""
static func code(e:InputEvent)->String:
	if e is InputEventKey:
		return "K%d"%e.physical_keycode
	if e is InputEventMouseButton:
		return "M%d"%e.button_index
	return ""
static func action(c:String)->String:
	for k in map:
		if map[k]==c:
			return k
	return ""
# se il tasto e' gia' occupato le due azioni si scambiano
static func bind(id:String,c:String)->String:
	var old:String=map[id]
	var o:=""
	for k in map:
		if k!=id and map[k]==c:
			o=k
	map[id]=c
	if o!="":
		map[o]=old
	save()
	return o
static func cname(c:String)->String:
	if c[0]=="M":
		var i:=int(c.substr(1))
		return {1:"Clic sinistro",2:"Clic destro",3:"Clic centrale",4:"Rotella su",5:"Rotella giù",8:"Mouse 4",9:"Mouse 5"}.get(i,"Mouse %d"%i)
	var k:=int(c.substr(1))
	var l:=DisplayServer.keyboard_get_keycode_from_physical(k)
	var s:=OS.get_keycode_string(l if l!=0 else k)
	return N.get(s,s)
static func key(id:String)->String:
	return cname(map[id])
