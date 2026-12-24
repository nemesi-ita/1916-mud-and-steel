class_name Cmd
# Comandanti: al piu' due per fazione, giocatore compreso. Col telefono da campo chiedono tiri d'artiglieria su un punto
const MAXC:=2
const T:=[
	{"n":"Sbarramento di shrapnel","d":"pallette dall’alto, contro uomini allo scoperto","k":"field","shr":1,"c":10,"gap":1.0,"w":26.0,"r":7.0},
	{"n":"Concentramento di granate","d":"obici, contro trincee e postazioni","k":"how","shr":0,"c":9,"gap":1.25,"w":9.0,"r":7.0},
	{"n":"Pezzi pesanti","d":"tre colpi enormi, contro ripari, depositi e carri","k":"heavy","shr":0,"c":3,"gap":2.6,"w":5.0,"r":5.0}]
var g:Game
var stock:=[[],[]]
var wait:=[0.0,0.0] # la linea e' occupata finche' il tiro non e' finito
var sel:=1
var chT:=0.0
var prom:=[0.0,0.0]
var shown:=[] # missioni recenti da disegnare sulla carta
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func _init(game:Game)->void:
	g=game
	refill()
func refill()->void:
	stock=[[5,4,2],[3,3,1]]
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
				if s.team!=tm or s.med or s.fl or s.mg!=null or s.cn!=null or s.nogun or s.down>0 or s.burn>0 or s.st in ["evac","climb","adv","storm","out"]:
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
func call_(tm:int,x:float,z:float,k:int,wired:=true)->float: # secondi all'arrivo, -1 se rifiutata
	if wait[tm]>0 or stock[tm][k]<=0:
		return -1.0
	stock[tm][k]-=1
	var q:Dictionary=T[k]
	var dl:=(rnd(8,11) if wired else rnd(16,21))
	wait[tm]=dl+q.c*q.gap+6.0
	var m:={"k":"cmd","t":0.0,"side":tm,"x":x,"z":z,"q":q,"dl":dl,"n":q.c,"cd":0.0,"done":false}
	g.art.mis.append(m)
	shown.append(m)
	if shown.size()>6:
		shown.pop_front()
	return dl
# richiesta del giocatore, dalla carta o a vista
func ask(x:float,z:float)->void:
	var p:=g.pl
	if not p.alive or not player_is():
		return
	if g.stage=="att" and g.t<g.zero-20:
		g.ui.sub("Le batterie stanno già preparando l’assalto: attendi")
		return
	if stock[0][sel]<=0:
		g.ui.sub("%s: colpi finiti"%T[sel].n)
		return
	if wait[0]>0:
		g.ui.sub("La linea è occupata: ancora %d secondi"%ceili(wait[0]))
		return
	var d:=danger(0,x,z)
	if d<(24.0 if sel==0 else (20.0 if sel==1 else 32.0)):
		if not p.has_meta("sure") or g.t-float(p.get_meta("sure"))>5.0:
			p.set_meta("sure",g.t)
			g.ui.sub("Hai uomini a %d metri dal bersaglio. Ripeti per confermare"%roundi(d),true)
			g.snd.play("click",null,.6)
			return
	var wired:=g.w.in_trench(p.x,p.z)>0
	var s:=call_(0,x,z,sel,wired)
	g.snd.play("phone",null,.5) if wired else g.snd.play("whistle",null,.35)
	g.ui.sub("%s richiesto. Primi colpi fra %d secondi"%[T[sel].n,ceili(s)]+("" if wired else ": senza telefono parte la staffetta"),true)
# --- comandanti guidati dal gioco
func update(dt:float)->void:
	for tm in 2:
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
		if stock[s.team][k]<=0:
			k=1 if k!=1 else 0
		if call_(s.team,b[0]+rnd(-4,4),b[1]+rnd(-4,4),k)>0:
			s.cmT=rnd(32,60)
			wait[s.team]+=rnd(8,26)
			g.snd.play("phone",s.pos()+Vector3(0,1.2,0),.8,1,5)
			if g.fx.near(s.pos(),24):
				g.say("Fuoco sul quadrato %s!"%_grid(b[0],b[1]) if s.team==0 else "Sperrfeuer!",s.pos())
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
		if e.team==s.team or e.st in ["wait","lad","evac"]:
			continue
		var n:=0
		for q in g.sol:
			if q.team==e.team and absf(q.x-e.x)<12 and absf(q.z-e.z)<12:
				n+=1
		if n>bn and danger(s.team,e.x,e.z)>27:
			bn=n
			best=[e.x,e.z+(g.sg if e.team==g.atk else 0.0)*-8.0,0 if g.w.in_trench(e.x,e.z)==0 else 1]
	return best
