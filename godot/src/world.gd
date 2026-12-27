class_name World extends Node3D
# Campo di battaglia: rilievo reale, trincee, percorsi, oggetti distruttibili, macchie permanenti
const W:=200.0
const D:=400.0
const CELL:=.25
const GX:=801
const GZ:=1601
const TILE:=10.0
var J:Dictionary
var sc:Dictionary
var H:PackedFloat32Array
var H0:PackedFloat32Array
var mask:PackedByteArray
var nxt:PackedByteArray
var nodes:Array[Vector3]=[] # x, tipo, z
const Comando:=preload("res://src/comando.gd")
var hq:Array=[] # rifugi dei comandanti con l'osservatorio
var hq_map:ImageTexture=null
var wicks:Array=[] # fiammelle di candela, senza luce propria
var grid:={}
var ln:={}
var tr:={}
var fl:={}
var rooms:Array
var roofs:Array
var wires:Array
var lamps:Array[Vector3]=[]
var ladders:Array
var dug:Array
var mgx:Dictionary
var trees:Array
var img:Image
var hmap:ImageTexture
var dirty:=false
var noise:=FastNoiseLite.new()
var dyn:Array=[]
var broken:Array=[] # [tipo, trasformata]
var gaps:PackedVector4Array=[]
var gapn:=0
var wmat:ShaderMaterial
var gmat:Array[ShaderMaterial]=[]
var tmat:ShaderMaterial
var vp:SubViewport
var painter:Node2D
var tiles:={}
var body:StaticBody3D
var meshes:={}
var mats_kind:={}
var Q:Dictionary
var bodyb:PackedByteArray
static func rnd(a:float,b:float)->float: return a+randf()*(b-a)
func _slice(r:Array)->PackedByteArray: return bodyb.slice(int(r[0]),int(r[0]+r[1]))
# --- la fazione opposta: stesso campo, girato di mezzo giro. Le linee 1, 2 e 3 sono sempre quelle di chi gioca, il terreno
# e' quello vero visto dall'altra parte. Nel nome del campo la parola _r chiede il rovescio: verdun_fr_r, verdun_fr_r_1
var forti:Array=[-1,-3] # linee con i bunker delle mitragliatrici
static func base(id:String)->String: return id.replace("_r","")
const KIT:={"uk":{"name":"Mills No. 5","rifle":"Lee-Enfield SMLE Mk III","knife":"Pugnale da trincea","mag":10,"clip":5,"names":"uk","sleeve":"#5f553a","whistle":1,"shout":["Stand to!","Steady, boys!","Give ’em hell!"]},
	"fr":{"name":"Granata F1","rifle":"Lebel Mle 1886 M93","knife":"Pugnale da trincea Mle 1916","mag":8,"clip":1,"names":"fr","sleeve":"#6b7682","whistle":1,"shout":["En avant!","À la baïonnette!","Courage, les gars!"]},
	"de":{"name":"Stielhandgranate","rifle":"Gewehr 98","knife":"Nahkampfmesser","mag":5,"clip":5,"names":"de","sleeve":"#5a6052","whistle":1,"shout":["Vorwärts!","Los, los, los!","Handgranaten vor!"]}}
const ROV:={
	"somme_uk":{"side":"Impero tedesco","unit":"26ª Divisione di riserva","place":"Thiepval, prima linea sotto la Schwaben Redoubt","brief":["Sette giorni e sette notti di bombardamento, chiusi nei ricoveri scavati nel gesso. Acqua e pane arrivano a stento.","Quando il tiro si allunga bisogna essere al parapetto prima di loro: è questione di secondi.","Difendete la prima linea. Se cade, c’è la seconda."],
		"after":["A Thiepval l’assalto britannico fu fermato quasi ovunque davanti ai reticolati. La Schwaben Redoubt, presa al mattino dagli irlandesi della 36ª Divisione, tornò tedesca in serata.","Quel giorno i britannici persero 57.470 uomini, 19.240 dei quali morti."],
		"persa":"Qui gli irlandesi hanno sfondato e tengono la linea. Nella realtà la 36ª Divisione prese la Schwaben Redoubt, ma isolata e senza munizioni la perse la sera stessa."},
	"somme_de":{"side":"Impero britannico","unit":"36ª Divisione (Ulster)","place":"Schwaben Redoubt, presa questa mattina","brief":["Siete nella ridotta dal mattino. Le divisioni ai lati non sono passate: sparano da tre parti.","Bombe a mano e acqua sono quasi finite, e la terra di nessuno alle vostre spalle è battuta dalle mitragliatrici.","Tenete la trincea fino a notte."],
		"after":["Nella realtà la linea non tenne: dopo il tramonto i contrattacchi tedeschi ricacciarono la 36ª Divisione dalla Schwaben Redoubt.","I britannici la ripresero soltanto in ottobre, dopo tre mesi e mezzo di assalti."],
		"persa":"La ridotta è di nuovo tedesca. Andò così anche nella realtà: la sera del 1° luglio i superstiti dell’Ulster dovettero ripiegare."},
	"verdun_de":{"side":"Repubblica francese","unit":"56° e 59° battaglione cacciatori a piedi","place":"Bosco di Caures (Bois des Caures)","brief":["Dalle sette del mattino oltre mille cannoni hanno battuto il bosco. Metà dei ricoveri è crollata sugli uomini.","Adesso il tiro si allunga, e fra i tronchi spezzati si muovono le pattuglie tedesche.","Il tenente colonnello Driant è con voi. Tenete la linea."],
		"after":["I cacciatori di Driant resistettero fino al giorno dopo, contro forze molto più numerose. Dei circa 1.200 uomini, un centinaio sfuggì alla morte o alla cattura. Driant fu ucciso il 22 febbraio.","La battaglia durò trecento giorni e costò circa 700.000 perdite tra morti, feriti e dispersi delle due parti."],
		"persa":"Il bosco è perduto. Andò così anche nella realtà: cadde il 22 febbraio, dopo due giorni di resistenza, e con lui cadde Driant."},
	"verdun_fr":{"side":"Impero tedesco","unit":"Fanteria della 5ª Armata","place":"Trincee sotto il forte di Douaumont","brief":["Da giorni l’artiglieria francese spiana le buche una per una. Nel fango non c’è più una vera trincea, solo crateri collegati fra loro.","La nebbia è così fitta che non si vede oltre i cento metri. Li sentirete prima di vederli.","Avete tre linee. Difendetele una alla volta."],
		"after":["Il 24 ottobre, nella realtà, la linea tedesca cedette in poche ore: le tre divisioni del generale Mangin ripresero il forte di Douaumont, perduto dai francesi in febbraio.","I resti di almeno 130.000 soldati non identificati, francesi e tedeschi, riposano mescolati nell’ossario di Douaumont."],
		"persa":"I francesi sono passati. Andò così anche nella realtà: quel pomeriggio il forte di Douaumont tornò in mano loro."}}
static func _rovescia_sc(s:Dictionary)->void:
	var a:Dictionary=s.def
	var b:Dictionary=s.att
	var k:Dictionary=KIT["de" if String(a.kit).begins_with("de") else a.kit]
	for e in k: if e!="shout": a[e]=k[e]
	s.att=a
	s.def=b
	s.shout=k.shout
	s.rov=true
	s.walk=0.0
	s.field.creep=0.0
	s.field.out=0.0
	s.look.sun=[-s.look.sun[0],s.look.sun[1],-s.look.sun[2]]
	for e in ROV[s.id]: s[e]=ROV[s.id][e]
# dati dello scenario, gia' dalla parte giusta
static func scheda(id:String)->Dictionary:
	var f:=FileAccess.open("res://data/%s.world"%base(id),FileAccess.READ)
	var hl:=f.get_32()
	f.get_32()
	var s:Dictionary=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8()).sc
	if base(id)!=id: _rovescia_sc(s)
	return s
static func _neg(a:PackedFloat32Array)->PackedFloat32Array:
	a.reverse()
	for i in a.size(): a[i]=-a[i]
	return a
# mezzo giro attorno all'asse verticale: x e z cambiano segno, le linee cambiano numero
func _gira()->void:
	_rovescia_sc(J.sc)
	forti=[1,3]
	H.reverse();H0.reverse();mask.reverse()
	for n in J.nodes:
		n[0]=-n[0];n[1]=-n[1]
		if absi(int(n[2]))<=3: n[2]=-n[2]
	for l in [J.rooms,J.roofs,J.get("nic",[]),J.signs]:
		for r in l:
			for k in ["x","z","z0","z2","zt","s","k"]: if r.has(k): r[k]=-r[k]
	for l in [J.stains,J.wires,J.dug,J.pools,J.trees,J.ladders]:
		for r in l: r[0]=-r[0];r[1]=-r[1]
	for r in J.stains: r[3]+=PI
	for r in J.dug: r[2]=-r[2]
	for r in J.lamps: r[0]=-r[0];r[2]=-r[2]
	for r in J.get("lanes",[]): r[0]=-r[0];r[2]=-r[2];r[3]=-r[3]
	for m in J.get("mounds",[]): m.p[0]=-m.p[0];m.p[2]=-m.p[2]
	for n in ["mgx","hqx"]:
		var o:={}
		for k in J.get(n,{}):
			var v=J[n][k]
			o[str(-int(k))]=v.map(func(x):return -x) if v is Array else -v
		J[n]=o
func _girt(b:PackedFloat32Array)->PackedFloat32Array:
	# righe x e z della matrice cambiate di segno
	for i in range(0,b.size(),12):
		for j in 4:
			b[i+j]=-b[i+j]
			b[i+8+j]=-b[i+8+j]
	return b
# le scale della nuova prima linea si riconoscono fra gli oggetti posati
func _scale()->void:
	ladders=[]
	for i in J.inst:
		if i.kind!="ladder": continue
		var b:=_girt(_slice(i.x).to_float32_array())
		for k in i.n:
			var x:=b[k*12+3]
			if absf(b[k*12+11]-tc(x,1)+.8)<1.0: ladders.append([x,tc(x,1)-.86])
	var x:=-84.0
	while x<=84.0:
		if not steep(x,1,.6) and not ladders.any(func(l):return absf(l[0]-x)<7.0) and not mgx.get(1,[]).any(func(m):return absf(m-x)<3.5): ladders.append([x,tc(x,1)-.86])
		x+=2.0
func load_world(id:String,q:Dictionary)->void:
	Q=q;var ro:=base(id)!=id;var f:=FileAccess.open("res://data/%s.world"%base(id),FileAccess.READ);var hl:=f.get_32();var bl:=f.get_32();J=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8());bodyb=f.get_buffer(f.get_length()-f.get_position()).decompress(bl,FileAccess.COMPRESSION_ZSTD)
	sc=J.sc;H=_slice(J.H).to_float32_array();H0=_slice(J.H0).to_float32_array();mask=_slice(J.mask);nxt=_slice(J.nx)
	if ro: _gira();sc=J.sc
	noise.frequency=.9;noise.seed=7
	for n in J.nodes: nodes.append(Vector3(n[0],n[2],n[1]))
	for i in nodes.size():
		var k:=Vector2i(floori(nodes[i].x/4),floori(nodes[i].z/4))
		if not grid.has(k): grid[k]=PackedInt32Array()
		grid[k].append(i)
	for k in J.line: var o:Dictionary=J.line[k];ln[int(k)]=_slice(o.l).to_float32_array();tr[int(k)]=_slice(o.t).to_float32_array();fl[int(k)]=_slice(o.f).to_float32_array()
	if ro:
		var a:=ln;var b:=tr;var c:=fl
		ln={};tr={};fl={}
		for k in a:
			ln[-k]=_neg(a[k]);tr[-k]=_neg(b[k]);var u:PackedFloat32Array=c[k];u.reverse();fl[-k]=u
	rooms=J.rooms;roofs=J.roofs;wires=J.wires;ladders=J.ladders;dug=J.dug;trees=J.trees;for l in J.lamps: lamps.append(Vector3(l[0],l[1],l[2]))
	for k in J.mgx: mgx[int(k)]=J.mgx[k]
	if ro: _scale()
	_bars();Comando.dig(self);_splat();_terrain();_props();Comando.clear(self);_wlev();_revet();_clods();_wire();_dress();seat_bags();_sgombera();_far();if sc.ground.grass>0: _pits()
	if Q.grass>0 and sc.ground.grass>0: _grass()
	for m in dyn: _segna(m) # reticolo degli oggetti pronto prima della prima esplosione
	body=StaticBody3D.new();body.collision_layer=1;body.collision_mask=0;add_child(body);bodyb=PackedByteArray()
func _samp(a:PackedFloat32Array,x:float)->float: var u:=clampf((x+100.0)*5.0,0,999.99);var i:=int(u);return a[i]+(a[i+1]-a[i])*(u-i)
func line(x:float,k:int)->float: return _samp(ln[k],x)
func tc(x:float,k:int)->float: return _samp(tr[k],x)
func floor_y(x:float,k:int)->float: return _samp(fl[k],x)
func steep(x:float,k:int,d:=.5)->bool: return absf(tc(x+d,k)-line(x+d,k)-tc(x-d,k)+line(x-d,k))>.12
func h(x:float,z:float)->float:
	if x>100.0 or x<-100.0 or z>200.0 or z<-200.0: return hx(x,z)
	var u:=clampf((x+100.0)*4.0,0,799.99);var v:=clampf((z+200.0)*4.0,0,1599.99);var i:=int(u);var j:=int(v);u-=i;v-=j;var o:=j*GX+i
	return (H[o]*(1.0-u)+H[o+1]*u)*(1.0-v)+(H[o+GX]*(1.0-u)+H[o+GX+1]*u)*v
# suolo su cui poggiano i corpi: con la quota y sa distinguere chi sta sul tetto di un ricovero da chi sta dentro
func hs(x:float,z:float,y:=-1e9)->float:
	if y>-1e8 and rfi(x,z)>0:
		var g:=gy(x,z,y)
		if g>h(x,z)+.4: return g
	return h(x,z)+(.07 if in_trench(x,z)>0 else 0.0)
# suolo sotto un corpo. y e' la quota del bacino: decide una volta per tutte se l'uomo sta dentro o sopra il riparo.
# Chiederlo osso per osso tirava la testa sul tetto e lasciava il resto appeso al soffitto
func hb(x:float,z:float,y:float)->float:
	var a:=h(x,z)+(.07 if in_trench(x,z)>0 else 0.0)
	var i:=rfi(x,z)
	if i>0 and y>rfs[i-1].und-.05: a=maxf(a,rtop(i-1,x,z))
	for bl in blocks:
		var bb:AABB=bl.bb
		if x>bb.position.x and x<bb.end.x and z>bb.position.z and z<bb.end.z and y>bb.end.y-.12: a=maxf(a,bb.end.y+.05)
	return a
# soffitto sopra un corpo che sta dentro
func hc(x:float,z:float,y:float)->float:
	var i:=rfi(x,z)
	if i>0 and y<=rfs[i-1].und-.05: return rfs[i-1].und
	return 1e9
# --- tetti dei ricoveri: travi e terra di riporto reggono chi ci cammina e fermano colpi, granate e vista
var rmask:=PackedByteArray()
var rfs:Array=[] # x, z, mezza larghezza, mezza profondita', sotto, sopra, principale, resistenza, stanza
func rfi(x:float,z:float)->int:
	if rmask.is_empty(): return 0
	var i:=roundi((x+100.0)*4.0);var j:=roundi((z+200.0)*4.0);return 0 if i<0 or j<0 or i>=GX or j>=GZ else rmask[j*GX+i]
func rtop(i:int,x:float,z:float)->float:
	var r:Dictionary=rfs[i]
	if not r.main or r.has("flat"): return r.top
	var a:float=clampf((x-r.x)/r.hw,-1,1);var b:float=clampf((z-r.z)/r.hd,-1,1);var e:=1-pow(maxf(absf(a),absf(b)),4)
	return r.top+e*.55+(noise.get_noise_2d(a*3+r.hw*2,b*3)*.18 if e>.05 else 0.0)-.04
# quota a cui si ferma chi si trova all'altezza y: sul tetto o sul fondo
func gy(x:float,z:float,y:float)->float:
	var a:=h(x,z);var i:=rfi(x,z)
	if i==0: return a
	var t:=rtop(i-1,x,z)
	return maxf(a,t) if y>rfs[i-1].und-.45 or y>t-.75 else a
# soffitto sopra la testa di chi e' dentro, altrimenti lontanissimo
func cei(x:float,z:float,y:float)->float:
	var i:=rfi(x,z)
	if i==0: return 1e9
	var r:Dictionary=rfs[i-1]
	return r.und if y<=r.und-.45 and h(x,z)<r.und-.5 else 1e9
# spazio libero attorno a un punto, negativo dentro la terra o dentro un tetto
func clr(x:float,z:float,y:float)->float:
	var a:=y-h(x,z);var i:=rfi(x,z)
	if i==0: return a
	var u:float=rfs[i-1].und
	if y-a>=u: return a
	var t:=rtop(i-1,x,z)
	if y>=t: return y-t
	return -.05 if y>u else minf(a,u-y)
# --- chi sta sotto un tetto: +n dentro la camera del ricovero n, -n sulla scala o nella nicchia, 0 all'aperto
var rid:={} # numero -> stanza
func sotto(x:float,z:float,y:float)->int:
	var i:=rfi(x,z)
	if i==0: return 0
	var r:Dictionary=rfs[i-1]
	if r.get("gone",false) or y>r.und-.45: return 0
	var rm:Dictionary=r.room
	if not rm.has("n"): return 0
	var dx:=absf(x-rm.x)
	if rm.has("nicchia"): return -int(rm.n) if dx<rm.hw0+.05 and (z-rm.z0)*rm.s>-.5 else 0
	var u:float=(z-rm.z0)*rm.dr
	if u>rm.L-.05: return int(rm.n) if dx<=rm.w*.5+.05 and u<rm.L+rm.d+.1 else 0
	return -int(rm.n) if u>.05 and dx<.70 else 0
var sali:=false # il passo chiesto porta sul tetto: ci si sale, non ci si cade dentro
# in un ricovero si entra e si esce solo dalla porta: restituisce la posizione consentita per chi va da (x0,z0) a (x,z)
func porta(x0:float,z0:float,y:float,x:float,z:float)->Vector2:
	sali=false
	var a:=sotto(x0,z0,y)
	var i:=rfi(x,z)
	var to:=Vector2(x,z)
	if a!=0:
		var rm:Dictionary=rid[absi(a)]
		var dx:float=x-rm.x
		if rm.has("nicchia"):
			var v:float=(z-rm.z0)*rm.s
			if v<-.5: return to
			var hw:float=rm.hw0-.25
			return Vector2(rm.x+clampf(dx,-hw,hw),rm.z0+minf(v,.32)*rm.s)
		var u:float=(z-rm.z0)*rm.dr
		if u<=.05 and absf(dx)<.75: return to
		var c:=Vector2(clampf(dx,-rm.w*.5+.30,rm.w*.5-.30),clampf(u,rm.L+.28,rm.L+rm.d-.30))
		var s:=Vector2(clampf(dx,-.34,.34),clampf(u,-.6,rm.L+.35))
		var p:=Vector2(dx,u)
		var q:=c if c.distance_squared_to(p)<=s.distance_squared_to(p) else s
		return Vector2(rm.x+q.x,rm.z0+q.y*rm.dr)
	if i==0: return to
	var r:Dictionary=rfs[i-1]
	if r.get("gone",false) or y>r.und-.45 or not r.room.has("n"): return to
	var rm:Dictionary=r.room
	var dx:float=x-rm.x
	if rm.has("nicchia"):
		var v:float=(z-rm.z0)*rm.s
		if v<-.5 or absf(dx)<=rm.hw0-.25: return to
		if in_trench(x0,z0)==0: sali=true;return to
		return Vector2(rm.x+clampf(dx,-rm.hw0+.25,rm.hw0-.25),z0) if absf(dx)<rm.hw0+.1 else Vector2(x0,z0)
	var u:float=(z-rm.z0)*rm.dr
	if u<=.05: return to
	if in_trench(x0,z0)==0: sali=true;return to
	# davanti alla porta ma di lato: si scivola verso il vano
	if absf(dx)<=.36 and u<.9: return to
	if absf(dx)<1.35 and u<.9: return Vector2(rm.x+move_toward(x0-rm.x,0.0,.05),z0)
	# contro la parete si scivola lungo il lato libero, invece di restare a spingere
	for q in [Vector2(x,z0),Vector2(x0,z)]:
		if rfi(q.x,q.y)==0 and h(q.x,q.y)-y<.7: return q
	return Vector2(x0,z0)
# per dove passare quando la meta sta in un altro ambiente: prima la porta, poi il resto. null = strada libera
func varco(x0:float,z0:float,y0:float,a:int,x:float,z:float,su:=false):
	var b:=0 if su or rfi(x,z)==0 else sotto(x,z,h(x,z))
	if a==b or a!=0 and rid[absi(a)].has("nicchia") or a==0 and rid[absi(b)].has("nicchia"): return null
	if absi(a)==absi(b):
		var rm:Dictionary=rid[absi(a)]
		if absf(x0-rm.x)<.30: return Vector2(rm.x,z) if a<0 and (z0-rm.z0)*rm.dr<rm.L+.1 else null
		return Vector2(rm.x,rm.z0+(rm.L+.32)*rm.dr) if a>0 else Vector2(rm.x,z)
	if a!=0:
		var rm:Dictionary=rid[absi(a)]
		if a>0 and absf(x0-rm.x)>.30: return Vector2(rm.x,rm.z0+(rm.L+.32)*rm.dr)
		return Vector2(rm.x,rm.z0-.9*rm.dr)
	var rm:Dictionary=rid[absi(b)]
	if rm.has("nicchia"): return null
	var u:float=(z0-rm.z0)*rm.dr
	if absf(x0-rm.x)<.32 and u>-1.6 and u<.2 and y0<rm.f0+.9: return Vector2(rm.x,rm.z0+(rm.L+.6)*rm.dr)
	return Vector2(rm.x,rm.z0-.7*rm.dr)
