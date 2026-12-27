class_name Cmd
# Comandanti: al piu' due per fazione, giocatore compreso. Col telefono da campo chiedono tiri d'artiglieria su un punto
const MAXC:=2
const T:=[
	{"n":"Sbarramento di shrapnel","d":"pallette dall’alto, contro uomini allo scoperto","k":"field","shr":1,"c":10,"gap":1.0,"w":11.0,"r":4.0},
	{"n":"Concentramento di granate","d":"obici, contro trincee e postazioni","k":"how","shr":0,"c":9,"gap":1.25,"w":3.6,"r":3.0},
	{"n":"Pezzi pesanti","d":"tre colpi enormi, contro ripari, depositi e carri","k":"heavy","shr":0,"c":3,"gap":2.6,"w":1.8,"r":1.8}]
const VOLO:=[5.0,6.5,7.5] # secondi di volo dei tre tipi di colpo
var g:Game
const Batt:=preload("res://src/batt.gd")
var batt:Array=[] # una squadra d'artiglieria per fazione
var solT:=[24.0,40.0] # prossima richiesta di un soldato
var wait:=[0.0,0.0] # la linea e' occupata finche' il tiro non e' finito
var sel:=1
var chT:=0.0
var prom:=[0.0,0.0]
var shown:=[] # missioni recenti da disegnare sulla carta
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func _init(game:Game)->void:
	g=game
	batt=[Batt.new(g,0),Batt.new(g,1)]
	refill()
func left(tm:int,k:int)->int: return batt[tm].shells[k]
func refill()->void:
	for b in batt: b.refill()
	wait=[0.0,rnd(12,30)]
func player_is()->bool:
	return g.pl!=null and g.pl.cls=="comandante"
func count(tm:int)->int:
	var n:=0
	for s in g.sol:
		n+=int(s.team==tm and s.cmd)
	return n+(1 if tm==0 and player_is() and (g.pl.alive or g.pl.dy!=null) else 0)
# promozioni: chi cade viene sostituito, mai piu' di due insieme
func officers(all:=false)->void:
	for tm in 2:
		var n:=count(tm)
		if n>MAXC:
			for s in g.sol:
				if s.team==tm and s.cmd and n>MAXC:
					s.cmd=false
					n-=1
		if n<MAXC and (all or prom[tm]<=0):
			var best:Sol=null
			var bs:=-1e9
			for s in g.sol:
				if s.team!=tm or s.cmd or s.med or s.fl or s.mg!=null or s.cn!=null or s.nogun or s.down>0 or s.burn>0 or s.st in ["evac","climb","adv","storm","out"]:
					continue
				var q:=randf()*10+Vector2(s.x-g.pl.x,s.z-g.pl.z).length()*.2 if g.pl else randf()
				if q>bs:
					bs=q
					best=s
			if best!=null:
				officer(best)
				prom[tm]=rnd(25,45)
				if all:
					officers(true)
					return
func officer(s:Sol)->void:
	s.cmd=true
	s.cmT=rnd(8,26)
	if s.team==0 or g.tgt==g.last():
		for q in g.w.hq:
			if q.tm==s.team and not q.r.get("gone",false) and not g.sol.any(func(o):return o!=s and o.team==s.team and o.has_meta("hq")):
				s.set_meta("hq",q)
				s.gar=null
				# se nessuno guarda e' gia' al suo posto
				if g.d_cam(s.pos())>45 and g.d_cam(Vector3(q.x,g.w.h(q.x,q.z),q.z))>30:
					s.x=q.table.x-.8
					s.z=q.table.z-.35*q.s
					s.y=g.w.h(s.x,s.z)
	s.brave=.9
	g._give(s,Fer.PIST.get(s.b.kit,"luger"))
	# binocolo sul petto, portacarte al fianco
	var f:=Forge.new()
	f.col=Color(.02,.02,.02,0)
	for e in [-.032,.032]:
		f.tube(Vector3(e,0,0),Vector3(e,-.10,.012),.024,.030,10)
		f.tube(Vector3(e,.028,0),Vector3(e,0,0),.017,.020,10)
	f.box(Vector3(0,-.03,.0),Vector3(.05,.04,.02))
	_hang(s,"chest",f,Vector3(0,.03,.165))
	var h:=Forge.new()
	h.col=Color(.075,.038,.018,.5)
	h.box(Vector3.ZERO,Vector3(.045,.24,.20))
	h.box(Vector3(.024,.05,0),Vector3(.01,.14,.205))
	h.tube(Vector3(-.01,.12,.08),Vector3(-.12,.46,.05),.008,.008,5,false)
	_hang(s,"hips",h,Vector3(-.225,-.06,-.03))