# --- carta
class Sheet extends Control:
	var g:Game
	var c:=Vector2.ZERO # punto scelto, in metri
	var bg:ColorRect
	var ft:Font
	var rT:=0.0
	func open(game:Game)->void:
		g=game
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter=Control.MOUSE_FILTER_IGNORE
		c=Vector2(g.pl.x,g.w.tc(g.pl.x,g.tgt if g.atk==0 else g.own))
		bg=ColorRect.new()
		bg.show_behind_parent=true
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
		add_child(bg)
		ft=g.ui.theme.default_font
	func rect()->Rect2:
		var s:=get_viewport_rect().size
		var h:=s.y*.90
		return Rect2(s.x*.5-h*.25,s.y*.05,h*.5,h)
	func to(x:float,z:float)->Vector2:
		var r:=rect()
		return r.position+Vector2((x+100)/200*r.size.x,(z+200)/400*r.size.y)
	func move(d:Vector2)->void:
		var k:=400.0/rect().size.y
		c=Vector2(clampf(c.x+d.x*k*.9,-95,95),clampf(c.y+d.y*k*.9,-194,194))
		queue_redraw()
	func _process(dt:float)->void:
		var r:=rect()
		if bg.position!=r.position or bg.size!=r.size:
			bg.position=r.position
			bg.size=r.size
		# i segni si aggiornano dieci volte al secondo, non a ogni fotogramma
		rT-=dt
		if rT<0:
			rT=.1
			queue_redraw()
	func _draw()->void:
		if g==null:
			return
		var ink:=Color(.05,.10,.36)
		var red:=Color(.62,.05,.03)
		for i in 8:
			draw_string(ft,to(-100+i*25+11,-200)+Vector2(0,15),"ABCDEFGH"[i],HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(.2,.15,.1,.8))
		for i in 16:
			draw_string(ft,to(-100,-200+i*25+14)+Vector2(4,0),str(i+1),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(.2,.15,.1,.8))
		for s in g.sol:
			if s.team==0:
				draw_circle(to(s.x,s.z),2.6 if not s.cmd else 4.2,ink)
			elif s.up>0 or s.mg!=null or s.st in ["adv","storm"]:
				# del nemico si conosce solo chi si e' mostrato
				draw_circle(to(s.x,s.z),2.6,red)
		for m in g.mgs:
			var p:=to(m.x,m.gz)
			var k:=ink if m.team==0 else red
			draw_line(p,p+Vector2(0,-9 if m.team==0 else 9),k,2)
			draw_line(p+Vector2(-4,0),p+Vector2(4,0),k,2)
		for q in g.gn.cans:
			if q.hp>0:
				var p:=to(q.x,q.gz)
				draw_rect(Rect2(p-Vector2(4,4),Vector2(8,8)),ink if q.team==0 else red,false,2)
		for t in g.tanks:
			if not t.dead:
				var p:=to(t.x,t.z)
				draw_colored_polygon(PackedVector2Array([p+Vector2(-7,0),p+Vector2(0,-5),p+Vector2(7,0),p+Vector2(0,5)]),ink if t.team==0 else red)
		for q in g.w.inter:
			if q.t=="deposito":
				var p:=to(q.x,q.z)
				draw_line(p+Vector2(-3,-3),p+Vector2(3,3),ink if q.k>0 else red,1.5)
				draw_line(p+Vector2(-3,3),p+Vector2(3,-3),ink if q.k>0 else red,1.5)
		for m in g.cm.shown:
			if m.side==0 and m.n>0 and not m.done:
				var p:=to(m.x,m.z)
				draw_arc(p,10,0,TAU,28,Color(.75,.12,.02),2)
				if m.t<m.dl:
					draw_string(ft,p+Vector2(13,5),"%d s"%ceili(m.dl-m.t),HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color(.45,.05,.0))
		var me:=to(g.pl.x,g.pl.z)
		var f:=Vector2(sin(g.pl.yaw),cos(g.pl.yaw))
		draw_colored_polygon(PackedVector2Array([me+f*10,me+Vector2(f.y,-f.x)*5-f*4,me-Vector2(f.y,-f.x)*5-f*4]),Color(.02,.02,.02))
		# mirino: larghezza vera della zona battuta
		var q:Dictionary=Cmd.T[g.cm.sel]
		var p:=to(c.x,c.y)
		var sc:=rect().size.y/400.0
		draw_rect(Rect2(p-Vector2(q.w,q.r+4)*sc,Vector2(q.w,q.r+4)*sc*2),Color(.70,.08,.02,.25))
		draw_line(p-Vector2(14,0),p+Vector2(14,0),Color(.55,.02,.0),2)
		draw_line(p-Vector2(0,14),p+Vector2(0,14),Color(.55,.02,.0),2)
		var r:=rect()
		var x0:=r.end.x+26
		var y0:=r.position.y+34
		var cr:=Color("#e9e1cd")
		draw_string(ft,Vector2(x0,y0),"Quadrato %s"%Cmd._grid(c.x,c.y),HORIZONTAL_ALIGNMENT_LEFT,-1,26,cr)
		draw_string(ft,Vector2(x0,y0+26),"a %d metri da te"%roundi(Vector2(c.x-g.pl.x,c.y-g.pl.z).length()),HORIZONTAL_ALIGNMENT_LEFT,-1,17,Color("#a0967f"))
		for i in 3:
			var a:=y0+78+i*62
			var on:bool=i==g.cm.sel
			draw_string(ft,Vector2(x0,a),"%d. %s"%[i+1,Cmd.T[i].n],HORIZONTAL_ALIGNMENT_LEFT,-1,20,cr if on else Color("#7d745f"))
			draw_string(ft,Vector2(x0,a+21),"%s. Restano %d"%[Cmd.T[i].d,g.cm.stock[0][i]],HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color("#a0967f") if on else Color("#5f5847"))
		if g.cm.wait[0]>0:
			draw_string(ft,Vector2(x0,y0+280),"Linea occupata: %d s"%ceili(g.cm.wait[0]),HORIZONTAL_ALIGNMENT_LEFT,-1,18,Color("#d8663a"))
		draw_string(ft,Vector2(x0,y0+320),"%s fuoco   %s o 1-3 tipo di tiro   %s chiude"%[Keys.key("fire"),Keys.key("knife"),Keys.key("map")],HORIZONTAL_ALIGNMENT_LEFT,-1,15,Color("#a0967f"))