func _num(r:Dictionary)->void:
	r.n=rid.size()+1
	rid[r.n]=r
	r.L=absf(r.z2-r.z0)
	r.dr=signf(r.z2-r.z0) if r.z2!=r.z0 else r.s
func _roof(x:float,z:float,hw:float,hd:float,und:float,top:float,main:bool,r:Dictionary)->void:
	if rmask.is_empty(): rmask.resize(GX*GZ)
	if rfs.size()>=254: return
	rfs.append({"x":x,"z":z,"hw":hw,"hd":hd,"und":und,"top":top,"main":main,"hp":(4.6 if r.f0-r.f>1.0 else 2.7) if main else 1.6,"room":r})
	for j in range(ceili((z-hd+200)*4),floori((z+hd+200)*4)+1): for i in range(ceili((x-hw+100)*4),floori((x+hw+100)*4)+1):
		var o:=j*GX+i;if o>=0 and o<rmask.size() and (main or rmask[o]==0): rmask[o]=rfs.size()
	if rbody==null:
		rbody=StaticBody3D.new();rbody.collision_layer=1;rbody.collision_mask=0;add_child(rbody)
	var c:=CollisionShape3D.new();var b:=BoxShape3D.new();var t:=top+(.42 if main else 0.0)
	b.size=Vector3(hw*2-(.3 if main else 0.0),t-und,hd*2-(.3 if main else 0.0));c.shape=b;c.position=Vector3(x,(t+und)*.5,z);rbody.add_child(c);rfs[-1].col=c
var rbody:StaticBody3D
# il tetto cede: spariscono solaio, terra di riporto e collisioni. Restituisce le travi da far cadere
func cave_in(i:int)->Array:
	var r:Dictionary=rfs[i].room;var out:=[]
	for q in rfs.size():
		if rfs[q].room!=r or rfs[q].get("gone",false): continue
		rfs[q].gone=true
		if is_instance_valid(rfs[q].col): rfs[q].col.queue_free()
		var f:Dictionary=rfs[q]
		for j in range(maxi(0,floori((f.z-f.hd+200)*4)),mini(GZ-1,ceili((f.z+f.hd+200)*4))+1): for k in range(maxi(0,floori((f.x-f.hw+100)*4)),mini(GX-1,ceili((f.x+f.hw+100)*4))+1): if rmask[j*GX+k]==q+1: rmask[j*GX+k]=0
	for t in r.get("tfs",[]): out.append(t)
	for n in r.get("nod",[]): if is_instance_valid(n): n.queue_free()
	tetti=tetti.filter(func(b):return absf(b.get_center().x-r.x)>3.2 or absf(b.get_center().z-r.z)>4.6)
	r.erase("tfs");r.gone=true;_sink(r,false)
	return out
# fuori dal campo: rilievo lontano, con lo spiazzo della batteria
var pad=null # [x, z, raggio, quota]
func hx(x:float,z:float)->float:
	if farh.is_empty(): return 0.0
	var u:=clampf((x+1280)/16,0,159.99);var v:=clampf((z+1280)/16,0,159.99);var i:=int(u);var j:=int(v);u-=i;v-=j
	var a:=lerpf(lerpf(farh[j*161+i],farh[j*161+i+1],u),lerpf(farh[(j+1)*161+i],farh[(j+1)*161+i+1],u),v)-1.1
	if pad!=null:
		var d:=Vector2(x-pad[0],z-pad[1]).length()
		if d<pad[2]: a=lerpf(pad[3]+noise.get_noise_2d(x*.35,z*.35)*.10,a,smoothstep(pad[2]*.72,pad[2],d))
	return a
func normal(x:float,z:float)->Vector3: return Vector3(h(x-.2,z)-h(x+.2,z),.4,h(x,z-.2)-h(x,z+.2)).normalized()
func in_trench(x:float,z:float)->int:
	var i:=roundi((x+100.0)*4.0);var j:=roundi((z+200.0)*4.0);return 0 if i<0 or j<0 or i>=GX or j>=GZ else mask[j*GX+i]
func roofed(x:float,z:float)->bool:
	for q in roofs: if absf(x-q.x)<q.w*.5 and absf(z-q.z)<q.d*.5: return true
	return false
func node(x:float,z:float)->int:
	var b:=-1;var m:=16.0;var kx:=floori(x/4);var kz:=floori(z/4)
	for a in range(-1,2): for c in range(-1,2):
		var l=grid.get(Vector2i(kx+a,kz+c));if l==null: continue
		for i:int in l: var n:=nodes[i];var d:=(n.x-x)*(n.x-x)+(n.z-z)*(n.z-z);if d<m: m=d;b=i
	return b
func step_to(a:int,b:int)->int: return -1 if a<0 or b<0 else nxt.decode_s16((a*nodes.size()+b)*2)
func walk(x:float,z:float,X:float,Z:float)->bool:
	var L:=Vector2(X-x,Z-z).length();var n:=ceili(L/.4);var y:=h(x,z)
	# le pareti dei ricoveri fermano quanto la terra. Se la meta e' dentro un ricovero pensa varco() a passare dalla porta
	var muri:=not rmask.is_empty() and rfi(X,Z)==0 and sotto(x,z,y)==0
	var px:=x;var pz:=z
	for i in range(1,n+1):
		var t:=float(i)/n;var qx:=x+(X-x)*t;var qz:=z+(Z-z)*t;var q:=h(qx,qz)
		if q-y>.75: return false
		if muri and rfi(qx,qz)!=0 and porta(px,pz,y,qx,qz)!=Vector2(qx,qz): return false
		y=q;px=qx;pz=qz
	return true
func wire_at(x:float,z:float):
	for w in wires:
		if absf(x-w[0])<w[2] and absf(z-w[1])<w[3]:
			for g in gaps: if Vector2(x-g.x,z-g.y).length()<g.z: return null
			return w
	return null
# visibilita' sopra il terreno: passo adattivo in base alla quota libera
var pools:Array=[] # [x, z, raggio] delle pozze
var hulls:Array=[] # carri: fermano la vista e i colpi
func los(a:Vector3,b:Vector3,skip=null)->bool:
	var d:=b-a;var L:=d.length();if L<.6: return true
	for t in hulls:
		if t!=skip:
			var r:Array=t.hit_ray(a,d/L,L)
			if not r.is_empty() and r[0]<L-3.6: return false
	if not blocks.is_empty() and box_ray(a,b)!=null: return false
	d/=L;var t:=.5;var rm:=not rmask.is_empty()
	while t<L-.4:
		var p:=a+d*t
		var k:=clampi(int((p.z+200.0)*4.0+.5),0,GZ-1)*GX+clampi(int((p.x+100.0)*4.0+.5),0,GX-1)
		var c:=p.y-H[k]
		if c<.9 or rm and rmask[k]!=0:
			c=clr(p.x,p.z,p.y);if c<0.0: return false
		t+=clampf(c*.7,.28 if L<60.0 else .5,2.2 if L<60.0 else 3.4)
	return true
# distanza a cui un raggio tocca il suolo, o -1
func ground_ray(o:Vector3,d:Vector3,mx:float,drop:=7.6e-6)->float:
	var g:=_terrain_ray(o,d,mx,drop);hitn=null;if blocks.is_empty(): return g
	var L:=g if g>0 else mx;var r=box_ray(o,o+d*L);if r!=null: return o.distance_to(r)
	hitn=null;return g
# il raggio salta con passi larghi finche' e' lontano dal suolo; vicino guarda bene, ma un tiro radente non fa piu' mille controlli
func _terrain_ray(o:Vector3,d:Vector3,mx:float,drop:float)->float:
	var t:=.4;var pt:=0.0;var rm:=not rmask.is_empty()
	while t<mx:
		var x:=o.x+d.x*t;var z:=o.z+d.z*t;if absf(x)>99.5 or absf(z)>199.5: return -1.0
		var y:=o.y+d.y*t-drop*t*t
		var k:=int((z+200.0)*4.0+.5)*GX+int((x+100.0)*4.0+.5)
		var c:=y-H[k]
		if c<.9 or rm and rmask[k]!=0:
			c=clr(x,z,y)
			if c<0.0:
				var a:=pt;var b:=t
				for i in 6: var m:=(a+b)*.5;if clr(o.x+d.x*m,o.z+d.z*m,o.y+d.y*m-drop*m*m)<0: b=m
				else: a=m
				return b
		pt=t;t+=clampf(c*.6,.3 if t<40.0 else (.5 if t<120.0 else .8),3.0+t*.02)
	return -1.0
# --- crateri
func dig(x:float,z:float,R:float,dp:float)->Rect2i:
	var E:=R*1.75;var i0:=maxi(0,floori((x-E+100)*4));var i1:=mini(GX-1,ceili((x+E+100)*4));var j0:=maxi(0,floori((z-E+200)*4));var j1:=mini(GZ-1,ceili((z+E+200)*4));var c:=h(x,z)
	for j in range(j0,j1+1):
		var pz:=j*CELL-200.0;var o:=j*GX+i0
		for i in range(i0,i1+1):
			var px:=i*CELL-100.0;var dx:=px-x;var dz:=pz-z;var l:=sqrt(dx*dx+dz*dz)
			if l<E:
				var d:=l/(R*(1.0+.16*noise.get_noise_2d(dx/(l+.01)*1.6+x,dz/(l+.01)*1.6+z)))
				if d<1.0: var k:=1.0-d*d;H[o]=lerpf(H[o],minf(H[o],c),.5*k)-dp*pow(k,1.15)+dp*.24*smoothstep(.72,1.0,d)+noise.get_noise_2d(px*3.0,pz*3.0)*.05*k
				elif d<1.75: H[o]+=dp*.24*(1.0-smoothstep(1.0,1.75,d))*(1.0+.7*noise.get_noise_2d(px*2.2,pz*2.2))
				var e:=H[o]-H0[o];if e>.32: H[o]=H0[o]+.32+(1.0-exp(-(e-.32)*1.6))*.34
			o+=1
	return Rect2i(i0,j0,i1-i0+1,j1-j0+1)
func crater(x:float,z:float,R:float,dp:float)->void:
	if absf(x)>97 or absf(z)>197: return
	var t:=in_trench(x,z)>0 or in_trench(x,z+R*.7)>0 or in_trench(x,z-R*.7)>0 or in_trench(x+R*.7,z)>0 or in_trench(x-R*.7,z)>0
	var r:=dig(x,z,R*.6 if t else R,dp*.25 if t else dp)
	_unreveal(x,z,R*.84)
	for j in range(r.position.y,r.end.y): var a:=j*GX+r.position.x;var row:=_hv(a,r.size.x).to_byte_array();img.blit_rect(Image.create_from_data(r.size.x,1,false,Image.FORMAT_RF,row),Rect2i(0,0,r.size.x,1),Vector2i(r.position.x,j))
	_retile(x,z,R)
	stain(x,z,R*1.6,.75,0,.5);stain(x,z,R*.85,.6,0,.3);cut_wire(x,z,R*1.35)
	pits(x,z,R)
	_sweep(x,z,R)
	loosen(x,z,R*1.9+1.8)
	_unboard(x,z,R*1.2+.5)
var moved:Array=[] # dove il suolo e' cambiato: corpi e rottami vicini vanno ricontrollati
func _retile(x:float,z:float,R:float)->void:
	moved.append(Vector3(x,z,R*2.0+.8))
	dirty=true
	for a in range(floori((x-R*2+100)/TILE),floori((x+R*2+100)/TILE)+1): for b in range(floori((z-R*2+200)/TILE),floori((z+R*2+200)/TILE)+1):
		var k:=Vector2i(a,b);if tiles.has(k): _tile_shape(k,tiles[k])
# oggetti travolti: spariscono e, se vicini, ricompaiono come rottami
func _sweep(x:float,z:float,R:float,L=null)->void:
	var E:=R*1.9
	if L==null: L=_vicini(x,z,E)
	for m in L:
		var bb:AABB=m.bb;if m.wr>0: bb=bb.grow(9.0)
		if x<bb.position.x-E or x>bb.end.x+E or z<bb.position.z-E or z>bb.end.z+E: continue
		var P:PackedVector3Array=m.p
		if m.wr>0:
			_drain(m,x,z,E)
			continue
		var ch:=false
		for i in P.size():
			var p:=P[i];if p.y<-50 or absf(p.x-x)>E or absf(p.z-z)>E: continue
			var d:=Vector2(p.x-x,p.z-z).length()
			if d<R*1.05*m.k:
				var tf:Transform3D=it(m,i)
				if m.kind!="" and broken.size()<26 and randf()<.75: broken.append(["plank" if m.kind=="asse" else m.kind,tf])
				P[i]=Vector3(p.x,-99,p.z);tf.origin.y=-99;si(m,i,tf);ch=true
			elif d<E:
				var gy:=h(p.x,p.z)
				# il resto lo decide loosen(), guardando se ha ancora un appoggio
				if m.settle:
					var tf:Transform3D=it(m,i)
					tf.origin.y=gy
					P[i]=tf.origin;ch=true
					si(m,i,tf)
		if ch: m.p=P
# l'acqua si abbassa fino al punto piu' basso del bordo: niente dischi a mezz'aria
# gruppi di oggetti entro r metri: chi passa di continuo cerca solo fra questi
# i gruppi sono migliaia: un reticolo di sedici metri dice subito quali toccano un punto
var dgr:={}
func _segna(m:Dictionary)->void:
	var bb:AABB=m.bb;if m.wr>0: bb=bb.grow(9.0)
	for a in range(floori(bb.position.x/16.0),floori(bb.end.x/16.0)+1): for b in range(floori(bb.position.z/16.0),floori(bb.end.z/16.0)+1):
		var k:=Vector2i(a,b);if not dgr.has(k): dgr[k]=[]
		if not dgr[k].any(func(q):return is_same(q,m)): dgr[k].append(m)
func _vicini(x:float,z:float,r:float)->Array:
	if dgr.is_empty(): for m in dyn: _segna(m)
	var o:=[]
	var a0:=floori((x-r)/16.0);var a1:=floori((x+r)/16.0);var b0:=floori((z-r)/16.0);var b1:=floori((z+r)/16.0)
	if a0==a1 and b0==b1: return dgr.get(Vector2i(a0,b0),[])
	var v:={}
	for a in range(a0,a1+1): for b in range(b0,b1+1):
		for m in dgr.get(Vector2i(a,b),[]):
			var i:int=m.nn.get_instance_id() if is_instance_valid(m.nn) else 0
			if not v.has(i): v[i]=true;o.append(m)
	return o
func near_dyn(x:float,z:float,r:float)->Array:
	var o:=[]
	for m in _vicini(x,z,r):
		var bb:AABB=m.bb
		if x>bb.position.x-r and x<bb.end.x+r and z>bb.position.z-r and z<bb.end.z+r:
			o.append(m)
	return o
func _drain(m:Dictionary,x:float,z:float,E:float)->void:
	for i in m.p.size():
		var t:Transform3D=it(m,i)
		if t.origin.y<-50: continue
		var r:float=m.wr*t.basis.x.length()
		if Vector2(t.origin.x-x,t.origin.z-z).length()>r+E: continue
		var y:=t.origin.y
		for a in 20:
			var u:=t*Vector3(cos(a*TAU/20)*m.wr*.94,0,sin(a*TAU/20)*m.wr*.94)
			y=minf(y,h(u.x,u.z)+.01)
		var q:Vector3=t.origin
		q.y=y if y>h(q.x,q.z)-.9 else -99.0
		t.origin=q
		m.p[i]=q
		si(m,i,t)
		if m.pi+i<pools.size(): pools[m.pi+i][3]=q.y
var pgr:={}
func acqua(x:float,z:float)->float:
	if pools.is_empty(): return -1e9
	if pgr.is_empty():
		for i in pools.size():
			var q=pools[i]
			for a in range(floori((q[0]-q[2])/4.0),floori((q[0]+q[2])/4.0)+1): for b in range(floori((q[1]-q[2])/4.0),floori((q[1]+q[2])/4.0)+1):
				var k:=Vector2i(a,b);if not pgr.has(k): pgr[k]=PackedInt32Array()
				pgr[k].append(i)
	var o:=-1e9
	for i in pgr.get(Vector2i(floori(x/4.0),floori(z/4.0)),PackedInt32Array()):
		var q=pools[i]
		if q[3]>o and (q[0]-x)*(q[0]-x)+(q[1]-z)*(q[1]-z)<q[2]*q[2]*.92: o=q[3]
	# il velo piu' sottile di due dita e' fango bagnato: non fa ne' schizzi ne' cerchi
	return o if o>h(x,z)+.030 else -1e9
func cut_wire(x:float,z:float,r:float)->void:
	var hit:=false
	for w in wires: if absf(x-w[0])<w[2]+r and absf(z-w[1])<w[3]+r: hit=true;break
	if not hit: return
	if gaps.size()<64: gaps.append(Vector4(x,z,r,0))
	else: gaps[gapn%64]=Vector4(x,z,r,0)
	gapn+=1;var a:=gaps.duplicate();a.resize(64);wmat.set_shader_parameter("gaps",a);wmat.set_shader_parameter("ng",mini(64,gaps.size()))
# collisioni del suolo solo dove c'e' qualcosa che cade
func need(x:float,z:float)->void:
	for a in [-1.6,1.6]: for b in [-1.6,1.6]:
		var k:=Vector2i(floori((x+a+100)/TILE),floori((z+b+200)/TILE))
		if tiles.has(k) or k.x<0 or k.y<0 or k.x>=20 or k.y>=40: continue
		var c:=CollisionShape3D.new();c.shape=HeightMapShape3D.new();c.scale=Vector3.ONE*CELL;c.position=Vector3(k.x*TILE-100+TILE*.5,0,k.y*TILE-200+TILE*.5);body.add_child(c);tiles[k]=c;_tile_shape(k,c)
func _tile_shape(k:Vector2i,c:CollisionShape3D)->void:
	var d:=PackedFloat32Array();var i0:=k.x*40;var j0:=k.y*40
	for j in 41: var o:=(j0+j)*GX+i0;d.append_array(H.slice(o,o+41))
	for i in d.size(): d[i]*=4.0
	var s:HeightMapShape3D=c.shape;s.map_width=41;s.map_depth=41;s.map_data=d
# --- macchie permanenti: disegnate una volta sola e mai cancellate
class Painter extends Node2D:
	var q:Array=[]
	var tx:Array=[]
	func _draw()->void:
		for s in q: draw_set_transform(Vector2((s[0]+100.0)*s[8],(s[1]+200.0)*s[8]),-s[3],Vector2(1,s[7]));var r:float=s[2]*s[8]*1.25;draw_texture_rect(tx[randi()%tx.size()],Rect2(-r,-r,r*2,r*2),false,Color(s[4],s[5],s[6],1))
var stq:Array=[]
func _splat()->void:
	var n:int=Q.splat;vp=SubViewport.new();vp.size=Vector2i(n/2,n);vp.disable_3d=true;vp.transparent_bg=true;vp.render_target_clear_mode=SubViewport.CLEAR_MODE_ONCE;vp.render_target_update_mode=SubViewport.UPDATE_ONCE;add_child(vp);painter=Painter.new();var m:=CanvasItemMaterial.new();m.blend_mode=CanvasItemMaterial.BLEND_MODE_ADD;painter.material=m;for i in 4: painter.tx.append(load("res://tex/stain%d.png"%i))
	vp.add_child(painter);for s in J.stains: stq.append(s)
	for q in nodes: stain(q.x,q.z,1.9 if int(q.y)==6 else 1.25,.10,0,.75)
	if sc.ground.trees: for i in 260: stain(rnd(-100,100),rnd(-180,180),rnd(1.5,6.5),rnd(.25,.65),0,randf()*.6)
func stain(x:float,z:float,r:float,burn:float,blood:float,fresh:=0.0,asp:=1.0,rot:=99.0)->void: stq.append([x,z,r,rot if rot<90 else randf()*6.28,burn,blood,fresh,asp])
# rumori del suolo disegnati una volta sola: otto punti per metro bastano, il piu' fitto fa tre onde al metro
var rum:SubViewport
func _rumore()->void:
	rum=SubViewport.new()
	rum.size=Vector2i(1600,3200)
	rum.disable_3d=true
	rum.transparent_bg=true
	rum.render_target_update_mode=SubViewport.UPDATE_ONCE
	add_child(rum)
	var c:=ColorRect.new()
	c.size=Vector2(1600,3200)
	var m:=ShaderMaterial.new()
	m.shader=load("res://shaders/rumore.gdshader")
	c.material=m
	rum.add_child(c)