func _hang(s:Sol,bone:String,f:Forge,p:Vector3)->void:
	var a:=BoneAttachment3D.new()
	a.bone_name=bone
	s.b.sk.add_child(a)
	var i:=MeshInstance3D.new()
	i.mesh=f.done(Forge.mat(0,g.sc,-9.0))
	i.position=p
	i.visibility_range_end=60
	a.add_child(i)
# --- richiesta di fuoco
func danger(tm:int,x:float,z:float)->float: # distanza del compagno piu' vicino
	var d:=1e9
	for s in g.sol:
		if s.team==tm:
			d=minf(d,Vector2(s.x-x,s.z-z).length())
	if tm==0 and g.pl.alive:
		d=minf(d,Vector2(g.pl.x-x,g.pl.z-z).length())
	return d
func call_(tm:int,x:float,z:float,k:int,wired:=true,who:="Comando")->float: # secondi all'arrivo, -1 se rifiutata
	if wait[tm]>0 or left(tm,k)<=0:
		return -1.0
	var q:Dictionary=T[k]
	# con un artigliere vero l'ordine va a lui: sara' lui a sparare
	if batt[tm].man!=null:
		batt[tm].order(x,z,k,mini(q.c,left(tm,k)),who)
		wait[tm]=20.0
		return 20.0
	var dl:=(rnd(9,12) if wired else rnd(16,21))+(0.0 if k==0 else 2.0)
	if tm==0 and g.ui.noatt and player_is():
		# scorciatoia dello sviluppatore: linea sempre libera, i pezzi sparano subito
		dl=VOLO[k]+.4
		wait[tm]=0.0
	else: wait[tm]=dl+q.c*q.gap+6.0
	auto(tm,x,z,k,q.c,dl)
	return dl
# squadra guidata dal gioco: esegue da sola
func auto(tm:int,x:float,z:float,k:int,n:int,dl:float)->void:
	if n<=0: return
	var m:={"k":"cmd","t":0.0,"side":tm,"x":x,"z":z,"q":T[k],"ty":k,"dl":dl,"n":n,"cd":0.0,"done":false}
	g.art.mis.append(m)
	shown.append(m)
	if shown.size()>6:
		shown.pop_front()
# richiesta del giocatore, dalla carta o a vista
func ask(x:float,z:float)->void:
	var p:=g.pl
	if not p.alive or not player_is() and p.peri==null and p.bt==null:
		return
	if p.bt!=null:
		# l'artigliere sceglie da solo il bersaglio: diventa un ordine a se stesso
		p.bt.b.queue.clear()
		p.bt.b.order(x,z,p.bt.b.k,mini(4,left(0,p.bt.b.k)),"Di tua iniziativa")
		p._map(false)
		return
	if g.stage=="att" and g.t<g.zero-20 and not g.ui.noatt:
		g.ui.sub("Le batterie stanno già preparando l’assalto: attendi")
		return
	if left(0,sel)<=0:
		g.ui.sub("%s: colpi finiti"%T[sel].n)
		return
	if wait[0]>0 and not g.ui.noatt:
		g.ui.sub("La linea è occupata: ancora %d secondi"%ceili(wait[0]))
		return
	var d:=danger(0,x,z)
	if d<(24.0 if sel==0 else (20.0 if sel==1 else 32.0)):
		if not p.has_meta("sure") or g.t-float(p.get_meta("sure"))>5.0:
			p.set_meta("sure",g.t)
			g.ui.sub("Hai uomini a %d metri dal bersaglio. Ripeti per confermare"%roundi(d),true)
			g.snd.play("click",null,.6)
			return
	if g.ui.noatt: wait[0]=0.0
	var wired:=p.peri!=null or g.w.in_trench(p.x,p.z)>0
	var s:=call_(0,x,z,sel,wired,"Osservatorio" if p.peri!=null and not player_is() else "Comando")
	g.snd.play("phone",null,.5) if wired else g.snd.play("whistle",null,.35)
	g.ui.sub("%s richiesto. Primi colpi fra %d secondi"%[T[sel].n,ceili(s)]+("" if wired else ": senza telefono parte la staffetta"),true)
	if player_is() and g.spe!=null and g.ui.hintT<.5: g.ui.hint("%s per guardare il pezzo che spara"%Keys.key("pezzo"),4)