func _terrain()->void:
	_rumore()
	img=Image.create_from_data(GX,GZ,false,Image.FORMAT_RF,H.to_byte_array());hmap=ImageTexture.create_from_image(img);var g:Dictionary=sc.ground
	tmat=ShaderMaterial.new();tmat.shader=shd("terrain",Q.i>1);var base:="burned_ground_01" if g.snow>.3 else "brown_mud_03";var top:="snow_02" if g.snow>.3 else "sparse_grass"
	for e in [["hmap",hmap],["splat",vp.get_texture()],["rum",rum.get_texture()],["ta",_t(base+"_d")],["na",_t(base+"_n")],["ma",_t(base+"_m")],["tb",_t(top+"_d")],["nb",_t(top+"_n")],["mb",_t(top+"_m")],["tc",_t("brown_mud_rocks_01_d")],["nc",_t("brown_mud_rocks_01_n")],["mc3",_t("brown_mud_rocks_01_m")],["tw",_t("excavated_soil_wall_d")],["nw",_t("excavated_soil_wall_n")],["mw",_t("excavated_soil_wall_m")],["chalk",g.chalk],["grass",g.grass],["snow",g.snow],["wet",g.wet],["rain",1.0 if sc.get("weather","")=="drizzle" else 0.0]]: tmat.set_shader_parameter(e[0],e[1])
	tmat.set_shader_parameter("det",1 if Q.i>1 else 0)
	# da alta in su il suolo sotto i piedi ha una maglia di dodici centimetri
	var fine:bool=Q.i>1
	var lod:=[];for n in ([160,80,40,20,10] if fine else [80,40,20,10]): lod.append(_plane(n))
	var R:=[0.0,24.0*Q.lod,60.0*Q.lod,120.0*Q.lod,0.0]
	if fine: R.insert(1,17.0)
	for a in 10: for b in 20:
		var x0:=a*20-100;var z0:=b*20-200;var lo:=1e9;var hi:=-1e9
		for i in range(0,81,4): for j in range(0,81,4): var y:=H[((z0+200)*4+j)*GX+(x0+100)*4+i];lo=minf(lo,y);hi=maxf(hi,y)
		for l in lod.size():
			var m:=MeshInstance3D.new();m.mesh=lod[l];m.material_override=tmat;m.position=Vector3(x0+10,0,z0+10);m.custom_aabb=AABB(Vector3(-10,lo-3.5,-10),Vector3(20,hi-lo+5.5,20));m.visibility_range_begin=R[l];m.visibility_range_end=R[l+1];m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if l<(3 if fine else 2) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(m)
# quota dell'acqua attorno a ogni pozza, per bagnare la sponda
func _wlev()->void:
	var I:=Image.create(401,801,false,Image.FORMAT_RGF)
	I.fill(Color(-99,0,0))
	for q in pools:
		var r:float=q[2]*1.45+.6
		for j in range(maxi(0,floori((q[1]+200-r)*2)),mini(800,ceili((q[1]+200+r)*2))+1):
			for i in range(maxi(0,floori((q[0]+100-r)*2)),mini(400,ceili((q[0]+100+r)*2))+1):
				var d:=Vector2(i*.5-100-q[0],j*.5-200-q[1]).length()/r
				var o:=I.get_pixel(i,j)
				if d<1.0: I.set_pixel(i,j,Color(maxf(o.r,q[3]),maxf(o.g,smoothstep(.85,.6,d)),0))
	tmat.set_shader_parameter("wlev",ImageTexture.create_from_image(I))
# lo stesso shader compilato con il dettaglio acceso o spento: in bassa e media i rami in piu' spariscono davvero
static var shc:={}
static func shd(n:String,hi:bool)->Shader:
	var k:=n+str(hi)
	if not shc.has(k):
		var s:=Shader.new()
		s.code=load("res://shaders/%s.gdshader"%n).code.replace("uniform int det=0;","const int det=%d;"%int(hi)).replace("uniform int det = 0;","const int det=%d;"%int(hi))
		shc[k]=s
	return shc[k]
# uno shader compilato per ogni tipo di oggetto: niente scelte pixel per pixel
static func _kind(m:ShaderMaterial,k:int)->void:
	var n:="prop%d"%k
	if not shc.has(n):
		var s:=Shader.new()
		s.code=load("res://shaders/prop.gdshader").code.replace("uniform int kind=0;","const int kind=%d;"%k)
		shc[n]=s
	m.shader=shc[n]
	m.set_meta("kind",k)
func _t(n:String)->Texture2D: return load("res://tex/%s.webp"%n)
func _plane(n:int)->ArrayMesh:
	var P:=PackedVector3Array();var I:=PackedInt32Array();var s:=20.0/n
	for j in n+1: for i in n+1: P.append(Vector3(i*s-10,0,j*s-10))
	for j in n: for i in n: var a:=j*(n+1)+i;var c:=a+n+1;I.append_array([a,a+1,c,a+1,c+1,c])
	for e in 4: # gonne contro le fessure fra livelli
		var b:=P.size();for i in n+1: var t:=i*s-10;P.append([Vector3(t,-1.2,-10),Vector3(t,-1.2,10),Vector3(-10,-1.2,t),Vector3(10,-1.2,t)][e])
		for i in n: var q:int=[i,n*(n+1)+i,i*(n+1),i*(n+1)+n][e];var r:int=[i+1,n*(n+1)+i+1,(i+1)*(n+1),(i+1)*(n+1)+n][e];if e==0 or e==3: I.append_array([q,b+i,r,r,b+i,b+i+1])
		else: I.append_array([q,r,b+i,r,b+i+1,b+i])
	var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=P;var N:=PackedVector3Array();N.resize(P.size());N.fill(Vector3.UP);a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_INDEX]=I;var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);return m
func _geo(i:int)->ArrayMesh:
	var g:Dictionary=J.geo[i];var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=_slice(g.p).to_vector3_array();a[Mesh.ARRAY_NORMAL]=_slice(g.n).to_vector3_array();a[Mesh.ARRAY_INDEX]=_slice(g.i).to_int32_array()
	if g.u!=null: a[Mesh.ARRAY_TEX_UV]=_slice(g.u).to_vector2_array()
	var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	if g.u!=null: var st:=SurfaceTool.new();st.create_from(m,0);st.generate_tangents();m=st.commit()
	return m
func _mat(d:Dictionary,kind:String)->Material:
	if d.r<.1: var w:=ShaderMaterial.new();w.shader=shd("water",Q.i>1);w.set_shader_parameter("splat",vp.get_texture());w.set_shader_parameter("hmap",hmap);w.set_shader_parameter("det",1 if Q.i>1 else 0);w.set_shader_parameter("sky",Vector3(Color(sc.look.fog).r,Color(sc.look.fog).g,Color(sc.look.fog).b)*1.1);w.set_shader_parameter("rain",1.0 if sc.get("weather","")=="drizzle" else 0.0);acque.append(w);return w
	var m:=ShaderMaterial.new();var n:String=d.map;m.set_shader_parameter("hmap",hmap);_kind(m,{"wattle":1,"bag":2,"plank":3,"iron":4,"box":7}.get(kind,0))
	if kind=="wattle": n="bark_brown_02"
	m.set_shader_parameter("tint",Vector3(d.c[0],d.c[1],d.c[2]));m.set_shader_parameter("flat_tex",n=="");m.set_shader_parameter("metal",d.m);m.set_shader_parameter("wet",clampf(sc.ground.wet,0,.8));m.set_shader_parameter("snow",sc.ground.snow*1.6 if kind!="duck" else 0.0);var mc:=Color(sc.ground.mud).srgb_to_linear();m.set_shader_parameter("mud",Vector3(mc.r,mc.g,mc.b)*.55);m.set_shader_parameter("dirt",.55 if kind=="duck" else .34);m.set_shader_parameter("rep",Vector2.ONE*d.rep)
	if kind=="wattle": m.set_shader_parameter("tint",Vector3(1.05,.92,.74));m.set_shader_parameter("dirt",.30)
	if n=="" and d.m>.4: n="rust_coarse_01";m.set_shader_parameter("flat_tex",false);m.set_shader_parameter("tint",Vector3(1.15,1.05,1.0));m.set_shader_parameter("sat",.55);m.set_shader_parameter("rep",Vector2(.7,.9))
	if n!="": m.set_shader_parameter("td",_t(n+"_d"));m.set_shader_parameter("tn",_t(n+"_n"));m.set_shader_parameter("tm",_t(n+"_m"))
	return m
func _multi(mesh:Mesh,mat:Material,buf:PackedFloat32Array,n:int,o:Dictionary)->MultiMesh:
	if n>40 and o.dyn:
		var by:={}
		for k in n:
			var c:=Vector2i(floori(buf[k*12+3]/34.0),floori(buf[k*12+11]/34.0))
			if not by.has(c): by[c]=PackedFloat32Array()
			by[c].append_array(buf.slice(k*12,k*12+12))
		if by.size()>1:
			var r:MultiMesh
			for c in by: r=_multi1(mesh,mat,by[c],by[c].size()/12,o)
			return r
	return _multi1(mesh,mat,buf,n,o)
# i modelli costruiti qui nascevano con un solo livello di dettaglio: sacchi e graticci a cento metri costavano quanto quelli
# a portata di mano. Si preparano le versioni leggere, che il motore sceglie da solo secondo quanto l'oggetto appare grande
var lodc:={}
func _livelli(me:Mesh)->Mesh:
	if not me is ArrayMesh or me.resource_path!="": return me
	if lodc.has(me): return lodc[me]
	lodc[me]=me
	var im:=ImporterMesh.new();var tri:=0
	for i in me.get_surface_count():
		if (me as ArrayMesh).surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES: return me
		var a:=me.surface_get_arrays(i)
		if a[Mesh.ARRAY_INDEX]==null or a[Mesh.ARRAY_INDEX].is_empty():
			var st:=SurfaceTool.new();st.create_from(me,i);st.index();a=st.commit_to_arrays()
		tri+=a[Mesh.ARRAY_INDEX].size()/3
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},me.surface_get_material(i),"")
	if tri<60: return me
	im.generate_lods(60.0,25.0,[])
	var m:=im.get_mesh()
	if m==null or m.get_surface_count()!=me.get_surface_count(): return me
	lodc[me]=m
	return m
func _multi1(mesh:Mesh,mat:Material,buf:PackedFloat32Array,n:int,o:Dictionary)->MultiMesh:
	mesh=_livelli(mesh)
	var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=mesh;mm.instance_count=n;mm.buffer=buf;var i:=MultiMeshInstance3D.new();i.multimesh=mm;if mat: i.material_override=mat
	i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if o.cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if o.far>0 and o.far<150: i.visibility_range_end=o.far*Q.lod+48
	add_child(i)
	if o.dyn:
		var P:=PackedVector3Array();var bb:=AABB(Vector3(buf[3],buf[7],buf[11]),Vector3.ZERO)
		for k in n: var p:=Vector3(buf[k*12+3],buf[k*12+7],buf[k*12+11]);P.append(p);bb=bb.expand(p)
		dyn.append({"nn":i,"buf":buf,"mm":mm,"p":P,"bb":bb,"k":o.k,"kind":o.kind,"settle":o.settle,"terra":o.get("terra",false),"pi":pools.size(),"riv":o.get("riv",false),"wr":mesh.get_aabb().size.x*.5 if mat is ShaderMaterial and (mat as ShaderMaterial).shader==shd("water",Q.i>1) else 0.0})
		if not dgr.is_empty(): _segna(dyn[-1])
		if dyn[-1].wr>0:
			for k in n:
				pools.append([buf[k*12+3],buf[k*12+11],dyn[-1].wr*Vector3(buf[k*12],buf[k*12+4],buf[k*12+8]).length(),buf[k*12+7]])
	return mm
# il vetro del modello usa una trasparenza che il motore non legge e restava bianco: vetro verde scuro ed etichette ingiallite
static func _bottles(m:Mesh)->void:
	for i in m.get_surface_count():
		var o:=m.surface_get_material(i)
		var k:String=o.resource_name if o else ""
		if k=="vetro" or k=="carta" or k.contains("cork"): continue
		var s:=StandardMaterial3D.new()
		var g:=k.contains("glass") or k.contains("wine_red")
		s.resource_name="vetro" if g else "carta"
		s.albedo_color=Color(.020,.034,.014) if g else Color(.40,.34,.24)
		s.roughness=.14 if g else .9
		s.metallic_specular=.55 if g else .3
		m.surface_set_material(i,s)
static var txc:={} # texture di sangue e carne: sempre pronte, mai rilette dal disco in battaglia
static func tx(n:String)->Texture2D:
	if not txc.has(n): txc[n]=load("res://tex/"+n)
	return txc[n]
static var scc:={} # scene dei modelli, tenute in memoria: senza, ogni fucile o elmo veniva riletto dal disco
static func scn(n:String)->PackedScene:
	if not scc.has(n): scc[n]=load("res://models/%s.glb"%n)
	return scc[n]
static var mmc:={} # modelli gia' letti: riaprire il file a ogni pezzo di carne fermava il gioco
static func model_mesh(n:String)->Array: # [mesh, trasformata]
	if mmc.has(n): return mmc[n]
	var s:Node=World.scn(n).instantiate();var out:=[]
	for m:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
		var t:=Transform3D();var q:Node=m;while q!=null and q is Node3D: t=q.transform*t;q=q.get_parent()
		if n=="wine_bottles_01": _bottles(m.mesh)
		out.append([m.mesh,t])
	s.free();mmc[n]=out;return out
# albero abbattuto dalle granate: parte dal tronco semplice e ne tiene altezza, spessore e pendenza,
# poi aggiunge radici, corteccia gonfia, schegge di legno vivo sulla rottura e rami spezzati. UV2.x = legno nudo
func _snag(src:ArrayMesh)->ArrayMesh:
	var O:PackedVector3Array=src.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	if O.size()<70: return src
	var V:=PackedVector3Array()
	var U:=PackedVector2Array()
	var B:=PackedVector2Array()
	var I:=PackedInt32Array()
	var C:=[]
	var R:=[]
	for j in 6:
		var c:=Vector3.ZERO
		for i in 9: c+=O[j*10+i]
		c/=9.0
		var r:=0.0
		for i in 9: r+=Vector2(O[j*10+i].x-c.x,O[j*10+i].z-c.z).length()
		C.append(c)
		R.append(r/9.0/(1.35 if j==0 else 1.0))
	var top:=1e9
	var jag:=0.0
	for i in 9:
		top=minf(top,O[60+i].y)
		jag=maxf(jag,O[60+i].y)
	var dir:Vector3=(C[5]-C[4]).normalized()
	C.append(C[5]+dir*(top-C[5].y))
	R.append(R[5]*.95)
	var h:float=C[6].y
	var ax:=func(y:float)->Array:
		var k:=0
		while k<5 and C[k+1].y<y: k+=1
		var t:=clampf((y-C[k].y)/maxf(.01,C[k+1].y-C[k].y),0,1.2)
		return [C[k].lerp(C[k+1],t),lerpf(R[k],R[k+1],t)]
	var n:=14
	var sd:=randf()*50.0
	var rn:=16
	for j in rn+1:
		var t:=float(j)/rn
		var y:=h*pow(t,1.35)
		var e:Array=ax.call(y)
		for i in n+1:
			var a:=(i%n)*TAU/n
			var w:=Vector3(cos(a),0,sin(a))
			var root:=exp(-y*2.6)*(.35+1.1*pow(.5+.5*cos(a*4.0+sd+sin(a)*1.3),2.0))
			var q:float=e[1]*(1.0+root+.13*noise.get_noise_3d(w.x*1.6+sd,y*.9,w.z*1.6)+.07*noise.get_noise_3d(w.x*5.0,y*3.0+sd,w.z*5.0))
			V.append(e[0]+w*q+Vector3(0,.16*noise.get_noise_2d(a*3.0,sd)*t,0))
			U.append(Vector2(float(i)/n*1.4,y*.55))
			B.append(Vector2(0.0,y))
	for j in rn: for i in n:
		var o:=j*(n+1)+i
		I.append_array([o,o+1,o+n+1,o+1,o+n+2,o+n+1])
	var spike:=func(b:Vector3,d:Vector3,l:float,wd:float,bare:float)->void:
		var x:=d.cross(Vector3(.3,.2,.9)).normalized()*wd
		var z:=d.cross(x).normalized()*wd*.6
		var o:=V.size()
		for q in 4:
			var u:=float(q)*.25*TAU
			V.append(b+x*cos(u)+z*sin(u))
			U.append(Vector2(q*.12,b.y*.55))
			B.append(Vector2(bare*.7,b.y))
		for q in 4:
			var u:=float(q)*.25*TAU
			V.append(b+d*l*.55+(x*cos(u)+z*sin(u))*.62)
			U.append(Vector2(q*.12,b.y*.55+l*.3))
			B.append(Vector2(bare,b.y+l*.5))
		V.append(b+d*l)
		U.append(Vector2(.2,b.y*.55+l*.55))
		B.append(Vector2(bare,b.y+l))
		for q in 4:
			var q1:=(q+1)%4
			I.append_array([o+q,o+4+q,o+q1,o+q1,o+4+q,o+4+q1,o+4+q,o+8,o+4+q1])
	# rottura: corona di schegge, alta da un lato
	var hi:=randf()*TAU
	var e6:Array=ax.call(h)
	for k in 30:
		var a:=randf()*TAU
		var rr:float=sqrt(randf())
		var p:Vector3=e6[0]+Vector3(cos(a),0,sin(a))*e6[1]*rr*.92-dir*.22
		var tall:float=pow(.5+.5*cos(a-hi),1.6)*rr
		spike.call(p,(dir+Vector3(cos(a),0,sin(a))*rnd(-.02,.14)).normalized(),.26+(jag-top+.28)*(.18+.9*tall)*rnd(.5,1.0),rnd(.014,.040)*(1.0+e6[1]*2.0),1.0 if rr<.86 else .35)
	# rami: tronconi curvi, metà finiscono spezzati, con rametti
	var bn:int=(O.size()-70)/34
	var limb:=func(b:Vector3,d:Vector3,l:float,r0:float,segs:int)->Array:
		var o:=V.size()
		var p:=b
		var pts:=[]
		for q in segs+1:
			var t:=float(q)/segs
			var x:=d.cross(Vector3(.21,.35,.9)).normalized()
			var z:=d.cross(x).normalized()
			var r:float=r0*(1.0-.72*t)*(1.35 if q==0 else 1.0)
			for i in 6:
				var u:=i*TAU/5
				V.append(p+(x*cos(u)+z*sin(u))*r)
				U.append(Vector2(i*.12,t*l*.55))
				B.append(Vector2(0,b.y))
			pts.append([p,d,r])
			d=(d+rv3(.26)+Vector3(0,.07,0)).normalized()
			p+=d*l/segs
		for q in segs: for i in 5:
			var k:=o+q*6+i
			I.append_array([k,k+6,k+1,k+1,k+6,k+7])
		return pts
	for b in bn:
		var o:=70+b*34
		var lo:=Vector3.ZERO
		var tip:=Vector3.ZERO
		for i in 6:
			tip+=O[o+i]
			lo+=O[o+6+i]
		tip/=6.0
		lo/=6.0
		if tip.y<lo.y-.4: continue
		var d:=(tip-lo).normalized()
		# i rami salgono e si accorciano verso la cima
		d=(d*.8+Vector3(rnd(-.3,.3),rnd(.25,1.1),rnd(-.3,.3))).normalized()
		var l:=lo.distance_to(tip)*lerpf(1.0,.45,clampf(lo.y/h,0,1))
		var P:Array=limb.call(lo,d,l,rnd(.030,.052),5)
		for c in 3:
			spike.call(P[5][0]-P[5][1]*.03,(P[5][1]+rv3(.2)).normalized(),rnd(.08,.24),rnd(.006,.012),1.0)
		for c in int(rnd(1,4)):
			var q:Array=P[randi_range(1,4)]
			limb.call(q[0],(q[1]+rv3(1.1)).normalized(),l*rnd(.18,.5),q[2]*.5,3)
	# monconi corti lungo il fusto
	for b in int(rnd(4,10)):
		var e:Array=ax.call(h*rnd(.25,.95))
		var a:=randf()*TAU
		var w:=Vector3(cos(a),0,sin(a))
		limb.call(e[0]+w*e[1]*.7,(w+Vector3(0,rnd(-.2,.9),0)).normalized(),rnd(.12,.45),rnd(.012,.028),2)
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in V.size():
		st.set_uv(U[i])
		st.set_uv2(B[i])
		st.add_vertex(V[i])
	for i in I: st.add_index(i)
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
# albero lontano: fusto che si piega e si assottiglia, rami che salgono e si biforcano, cima spezzata
func _fartree(src:ArrayMesh)->ArrayMesh:
	var bb:=src.get_aabb()
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c:=[0]
	var limb:=func(b:Vector3,d:Vector3,l:float,r0:float,r1:float,n:int,sides:int,bend:float)->Array:
		var o:int=c[0]
		var p:=b
		var L:=[]
		for j in n+1:
			var t:=float(j)/n
			var x:=d.cross(Vector3(.21,.35,.9)).normalized()
			var z:=d.cross(x).normalized()
			for i in sides+1:
				var u:=i*TAU/sides
				st.set_normal(x*cos(u)+z*sin(u))
				st.set_uv(Vector2(float(i)/sides,t*l*.5))
				st.add_vertex(p+(x*cos(u)+z*sin(u))*lerpf(r0,r1,t))
			L.append([p,d])
			d=(d+rv3(bend)).normalized()
			p+=d*l/n
		for j in n: for i in sides:
			var k:=o+j*(sides+1)+i
			for q in [k,k+sides+1,k+1,k+1,k+sides+1,k+sides+2]: st.add_index(q)
		c[0]=o+(n+1)*(sides+1)
		return L
	var h:=bb.end.y*rnd(.78,1.0)
	var r:float=maxf(.10,h*.017)
	var T:Array=limb.call(Vector3(0,bb.position.y,0),Vector3(rnd(-.06,.06),1,rnd(-.06,.06)).normalized(),h-bb.position.y,r*1.25,r*.35,6,5,.07)
	for b in 9:
		var q:Array=T[randi_range(2,5)]
		var a:=randf()*TAU
		var l:=h*rnd(.10,.30)
		var B:Array=limb.call(q[0]+q[1]*rnd(0,h*.12),Vector3(cos(a),rnd(.45,1.5),sin(a)).normalized(),l,r*rnd(.28,.45),r*.08,3,3,.22)
		for e in 2:
			var w:Array=B[randi_range(1,2)]
			limb.call(w[0],(w[1]+rv3(.7)+Vector3(0,.3,0)).normalized(),l*rnd(.3,.6),r*.16,r*.05,2,3,.2)
	return st.commit()
# graticcio: diciannove rami tondi intrecciati a tre paletti, punte tagliate e mozziconi
func _wattle()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var c:=[0]
	var rod:=func(pts:PackedVector3Array,r0:float,r1:float,id:float,sides:int)->void:
		var m:=pts.size()
		var o:int=c[0]
		for j in m:
			var d:=(pts[mini(j+1,m-1)]-pts[maxi(j-1,0)]).normalized()
			var a:=d.cross(Vector3(.13,.31,.94) if absf(d.z)<.8 else Vector3.UP).normalized()
			var b:=d.cross(a)
			var r:=lerpf(r0,r1,float(j)/(m-1))*(1.0+.22*noise.get_noise_2d(id*9.0,j*2.3))
			for i in sides+1:
				var u:=(i%sides)*TAU/sides
				st.set_uv(Vector2(float(i)/sides*.32,pts[j].distance_to(pts[0])*.75))
				st.set_uv2(Vector2(id,0))
				st.set_normal(a*cos(u)+b*sin(u))
				st.add_vertex(pts[j]+(a*cos(u)+b*sin(u))*r)
		for j in m-1: for i in sides:
			var k:=o+j*(sides+1)+i
			for q in [k,k+sides+1,k+1,k+1,k+sides+1,k+sides+2]: st.add_index(q)
		o+=m*(sides+1)
		# tagli obliqui alle due estremita'
		for e in 2:
			var j:=0 if e==0 else m-1
			var d:=(pts[1]-pts[0]).normalized()*-1.0 if e==0 else (pts[m-1]-pts[m-2]).normalized()
			var a:=d.cross(Vector3(.13,.31,.94) if absf(d.z)<.8 else Vector3.UP).normalized()
			var b:=d.cross(a)
			var r:=(r0 if e==0 else r1)*1.08
			for i in sides+1:
				var u:=(i%sides)*TAU/sides
				var p:=pts[j]+(a*cos(u)+b*sin(u))*r+d*r*.6*cos(u)
				if i==sides: p=pts[j]
				st.set_uv(Vector2(cos(u)*.05,sin(u)*.05))
				st.set_uv2(Vector2(id,1))
				st.set_normal(d)
				st.add_vertex(p)
			for i in sides:
				for q in [o+sides,o+(i+1)%sides,o+i]: st.add_index(q)
			o+=sides+1
		c[0]=o
	for i in 19:
		var P:=PackedVector3Array()
		var l:=-rnd(.545,.625)
		var r2:=rnd(.545,.625)
		var y:=-.67+i*.074+(((i*7)%3)-1)*.007
		for k in 9:
			var x:=lerpf(l,r2,k/8.0)
			P.append(Vector3(x,y+rnd(-.006,.006),.030*sin(x*8.27+(i%2)*PI)))
		var a:=.031+.0045*((i*5)%3)
		var fl:=i%2==0
		rod.call(P,a*(1.14 if fl else .80),a*(.80 if fl else 1.14),float(i),6)
		if randf()<.35:
			var q:=P[randi_range(1,7)]
			var d:=Vector3(rnd(-.5,.5),rnd(-.2,.6),.9 if randf()<.8 else -.9).normalized()
			rod.call(PackedVector3Array([q,q+d*.05,q+d*rnd(.07,.11)]),.012,.008,float(i),5)
	for k in 3:
		var x:float=[-.38,0,.38][k]
		rod.call(PackedVector3Array([Vector3(x,-.73,0),Vector3(x+rnd(-.01,.01),0,0),Vector3(x+rnd(-.015,.015),rnd(.74,.82),0)]),.029,.024,30.0+k,7)
	st.generate_tangents()
	return st.commit()
static func rv3(k:float)->Vector3: return Vector3(randf()-.5,randf()-.5,randf()-.5)*2.0*k
func _props()->void:
	var bag:Mesh=model_mesh("sandbag")[0][0];var mk:={}
	for i in J.inst:
		var kind:String=i.kind;var key:="%d/%s/%s"%[i.g,i.mat.map,kind]
		# alberi oltre il campo: sei forme diverse invece di una
		var far_t:bool=kind=="" and i.mat.map=="" and not i.dyn and int(J.geo[i.g].p[1])==32*12 and Q.i>1
		if far_t: key+=str(randi()%6)
		if not mk.has(key):
			var me:Mesh=_geo(i.g);var ma:=_mat(i.mat,kind)
			if kind=="bag": me=_plump(bag);var bm:StandardMaterial3D=bag.surface_get_material(0);ma.set_shader_parameter("flat_tex",false);ma.set_shader_parameter("td",bm.albedo_texture);ma.set_shader_parameter("tn",bm.normal_texture);ma.set_shader_parameter("tm",_t("hessian_230_m"));ma.set_shader_parameter("rep",Vector2.ONE);ma.set_shader_parameter("slide",0.0);ma.set_shader_parameter("tint",Vector3(1.15,1.05,.84) if sc.ground.chalk>.5 else Vector3(.92,.84,.66))
			if kind=="" and i.mat.map=="bark_brown_02" and Q.i>1 and _slice(J.geo[i.g].p).size()>=70*12:
				me=_snag(me)
				_kind(ma,5)
			if kind=="" and Q.i>1 and far_t: me=_fartree(me)
			if kind=="wattle" and Q.i>1:
				if meshes.has("wattle"): me=meshes["wattle"]
				else: me=_wattle()
				_kind(ma,6)
			if kind=="plank": var ab:=me.get_aabb();ma.set_shader_parameter("dim",ab.size);ma.set_shader_parameter("cen",ab.get_center())
			mk[key]=[me,ma];if kind!="": meshes[kind]=me;mats_kind[kind]=ma
		var ib:=_slice(i.x).to_float32_array()
		if sc.has("rov"): ib=_girt(ib)
		if kind=="" and String(i.mat.map).begins_with("bark"):
			# nessun tronco puo' stare dove e' scavato un ricovero o il posto del comandante
			for k in i.n:
				var tx:=ib[k*12+3];var tz:=ib[k*12+11]
				for ro in rooms:
					if absf(tx-ro.x)<ro.w*.5+.7 and tz>minf(ro.z0,ro.z-ro.d*.5)-.7 and tz<maxf(ro.z0,ro.z+ro.d*.5)+.7:
						for q in [0,1,2,4,5,6,8,9,10]: ib[k*12+q]=0.0
						break
		_multi(mk[key][0],mk[key][1],ib,i.n,i)
	for m in J.models:
		if m.m=="ammo_box" or m.m=="hatchet" or true:
			var b:=_slice(m.x).to_float32_array()
			if sc.has("rov"): b=_girt(b)
			# niente radici o tronchi dentro gli ambienti
			if String(m.m).begins_with("root") or String(m.m).begins_with("tree") or String(m.m).begins_with("dead"):
				for q in m.n:
					if roofed(b[q*12+3],b[q*12+11]): b[q*12+7]=-99.0
			for e in model_mesh(m.m):
				var b2:=b
				if not e[1].is_equal_approx(Transform3D()):
					b2=PackedFloat32Array()
					for k in m.n: b2.append_array(_row(_unrow(b,k)*e[1]))
				_multi(e[0],null,b2,m.n,{"cast":true,"far":120,"dyn":true,"k":1.0,"kind":"","settle":0})
	for m in J.get("mounds",[]): var i:=MeshInstance3D.new();i.mesh=_geo(m.g);i.material_override=_mat(m.mat,"");i.position=Vector3(m.p[0],m.p[1],m.p[2]);add_child(i)
	# oggetti in piu' lungo le trincee: vita quotidiana fra un assalto e l'altro. Sempre addossati alla parete, mai nel passaggio
	for e in [["wine_bottles_01",60,1.0,[1,-1,2,-2,6]],["can_rusted",130,.8,[1,-1,2,-2,5,6]],["wooden_bucket_01",40,.75,[1,-1,2,-2]],["folding_wooden_stool",26,.8,[2,-2,6]],["shovel",50,1.6,[1,-1,2,-2,5]],["picke_dirty_01",26,.9,[1,-1,2,-2]],["rubber_boots",20,.8,[2,-2,6]],["old_military_crate",36,.7,[1,-1,2,-2]],["pouch",50,1.6,[1,-1,2,-2]],["street_rat",70,1.7,[1,-1,2,-2,5]],["corpse",9,.9,[2,-2]]]: _lungo(e[0],e[1],e[2],e[3])
# parete piu' vicina a un punto del passaggio: [direzione, distanza, larghezza libera]
func _parete(x:float,z:float)->Array:
	var f:=h(x,z);var D:=[]
	for i in 16:
		var u:=Vector2.from_angle(i*TAU/16);var d:=.2
		while d<2.4 and in_trench(x+u.x*d,z+u.y*d)>0 and h(x+u.x*d,z+u.y*d)<f+.45: d+=.1
		D.append(d)
	var b:=0
	for i in 16: if D[i]+D[(i+1)%16]*.2+D[(i+15)%16]*.2<D[b]+D[(b+1)%16]*.2+D[(b+15)%16]*.2: b=i
	return [Vector2.from_angle(b*TAU/16),D[b],D[b]+D[(b+8)%16]]
func _libero(x:float,z:float)->bool: # niente ingombri davanti a porte, nicchie, scale e mitragliatrici
	for r in rooms: if absf(r.x-x)<1.5 and absf(r.z0-z)<2.4: return false
	for r in J.get("nic",[]): if absf(r.x-x)<float(r.hw)+.5 and absf(r.z-z)<2.0: return false
	for l in ladders: if absf(l[0]-x)<1.3 and absf(l[1]-z)<1.8: return false
	for k in mgx: for e in mgx[k]: if absf(e-x)<2.4 and absf(tc(e,int(k))-z)<2.4: return false
	return true
func near_links(i:int)->Array: # punti di percorso collegati, ognuno una volta sola
	var o:=[];var a:=nodes[i];var kx:=floori(a.x/4);var kz:=floori(a.z/4)
	for x in range(-1,2): for z in range(-1,2):
		for j:int in grid.get(Vector2i(kx+x,kz+z),[]): if j>i and step_to(i,j)==j: o.append(j)
	return o
# distanza dall'asse dei passaggi: i tratti fra punti di percorso collegati
func _asse(x:float,z:float)->float:
	var P:=Vector2(x,z);var L:=[];var m:=9.0
	for kx in range(-1,2): for kz in range(-1,2): L.append_array(grid.get(Vector2i(floori(x/4)+kx,floori(z/4)+kz),[]))
	for i in L: for j in L: if j>i and step_to(i,j)==j: m=minf(m,Geometry2D.get_closest_point_to_segment(P,Vector2(nodes[i].x,nodes[i].z),Vector2(nodes[j].x,nodes[j].z)).distance_to(P))
	return m
# toglie cio' che il generatore ha lasciato in mezzo al passaggio: sacchi caduti, casse, ceppi, travi all'altezza del viso
func _sgombera()->void:
	var via:=[]
	for m in dyn:
		if m.wr>0 or m.settle or not m.kind in ["","bag","log","strut","post"]: continue
		var bb:AABB=m.mm.mesh.get_aabb()
		if bb.size.is_equal_approx(Vector3.ONE) or m.mm.mesh==_tr or m.mm.mesh==lodc.get(_tr): continue
		var file:String=m.mm.mesh.resource_path.get_slice("::",0)
		for i in m.p.size():
			var p:Vector3=m.p[i]
			if p.y<-50 or in_trench(p.x,p.z)==0: continue
			var B:AABB=it(m,i)*bb;var c:=B.get_center();var f:=h(c.x,c.z)
			if B.end.y<f+.16 or B.position.y>f+1.55 or sotto(c.x,c.z,f+.1)!=0 or bar_near(c.x,c.z,2.0)!=null: continue
			if _asse(c.x,c.z)>.36: continue
			via.append([file,c]);m.p[i].y=-99.0;si(m,i,Transform3D(Basis(),Vector3(p.x,-99,p.z)))
	for v in via:
		if v[0]=="": continue
		for m in dyn:
			if m.kind!="" or m.mm.mesh.resource_path.get_slice("::",0)!=v[0]: continue
			for i in m.p.size():
				if m.p[i].y>-50 and Vector2(m.p[i].x-v[1].x,m.p[i].z-v[1].z).length()<.75: m.p[i].y=-99.0;si(m,i,Transform3D(Basis(),Vector3(m.p[i].x,-99,m.p[i].z)))
func _lungo(n:String,c:int,k:float,ks:Array)->void:
	var es:=model_mesh(n);var B:AABB=es[0][1]*es[0][0].get_aabb()
	for e in es: B=B.merge(e[1]*e[0].get_aabb())
	var R:=Basis() # orientamento di riposo: lato lungo lungo la parete, attrezzi in piedi appoggiati
	var lean:=0.0
	if n=="corpse": R=Basis(Vector3.UP,PI/2)
	elif n=="shovel":
		var P:PackedVector3Array=es[0][0].surface_get_arrays(0)[0];var q:=0.0
		for p in P: q+=p.x*p.y
		R=Basis(Vector3.BACK,(PI/2-atan2(B.size.y,B.size.x))*signf(q)+(PI if randf()<.5 else 0.0));lean=.20
	elif n=="picke_dirty_01": lean=.17
	if lean>0: R=Basis(Vector3.RIGHT,-lean)*R
	B=Transform3D(R*Basis.from_scale(Vector3.ONE*k),Vector3.ZERO)*B
	var tf:Array[Transform3D]=[];var tr2:=0
	while tf.size()<c/2 and tr2<c*3:
		tr2+=1
		var q:Vector3=nodes[randi()%nodes.size()];if not int(q.y) in ks or not _libero(q.x,q.z): continue
		var W2:=_parete(q.x,q.z);var u:Vector2=W2[0]
		# deve restare libera la fascia centrale, larga come un uomo carico
		if W2[1]>1.9 or W2[1]-.10-B.size.z<.36 or W2[2]<1.25: continue
		# la spalliera guarda il passaggio: z locale verso il centro
		var Y:=Basis(Vector3(-u.y,0,u.x),Vector3.UP,Vector3(-u.x,0,-u.y));if Y.determinant()<0: Y.x=-Y.x
		var c0:Vector3=Vector3(q.x,0,q.z)+Vector3(u.x,0,u.y)*(W2[1]-.10-B.size.z*.5)
		if _asse(c0.x,c0.z)<B.size.z*.5+.36: continue
		if in_trench(c0.x,c0.z)==0 or absf(h(c0.x,c0.z)-h(q.x,q.z))>.25 or tf.any(func(t):return Vector2(t.origin.x-c0.x,t.origin.z-c0.z).length()<1.2): continue
		c0.y=h(c0.x,c0.z)-B.position.y-(.02 if lean==0 else .05)
		var ce:=B.get_center();ce.y=0
		tf.append(Transform3D(Y*R*Basis.from_scale(Vector3.ONE*k),c0-Y*ce))
	for e in es:
		if tf.is_empty(): continue
		var b:=PackedFloat32Array();for t in tf: b.append_array(_row(t*e[1]))
		_multi(e[0],null,b,tf.size(),{"cast":true,"far":55,"dyn":true,"k":1.0,"kind":"","settle":0})
func _wire()->void:
	wmat=ShaderMaterial.new();wmat.shader=load("res://shaders/wire.gdshader");var V:=_slice(J.wire).to_float32_array();var by:={}
	if sc.has("rov"):
		for i in range(0,V.size(),3): V[i]=-V[i];V[i+2]=-V[i+2]
	for i in range(0,V.size(),6):
		var k:=Vector2i(floori(V[i]/25),floori(V[i+2]/25));if not by.has(k): by[k]=[PackedVector3Array(),PackedVector3Array(),PackedVector2Array(),PackedInt32Array()]
		var a:=Vector3(V[i],V[i+1],V[i+2]);var b:=Vector3(V[i+3],V[i+4],V[i+5]);var d:=(b-a).normalized();var q:Array=by[k];var o:int=q[0].size();q[0].append_array([a,a,b,b]);q[1].append_array([d,d,d,d]);q[2].append_array([Vector2(0,0),Vector2(1,0),Vector2(0,1),Vector2(1,1)]);q[3].append_array([o,o+1,o+2,o+1,o+3,o+2])
	for k in by: var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=by[k][0];a[Mesh.ARRAY_NORMAL]=by[k][1];a[Mesh.ARRAY_TEX_UV]=by[k][2];a[Mesh.ARRAY_INDEX]=by[k][3];var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);var i:=MeshInstance3D.new();i.mesh=m;i.material_override=wmat;i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;i.visibility_range_end=130;add_child(i)
var farh:PackedFloat32Array # rilievo oltre il campo, un punto ogni 16 metri
func _far()->void:
	var F:=_slice(J.far).to_float32_array()
	if sc.has("rov"): F.reverse()
	farh=F;var P:=PackedVector3Array();var N:=PackedVector3Array();var U:=PackedVector2Array();var I:=PackedInt32Array()
	for j in 161: for i in 161:
		var x:=i*16.0-1280;var z:=j*16.0-1280;var ins:=absf(x)<96 and absf(z)<196;P.append(Vector3(x,F[j*161+i]-(9.0 if ins else 1.1),z));U.append(Vector2(x,z)*.09);var a:=F[j*161+maxi(0,i-1)]-F[j*161+mini(160,i+1)];var b:=F[maxi(0,j-1)*161+i]-F[mini(160,j+1)*161+i];N.append(Vector3(a,32,b).normalized())
	for j in 160: for i in 160: var a:=j*161+i;I.append_array([a,a+1,a+161,a+1,a+162,a+161])
	var a:=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=P;a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_INDEX]=I;var m:=ArrayMesh.new();m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);var i:=MeshInstance3D.new();i.mesh=m;var g:Dictionary=sc.ground
	var s:=ShaderMaterial.new();s.shader=load("res://shaders/far.gdshader")
	var base:="burned_ground_01" if g.snow>.3 else "brown_mud_03"
	for e in [["ta",_t(base+"_d")],["ma",_t(base+"_m")],["tb",_t("snow_02_d" if g.snow>.3 else "sparse_grass_d")],["chalk",g.chalk],["grass",g.grass],["snow",g.snow],["wet",g.wet],["shell",.25 if g.chalk>.5 else 1.0]]: s.set_shader_parameter(e[0],e[1])
	i.material_override=s;i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(i)
# ciuffo: fili sottili e curvi, qualche filo secco spezzato, spighe; nb fili, ns tratti per filo, lw larghezza, sz ampiezza
func _tuft(nb:int,ns:int,lw:float,sz:float,ears:int)->ArrayMesh:
	var V:=PackedVector3Array()
	var N:=PackedVector3Array()
	var U:=PackedVector2Array()
	var U2:=PackedVector2Array()
	var I:=PackedInt32Array()
	for b in nb+ears:
		var ear:=b>=nb
		var a:=randf()*TAU
		var q:=Vector3(rnd(-.18,.18)*sz,0,rnd(-.18,.18)*sz)
		var y:float=(.08+pow(randf(),2)*.30)*(1.0 if sz<1.5 else 1.3) if not ear else rnd(.34,.46)
		var wd:float=rnd(.6,1.25)*lw if not ear else .0016
		var l:float=rnd(.03,.16)*(1.0 if not ear else .45)
		var brk:=.55 if not ear and randf()<.16 else 9.0 # filo piegato a meta'
		var c:=cos(a)
		var sn:=sin(a)
		var o:=V.size()
		var id:=randf()
		var kind:=2.0 if ear else 0.0
		for k in ns+1:
			var t:=float(k)/ns
			var h:=y*t
			var out:=l*t*t
			if t>brk:
				h=y*(brk-(t-brk)*.7)
				out=l*brk*brk+(t-brk)*y*.8
			var p:=q+Vector3(sn*out,h,c*out)
			var ww:float=wd*(1.0-pow(t,1.7)*.92)
			if ear and t>.7: ww=.0065 if k<ns else .001
			var side:=Vector3(c,0,-sn)*ww
			var nn:=Vector3(sn,.35,c).normalized()
			if k==ns:
				V.append(p)
				N.append(nn)
				U.append(Vector2(t,kind))
				U2.append(Vector2(id,0))
			else:
				for e in [-1.0,1.0]:
					V.append(p+side*e)
					N.append((nn+Vector3(c,0,-sn)*e*.5).normalized())
					U.append(Vector2(t,kind))
					U2.append(Vector2(id,e))
				if k<ns-1: I.append_array([o+k*2,o+k*2+1,o+k*2+2,o+k*2+1,o+k*2+3,o+k*2+2])
				else: I.append_array([o+k*2,o+k*2+1,o+k*2+2])
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=V;a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_TEX_UV2]=U2;a[Mesh.ARRAY_INDEX]=I
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
func _poppy()->ArrayMesh:
	var V:=PackedVector3Array()
	var N:=PackedVector3Array()
	var U:=PackedVector2Array()
	var U2:=PackedVector2Array()
	var I:=PackedInt32Array()
	var cn:=[]
	for f in 3:
		var x:=rnd(-.15,.15)
		var z:=rnd(-.15,.15)
		var y:=rnd(.25,.45)
		var o:=V.size()
		V.append_array([Vector3(x-.004,0,z),Vector3(x+.004,0,z),Vector3(x,y,z)])
		U.append_array([Vector2(0,0),Vector2(0,0),Vector2(1,0)])
		I.append_array([o,o+1,o+2])
		# corolla a coppa: quattro petali larghi e sovrapposti, fondo scuro, orlo ondulato
		var o2:=V.size()
		for k in 4:
			var a:=k*TAU/4+f
			var q:=V.size()
			var up:=.006*(k%2)
			V.append(Vector3(x,y-.003,z))
			U.append(Vector2(0,1))
			for e in 3:
				var b:=a+(e-1)*.62
				V.append(Vector3(x+cos(b)*.020,y+.010+up,z+sin(b)*.020))
				U.append(Vector2(.45,1))
			for e in 4:
				var b:=a+(e-1.5)*.60
				var r:=.030+.005*(e%2)
				V.append(Vector3(x+cos(b)*r,y+.026+up+.007*(e%2),z+sin(b)*r))
				U.append(Vector2(1,1))
			I.append_array([q,q+1,q+2,q,q+2,q+3,q+1,q+4,q+5,q+1,q+5,q+2,q+2,q+5,q+6,q+2,q+6,q+3,q+3,q+6,q+7])
		cn.append([o2,V.size(),Vector3(x,y,z)])
	for i in V.size():
		N.append(Vector3.UP)
		U2.append(Vector2(i%7*.14,0))
	for c in cn: for i in range(c[0],c[1]):
		N[i]=(V[i]-c[2]+Vector3(0,.02,0)).normalized()
		U2[i]=Vector2(c[2].x*3.0+.5,0)
	var a:=[]
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX]=V;a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TEX_UV]=U;a[Mesh.ARRAY_TEX_UV2]=U2;a[Mesh.ARRAY_INDEX]=I
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
var carpets:Array[Carpet]=[]
func _carpet(g:ShaderMaterial,ms:Array,count:int,S:float,n:int,lodd:Array)->void:
	g.set_shader_parameter("S",S)
	gmat.append(g)
	# dal secondo livello in poi l'erba usa la copia senza vettori di movimento
	var g2:ShaderMaterial=g
	if g.get_meta("erba") and not g.has_meta("ora"):
		g2=g.duplicate()
		_ora(g2)
		gmat.append(g2)
	var c:=Carpet.new()
	add_child(c)
	c.setup(self,g,g2,ms,count,S,n,lodd)
	carpets.append(c)