# --- compiti del comandante: non prende la trincea di persona, la fa prendere. Cosa battere adesso, e dove
var mira=null # {"x","z","t"} bersaglio consigliato
var miT:=0.0
func consiglio(dt:float)->void:
	miT-=dt
	if miT>0: return
	miT=1.5
	mira=null
	var A:=g.atk
	if g.stage=="att":
		# prima le mitragliatrici che tengono fermi i tuoi, poi i cannoni, poi il grosso dei difensori
		var bd:=1e9
		for m in g.mgs:
			if m.team==1 and m.gun!=null and m.k in [g.tgt,g.sup()] and danger(0,m.gx,m.gz)>18:
				var d:=1e9
				for s in g.sol: if s.team==0 and s.st in ["adv","storm","wait"]: d=minf(d,absf(s.x-m.gx)+absf(s.z-m.gz)*.3)
				if d<bd: bd=d;mira={"x":m.gx,"z":m.gz,"t":"mitragliatrice"}
		if mira==null:
			for c in g.gn.cans: if c.hp>0 and c.team==1 and c.gun!=null and danger(0,c.x,c.gz)>20: mira={"x":c.x,"z":c.gz,"t":"cannone"}
	if mira==null:
		var bn:=1
		for e in g.sol:
			if e.team!=1 or e.st in ["evac","resa","pris","fuga"] or e.st in ["wait","lad"] and g.t<g.zero-6: continue
			var n:=0
			for q in g.sol: if q.team==1 and absf(q.x-e.x)<12 and absf(q.z-e.z)<10: n+=1
			if n>bn and danger(0,e.x,e.z)>24: bn=n;mira={"x":e.x,"z":e.z,"t":"%d uomini"%n}
	if mira!=null:
		for m in g.art.mis: if m.k=="cmd" and m.side==0 and Vector2(m.x-mira.x,m.z-mira.z).length()<16: mira.t+=", sotto tiro"
func compito()->Array:
	var tiri:=0
	for i in 3: tiri+=ceili(float(left(0,i))/T[i].c)
	var dove:="" if mira==null else "Bersaglio: %s al quadrato %s. "%[mira.t,_grid(mira.x,mira.z)]
	var res:="Restano %d tiri"%tiri if tiri>0 else "Colpi finiti: osserva e aspetta i rifornimenti"
	if g.stage=="att":
		if g.t<g.zero: return ["Prepara il fuoco d’appoggio","Assalto fra %d s. "%ceili(g.zero-g.t)+dove+res]
		if not g.breach:
			var n:=0
			for s in g.sol: n+=int(s.team==0 and s.st in ["adv","storm"])
			return ["Apri la strada all’assalto","%d uomini allo scoperto. "%n+dove+res]
		return ["Isola la trincea: ferma i rinforzi","I tuoi ripuliscono la linea, %d nemici. "%maxi(0,g.left)+dove+res]
	if g.t<g.zero: return ["Prepara il tiro di sbarramento","Contrattacco fra %d s. "%ceili(g.zero-g.t)+res]
	return ["Spezza il contrattacco nella terra di nessuno","Ondata %d di %d, trincea tenuta al %d%%. "%[g.wave,g.waves.size(),roundi(g.grip*100)]+dove+res]