func _gmat(sh:String,ps:Array)->ShaderMaterial:
	var g:=ShaderMaterial.new()
	g.shader=load("res://shaders/%s.gdshader"%sh)
	g.set_meta("erba",sh=="grass")
	if sh=="grass" and ps.any(func(e): return e[0]=="inner"): _ora(g)
	for e in [["hmap",hmap],["rum",rum.get_texture()],["splat",vp.get_texture()],["grass",sc.ground.grass],["pit",ptex]]+ps: g.set_shader_parameter(e[0],e[1])
	return g
# chi usa TIME nei vertici viene disegnato con i vettori di movimento, cioe' calcolando ogni vertice due volte:
# oltre i sette metri l'ondeggiare e' meno di un pixel a fotogramma, e l'istante basta passarlo da update()
static func _ora(g:ShaderMaterial)->void:
	if not shc.has("grass_ora"):
		var s:=Shader.new()
		s.code=load("res://shaders/grass.gdshader").code.replace("TIME","ora")
		shc["grass_ora"]=s
	g.shader=shc["grass_ora"]
	g.set_meta("ora",true)
func _grass()->void:
	# un po' piu' rada di prima: campi calpestati e bombardati, e si vede meglio chi striscia
	var hi:bool=Q.i>1
	if hi: _carpet(_gmat("grass",[]),[_tuft(22,4,.0052,1.0,3),_tuft(12,2,.0084,1.0,2),_tuft(9,1,.0125,1.0,0)],int(Q.grass*1.08),46.0,8,[7.5,14.0])
	else: _carpet(_gmat("grass",[]),[_tuft(11,2,.0080,1.0,2),_tuft(8,1,.0135,1.0,0)],int(Q.grass*.84),46.0,8,[11.0])
	# strato largo: comincia dove quello fitto si dirada
	_carpet(_gmat("grass",[["inner",9.0]]),[_tuft(9,2,.021,1.9,1),_tuft(9,1,.036,2.1,0)],int(Q.grass*.68),120.0,14,[26.0])
	if sc.ground.poppy: _carpet(_gmat("grass",[["poppy",true]]),[_poppy()],int(Q.grass/9),46.0,6,[7.5])
# sacco pieno: piu' alto e panciuto del modello, con il fondo piatto
func _plump(b:Mesh)->ArrayMesh:
	var a:=b.surface_get_arrays(0)
	var V:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	for i in V.size():
		var p:=V[i]
		p.x*=1.03;p.z*=1.10
		p.y=p.y*(1.42 if p.y>0 else 1.12)
		V[i]=p
	a[Mesh.ARRAY_VERTEX]=V
	var m:=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
	return m
# il rilievo disegnato arretra dietro i rivestimenti: senza, i triangoli del terreno bucano assi e lamiere
var V:PackedFloat32Array
func _hv(a:int,n:int)->PackedFloat32Array:
	var o:=H.slice(a,a+n)
	for i in n: o[i]+=V[a+i]
	return o
func _unreveal(x:float,z:float,R:float)->void:
	for j in range(maxi(0,floori((z-R+200)*4)),mini(GZ-1,ceili((z+R+200)*4))+1):
		for i in range(maxi(0,floori((x-R+100)*4)),mini(GX-1,ceili((x+R+100)*4))+1):
			if Vector2(i*CELL-100-x,j*CELL-200-z).length()<R: V[j*GX+i]=0.0
# sotto un tetto il rilievo si abbassa solo per l'occhio: niente spunzoni di terra che bucano le pareti
func _sinkr(x0:float,x1:float,z0:float,z1:float,y:float,on:bool)->Rect2i:
	var i0:=clampi(ceili((minf(x0,x1)+100)*4),0,GX-1);var i1:=clampi(floori((maxf(x0,x1)+100)*4),0,GX-1);var j0:=clampi(ceili((minf(z0,z1)+200)*4),0,GZ-1);var j1:=clampi(floori((maxf(z0,z1)+200)*4),0,GZ-1)
	for j in range(j0,j1+1): for i in range(i0,i1+1):
		var o:=j*GX+i
		if not on: V[o]=0.0
		elif H[o]>y: V[o]=minf(V[o],y-H[o])
	return Rect2i(i0,j0,i1-i0+1,j1-j0+1)
func _sink(r:Dictionary,on:bool)->void:
	var A:=[]
	if r.has("nicchia"): A.append(_sinkr(r.x-r.hw0-.25,r.x+r.hw0+.25,r.z0-r.s*.55,r.z0+r.s*.85,r.f-.05,on))
	else:
		A.append(_sinkr(r.x-r.w*.5-.42,r.x+r.w*.5+.42,r.z-r.d*.5-.42,r.z+r.d*.5+.42,r.f-.05,on));A.append(_sinkr(r.x-1.02,r.x+1.02,r.z0-r.s*.05,r.z2,r.f-.30,on))
	if on or img==null: return
	for q in A:
		for j in range(q.position.y,q.end.y): img.blit_rect(Image.create_from_data(q.size.x,1,false,Image.FORMAT_RF,_hv(j*GX+q.position.x,q.size.x).to_byte_array()),Rect2i(0,0,q.size.x,1),Vector2i(q.position.x,j))
	dirty=true
func _revet()->void:
	V.resize(GX*GZ)
	var seen:={}
	var back:={"plank":[],"wattle":[],"iron":[]}
	for m in dyn:
		if not back.has(m.kind): continue
		var hw:float={"plank":.31,"wattle":.58,"iron":.57}[m.kind]
		for i in m.p.size():
			var t:Transform3D=it(m,i)
			var c:=t.origin
			var n:=t.basis.z.normalized()
			if absf(n.y)>.5: continue
			n.y=0;n=n.normalized()
			var a:=h(c.x+n.x*.5,c.z+n.z*.5)
			var b:=h(c.x-n.x*.5,c.z-n.z*.5)
			if absf(a-b)<.35: continue
			if a>b: n=-n
			var u:=Vector3(n.z,0,-n.x)
			var B:=Basis(u*t.basis.get_scale().x,Vector3(0,t.basis.get_scale().y,0),n)
			back[m.kind].append(Transform3D(B,c))
			var k:=Vector3i(roundi(c.x*8),0,roundi(c.z*8))
			if seen.has(k): continue
			seen[k]=true
			var f:=minf(a,b)-.03
			for j in range(floori((c.z-.75+200)*4),ceili((c.z+.75+200)*4)+1):
				for q in range(floori((c.x-.75+100)*4),ceili((c.x+.75+100)*4)+1):
					var d:=Vector3(q*CELL-100-c.x,0,j*CELL-200-c.z)
					var s:=d.dot(n)
					if s<-.27 or s>.36 or absf(d.dot(u))>hw+.10: continue
					var o:=clampi(j,0,GZ-1)*GX+clampi(q,0,GX-1)
					if H[o]>f: V[o]=minf(V[o],f-H[o])
	for r in rooms: _sink(r,true)
	for q in J.get("nic",[]): _sinkr(q.x-q.hw-.25,q.x+q.hw+.25,q.z-q.s*.55,q.z+q.s*.85,q.f-.05,true)
	img=Image.create_from_data(GX,GZ,false,Image.FORMAT_RF,_hv(0,GX*GZ).to_byte_array())
	hmap.update(img)
	# terra di riporto dietro ai pannelli: faccia, cima e fianchi
	var mt:=StandardMaterial3D.new()
	mt.uv1_triplanar=true;mt.uv1_world_triplanar=true;mt.uv1_scale=Vector3.ONE*.5
	mt.albedo_texture=_t("excavated_soil_wall_d");mt.normal_enabled=true;mt.normal_texture=_t("excavated_soil_wall_n")
	mt.albedo_color=Color(.50,.45,.38).lerp(Color(.80,.76,.66),sc.ground.chalk*.7);mt.roughness=.95;mt.cull_mode=BaseMaterial3D.CULL_DISABLED
	for k in back:
		var hw:float={"plank":.32,"wattle":.58,"iron":.57}[k]
		var y0:float={"plank":-.115,"wattle":-.8,"iron":-.8}[k]
		var y1:float={"plank":.10,"wattle":.66,"iron":.62}[k]
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var Z:=-.045 if k!="wattle" else -.075
		var Y:=-.40
		for q in [[Vector3(-hw,y0,Z),Vector3(hw,y0,Z),Vector3(hw,y1,Z),Vector3(-hw,y1,Z),Vector3(0,0,1)],[Vector3(-hw,y1,Z),Vector3(hw,y1,Z),Vector3(hw,y1-.02,Y),Vector3(-hw,y1-.02,Y),Vector3(0,1,0)]]:
			for i in [0,2,1,0,3,2]:
				st.set_normal(q[4]);st.add_vertex(q[i])
		var me:=st.commit()
		for l in _cells(back[k]):
			var b:=PackedFloat32Array()
			for t in l: b.append_array(_row(t))
			_multi(me,mt,b,l.size(),{"cast":false,"far":70,"dyn":true,"k":.8,"kind":"","settle":0})
# zolle e sassi veri attorno alla camera
func _clods()->void:
	var n:=int(Q.grass*.20)
	if n<800: return
	# oltre i nove metri un sasso e' alto pochi pixel: bastano meta' delle facce
	var L:=[]
	for f in [[7,4],[5,2]]:
		var sm:=SphereMesh.new()
		sm.radius=1.0;sm.height=2.0;sm.radial_segments=f[0];sm.rings=f[1]
		var a:=sm.get_mesh_arrays()
		var P:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for i in P.size(): P[i]*=1.0+.55*noise.get_noise_3dv(P[i]*1.7)
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in a[Mesh.ARRAY_INDEX]: st.add_vertex(P[i])
		st.generate_normals()
		L.append(st.commit())
	_carpet(_gmat("clod",[["td",_t("brown_mud_rocks_01_d")],["tn",_t("brown_mud_rocks_01_n")],["chalk",sc.ground.chalk],["snow",sc.ground.snow],["wet",sc.ground.wet]]),L,n,36.0,6,[9.0])
# onda di uno sparo o di uno scoppio: l'erba si piega e torna su
var gu:=[Vector4(0,0,0,-99),Vector4(0,0,0,-99)]
var gui:=0
var gut:=0.0
func gust(x:float,z:float,r:float)->void:
	gu[gui]=Vector4(x,z,r,gut);gui=1-gui
	for m in gmat: if m.get_meta("erba"): m.set_shader_parameter("gu0",gu[0]);m.set_shader_parameter("gu1",gu[1])
# --- cannocchiale: a tredici gradi di campo un oggetto a 150 metri e' grande come uno a venti. Le soglie di distanza si
# moltiplicano per l'ingrandimento, cosi' trincee, assi e uomini lontani si vedono con il dettaglio giusto
var foco=null # punto guardato: li' si dispongono erba e zolle
var lenti:=[]
var lenk:=0.0
var lenr:=[] # corpi gia' trattati
func lente(k:float)->void:
	for e in lenti:
		if is_instance_valid(e[0]):
			e[0].visibility_range_begin=e[1]
			e[0].visibility_range_end=e[2]
			e[0].remove_meta("lente")
	lenti.clear()
	for r in lenr: if is_instance_valid(r): r.remove_meta("lente")
	lenr.clear()
	lenk=k
	if get_parent().get("oz")!=null: get_parent().oz.rovine(k<=0)
	if k>0: lente_su(get_parent())
func lente_su(r:Node)->void:
	if lenk<=0 or r.has_meta("lente"): return
	r.set_meta("lente",true)
	lenr.append(r)
	for n:GeometryInstance3D in r.find_children("*","GeometryInstance3D",true,false):
		if n.has_meta("lente") or n.visibility_range_begin<=0 and n.visibility_range_end<=0: continue
		lenti.append([n,n.visibility_range_begin,n.visibility_range_end])
		n.set_meta("lente",true)
		n.visibility_range_begin*=lenk
		n.visibility_range_end*=lenk
func update(cam:Vector3)->void:
	if not spor.is_empty(): _spedisci()
	gut+=get_process_delta_time()
	for m in gmat: if gut-maxf(gu[0].w,gu[1].w)<2.5: m.set_shader_parameter("gut",gut)
	prT-=get_process_delta_time()
	if prT<0 or camp.distance_to(cam)>4.0: prT=.6;_near_probes(cam)
	camp=cam
	if dirty: hmap.update(img);dirty=false
	if pdirty: ptex.update(pimg);pdirty=false
	if foco!=null: cam=foco
	for g in gmat:
		g.set_shader_parameter("cam",Vector2(cam.x,cam.z))
		if g.has_meta("ora"): g.set_shader_parameter("ora",gut)
	for c in carpets: c.update(Vector2(cam.x,cam.z))
	if not stq.is_empty():
		var k:float=vp.size.y/D;var n:=mini(stq.size(),2500);var l:=stq.slice(0,n);for s in l: if s.size()<9: s.append(k)
		stq=stq.slice(n);painter.q=l;painter.queue_redraw();vp.render_target_update_mode=SubViewport.UPDATE_ONCE

# --- volumi solidi (bunker): fermano proiettili, vista e movimento
var blocks:Array=[] # {"bb":AABB,"p":[AABB],...}
var bunk:Array=[]
var bars:Array=[]
var inter:Array=[]
var hitn=null
func box_ray(a:Vector3,b:Vector3):
	var best=null
	var bd:=1e18
	for g in blocks:
		if g.bb.intersects_segment(a,b)==null and not g.bb.has_point(a):
			continue
		for q:AABB in g.p:
			var r=q.intersects_segment(a,b)
			if r!=null:
				var d:float=a.distance_squared_to(r)
				if d<bd:
					bd=d
					best=r
					var c:Vector3=(r-q.get_center())/(q.size*.5)
					var n:=c.abs()
					hitn=Vector3(signf(c.x),0,0) if n.x>n.y and n.x>n.z else (Vector3(0,signf(c.y),0) if n.y>n.z else Vector3(0,0,signf(c.z)))
	return best
func solid(x:float,z:float,y:float,hh:=1.7)->bool:
	for g in blocks:
		if x<g.bb.position.x-.3 or x>g.bb.end.x+.3 or z<g.bb.position.z-.3 or z>g.bb.end.z+.3:
			continue
		for q:AABB in g.p:
			if x>q.position.x-.22 and x<q.end.x+.22 and z>q.position.z-.22 and z<q.end.z+.22 and y+hh>q.position.y and y+.35<q.end.y:
				return true
	return false
# --- usura delle trincee: ogni granata indebolisce un tratto, i colpi piu' pesanti lo fanno franare subito
var worn:={}
func wear(x:float,z:float,p:float)->bool:
	if in_trench(x,z)==0 and in_trench(x,z+1.0)==0 and in_trench(x,z-1.0)==0 and in_trench(x+1.0,z)==0 and in_trench(x-1.0,z)==0:
		return false
	for r in roofs:
		if r.has("bk") and absf(x-r.x)<2.6 and absf(z-r.z)<3.0:
			return false
	var k:=Vector2i(floori(x/4),floori(z/4))
	worn[k]=worn.get(k,0.0)+p*rnd(.7,1.3)
	if worn[k]<1.75:
		return false
	worn[k]=0.0
	return true
func collapse(x:float,z:float,R:float)->void:
	if absf(x)>95 or absf(z)>195:
		return
	# quota dei bordi, presa fuori dallo scavo
	var rim:=0.0
	var n:=0
	for i in 16:
		var a:=i*TAU/16
		var q:=Vector2(x+cos(a)*(R+1.4),z+sin(a)*(R+1.4))
		if in_trench(q.x,q.y)==0:
			rim+=h(q.x,q.y)
			n+=1
	rim=rim/n if n>0 else h(x,z)+1.4
	var E:=R*1.5
	var i0:=maxi(0,floori((x-E+100)*4))
	var i1:=mini(GX-1,ceili((x+E+100)*4))
	var j0:=maxi(0,floori((z-E+200)*4))
	var j1:=mini(GZ-1,ceili((z+E+200)*4))
	for j in range(j0,j1+1):
		for i in range(i0,i1+1):
			var px:=i*CELL-100.0
			var pz:=j*CELL-200.0
			var l:=Vector2(px-x,pz-z).length()/E*(1.0+.22*noise.get_noise_2d(px*1.3,pz*1.3))
			if l>=1.0:
				continue
			var k:=smoothstep(1.0,.35,l)
			var o:=j*GX+i
			var g:=noise.get_noise_2d(px*2.6,pz*2.6)*.16
			if mask[o]>0 or H[o]<rim-.5:
				# la terra scivola sul fondo: resta un cumulo che si puo' scalare
				H[o]=maxf(H[o],lerpf(H[o],rim-.72+g,k*.86))
			else:
				H[o]=lerpf(H[o],rim-.42+g,k*.8)
			H0[o]=H[o]
	_unreveal(x,z,E)
	for j in range(j0,j1+1):
		var a:=j*GX+i0
		img.blit_rect(Image.create_from_data(i1-i0+1,1,false,Image.FORMAT_RF,_hv(a,i1-i0+1).to_byte_array()),Rect2i(0,0,i1-i0+1,1),Vector2i(i0,j))
	_retile(x,z,R)
	stain(x,z,R*1.7,.85,0,.2)
	stain(x,z,R*1.2,.7,0,.15)
	_sweep(x,z,R*.95)
	_sweep(x,z,R*.95)
	loosen(x,z,R*1.6+1.5)
	_unboard(x,z,R*1.4+.4)
	# rottami di legno e zolle che affiorano dalla frana
	var tf:Array=[]
	for i in 9:
		var a:=randf()*TAU
		var d:=R*sqrt(randf())
		var p:=Vector3(x+cos(a)*d,0,z+sin(a)*d)
		p.y=h(p.x,p.z)+.02
		tf.append(Transform3D(Basis.from_euler(Vector3(rnd(-.5,.5),randf()*TAU,rnd(-.4,.4))).scaled(Vector3.ONE*rnd(.8,1.5)),p))
	# erano pezzi fissi: alla frana successiva il suolo scendeva e loro restavano per aria. Ora sono oggetti come gli altri
	if meshes.has("plank"):
		var bf:=PackedFloat32Array()
		for t in tf.slice(0,6): bf.append_array(_row(t))
		_multi1(meshes["plank"],mats_kind["plank"],bf,6,{"cast":true,"far":70,"dyn":true,"k":.9,"kind":"asse","settle":0})
		for i in 6: loose.append([dyn[-1],i,Transform3D(tf[i].basis,tf[i].origin+Vector3(0,rnd(.25,.7),0)),Vector3(rnd(-1,1),rnd(.3,1.6),rnd(-1,1)),rnd(2,6)])
	dug=dug.filter(func(q):return Vector2(q[0]-x,q[1]-z).length()>R+.8)
	inter=inter.filter(func(q):return q.t=="deposito" or Vector2(q.x-x,q.z-z).length()>R+.8)
	lamps=lamps.filter(func(q):return Vector2(q.x-x,q.z-z).length()>R+1.0)
	for i in range(roofs.size()-1,-1,-1):
		if not roofs[i].has("bk") and Vector2(roofs[i].x-x,roofs[i].z-z).length()<R:
			roofs.remove_at(i)
# danni visibili sul riparo prima del crollo
func crack(q:Dictionary,p:Vector3)->void:
	var c:Vector3=q.bb.get_center()
	for e in q.nodes:
		if randf()<.5:
			var t:Transform3D=e.node.transform
			e.node.transform=Transform3D(t.basis*Basis.from_euler(Vector3(rnd(-.02,.02),rnd(-.02,.02),rnd(-.025,.025))),t.origin+Vector3(rnd(-.03,.03),rnd(-.05,.0),rnd(-.03,.03)))
	_sweep(p.x,p.z,1.4)
	if is_instance_valid(q.mound):
		q.mound.position.y-=.05
	stain(c.x,c.z+2.6,1.6,.8,0,.3)
# toglie il riparo dal mondo e restituisce i pezzi da far cadere
func break_block(q:Dictionary)->Array:
	blocks.erase(q)
	if q.has("sb") and is_instance_valid(q.sb):
		q.sb.collision_layer=0
		q.sb.queue_free()
	bunk.erase(q.x)
	# chi era caduto li' sopra o li' dentro torna a muoversi
	moved.append(Vector3(q.bb.get_center().x,q.bb.get_center().z,3.2))
	for i in range(roofs.size()-1,-1,-1):
		if roofs[i].has("bk") and is_equal_approx(roofs[i].x,q.x) and absf(roofs[i].z-q.bb.get_center().z)<3:
			roofs.remove_at(i)
	if is_instance_valid(q.mound):
		q.mound.queue_free()
	_sweep(q.bb.get_center().x,q.bb.get_center().z,2.4)
	lamps=lamps.filter(func(l):return Vector2(l.x-q.x,l.z-q.bb.get_center().z).length()>3.2)
	var out:=[]
	for e in q.nodes:
		out.append({"node":e.node,"size":e.size,"tf":Transform3D(e.node.global_transform.basis.orthonormalized(),e.node.global_position)})
	return out
# --- barricate: sacchi di traverso nella trincea, da scavalcare o aggirare
func _bars()->void:
	var rg:=RandomNumberGenerator.new()
	rg.seed=41
	for k in [-1,-2,-3,5]:
		if k!=5 and not tr.has(k):
			continue
		var want:int={-1:4,-2:3,-3:3,5:3}[k]
		for i in 160:
			if want<=0:
				break
			var a:=rg.randi_range(3,nodes.size()-4)
			var q:=nodes[a]
			var q2:=nodes[a+1]
			if int(q.y)!=k or int(q2.y)!=k or q.z>-20 or absf(q.x)>58:
				continue
			var u:=Vector2(q2.x-q.x,q2.z-q.z).normalized()
			if k!=5 and absf(u.y)>.25:
				continue
			var bad:=false
			for b in bars:
				if Vector2(b.x-q.x,b.z-q.z).length()<17:
					bad=true
			for m in mgx.get(k,[]):
				if absf(m-q.x)<6 and k!=5:
					bad=true
			for r in rooms:
				if absf(r.x-q.x)<3.4 and absf(r.z-q.z)<7:
					bad=true
			for j in nodes.size():
				if int(nodes[j].y)!=k and Vector2(nodes[j].x-q.x,nodes[j].z-q.z).length()<2.6:
					bad=true
					break
			if bad:
				continue
			want-=1
			var fy:=h(q.x,q.z)
			for b in range(-7,8):
				for c in range(-7,8):
					var gi:=roundi((q.x+100)*4)+b
					var gj:=roundi((q.z+200)*4)+c
					var dx:=gi*CELL-100-q.x
					var dz:=gj*CELL-200-q.z
					if absf(dx*u.x+dz*u.y)<.34 and absf(-dx*u.y+dz*u.x)<1.35 and mask[gj*GX+gi]>0:
						H[gj*GX+gi]=maxf(H[gj*GX+gi],fy+.98)
			bars.append({"x":q.x,"z":q.z,"u":u,"k":k,"y":fy})
# --- appoggio degli oggetti: niente resta a mezz'aria
var loose:Array=[] # [gruppo, indice, trasformata, tipo]: li fa cadere game.gd con la fisica vera
var camp:=Vector3.ZERO
const LK:=["bag","log","strut","post","ladder","frame","plank","wattle","iron","duck"]
func _bagh(L:Array=dyn,cx:=0.0,cz:=0.0,E:=1e9)->Dictionary:
	var o:={}
	for m in L:
		if m.kind!="bag": continue
		for p:Vector3 in m.p:
			if p.y<-50 or absf(p.x-cx)>E or absf(p.z-cz)>E: continue
			var k:=Vector2i(floori(p.x*2),floori(p.z*2))
			if not o.has(k): o[k]=[]
			o[k].append(p)
	return o
static func _on_bag(H2:Dictionary,p:Vector3)->bool:
	var k:=Vector2i(floori(p.x*2),floori(p.z*2))
	for a in range(-1,2): for b in range(-1,2):
		for q in H2.get(k+Vector2i(a,b),[]):
			var d:float=p.y-q.y
			if d>.07 and d<.34 and Vector2(p.x-q.x,p.z-q.z).length()<.44: return true
	return false
# sacchi appoggiati male fin dall'inizio: scivolano sul terreno piu' vicino o scendono
func seat_bags()->void:
	for pass_ in 3:
		var B:=_bagh();var n:=0
		for m in dyn:
			if m.kind!="bag": continue
			for i in m.p.size():
				var p:Vector3=m.p[i]
				if p.y<-50 or p.y-gy(p.x,p.z,p.y+.3)<.22 or roofed(p.x,p.z) or _on_bag(B,p): continue
				var t:Transform3D=it(m,i);var ok:=false
				for r in [.15,.3,.45,.62]:
					for a in 12:
						var q:=Vector2(p.x+cos(a*TAU/12)*r,p.z+sin(a*TAU/12)*r);var g:=h(q.x,q.y)
						if g>p.y-.30 and g<p.y+.06:
							t.origin=Vector3(q.x,g+.09,q.y);ok=true;break
					if ok: break
				if not ok: t=rest_on(t,.09)
				m.p[i]=t.origin;si(m,i,t);n+=1
		if n==0: break
# distende un oggetto sul suolo, inclinato come il terreno
func rest_on(t:Transform3D,up:float,tall:=false)->Transform3D:
	var o:=t.origin;var s:=t.basis.get_scale();var n:=normal(o.x,o.z)
	if tall:
		# pali e scale si coricano
		var l:=t.basis.x-n*t.basis.x.dot(n);l=l.normalized() if l.length()>.05 else n.cross(Vector3.RIGHT).normalized();return Transform3D(Basis(l.cross(n).normalized(),l,n).scaled_local(s),Vector3(o.x,h(o.x,o.z)+up,o.z))
	var f:=t.basis.z.normalized();f=(f-n*f.dot(n))
	if f.length()<.2: f=n.cross(Vector3.RIGHT)
	f=f.normalized();return Transform3D(Basis(n.cross(f).normalized(),n,f).scaled_local(s),Vector3(o.x,h(o.x,o.z)+up,o.z))
# vero se il pezzo ha ancora qualcosa che lo regge
func held(m:Dictionary,i:int,t:Transform3D,B:Dictionary)->bool:
	var p:Vector3=t.origin
	match m.kind:
		"bag": return p.y-gy(p.x,p.z,p.y+.3)<.24 or _on_bag(B,p)
		"plank","wattle","iron":
			# un rivestimento sta su finche' dietro c'e' la parete
			var n:=t.basis.z.normalized()*.45;return maxf(h(p.x+n.x,p.z+n.z),h(p.x-n.x,p.z-n.z))>p.y-.15
		"log","strut":
			# una trave ha bisogno di tutte e due le estremita'
			var bb:AABB=m.mm.mesh.get_aabb();var ax:=0 if bb.size.x>=bb.size.z else 2;if bb.size.y>maxf(bb.size.x,bb.size.z): ax=1
			var n:=0
			for e in [-.47,.47]:
				var q:=bb.get_center();q[ax]+=bb.size[ax]*e;var w2:=t*q;var ok:=false
				for a in 6: if h(w2.x+cos(a*TAU/6)*.35,w2.z+sin(a*TAU/6)*.35)>w2.y-.32: ok=true;break
				n+=int(ok)
			return n==2
	return poggia(m.mm.mesh.get_aabb(),t,m.kind in ["ladder","frame","door","post"])
# un oggetto sta fermo solo se il suolo lo tocca da tutte e due le parti del suo centro: uno spigolo solo non basta.
# Chi e' in piedi per mestiere (scale, stipiti, paletti) si accontenta della base, finche' la parete gli sta dietro
func poggia(bb:AABB,t:Transform3D,ritto:=false)->bool:
	var c:=t*bb.get_center()
	if ritto:
		var lo:=1e9;var hi:=-1e9;var tp:=c
		for k in 8:
			var q:=t*bb.get_endpoint(k)
			lo=minf(lo,q.y-h(q.x,q.z))
			if q.y>hi: hi=q.y;tp=q
		if lo>.14: return false
		if bb.size.y*t.basis.y.length()<1.75: return true
		for k in 8: if h(tp.x+cos(k*TAU/8)*.6,tp.z+sin(k*TAU/8)*.6)>tp.y-1.1: return true
		return false
	var s:=bb.size*t.basis.get_scale();var a:=0
	if s[1]>s[a]: a=1
	if s[2]>s[a]: a=2
	var b:=(a+1)%3;var d:=(a+2)%3
	var U:=t.basis[a].normalized()*s[a]*.5;var V:=t.basis[b].normalized()*s[b]*.5;var W2:=t.basis[d].normalized()*s[d]*.5
	var su:=absf(U.y)+absf(V.y)+absf(W2.y)
	var Ph:=Vector2(U.x,U.z);var L:=Ph.length()
	if L<.05: Ph=Vector2(1,0);L=1.0
	Ph/=L
	var mn:=1e9;var mx:=-1e9;var n:=0
	for i in [-1.0,-.5,0.0,.5,1.0]: for j in [-1.0,0.0,1.0]: for k in [-1.0,1.0]:
		var o:Vector3=U*i+V*j+W2*k
		if o.y>su*.2: continue
		var q:=c+o
		if q.y-gy(q.x,q.z,c.y+.1)>.085: continue
		var e:=Vector2(o.x,o.z).dot(Ph);mn=minf(mn,e);mx=maxf(mx,e);n+=1
	return n>1 and mn<=.06 and mx>=-.06 or n>0 and s[a]<.22
var fallb:Array=[]
var liberi:Array=[] # oggetti che non stanno in un gruppo: telefoni, carte, bottiglie, periscopi
func _unboard(x:float,z:float,R:float)->void:
	for n in liberi.duplicate():
		if not is_instance_valid(n): liberi.erase(n);continue
		var q:Vector3=n.global_position
		if Vector2(q.x-x,q.z-z).length()<R+1.0 and not roofed(q.x,q.z) and not poggia(n.mesh.get_aabb(),n.global_transform,true): liberi.erase(n);fallb.append(n)
	for b in boards.duplicate(): if Vector2(b.p.x-x,b.p.z-z).length()<R: boards.erase(b);fallb.append(b.n)
func loosen(x:float,z:float,E:float)->void:
	var B:={};var L:=near_dyn(x,z,E)
	# bastano i sacchi li' attorno: prima si ripassavano tutti quelli del campo a ogni granata
	if L.any(func(m):return m.kind=="bag"): B=_bagh(L,x,z,E+1.2)
	for m in L:
		if m.wr>0 or m.settle or m.get("fix",false): continue
		for i in m.p.size():
			var p:Vector3=m.p[i]
			if p.y<-50 or absf(p.x-x)>E or absf(p.z-z)>E or rfi(p.x,p.z)>0 or roofed(p.x,p.z): continue
			var t:Transform3D=it(m,i)
			if held(m,i,t,B): continue
			if Vector2(p.x-camp.x,p.z-camp.z).length()<75: loose.append([m,i,t])
			else:
				var s:Vector3=m.mm.mesh.get_aabb().size*t.basis.get_scale();var tl:=s.y>maxf(s.x,s.z);t=rest_on(t,minf(minf(s.x,s.z) if tl else s.y,.2)*.5,tl);m.p[i]=t.origin;si(m,i,t)
# l'onda di uno scoppio: cassette, secchi, attrezzi, scorte delle nicchie. Le parti fisse le decide loosen()
func urto(c:Vector3,R:float,k:float,ci:int)->void:
	if Vector2(c.x-camp.x,c.z-camp.z).length()>60.0: return
	for m in near_dyn(c.x,c.z,R):
		if m.wr>0 or m.settle or m.get("terra",false) or not m.kind in ["","asse"]: continue
		var bb:AABB=m.mm.mesh.get_aabb()
		for i in m.p.size():
			var p:Vector3=m.p[i]
			if p.y<-50 or absf(p.x-c.x)>R or absf(p.z-c.z)>R: continue
			var t:Transform3D=it(m,i);var q:=t*bb.get_center();var d:=q-c;var L:=d.length()
			if L>R: continue
			var sz:Vector3=bb.size*t.basis.get_scale()
			if maxf(sz.x,maxf(sz.y,sz.z))>1.9 or m.riv and sz[sz.max_axis_index()]>.4: continue
			var a:=absi(sotto(q.x,q.z,q.y-.1))
			if a!=ci and a>0: continue
			if L>1.0 and not los(c+Vector3(0,.35,0),q+Vector3(0,.12,0)): continue
			var mass:=clampf(sz.x*sz.y*sz.z*320.0,.5,90.0)
			d.y=maxf(d.y,.25)
			loose.append([m,i,t,(d.normalized()+Vector3(0,.35,0))*k*rnd(5.0,8.0)/(1.0+L*.9)/pow(maxf(mass,1.0),.22),rnd(3,10)])
# --- buche: dove il suolo e' piu' basso di cio' che lo circonda non cresce niente
var pimg:Image
var ptex:ImageTexture
var pdirty:=false
func _pits()->void:
	var D2:=PackedByteArray();D2.resize(201*401)
	for j in 401: for i in 201:
		var o:=mini(j*4,GZ-1)*GX+mini(i*4,GX-1);var c:=H[o];var a:=0.0;var b:=0.0
		for e in [[1,0],[-1,0],[0,1],[0,-1]]:
			a+=H[clampi(j*4+e[1]*10,0,GZ-1)*GX+clampi(i*4+e[0]*10,0,GX-1)];b+=H[clampi(j*4+e[1]*18,0,GZ-1)*GX+clampi(i*4+e[0]*18,0,GX-1)]
		D2[j*201+i]=int(255*smoothstep(.10,.26,maxf(a*.25-c,b*.25-c-.05)))
	pimg=Image.create_from_data(201,401,false,Image.FORMAT_L8,D2);ptex=ImageTexture.create_from_image(pimg);tmat.set_shader_parameter("pit",ptex)
func pits(x:float,z:float,R:float)->void:
	if pimg==null: return
	var E:=R*1.35+.8
	for j in range(maxi(0,floori(z-E+200)),mini(400,ceili(z+E+200))+1): for i in range(maxi(0,floori(x-E+100)),mini(200,ceili(x+E+100))+1):
		var k:=smoothstep(E,E-.9,Vector2(i-100-x,j-200-z).length());if k>pimg.get_pixel(i,j).r: pimg.set_pixel(i,j,Color(k,k,k))
	pdirty=true
func bar_near(x:float,z:float,r:=1.3):
	for b in bars:
		if absf(b.x-x)<r and absf(b.z-z)<r:
			return b
	return null
# divide le istanze in celle di 24 m: la distanza di visibilita' si misura sul centro del gruppo
static func _cells(l:Array)->Array:
	var by:={}
	for t in l:
		var k:=Vector2i(floori(t.origin.x/24),floori(t.origin.z/24))
		if not by.has(k):
			by[k]=[]
		by[k].append(t)
	return by.values()
static func _unrow(b:PackedFloat32Array,k:int)->Transform3D:
	var o:=k*12
	return Transform3D(Vector3(b[o],b[o+4],b[o+8]),Vector3(b[o+1],b[o+5],b[o+9]),Vector3(b[o+2],b[o+6],b[o+10]),Vector3(b[o+3],b[o+7],b[o+11]))
# posizioni degli oggetti: copia tenuta qui. Chiederle al motore significa rileggerle dalla scheda grafica, e il gioco si
# ferma ad aspettarla. Le modifiche si raccolgono e partono tutte insieme, una volta per fotogramma
var spor:={} # gruppi da rispedire
func it(m:Dictionary,i:int)->Transform3D:
	var b:PackedFloat32Array=m.buf
	var t:=_unrow(b,i)
	if t.basis.x==Vector3.ZERO and t.basis.y==Vector3.ZERO: return Transform3D(Basis(),Vector3(t.origin.x,-99.0,t.origin.z))
	return t
func si(m:Dictionary,i:int,t:Transform3D)->void:
	var o:=i*12
	var b:PackedFloat32Array=m.buf
	if t.origin.y<-90.0:
		# tolto: resta un punto senza misura al suo posto, cosi' il gruppo non si allunga fino al centro della terra
		for q in [0,1,2,4,5,6,8,9,10]: b[o+q]=0.0
	else:
		b[o]=t.basis.x.x;b[o+1]=t.basis.y.x;b[o+2]=t.basis.z.x;b[o+3]=t.origin.x
		b[o+4]=t.basis.x.y;b[o+5]=t.basis.y.y;b[o+6]=t.basis.z.y;b[o+7]=t.origin.y
		b[o+8]=t.basis.x.z;b[o+9]=t.basis.y.z;b[o+10]=t.basis.z.z;b[o+11]=t.origin.z
	m.buf=b
	spor[m.mm]=m
func _spedisci()->void:
	for q:MultiMesh in spor: q.buffer=spor[q].buf
	spor.clear()
static func _row(t:Transform3D)->Array:
	return [t.basis.x.x,t.basis.y.x,t.basis.z.x,t.origin.x,t.basis.x.y,t.basis.y.y,t.basis.z.y,t.origin.y,t.basis.x.z,t.basis.y.z,t.basis.z.z,t.origin.z]
var acc_m:={} # modello -> trasformate
var acc_b:={} # materiale -> trasformate di cubi unitari
func _pm(n:String,p:Vector3,ry:=0.0,s:=1.0,rx:=0.0,rz:=0.0)->void:
	if not acc_m.has(n):
		acc_m[n]=[]
	acc_m[n].append(Transform3D(Basis.from_euler(Vector3(rx,ry,rz)).scaled(Vector3.ONE*s),p))
var _rp=null # travi della stanza in costruzione
func _pb(m:String,p:Vector3,size:Vector3,ry:=0.0,rx:=0.0,rz:=0.0)->void:
	if m=="tronchi" and _rp!=null:
		tetti.append(AABB(p-size*.5,size))
		# la trave si allunga lungo il lato maggiore della scatola chiesta
		var B:=Basis.from_euler(Vector3(rx,ry,rz))
		if size.z>size.x and size.z>=size.y: B=B*Basis(Vector3.UP,PI/2)*Basis.from_scale(Vector3(size.z,size.y,size.x))
		elif size.y>size.x: B=B*Basis(Vector3.BACK,PI/2)*Basis.from_scale(Vector3(size.y,size.x,size.z))
		else: B=B*Basis.from_scale(size)
		_rp.append(Transform3D(B,p))
		return
	if not acc_b.has(m):
		acc_b[m]=[]
	if m=="tronchi":
		tetti.append(AABB(p-size*.5,size))
	acc_b[m].append(Transform3D(Basis.from_euler(Vector3(rx,ry,rz))*Basis.from_scale(size),p))
var tetti:Array[AABB]=[] # coperture di tronchi: la camera esterna non deve finirci dietro
var surfs:={}
func _surf(m:String)->Material:
	if surfs.has(m):
		return surfs[m]
	var mt:Material
	if m=="interno":
		mt=_mat({"map":"weathered_planks","c":[1.35,1.18,.95],"r":1,"m":0,"rep":.8},"box")
		mt.set_shader_parameter("snow",0.0)
	elif m=="legno":
		mt=_mat({"map":"weathered_planks","c":[1.5,1.32,1.08],"r":1,"m":0,"rep":.8},"box")
	else:
		var s:=StandardMaterial3D.new()
		s.uv1_triplanar=true
		s.uv1_world_triplanar=true
		if m=="cemento":
			s.albedo_texture=_t("dirty_concrete_d")
			s.normal_enabled=true
			s.normal_texture=_t("dirty_concrete_n")
			s.uv1_scale=Vector3.ONE*.45
			s.albedo_color=Color(.62,.60,.55)
			s.roughness=.92
		elif m=="tronchi":
			s.albedo_texture=_t("bark_brown_02_d")
			s.normal_enabled=true
			s.normal_texture=_t("bark_brown_02_n")
			s.uv1_scale=Vector3.ONE*.9
			s.albedo_color=Color(.75,.68,.6)
		elif m=="tronco":
			s.uv1_triplanar=false
			s.albedo_texture=_t("bark_brown_02_d")
			s.normal_enabled=true
			s.normal_texture=_t("bark_brown_02_n")
			s.vertex_color_use_as_albedo=true
			s.roughness=.95
		elif m=="terra":
			s.albedo_texture=_t("excavated_soil_wall_d")
			s.normal_enabled=true
			s.normal_texture=_t("excavated_soil_wall_n")
			s.uv1_scale=Vector3.ONE*.5
			s.albedo_color=Color(.42,.37,.31).lerp(Color(.72,.68,.58),sc.ground.chalk*.7)
			s.roughness=.97
		elif m=="coperta" or m=="rotolo":
			s.albedo_texture=_t("rough_linen_d")
			s.uv1_scale=Vector3.ONE*2.6
			s.metallic_specular=.1
			s.albedo_color=Color(1.05,.90,.66) if sc.att.kit!="fr" else Color(.90,.72,.55)
			s.roughness=1.0
		elif m=="panno":
			var kt:String=sc.att.kit
			s.albedo_texture=_t("rough_linen_d")
			s.normal_enabled=true
			s.normal_texture=_t("caban_n")
			s.uv1_scale=Vector3.ONE*3.0
			s.albedo_color=Color(.40,.36,.22) if kt=="uk" else (Color(.33,.42,.55) if kt=="fr" else Color(.34,.38,.32))
			s.roughness=1.0
		elif m=="carta":
			s.albedo_color=Color(.62,.56,.42)
			s.roughness=.95
			s.uv1_triplanar=false
		elif m=="pane":
			s.albedo_color=Color(.30,.17,.07)
			s.roughness=.9
			s.uv1_triplanar=false
		elif m=="vetro":
			s.albedo_color=Color(.10,.055,.02)
			s.roughness=.12
			s.uv1_triplanar=false
		elif m=="tronchi_v":
			s.albedo_texture=_t("bark_brown_02_d")
			s.uv1_scale=Vector3.ONE*1.6
			s.albedo_color=Color(.75,.68,.6)
		elif m=="nastro":
			s.albedo_texture=_t("rough_linen_d")
			s.uv1_scale=Vector3.ONE*4.0
			s.albedo_color=Color(.62,.57,.47)
			s.roughness=1.0
		elif m=="ottone":
			s.albedo_color=Color(.55,.40,.16)
			s.metallic=.8
			s.roughness=.38
			s.uv1_triplanar=false
		elif m=="ferro":
			s.albedo_texture=_t("rusty_metal_02_d")
			s.albedo_color=Color(.45,.42,.40)
			s.metallic=.5
			s.roughness=.7
		mt=s
	surfs[m]=mt
	return mt