# --- comandanti guidati dal gioco
func update(dt:float)->void:
	if player_is(): consiglio(dt)
	_soldiers(dt)
	for tm in 2:
		batt[tm].update(dt)
		wait[tm]=maxf(0,wait[tm]-dt)
		prom[tm]=maxf(0,prom[tm]-dt)
	chT-=dt
	if chT<0:
		chT=2.0
		officers()
	if g.t<g.zero+5 or g.over>0:
		return
	for s in g.sol:
		if not s.cmd or s.down>0 or s.supp>2:
			continue
		if g.ui.frozen and s.team==1:
			continue
		s.cmT-=dt
		if s.cmT>0:
			continue
		s.cmT=rnd(5,9)
		if wait[s.team]>0:
			continue
		var b=_mark(s)
		if b==null:
			continue
		var k:int=b[2]
		if left(s.team,k)<=0:
			k=1 if k!=1 else 0
		if call_(s.team,b[0]+rnd(-2,2),b[1]+rnd(-2,2),k)>0:
			s.cmT=rnd(32,60)
			wait[s.team]+=rnd(8,26)
			g.snd.play("phone",s.pos()+Vector3(0,1.2,0),.8,1,5)
			if g.fx.near(s.pos(),24):
				g.say("Fuoco sul quadrato %s!"%_grid(b[0],b[1]) if s.team==0 else "Sperrfeuer!",s.pos())
# anche un soldato inchiodato puo' chiedere fuoco: un razzo, una staffetta, e la batteria riceve
func _soldiers(dt:float)->void:
	if g.t<g.zero+8 or g.over>0: return
	for tm in 2:
		solT[tm]-=dt
		if solT[tm]>0: continue
		solT[tm]=rnd(34,70)
		if wait[tm]>0 or not batt[tm].queue.is_empty(): continue
		var L:=g.sol.filter(func(s):return s.team==tm and not s.cmd and s.down<=0 and s.st in ["adv","hold","storm"] and (s.supp>.5 or s.cov>0))
		if L.is_empty(): continue
		var s:Sol=L.pick_random()
		var b=_mark(s)
		if b==null or left(tm,b[2])<=0 or danger(tm,b[0],b[1])<30: continue
		call_(tm,b[0]+rnd(-6,6),b[1]+rnd(-6,6),b[2],false,"Fanteria")
		if g.fx.near(s.pos(),40):
			g.say("Artiglieria! Là davanti!" if tm==0 else "Artillerie!",s.pos())
			g.snd.play("yell",s.pos()+Vector3(0,1.5,0),.8,1,10)
static func _grid(x:float,z:float)->String:
	return "%s%d"%["ABCDEFGH"[clampi(int((x+100)/25),0,7)],clampi(int((z+200)/25)+1,1,16)]
# bersaglio: un carro, oppure il gruppo piu' numeroso lontano dai propri
func _mark(s:Sol):
	for t in g.tanks:
		if t.team!=s.team and not t.dead and danger(s.team,t.x,t.z)>30 and randf()<.6:
			return [t.x+sin(t.yaw)*t.v*10,t.z+cos(t.yaw)*t.v*10,2]
	var best=null
	var bn:=2
	for i in 14:
		var e:Sol=g.sol[randi()%g.sol.size()]
		if e.team==s.team or e.st in ["wait","lad","evac","resa","pris"]:
			continue
		var n:=0
		for q in g.sol:
			if q.team==e.team and absf(q.x-e.x)<12 and absf(q.z-e.z)<12:
				n+=1
		if n>bn and danger(s.team,e.x,e.z)>27:
			bn=n
			best=[e.x,e.z+(g.sg if e.team==g.atk else 0.0)*-8.0,0 if g.w.in_trench(e.x,e.z)==0 else 1]
	return best