func _flush()->void:
	for n in acc_m:
		for e in model_mesh(n):
			for l in _cells(acc_m[n]):
				var b:=PackedFloat32Array()
				for t in l:
					b.append_array(_row(t*e[1]))
				_multi(e[0],null,b,l.size(),{"cast":true,"far":42,"dyn":true,"k":1.0,"kind":"","settle":0})
	for m in acc_b:
		var mt:=_surf(m)
		var bm:Mesh=BoxMesh.new()
		if m in ["coperta","panno"]: bm=_cloth() if m=="coperta" else _pillow()
		if m=="rotolo": bm=trunk()
		for l in _cells(acc_b[m]):
			var b:=PackedFloat32Array()
			for t in l:
				b.append_array(_row(t))
			_multi(bm,mt,b,l.size(),{"cast":m!="nastro","far":0 if m=="cemento" else (120 if m=="nastro" else (62 if m=="tronchi" else (30 if m in ["legno","coperta","interno","panno","carta","pane","vetro","terra","rotolo"] else 50))),"dyn":m!="cemento" and m!="tronchi","k":1.0,"kind":"","settle":0,"terra":m=="terra","riv":m=="interno"})
	acc_m.clear()
	acc_b.clear()
# stoffa appesa o piegata: spigoli tondi, un po' storta
func _pillow()->ArrayMesh:
	var sm:=SphereMesh.new();sm.radius=.5;sm.height=1.0;sm.radial_segments=14;sm.rings=9
	var a:=sm.get_mesh_arrays();var P:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	for i in P.size():
		var p:=P[i]*2.0;var q:=Vector3(signf(p.x)*pow(absf(p.x),.45),signf(p.y)*pow(absf(p.y),.40),signf(p.z)*pow(absf(p.z),.45))*.5
		P[i]=q*(1.0+.16*noise.get_noise_3dv(q*4.0))
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in P.size(): st.set_uv(a[Mesh.ARRAY_TEX_UV][i]);st.add_vertex(P[i])
	for i in a[Mesh.ARRAY_INDEX]: st.add_index(i)
	return _true_n(st.commit(),Vector3(.42,.14,.28))
# coperta buttata sul tavolaccio: gobbe, pieghe e orli che cadono (cubo unitario, come le altre scatole)
static func _true_n(m:ArrayMesh,sc3:Vector3)->ArrayMesh:
	var a:=m.surface_get_arrays(0);var P:PackedVector3Array=a[Mesh.ARRAY_VERTEX];var I:PackedInt32Array=a[Mesh.ARRAY_INDEX];var N:=PackedVector3Array();N.resize(P.size())
	for i in range(0,I.size(),3):
		var n:=((P[I[i+2]]-P[I[i]])*sc3).cross((P[I[i+1]]-P[I[i]])*sc3)
		for j in 3: N[I[i+j]]+=n
	for i in N.size(): N[i]=(N[i].normalized()/sc3).normalized()
	a[Mesh.ARRAY_NORMAL]=N;a[Mesh.ARRAY_TANGENT]=null
	var o:=ArrayMesh.new();o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);return o
func _cloth()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx:=14
	var nz:=22
	for j in nz+1: for i in nx+1:
		var x:=float(i)/nx-.5
		var z:=float(j)/nz-.5
		var ed:=maxf(absf(x),absf(z))*2.0
		var f:=noise.get_noise_2d(x*2.0+z*.8,z*2.6)*.40+noise.get_noise_2d(x*11.0+z*3.0,z*9.0+4.0)*.16
		var y:=.24+f*.42-smoothstep(.86,1.0,ed)*(.95+f*.3)
		st.set_uv(Vector2(x,z))
		st.add_vertex(Vector3(x*1.06,y,z*1.03))
	for j in nz: for i in nx:
		var a:=j*(nx+1)+i
		for q in [a,a+1,a+nx+1,a+1,a+nx+2,a+nx+1]: st.add_index(q)
	return _true_n(st.commit(),Vector3(.64,.09,1.5))
# --- granate d'artiglieria e ogive: solido di rotazione
var shell_mesh:ArrayMesh
func _shell()->ArrayMesh:
	if shell_mesh:
		return shell_mesh
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pr:=[[0.0,0.0],[.052,0.0],[.052,.012],[.046,.02],[.046,.34],[.041,.36],[.041,.45],[.036,.53],[.024,.61],[.012,.645],[.010,.66],[0.0,.66]]
	for i in 14:
		var a0:=i*TAU/14
		var a1:=(i+1)*TAU/14
		for j in pr.size()-1:
			var c:=Color(.52,.37,.14) if j<5 else (Color(.17,.18,.15) if j<9 else Color(.5,.36,.14))
			var P:=[Vector3(cos(a0)*pr[j][0],pr[j][1],sin(a0)*pr[j][0]),Vector3(cos(a1)*pr[j][0],pr[j][1],sin(a1)*pr[j][0]),Vector3(cos(a0)*pr[j+1][0],pr[j+1][1],sin(a0)*pr[j+1][0]),Vector3(cos(a1)*pr[j+1][0],pr[j+1][1],sin(a1)*pr[j+1][0])]
			for q in [0,1,2,1,3,2]:
				st.set_color(c)
				st.add_vertex(P[q])
	st.generate_normals()
	shell_mesh=st.commit()
	var m:=StandardMaterial3D.new()
	m.vertex_color_use_as_albedo=true
	m.metallic=.65
	m.roughness=.42
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	shell_mesh.surface_set_material(0,m)
	return shell_mesh
# --- ambienti: ognuno ha un uso riconoscibile
func _rooms()->void:
	var shells:=[]
	for r in rooms:
		_shaft(r)
		if int(Q.i)>0:
			_probe(r)
		var f:float=r.f
		var s:float=r.s
		var L:=func(a:float,y:float,b:float)->Vector3:
			return Vector3(r.x+a,f+y,r.z+b*s)
		var q:float=0.0 if s>0 else PI
		var hw:float=r.w*.5-.32
		var hd:float=r.d*.5-.3
		var ty0:String=r.get("t","")
		var ty:String=r.get("t","")
		if ty=="piccolo":
			lamps.append(L.call(0,1.30,hd+.02))
			_pm("wooden_lantern_01",L.call(0,1.16,hd+.10),randf()*6.28,.6)
			for e in [[-hw+.02,1],[hw-.02,-1]]:
				for lv in [.30,1.02]:
					_pb("interno",L.call(e[0],lv,0),Vector3(.62,.05,1.98))
					if randf()<.85: _pb("coperta",L.call(e[0],lv+.07,rnd(.0,.2)),Vector3(.58,.085,1.45),rnd(-.05,.05),0,rnd(-.03,.03))
					_pb("panno",L.call(e[0],lv+.085,-.80),Vector3(.40,.11,.26),rnd(-.25,.25))
					_pb("interno",L.call(e[0]+e[1]*.30,lv+.07,0),Vector3(.03,.12,1.98))
				for z in [-.97,.97]: _pb("interno",L.call(e[0]+e[1]*.28,.78,z),Vector3(.065,1.56,.065))
			_pm("wooden_stool_01",L.call(rnd(-.1,.1),0,hd-.08),randf()*6,.9)
			_pm(["pouch","metal_jug","can_rusted"].pick_random(),L.call(.05,.40,hd-.08),randf()*6,.9)
			_pm(["ammo_box","wooden_bucket_01","old_military_crate"].pick_random(),L.call(hw-.05,.0,rnd(-.5,.3)),PI/2,.62)
			racks.append([L.call(.32,.52,hd+.10),(sc.def if r.k<0 else sc.att).gun,q])
		else:
			lamps.append(L.call(-hw+.35,1.35,hd-.2))
			_pm("wooden_lantern_01",L.call(-hw+.35,1.22,hd-.12),randf()*6.28,.7)
		if ty=="brande":
			for e in [[-hw+.32,1],[hw-.32,-1]]:
				for lv in [.32,1.08]:
					_pb("interno",L.call(e[0],lv,0),Vector3(.72,.05,1.95))
					_pb("coperta",L.call(e[0],lv+.075,.12),Vector3(.70,.09,1.55),rnd(-.05,.05),0,rnd(-.03,.03))
					_pb("coperta",L.call(e[0],lv+.10,-.80),Vector3(.44,.10,.28),rnd(-.2,.2))
					_pb("interno",L.call(e[0]+e[1]*.35,lv+.09,0),Vector3(.03,.14,1.95))
				for z in [-.95,.95]:
					for x in [-.34,.34]:
						_pb("interno",L.call(e[0]+x,.80,z),Vector3(.07,1.6,.07))
			_pm("wooden_stool_01",L.call(.1,0,hd-.35),randf()*6)
			_pm("wooden_candlestick",L.call(.1,.435,hd-.35),0,.9)
			_pm("rubber_boots",L.call(-.45,0,hd-.2),q+2.8,.85)
			_pm("rubber_boots",L.call(.55,0,-.5),q+1.1,.85)
			_pm("wine_bottles_01",L.call(-.5,0,.1),0)
			var gm:String=(sc.def if r.k<0 else sc.att).gun
			for i in 3:
				# rastrelliera: questi fucili si possono prendere
				racks.append([L.call(.75-i*.13,.52,hd-.06),gm,q])
		elif ty=="deposito":
			for i in 3:
				for j in 3-i:
					_pm("old_military_crate",L.call(-hw+.45+j*.02,.10+i*.33,hd-.45-j*.62+i*.08),q+PI/2+rnd(-.06,.06),.78)
			for i in 4:
				_pm("ammo_box",L.call(-hw+.55+(i%2)*.16,0,-hd+.25+floorf(i/2.0)*.3),q+rnd(-.2,.2),1.1)
			_pm("wooden_crate_02",L.call(hw-.45,.03,-hd+.55),q+.1,.85)
			_pm("wooden_crate_02",L.call(hw-.42,.42,-hd+.6),q-.12,.85)
			for i in 7:
				for j in 3:
					shells.append(Transform3D(Basis(Vector3.UP,randf()*6),L.call(.05+i*.13+(j%2)*.05,0,hd-.02-j*.13)))
			for i in 5:
				_pm("stick_grenade" if (sc.def if r.k<0 else sc.att).nade=="stick" else "f1",L.call(hw-.55+i*.06,.80 if i<9 else 0.0,-hd+.55+rnd(-.1,.1)),randf()*6,1,1.57)
			_pm("shovel",L.call(.1,.35,-hd+.05),0,1.7,0,1.2)
		elif ty=="cucina":
			var st:Vector3=L.call(hw-.42,0,hd-.42)
			_pm("barrel_stove",st,q+PI,.95)
			_pb("ferro",st+Vector3(0,1.55,0),Vector3(.11,1.5,.11))
			_pb("ferro",st+Vector3(0,2.45,0),Vector3(.20,.05,.20))
			_pm("pot_enamel_01",st+Vector3(-.02,.82,.0),1.0,1.25)
			_pm("wooden_table_02",L.call(-.35,0,hd-.40),q,.95)
			for e in [["metal_jug",-.75,-.05,1.0],["pot_enamel_01",-.35,.05,.9],["wicker_basket_01",.02,.02,.95]]:
				_pm(e[0],L.call(e[1],.76,hd-.40+e[2]),randf()*6,e[3])
			for i in 9:
				_pm("yellow_onion" if i%2 else "sweet_potato",L.call(.02+rnd(-.11,.11),.80+.03*(i%3),hd-.38+rnd(-.08,.08)),randf()*6,1.1)
			for i in 4:
				_pm("cement_bag",L.call(-hw+.35,.16*(i%3)-.0+(.0),-.35+floorf(i/3.0)*.55),q+PI/2+rnd(-.15,.15),.9)
			_pm("wine_barrel_01",L.call(hw-.40,0,-hd+.42),0,.85)
			_pm("wooden_bucket_01",L.call(hw-1.05,0,hd-.3),0,.8)
			_pm("wooden_stool_01",L.call(-.5,0,.15),1)
			fires.append(st+Vector3(0,2.55,0))
		elif ty=="infermeria":
			_pm("wooden_table_02",L.call(.75,0,hd-.45),q,1.1)
			_pm("medical_box",L.call(1.1,.92,hd-.45),q,.7)
			_pm("metal_jug",L.call(.45,.88,hd-.42),0,.9)
			_pb("interno",L.call(-hw+.45,.30,.1),Vector3(.72,.05,1.95))
			for z in [-.8,.95]:
				_pb("interno",L.call(-hw+.45,.14,z),Vector3(.6,.28,.07))
			_pm("stretcher2",L.call(-hw+.45,.33,.1),0,.80)
			_pm("stretcher2",L.call(.12,.0,-.1),.12,.80)
			_pm("corpse",L.call(-hw+.45,.40,.1),0,.80)
			_pm("aidkit",L.call(.40,.90,hd-.5),q+.2,.9)
			_pm("aidkit",L.call(hw-.4,.0,-hd+.5),q-.4,1.1)
			for i in 9:
				_pm("bandage",L.call(.7+rnd(-.35,.45),.925+(.0 if i<6 else .07),hd-.42+rnd(-.12,.14)),randf()*6,.75,1.57 if i%2 else 0.0)
			for i in 4:
				_pm("bandage",L.call(rnd(-.8,.9),.03,rnd(-.6,.6)),randf()*6,.7,1.57)
			_pb("coperta",L.call(hw-.35,.10,hd-.5),Vector3(.5,.2,.4),rnd(-.2,.2))
			wards.append(L.call(.12,.10,-.1))
			_pm("wooden_bucket_01",L.call(.35,0,hd-.25),0,.8)
			for i in 6:
				stq.append([r.x+rnd(-1.4,1.4),r.z+rnd(-.9,.9),rnd(.3,.8),randf()*6,0,.85,0,1])
		if ty!="": Comando.dress(self,r,ty)
		if ty!="" and ty!="brande" and ty!="comando" and ty!="piccolo":
			inter.append({"t":ty,"x":r.x,"z":r.z,"k":r.k,"cd":0.0,"y":f})
	for l in _cells(shells):
		var b:=PackedFloat32Array()
		for t in l:
			b.append_array(_row(t))
		_multi(_shell(),null,b,l.size(),{"cast":true,"far":40,"dyn":true,"k":1.0,"kind":"","settle":0})
# al chiuso niente luce ne' riflessi del cielo: una sonda per ricovero.
# Godot da' a ogni sonda mai accesa uno dei venti posti in memoria e non lo riprende quando la si spegne: con una sonda per
# stanza, attraversando il campo si arrivava alla ventunesima e il programma si chiudeva. Le sonde vere sono quindi sempre
# le stesse dieci, che si spostano nelle stanze piu' vicine; spostandosi si ricalcolano da sole
const NSONDE:=10
var stanze:Array=[] # dove serve una sonda: [centro, misura]
var sonde:Array[ReflectionProbe]=[]
var sst:Array[int]=[] # stanza servita da ogni sonda, -1 nessuna
func _probe(r:Dictionary)->void:
	stanze.append([Vector3(r.x,r.f+1.15,r.z),Vector3(r.w+.2,2.9,r.d+.2)])
func _sonda()->ReflectionProbe:
	var p:=ReflectionProbe.new()
	p.interior=true
	p.update_mode=ReflectionProbe.UPDATE_ONCE
	p.blend_distance=.25
	p.max_distance=9
	p.enable_shadows=false
	p.intensity=.35
	p.ambient_mode=ReflectionProbe.AMBIENT_COLOR
	p.ambient_color=Color(.62,.50,.38)
	p.ambient_color_energy=.055
	return p
var acque:Array=[] # materiali delle pozze: la pioggia li increspa
var prT:=0.0
var ferme:=false # telecamera in volo: le sonde non si muovono
func _near_probes(cam:Vector3)->void:
	if ferme or stanze.is_empty(): return
	var L:=[]
	for i in stanze.size():
		var d:float=stanze[i][0].distance_squared_to(cam)
		if d<3025.0: L.append([d,i])
	L.sort_custom(func(a,b):return a[0]<b[0])
	if L.size()>NSONDE: L.resize(NSONDE)
	# una sola per volta: ogni spostamento costa sei riprese della stanza
	for e in L:
		if sst.has(e[1]): continue
		if sonde.size()<NSONDE:
			var n:=_sonda()
			n.position=stanze[e[1]][0]
			n.size=stanze[e[1]][1]
			add_child(n)
			sonde.append(n)
			sst.append(e[1])
		else:
			# si sposta quella della stanza piu' lontana, se non serve piu'
			var far:=-1
			var fd:=e[0]*1.3 as float
			for k in sst.size():
				var d:float=stanze[sst[k]][0].distance_squared_to(cam)
				if d>fd and not L.any(func(q):return q[1]==sst[k]): fd=d;far=k
			if far<0: return
			sonde[far].position=stanze[e[1]][0]
			sonde[far].size=stanze[e[1]][1]
			sst[far]=e[1]
		prT=.25
		return
var fires:Array=[]
# scavo del ricovero: gradini, rivestimento chiuso su ogni lato, travatura e terra di riporto
func _shaft(r:Dictionary)->void:
	var s:float=r.s
	var f:float=r.f
	var f0:float=r.f0
	var L:float=r.y
	var hw:float=r.w*.5
	var hd:float=r.d*.5
	var und:=f0+1.55 # sotto le travi della camera
	var hu:=f0+1.80 # sotto le travi dell'ingresso: ci passa un uomo in piedi con l'elmo
	var dr:=signf(r.z2-r.z0)
	_num(r)
	_rp=[]
	var rows:=ceili((und+.02-f)/.235)
	for lv in rows:
		var y:=f+.115+lv*.235
		for e in [-hw,hw]:
			for a in range(-6,7):
				var b:=a*.52
				if absf(b)<hd+.20: _pb("interno",Vector3(r.x+e,y,r.z+b),Vector3(.52,.235,.05),PI/2)
		for a in range(-6,7):
			var b:=a*.52
			if absf(b)>hw+.20: continue
			_pb("interno",Vector3(r.x+b,y,r.z+hd*dr),Vector3(.52,.235,.05))
		# parete della porta: due ali ai lati del varco
		for e in [-1.0,1.0]: _pb("interno",Vector3(r.x+e*(hw+.66)*.5,y,r.z-hd*dr),Vector3(hw-.66,.235,.05))
	# terra viva dietro le assi: da nessuna fessura si vede il vuoto
	var mh:=(f+und)*.5+.05
	var hh:=und-f+.30
	for e in [-1.0,1.0]:
		_pb("terra",Vector3(r.x+e*(hw+.12),mh,r.z),Vector3(.14,hh,r.d+.4))
		_pb("terra",Vector3(r.x+e*(hw+.70)*.5,mh,r.z-(hd+.12)*dr),Vector3(hw-.62,hh,.14))
	_pb("terra",Vector3(r.x,mh,r.z+(hd+.12)*dr),Vector3(r.w+.3,hh,.14))
	# solaio di tronchi
	var nb:=ceili((r.w+.5)/.27)
	for i in nb+1: _pb("tronchi",Vector3(r.x-(r.w+.5)*.5+i*(r.w+.5)/nb,und+.13,r.z),Vector3(.26,.26,r.d+.55),0,0,rnd(-.02,.02))
	for e in [-1.0,1.0]: _pb("tronchi",Vector3(r.x,und-.02,r.z+e*(hd-.05)),Vector3(r.w+.2,.17,.17))
	var su:=0.0
	for e2 in [[-1,-1],[1,-1],[-1,1],[1,1]]: su+=h(r.x+e2[0]*(hw+.95),r.z+e2[1]*(hd+.95))*.25
	su=clampf(su-.10,und+.27,L+.95)
	var md:=_soil(Vector3(r.x,su-.02,r.z),r.w+1.2,r.d+1.2,.55,.75,-dr,1.25)
	_roof(r.x,r.z,(r.w+1.2)*.5,(r.d+1.2)*.5,und,su,true,r)
	# scala
	var z0:float=r.z0
	var n:int=r.steps
	var ln2:=absf(r.z2-z0)
	for i in n+1:
		var u:float=float(i)/n
		var zz:float=lerpf(z0,r.z2,u)
		var y:float=f0-(f0-f)*u
		_pb("interno",Vector3(r.x,y+.03,zz),Vector3(1.26,.07,ln2/n+.06))
		if i<n: _pb("interno",Vector3(r.x,y-(f0-f)/n*.5,zz+dr*ln2/n*.5),Vector3(1.26,(f0-f)/n+.05,.06))
	# fianchi della scala, dal fondo alle travi, in assi lunghe
	var za:=z0-dr*.28
	var zc:float=(za+r.z2)*.5+dr*.05
	var lz:=absf(r.z2-za)+.12
	for e in [-1.0,1.0]:
		var y:=f+.10
		while y<hu:
			var k:=clampf((y-f0+.2)*-1.0/maxf(.05,f0-f),0,1) # sotto il gradino le assi non servono
			if k<.98: _pb("interno",Vector3(r.x+e*.655,y,lerpf(zc,(r.z2+zc)*.5,k)),Vector3(lz*(1-k*.5),.225,.05),PI/2,0,rnd(-.004,.004))
			y+=.232
		_pb("terra",Vector3(r.x+e*.76,(f+hu)*.5,zc+dr*.14),Vector3(.14,hu-f+.1,lz-.28))
		_pb("tronchi",Vector3(r.x+e*.70,f0+.88,za-dr*.04),Vector3(.15,1.84,.15))
		for lv in 8: _pb("interno",Vector3(r.x+e*1.0,f0+.11+lv*.232,za+dr*.02),Vector3(.60,.225,.05),0,0,rnd(-.006,.006))
	# copertura dell'ingresso: tronchi, terra e sacchi
	var nh:=maxi(4,ceili((ln2+.45)/.24))
	for i in nh+1: _pb("tronchi",Vector3(r.x,hu+.11,lerpf(za-dr*.02,r.z2+dr*.12,float(i)/nh)),Vector3(2.5,.22,.23),0,0,rnd(-.012,.012))
	var hd2:=_soil(Vector3(r.x,hu+.20,(za+r.z2)*.5+dr*.30),2.45,lz-.35,.20,.34,-dr,9.0)
	for i in 5: _bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.12,.12)),Vector3(r.x+(i-2)*.53,hu+.33,za+dr*.16)))
	var lo:=minf(za-dr*.1,r.z2)
	var hi:=maxf(za-dr*.1,r.z2)
	_roof(r.x,(lo+hi)*.5,1.30,(hi-lo)*.5,hu,hu+.30,false,r)
	r.und=und;r.hu=hu
	_logs(r,[md,hd2])
# disegna le travi raccolte in _rp e le lega al ricovero, cosi' il crollo le ritrova
func _logs(r:Dictionary,nod:Array)->void:
	r.tfs=_rp
	_rp=null
	var tb:=PackedFloat32Array()
	for t in r.tfs: tb.append_array(_row(t))
	_multi1(trunk(),_surf("tronco"),tb,r.tfs.size(),{"cast":true,"far":75,"dyn":false,"k":1.0,"kind":"","settle":0})
	r.nod=nod+[get_child(-1)]
var _tr:ArrayMesh
# tronco segato: asse lungo x, lunghezza e diametro uno, testate chiare
func trunk()->ArrayMesh:
	if _tr: return _tr
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);var n:=11
	var R:=func(i:int,x:float)->Vector3: var a:=(i%n)*TAU/n;var q:=.5*(1.0+.10*noise.get_noise_2d(cos(a)*2.0+x*3.0,sin(a)*2.0));return Vector3(x,sin(a)*q,cos(a)*q)
	for j in 4:
		var x0:=j/4.0-.5;var x1:=x0+.25
		for i in n:
			for c in [[i,x0],[i,x1],[i+1,x0],[i+1,x0],[i,x1],[i+1,x1]]:
				var p:Vector3=R.call(c[0],c[1]);st.set_color(Color(.80,.74,.66));st.set_normal(Vector3(0,p.y,p.z).normalized());st.set_uv(Vector2(float(c[0])/n,c[1]*2.2));st.add_vertex(p)
	for e in [-.5,.5]:
		for i in n:
			var A:Vector3=R.call(i,e);var B:Vector3=R.call(i+1,e)
			for p in ([Vector3(e,0,0),A,B] if e<0 else [Vector3(e,0,0),B,A]): st.set_color(Color(2.6,1.9,1.15));st.set_normal(Vector3(signf(e),0,0));st.set_uv(Vector2(p.z*.12,p.y*.12));st.add_vertex(p)
	st.generate_tangents();_tr=st.commit();return _tr
func _soilm()->Dictionary:
	if sc.ground.grass>.4: return {"map":"sparse_grass","c":[.82,.86,.62],"r":1,"m":0,"rep":1}
	return {"map":"brown_mud_03" if sc.ground.snow<.3 else "burned_ground_01","c":[.62,.56,.48],"r":1,"m":0,"rep":1}
func _soil(p:Vector3,wd:float,dp:float,hh:float,sk:float,fr:float,cut:float)->MeshInstance3D:
	var md:=MeshInstance3D.new()
	md.mesh=_mound(wd,dp,hh,sk,fr,cut)
	md.material_override=_mat(_soilm(),"")
	md.position=p
	add_child(md)
	return md
# nicchie aperte sul corridoio: munizioni e bombe a portata di mano. Il tetto sta tutto dentro la parete, il passaggio resta libero
func _niches()->void:
	for q in J.get("nic",[]):
		var s:float=q.s
		var hw:float=q.hw
		var f:float=q.f
		var k:int=int(q.k)
		var ger:bool=String((sc.def if k<0 else sc.att).kit).begins_with("de")
		var und:=f+1.66
		for lv in 8:
			var y:float=f+.115+lv*.232
			if y>und: break
			for a in range(-3,4):
				var b:=a*.52
				if absf(b)<hw+.2: _pb("interno",Vector3(q.x+b,y,q.z+s*.60),Vector3(.52,.235,.05))
			for e in [-hw,hw]:
				for i in 3: _pb("interno",Vector3(q.x+e,y,q.z+s*(-.42+i*.41)),Vector3(.42,.235,.05),PI/2)
		_pb("terra",Vector3(q.x,f+.83,q.z+s*.72),Vector3(hw*2+.3,1.75,.14))
		for e in [-1.0,1.0]: _pb("terra",Vector3(q.x+e*(hw+.12),f+.83,q.z+s*.16),Vector3(.14,1.75,1.0))
		_rp=[]
		for i in 7: _pb("tronchi",Vector3(q.x,und+.10,q.z+s*(.78-i*.235)),Vector3(hw*2+.55,.21,.23),0,0,rnd(-.01,.01))
		for e in [-1.0,1.0]: _pb("tronchi",Vector3(q.x+e*(hw+.02),f+.82,q.z-s*.64),Vector3(.14,1.70,.14))
		var zc:float=q.z+s*.12
		var md:=_soil(Vector3(q.x,und+.19,q.z+s*.32),hw*2+.65,1.45,.32,.40,-s,9.0)
		for i in (6 if q.big else 5): _bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.12,.12)),Vector3(q.x+(i-(2.5 if q.big else 2.0))*.52,und+.31,q.z-s*.50)))
		var nr:={"x":q.x,"z":zc,"f":f,"f0":f,"z0":q.z,"z2":q.z,"nicchia":true,"hw0":hw,"s":s,"w":hw*2,"d":1.6,"und":und,"k":k}
		_num(nr)
		_roof(q.x,zc,hw+.37,.88,und,und+.30,false,nr)
		rfs[-1].main=true;rfs[-1].flat=true;rfs[-1].hp=2.4
		_logs(nr,[md])
		q.rm=nr
		# casse, nastri e bombe, su ripiani di assi
		for lv in 2:
			var y:=f+(.0 if lv==0 else .70)
			if lv==1:
				for a in range(-2,3):
					if absf(a*.52)<hw: _pb("interno",Vector3(q.x+a*.52,y-.03,q.z+s*.30),Vector3(.52,.05,.56))
			var n:int=3 if q.big else 2
			for i in n:
				var x2:float=q.x-hw*.6+i*(hw*1.2/maxf(1,n-1))
				if q.big and lv==0: _pm("old_military_crate",Vector3(x2,y,q.z+s*.22),PI/2+rnd(-.1,.1),.74)
				else:
					_pm("ammo_box",Vector3(x2,y,q.z+s*.30),rnd(-.2,.2),1.1)
					if randf()<.6: _pm("ammo_box",Vector3(x2+rnd(-.05,.05),y+.19,q.z+s*.30),rnd(-.3,.3),1.05)
		for i in 7: _pm("stick_grenade" if ger else "f1",Vector3(q.x+rnd(-hw*.75,hw*.75),f+.72,q.z+s*rnd(.08,.16)),randf()*6,1,1.57)
		inter.append({"t":"deposito","x":q.x,"z":q.z,"k":k,"cd":0.0,"y":f,"rm":nr,"hw":hw})
# un'esplosione dentro il ricovero: arredi a terra, assi divelte, nero sulle pareti, lumi spenti
func wreck_room(r:Dictionary,c:Vector3,k:=1.0)->void:
	r.rotto=int(r.get("rotto",0))+1
	# restano al loro posto solo le assi inchiodate alle pareti: brande, mensole, fogli, attrezzi e scorte volano tutti
	for m in near_dyn(r.x,r.z,maxf(r.w,r.d)*.5+.4):
		if m.wr>0 or m.settle: continue
		for i in m.p.size():
			var p:Vector3=m.p[i]
			if absf(p.x-r.x)>r.w*.5+.6 or absf(p.z-r.z)>r.d*.5+.6 or p.y<r.f-.15 or p.y>r.f+2.4: continue
			var t:Transform3D=it(m,i)
			if absf(p.x-r.x)>r.w*.5+.1 or absf(p.z-r.z)>r.d*.5+.1:
				# certi modelli hanno il punto d'appoggio di lato: conta dov'e' il loro centro
				var c2:Vector3=t*m.mm.mesh.get_aabb().get_center()
				if m.riv or absf(c2.x-r.x)>r.w*.5 or absf(c2.z-r.z)>r.d*.5: continue
			var sz:Vector3=m.mm.mesh.get_aabb().size*t.basis.get_scale()
			if maxf(sz.x,maxf(sz.y,sz.z))>2.2 or m.get("terra",false): continue
			var wall:bool=m.riv and (absf(p.x-r.x)>r.w*.5-.12 or absf(p.z-r.z)>r.d*.5-.12) and (t*m.mm.mesh.get_aabb()).size.y>.19
			var flo:bool=m.riv and p.y<r.f+.06 and sz.y<.06
			if (wall or flo) and randf()>(.20 if wall else .25)*k: continue
			var d:=p-c;d.y=maxf(d.y,.2);var v:=d.normalized()*rnd(2.0,5.0)/(1.0+d.length()*.30)
			if wall: v=-Vector3(p.x-r.x,-.6,p.z-r.z).normalized()*rnd(.4,1.4)
			loose.append([m,i,t,v,rnd(3,9)])
	for n in liberi.duplicate():
		if not is_instance_valid(n): liberi.erase(n);continue
		var q:Vector3=n.global_position
		if absf(q.x-r.x)<r.w*.5+.3 and absf(q.z-r.z)<r.d*.5+.3 and q.y>r.f-.2 and q.y<r.f+2.4: liberi.erase(n);fallb.append(n)
	if r.get("filo")!=null and is_instance_valid(r.filo): r.filo.queue_free();r.filo=null
	for i in 5: stain(r.x+rnd(-.35,.35)*r.w,r.z+rnd(-.35,.35)*r.d,rnd(.7,1.5),.95,.0,.2)
	var gone:=func(l)->bool: return absf(l.x-r.x)<r.w*.5+.2 and absf(l.z-r.z)<r.d*.5+.2 and l.y>r.f-.1 and l.y<r.f+2.4
	lamps=lamps.filter(func(l):return not gone.call(l));wicks=wicks.filter(func(l):return not gone.call(l))
	# fuliggine sulle assi
	for i in 9:
		var a:=randf()*TAU;var q:=Vector3(cos(a)*r.w,0,sin(a)*r.d)*.5;var kx:=maxf(absf(q.x)/(r.w*.5),absf(q.z)/(r.d*.5));q/=maxf(kx,.01);var ox:=absf(absf(q.x)-r.w*.5)<.02
		if not ox and signf(q.z)==signf(r.z0-r.z) and absf(q.x)<.8: continue
		var dc:=Decal.new();dc.texture_albedo=_soot();dc.size=Vector3(rnd(.9,1.7),.5,rnd(.9,1.6));dc.position=Vector3(r.x+q.x,r.f+rnd(.5,1.5),r.z+q.z);dc.basis=Basis(Vector3.FORWARD if ox else Vector3.RIGHT,PI/2);dc.distance_fade_enabled=true;dc.distance_fade_begin=18.0;dc.distance_fade_length=6.0;add_child(dc)
var _st:Texture2D
func _soot()->Texture2D:
	if _st: return _st
	var I:=Image.create(96,96,true,Image.FORMAT_RGBA8)
	for j in 96: for i in 96:
		var p:=Vector2(i-47.5,j-47.5)/47.5;var a:=clampf(1.15-p.length()*(1.15+.6*noise.get_noise_2d(p.angle()*1.6,3.0))+.35*noise.get_noise_2d(i*.10,j*.10),0,1);I.set_pixel(i,j,Color(.012,.010,.009,smoothstep(0.0,.8,a)*.92))
	I.generate_mipmaps();_st=ImageTexture.create_from_image(I);return _st
var wards:Array=[] # barelle libere: ci si trovano feriti veri
var boards:Array=[] # cartelli: {"n":nodo,"p":posizione}, cadono con cio' che li regge
var racks:Array=[] # fucili appoggiati alla parete
# --- bunker con feritoia attorno a ogni mitragliatrice nemica
func _bunkers()->void:
	for k in forti:
		for x in mgx.get(k,[]):
			var f:=1.0 if k<0 else -1.0
			var z0:=tc(x,k)
			var L:=floor_y(x,k)
			var gy:=h(x,z0+f*1.56)
			var sy:=gy+.42
			var top:=maxf(L+1.28,sy+.62)
			var P:Array=[]
			var N:Array=[]
			var mt:="cemento" if String((sc.def if k<0 else sc.att).kit).begins_with("de") else "tronchi"
			var add:=func(a0:float,a1:float,y0:float,y1:float,b0:float,b1:float)->void:
				if y1-y0<.03:
					return
				var bb:=AABB(Vector3(x+a0,y0,minf(z0+b0*f,z0+b1*f)),Vector3(a1-a0,y1-y0,absf(b1-b0)))
				P.append(bb)
				# lastre lunghe divise in due, cosi' si spezzano
				var cut:=2 if bb.size.x>3 else 1
				for i in cut:
					var mi:=MeshInstance3D.new()
					var bm:=BoxMesh.new()
					bm.size=bb.size/Vector3(cut,1,1)
					mi.mesh=bm
					mi.material_override=_surf(mt)
					mi.position=bb.position+bm.size*.5+Vector3(bm.size.x*i,0,0)
					add_child(mi)
					N.append({"node":mi,"size":bm.size})
			add.call(-.95,.95,gy-.7,sy-.21,2.35,2.75)
			add.call(-.95,.95,sy+.25,top,2.35,2.75)
			add.call(-2.0,-.95,gy-.7,top,2.35,2.75)
			add.call(.95,2.0,gy-.7,top,2.35,2.75)
			for a in [-2.0,1.72]:
				add.call(a,a+.28,gy-.7,top,1.02,2.40)
				add.call(a,a+.28,L+.36,top,-1.55,1.05)
			add.call(-2.0,2.0,L-.25,top,-1.75,-1.45)
			add.call(-2.2,2.2,top,top+.34,-1.95,2.95)
			var bb:AABB=P[0]
			for q in P:
				bb=bb.merge(q)
			var bl:={"bb":bb,"p":P,"x":x,"k":k,"nodes":N,"mt":mt,"hp":3.6 if mt=="cemento" else 2.3,"mound":null}
			blocks.append(bl)
			# anche per la fisica il bunker e' pieno: prima corpi e rottami attraversavano il tetto e ci restavano infilati
			var sb:=StaticBody3D.new()
			sb.collision_layer=1
			sb.collision_mask=0
			for q in P:
				var cs:=CollisionShape3D.new()
				var bs:=BoxShape3D.new()
				bs.size=q.size
				cs.shape=bs
				cs.position=q.get_center()
				sb.add_child(cs)
			add_child(sb)
			bl.sb=sb
			bunk.append(x)
			roofs.append({"x":x,"z":z0+f*.5,"w":4.2,"d":4.7,"y":top,"bk":true})
			lamps.append(Vector3(x-1.4,top-.25,z0+f*.9))
			# terra e sacchi sul tetto
			var m:=MeshInstance3D.new()
			m.mesh=_mound(4.7,5.2)
			m.material_override=_mat(_soilm(),"")
			m.position=Vector3(x,top+.30,z0+f*.5)
			add_child(m)
			bl.mound=m
			for a in range(-3,4):
				_bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.2,.2)),Vector3(x+a*.56,top+.42,z0+f*2.72)))
				_bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.2,.2)),Vector3(x+a*.56+.2,gy+.10,z0+f*3.0)))
				if absi(a)>1:
					_bagt.append(Transform3D(Basis(Vector3.UP,rnd(-.2,.2)),Vector3(x+a*.56,gy+.27,z0+f*2.98)))
			_pm("ammo_box",Vector3(x+.9,h(x+.9,z0+f*.7)+.0,z0+f*.7),1.0,1.1)
			_pm("ammo_box",Vector3(x+1.15,h(x+1.15,z0+f*.75)+.0,z0+f*.75),1.3,1.1)
var _bagt:Array=[]
# hh altezza, sk quanto scende l'orlo, fr lato dell'ingresso (+1/-1) dove l'orlo si interrompe per una mezza larghezza cut
func _mound(wd:float,dp:float,hh:=.55,sk:=.5,fr:=0.0,cut:=0.0)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=12
	var y:=func(i:int,j:int)->Vector3:
		var a:=i*2.0/n-1
		var b:=j*2.0/n-1
		var e:=1-pow(maxf(absf(a),absf(b)),4)
		return Vector3(a*wd*.5,e*hh+(noise.get_noise_2d(a*3+wd,b*3)*.18*hh/.55 if e>.05 else 0.0)-.02,b*dp*.5)
	for i in n:
		for j in n:
			for c in [[0,0],[1,0],[0,1],[1,0],[1,1],[0,1]]:
				var p:Vector3=y.call(i+c[0],j+c[1])
				st.set_uv(Vector2(p.x,p.z)*.45)
				st.add_vertex(p)
	for e in 4:
		for i in n:
			var A:Vector3=y.call(i if e<2 else (0 if e==2 else n),(0 if e==0 else n) if e<2 else i)
			var B:Vector3=y.call(i+1 if e<2 else (0 if e==2 else n),(0 if e==0 else n) if e<2 else i+1)
			if e<2 and signf(A.z)==fr and minf(absf(A.x),absf(B.x))<cut: continue
			var o:=Vector3(0,0,signf(A.z)) if e<2 else Vector3(signf(A.x),0,0)
			var C:=A+o*.16-Vector3(0,sk,0)
			var D2:=B+o*.16-Vector3(0,sk,0)
			for p in ([A,C,B,B,C,D2] if (e==1 or e==2) else [A,B,C,B,D2,C]):
				st.set_uv(Vector2(p.x+p.z,p.y+p.z*.3)*.45)
				st.add_vertex(p)
	st.index()
	st.generate_normals()
	st.generate_tangents()
	return st.commit()
func _dress()->void:
	_rooms()
	Comando.post(self)
	_niches()
	_bunkers()
	Comando.signs(self)
	for b in bars:
		var c:=Vector2(-b.u.y,b.u.x)
		var ry:=-atan2(c.y,c.x)
		for l in 6:
			for j in 4:
				var o:=(j-1.5)*.56+(l%2)*.26-.13
				if absf(o)>1.0:
					continue
				for e in [-.17,.17]:
					var p:=Vector3(b.x+c.x*o+b.u.x*e,b.y+.09+l*.165,b.z+c.y*o+b.u.y*e)
					_bagt.append(Transform3D(Basis(Vector3.UP,ry+rnd(-.12,.12)),p))
		_pm("wooden_military_crate",Vector3(b.x+c.x*.5+b.u.x*.62,b.y,b.z+c.y*.5+b.u.y*.62),ry,.62)
		_pb("legno",Vector3(b.x,b.y+.72,b.z)+Vector3(b.u.x,0,b.u.y)*.37,Vector3(1.9,.16,.04),ry,0,.12)
	for l2 in _cells(_bagt):
		var B:=PackedFloat32Array()
		for t in l2:
			B.append_array(_row(t))
		_multi(meshes["bag"],mats_kind["bag"],B,l2.size(),{"cast":true,"far":120,"dyn":true,"k":.9,"kind":"bag","settle":0})
	# varchi nel proprio reticolato, segnati col nastro bianco come si faceva davvero
	for l in J.get("lanes",[]):
		for sd in [-1,1]:
			var x:float=l[0]+sd*l[1]
			var n:=maxi(2,int(absf(l[3]-l[2])/2.6))
			var last=null
			for i in n+1:
				var z:=lerpf(l[2],l[3],float(i)/n)
				if in_trench(x,z)>0 or in_trench(x,z+.8)>0 or in_trench(x,z-.8)>0:
					last=null
					continue
				var p:=Vector3(x,h(x,z)+.62,z)
				_pb("legno",p-Vector3(0,.25,0),Vector3(.05,.95,.05),randf()*3,rnd(-.08,.08),rnd(-.08,.08))
				if last!=null:
					var d:Vector3=p-last
					_pb("nastro",(p+last)*.5+Vector3(0,.08,0),Vector3(.008,.034,d.length()),atan2(d.x,d.z),-asin(d.y/d.length()))
				last=p
	_flush()