# --- carta: si apre gia' ingrandita sul settore, la rotella avvicina e allontana, il foglio segue il mirino
class Sheet extends Control:
	var g:Game
	var c:=Vector2.ZERO # punto scelto, in metri
	var vc:=Vector2.ZERO # centro del foglio
	var zo:=2.6
	var zt:=2.6
	static var ultimo:=2.6 # ingrandimento lasciato l'ultima volta
	var box:Control
	var bg:ColorRect
	var fo:Control
	var ft:Font
	var rT:=0.0
	func open(game:Game)->void:
		g=game
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		zt=ultimo
		zo=ultimo
		c=Vector2(g.pl.x,g.w.tc(g.pl.x,g.tgt if g.atk==0 else g.own))
		if g.pl.cls=="comandante" and g.cm.mira!=null: c=Vector2(g.cm.mira.x,g.cm.mira.z)
		vc=c
		box=Control.new()
		box.clip_contents=true
		box.mouse_filter=Control.MOUSE_FILTER_IGNORE
		add_child(box)
		bg=ColorRect.new()
		bg.mouse_filter=Control.MOUSE_FILTER_IGNORE
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/map.gdshader")
		m.set_shader_parameter("hmap",g.w.hmap)
		var im:=PackedByteArray()
		im.resize(World.GX*World.GZ)
		for i in im.size():
			im[i]=255 if g.w.mask[i]>0 else 0
		m.set_shader_parameter("tmask",ImageTexture.create_from_image(Image.create_from_data(World.GX,World.GZ,false,Image.FORMAT_L8,im)))
		bg.material=m
		box.add_child(bg)
		fo=Control.new()
		fo.mouse_filter=Control.MOUSE_FILTER_IGNORE
		fo.draw.connect(_segni)
		box.add_child(fo)
		ft=g.ui.theme.default_font
		_posa()
	# cornice fissa sullo schermo
	func rect()->Rect2:
		var s:=get_viewport_rect().size
		var h:=s.y*.90
		var wd:=minf(h*1.02,s.x-480.0)
		return Rect2(maxf(24.0,(s.x-wd-420.0)*.5),s.y*.05,wd,h)
	func px()->float: return rect().size.y/400.0*zo # pixel per metro
	func to(x:float,z:float)->Vector2: # dentro la cornice
		return rect().size*.5+(Vector2(x,z)-vc)*px()
	func move(d:Vector2)->void:
		var k:=1.0/px()
		c=Vector2(clampf(c.x+d.x*k*.9,-95,95),clampf(c.y+d.y*k*.9,-194,194))
		_agg()
	func zoom(d:float)->void:
		zt=clampf(zt*(1.22 if d>0 else 1.0/1.22),1.0,7.0)
		ultimo=zt
	func _agg()->void:
		fo.queue_redraw()
		queue_redraw()
	func _posa()->void:
		var r:=rect()
		box.position=r.position
		box.size=r.size
		fo.size=r.size
		# il foglio scorre sotto il mirino ma non mostra mai il vuoto oltre il bordo, se puo' evitarlo
		var hx:=r.size.x*.5/px()
		var hy:=r.size.y*.5/px()
		vc.x=0.0 if hx>=100.0 else clampf(vc.x,-100+hx,100-hx)
		vc.y=0.0 if hy>=200.0 else clampf(vc.y,-200+hy,200-hy)
		bg.position=to(-100,-200)
		bg.size=Vector2(200,400)*px()
	func _process(dt:float)->void:
		var z0:=zo
		zo=lerpf(zo,zt,minf(1,dt*10))
		var v0:=vc
		vc=vc.lerp(c,minf(1,dt*7))
		_posa()
		# i segni si aggiornano dieci volte al secondo, non a ogni fotogramma
		rT-=dt
		if rT<0 or absf(z0-zo)>.001 or v0.distance_to(vc)>.02:
			rT=.1
			_agg()
	func _segni()->void:
		if g==null:
			return
		var F:=fo
		var ink:=Color(.05,.10,.36)
		var red:=Color(.62,.05,.03)
		var K:=clampf(sqrt(zo),1.0,2.2) # i segni crescono meno della carta
		var cel:=25.0*px()
		for i in 8:
			for j in 16:
				if zo<1.6 and i>0 and j>0: continue
				var q:=to(-100+i*25,-200+j*25)
				if q.x<-cel or q.y<-cel or q.x>F.size.x or q.y>F.size.y: continue
				F.draw_string(ft,q+Vector2(5,17),"%s%d"%["ABCDEFGH"[i],j+1],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color(.2,.15,.1,.62))
		for i in 9: F.draw_line(to(-100+i*25,-200),to(-100+i*25,200),Color(.2,.15,.1,.20),1)
		for i in 17: F.draw_line(to(-100,-200+i*25),to(100,-200+i*25),Color(.2,.15,.1,.20),1)
		for s in g.sol:
			if s.team==0:
				F.draw_circle(to(s.x,s.z),(2.6 if not s.cmd else 4.2)*K,ink)
			elif s.up>0 or s.mg!=null or s.st in ["adv","storm"]:
				# del nemico si conosce solo chi si e' mostrato
				F.draw_circle(to(s.x,s.z),2.6*K,red)
		for m in g.mgs:
			var p:=to(m.gx,m.gz)
			var k:=ink if m.team==0 else red
			F.draw_line(p,p+Vector2(0,-9 if m.team==0 else 9)*K,k,2*K)
			F.draw_line(p+Vector2(-4,0)*K,p+Vector2(4,0)*K,k,2*K)
		for q in g.gn.cans:
			if q.hp>0:
				var p:=to(q.x,q.gz)
				F.draw_rect(Rect2(p-Vector2(4,4)*K,Vector2(8,8)*K),ink if q.team==0 else red,false,2*K)
		for t in g.tanks:
			if not t.dead:
				var p:=to(t.x,t.z)
				F.draw_colored_polygon(PackedVector2Array([p+Vector2(-7,0)*K,p+Vector2(0,-5)*K,p+Vector2(7,0)*K,p+Vector2(0,5)*K]),ink if t.team==0 else red)
		for q in g.w.inter:
			if q.t=="deposito":
				var p:=to(q.x,q.z)
				F.draw_line(p+Vector2(-3,-3)*K,p+Vector2(3,3)*K,ink if q.k>0 else red,1.5*K)
				F.draw_line(p+Vector2(-3,3)*K,p+Vector2(3,-3)*K,ink if q.k>0 else red,1.5*K)
		for q in g.w.hq:
			if q.tm==0:
				var p:=to(q.x,q.z+q.s*8.0)
				F.draw_line(p,p+Vector2(0,-15)*K,ink,1.6*K)
				F.draw_colored_polygon(PackedVector2Array([p+Vector2(0,-15)*K,p+Vector2(11,-12)*K,p+Vector2(0,-8)*K]),ink)
		for m in g.cm.shown:
			if m.side==0 and m.n>0 and not m.done:
				var p:=to(m.x,m.z)
				F.draw_arc(p,10*K,0,TAU,28,Color(.75,.12,.02),2*K)
				if m.t<m.dl:
					F.draw_string(ft,p+Vector2(13,5)*K,"%d s"%ceili(m.dl-m.t),HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color(.45,.05,.0))
		if g.pl.cls=="comandante" and g.cm.mira!=null:
			var p:=to(g.cm.mira.x,g.cm.mira.z)
			var a:=6.0+2.0*sin(g.t*4.0)
			for e in 4:
				var u:=Vector2.from_angle(e*TAU/4+PI/4)
				F.draw_line(p+u*(9+a)*K,p+u*(17+a)*K,Color(.62,.30,.0),2.5*K)
		var me:=to(g.pl.x,g.pl.z)
		var f:=Vector2(sin(g.pl.yaw),cos(g.pl.yaw))
		F.draw_colored_polygon(PackedVector2Array([me+f*10*K,me+(Vector2(f.y,-f.x)*5-f*4)*K,me-(Vector2(f.y,-f.x)*5+f*4)*K]),Color(.02,.02,.02))
		# mirino: zona battuta, compresa la dispersione dei pezzi
		var q:Dictionary=Cmd.T[g.cm.sel]
		var p:=to(c.x,c.y)
		F.draw_rect(Rect2(p-Vector2(q.w+1.5,q.r+2.5)*px(),Vector2(q.w+1.5,q.r+2.5)*px()*2),Color(.70,.08,.02,.22))
		F.draw_line(p-Vector2(16,0),p+Vector2(16,0),Color(.55,.02,.0),2)
		F.draw_line(p-Vector2(0,16),p+Vector2(0,16),Color(.55,.02,.0),2)
		# scala grafica
		var m2:=50.0 if zo<2.4 else (20.0 if zo<5 else 10.0)
		var b0:=Vector2(18,F.size.y-20)
		F.draw_line(b0,b0+Vector2(m2*px(),0),Color(.1,.07,.05),3)
		F.draw_string(ft,b0+Vector2(0,-8),"%d metri"%int(m2),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(.1,.07,.05))
	func _draw()->void:
		if g==null: return
		var r:=rect()
		draw_rect(r.grow(5),Color(.10,.075,.05))
		draw_rect(r,Color(.55,.50,.39))
		var x0:=r.end.x+26
		var y0:=r.position.y+34
		var cr:=Color("#e9e1cd")
		var wd:=get_viewport_rect().size.x-x0-16
		draw_rect(Rect2(x0-14,r.position.y,wd+22,430),Color(.03,.028,.022,.62))
		draw_string(ft,Vector2(x0,y0),"Quadrato %s"%Cmd._grid(c.x,c.y),HORIZONTAL_ALIGNMENT_LEFT,-1,26,cr)
		draw_string(ft,Vector2(x0,y0+26),"a %d metri da te"%roundi(Vector2(c.x-g.pl.x,c.y-g.pl.z).length()),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#a0967f"))
		for i in 3:
			var a:=y0+78+i*62
			var on:bool=i==g.cm.sel
			draw_string(ft,Vector2(x0,a),"%d. %s"%[i+1,Cmd.T[i].n],HORIZONTAL_ALIGNMENT_LEFT,wd,20,cr if on else Color("#7d745f"))
			draw_string(ft,Vector2(x0,a+21),"%s. Restano %s"%[Cmd.T[i].d,"%d colpi (%d tiri)"%[g.cm.left(0,i),ceili(float(g.cm.left(0,i))/Cmd.T[i].c)]],HORIZONTAL_ALIGNMENT_LEFT,wd,14,Color("#a0967f") if on else Color("#5f5847"))
		if g.cm.wait[0]>0 and not g.ui.noatt:
			draw_string(ft,Vector2(x0,y0+280),"Linea occupata: %d s"%ceili(g.cm.wait[0]),HORIZONTAL_ALIGNMENT_LEFT,wd,18,Color("#d8663a"))
		if g.pl.cls=="comandante" and g.cm.mira!=null:
			draw_string(ft,Vector2(x0,y0+308),"Bersaglio consigliato: %s, %s"%[g.cm.mira.t,Cmd._grid(g.cm.mira.x,g.cm.mira.z)],HORIZONTAL_ALIGNMENT_LEFT,wd,15,Color("#e0a050"))
		draw_string(ft,Vector2(x0,y0+340),"%s fuoco   %s o 1-3 tipo di tiro"%[Keys.key("fire"),Keys.key("knife")],HORIZONTAL_ALIGNMENT_LEFT,wd,15,Color("#a0967f"))
		draw_string(ft,Vector2(x0,y0+362),"Rotella per ingrandire (×%.1f)   %s chiude"%[zo,Keys.key("map")],HORIZONTAL_ALIGNMENT_LEFT,wd,15,Color("#a0967f"))
