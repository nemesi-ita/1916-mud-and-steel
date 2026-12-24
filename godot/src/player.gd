class_name Player extends Node3D
# Il giocatore: movimento con inerzia, scivolata, tuffo, sporgersi; armi in prima persona
var g:Game
var w:World
var W:Dictionary
var cls:="fante"
var arm:="shotgun"
var next=null
var x:=0.0
var y:=0.0
var z:=0.0
var hp:=100.0
var yaw:=PI
var pitch:=0.0
var crouch:=0.0
var prone:=0.0
var wc:=false
var wp:=false
var lean:=0.0
var slide:=0.0
var stay:=false # giu' finche' non si ripreme la corsa
var ads:=0.0
var mag:=0
var pool:=0
var nades_:=3
var fuel:=0.0
var burn:=0.0
var fa:=0.0
var fl2:=0.0
var team:=0
var alive:=true
var shock:=0.0
var supp:=0.0
var dirt:=0.0
var lens:=0.0
var shake:=0.0
var stam:=1.0
var bleed:=0.0
var hitT:=99.0
var push:=Vector3.ZERO
var vel:=Vector2.ZERO
var vy:=0.0
var mv:=0.0
var bob:=0.0
var stepd:=0.0
var cd:=0.0
var cyc:=0.0
var rel:=0.0
var relT:=1.0
var stabT:=0.0
var sd:=false
var sl:=0.0
var alt:=false
var thr:=0.0
var cook:=0.0
var gone:=false
var held:=false
var band:=0.0
var mant:=0.0
var m0:Vector3
var m1:Vector3
var turn:=0.0
var tm=null
var mg=null
var wpn:="gun"
var draw:=0.0
var kick:=0.0
var id:={}
var deadT:=0.0
var dead_shown:=false
var fall:=Vector2.ZERO
var body=null
var key:={}
var clickq:=false
var prompt=null
var brt:=0.0
var hb:=0.0
var wt:=0.0
var land:=0.0
var dyaw:=0.0
var dpit:=0.0
var lag:=Vector2.ZERO
var rn:=0.0
var hid:=0.0
var recoil:=Vector2.ZERO
var dryT:=0.0
var b1:=false
var vm:Node3D
var gun:Node3D
var gunm:Node3D
var pump:Node3D
var hr:Node3D
var hl:Node3D
var kn:Node3D
var hk:Node3D
var gn:Node3D
var mhR:Node3D
var mhL:Node3D
var sleeve:Color
static var hmesh:={}
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func setup(game:Game,c:String,a:String)->void:
	g=game
	w=g.w
	cls=c
	arm=a
	W=Cls.weapon(g.sc,cls,arm)
	sleeve=Color(g.sc.att.sleeve).srgb_to_linear()
	vm=Node3D.new()
	g.cam.add_child(vm)
	_view()
	spawn(true)
func eye()->Vector3:
	return Vector3(x,y+lerpf(lerpf(1.66,1.02,crouch),.34,prone)-slide*.35,z)
func who()->Dictionary:
	var n:Array=Game.NAMES[g.sc.att.names]
	return {"n":n[0].pick_random()+" "+n[1].pick_random(),"a":randi_range(18,33),"c":n[2].pick_random(),"m":n[3].pick_random(),"t":""}
# ogni uomo comincia da zero: niente granata in mano, tasti o azioni ereditati dal caduto
func clean()->void:
	if sheet!=null:
		_map(false)
	if seat!=null:
		leave_seat(true)
	turnc=null
	key={}
	clickq=false
	gr=null
	cut=0
	thr=0
	held=false
	gone=false
	cook=0
	stabT=0
	sd=false
	sl=0
	slide=0
	stay=false
	band=0
	vel=Vector2.ZERO
	push=Vector3.ZERO
	recoil=Vector2.ZERO
	cyc=0
	kick=0
	lean=0
	draw=0
	ads=0
	shake=0
	hid=0
	fa=0
	gate=.7
var arm_:=0 # 0 sano, 1 ferito, 2 spezzato
var leg_:=0
var bende:=6 # del medico, per i compagni
var bfree:=false # medicazione dell'infermeria: non consuma fasce
var fasce:=3 # per le proprie ferite: ognuna rimette a posto tutto, anche un arto spezzato
var lw:=0.0 # quanto traballa il corpo (gamba) e il fucile (braccio)
var aw:=0.0
var swy:=Vector2.ZERO # di quanto il fucile ferito devia dal punto mirato
var tend:=0.0
var mask:=false
var maskT:=0.0 # quanto la maschera copre la visuale
var maskW:=0.0 # tempo che manca per metterla o toglierla
var sheet:Cmd.Sheet=null # carta aperta del comandante
var seat=null # cannone (dizionario) o carro (Tank) che sta usando
var szoom:=false
var sfire:=0.0
var turnc=null
var mgaim:=false
var hotm:=0.0 # canna calda: quanto fuma la volata
var carry=null # mitragliatrice portata a spalla
var give:=0.0 # mani alzate
var gave:=false
var pick:=0.0
var gasc:=0.0 # gas nell'aria attorno al viso
var smell:=0.0
var gasd:=0.0 # gas respirato
var cgh:=0.0
var dy=null # stato di chi e' in fin di vita
var gate:=0.0 # secondi in cui le armi non rispondono
func spawn(first:=false)->void:
	clean()
	if next!=null:
		cls=next[0]
		arm=next[1]
		next=null
		W=Cls.weapon(g.sc,cls,arm)
		_view()
	# si rientra nella linea amica, nel punto piu' lontano dai nemici
	var hk2:=g.home()
	var bestd:=-1.0
	var bx:=0.0
	for q in 10:
		var cx:=rnd(-16,16) if first or hk2==1 else rnd(-34,34)
		for i in 60:
			if w.steep(cx,hk2,.7) or g.mgs.any(func(m):return m.k==hk2 and absf(m.x-cx)<2.0):
				cx+=.3
		var md:=99.0
		for s in g.sol:
			if s.team==1:
				md=minf(md,Vector2(s.x-cx,s.z-w.tc(cx,hk2)).length())
		if md>bestd:
			bestd=md
			bx=cx
		if first:
			break
	x=bx
	z=w.tc(x,hk2)+.1
	y=w.h(x,z)
	mg=null
	wpn="gun"
	sl=0
	turn=0
	wc=false
	wp=false
	hp=100
	vy=0
	yaw=PI
	pitch=.05
	mag=W.mag
	pool=W.pool
	fuel=W.fuel
	burn=0
	nades_=Cls.C[cls].nades
	alive=true
	arm_=0
	leg_=0
	bende=6
	fasce=3
	lw=0
	aw=0
	tend=0
	dy=null
	mask=false
	maskT=0
	maskW=0
	gasd=0
	shock=0
	supp=0
	lens=0
	dirt=.1
	bleed=0
	rel=0
	cd=0
	mant=0
	stam=1
	crouch=0
	prone=0
	_head(true)
	body=null
	dead_shown=false
	id=who()
	_blood(0.0)
	g.ui.who(id,first)
	g.snd.master(.9,.5)
func set_class(c:String,a:String)->void:
	next=[c,a]
# --- armi in mano
static func hand(n:String,E:Vector3,N:Vector3,off:Vector3,sleeve:Color)->Node3D:
	if not hmesh.has(n):
		var src:ArrayMesh=SBody.M(n)
		var a:=src.surface_get_arrays(0)
		var P:PackedVector3Array=a[0]
		var C:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var c0:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
		var i:Dictionary=SBody.info.fp[n]
		var el:=Vector3(i.elbow[0],i.elbow[1],i.elbow[2]).normalized()
		for k in P.size():
			if c0[k*4+1]==0:
				C[k]=Color(sleeve.r,sleeve.g,sleeve.b,0)
				var t:=P[k].dot(el)
				if t>.12:
					P[k]+=el*(t-.12)*1.5
		a[0]=P
		a[Mesh.ARRAY_COLOR]=C
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		hmesh[n]=m
	var I:Dictionary=SBody.info.fp[n]
	var f:=func(e:Vector3,p:Vector3)->Basis:
		p=p.normalized()
		var d:=(e-p*p.dot(e)).normalized()
		return Basis(d,p,d.cross(p))
	var bs:Basis=f.call(E,N)*(f.call(Vector3(I.elbow[0],I.elbow[1],I.elbow[2]),Vector3(I.pn[0],I.pn[1],I.pn[2])) as Basis).transposed()
	var o:=Node3D.new()
	var mi:=MeshInstance3D.new()
	mi.mesh=hmesh[n]
	mi.material_override=SBody.mats.mani
	mi.transform=Transform3D(bs,off)
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("st",Vector4(.35,.16,0,0))
	mi.name="H"
	o.add_child(mi)
	return o
# presa sull'arma: mani modellate direttamente attorno a calcio e astina
static func grip(n:String,off:Vector3,sleeve:Color)->Node3D:
	if not hmesh.has(n):
		var a:=SBody.M(n).surface_get_arrays(0)
		var C:PackedColorArray=a[Mesh.ARRAY_COLOR]
		var c0:PackedByteArray=a[Mesh.ARRAY_CUSTOM0]
		for k in C.size():
			if c0[k*4+1]==0:
				C[k]=Color(sleeve.r,sleeve.g,sleeve.b,0)
		a[Mesh.ARRAY_COLOR]=C
		var m:=ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		hmesh[n]=m
	var o:=Node3D.new()
	var mi:=MeshInstance3D.new()
	mi.mesh=hmesh[n]
	mi.material_override=SBody.mats.mani
	mi.position=off
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_instance_shader_parameter("st",Vector4(.35,.16,0,0))
	mi.name="H"
	o.add_child(mi)
	return o
func _view()->void:
	for c in vm.get_children():
		c.queue_free()
	hmesh.clear()
	gun=Node3D.new()
	vm.add_child(gun)
	gunm=Game.weapon_node(W.mdl)
	gun.add_child(gunm)
	for m in gunm.find_children("*","GeometryInstance3D",true,false)+([gunm] if gunm is GeometryInstance3D else []):
		m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.visibility_range_end=0
	pump=null
	for m in gunm.find_children("*Guarda_low*","",true,false):
		pump=m
	hr=grip("gripR",Vector3(0,W.ry,0),sleeve)
	if W.id=="pistol":
		hr=hand("fkm1",Vector3(.20,-.34,.92),Vector3(-1,.06,-.16),Vector3(.004,.004,.012),sleeve)
	vm.add_child(hr)
	hl=grip("gripL",Vector3.ZERO,sleeve)
	gun.add_child(hl)
	hl.position=Vector3(0,W.ly,W.lh)
	hl.visible=W.id!="pistol"
	hk=hand("fkm1",Vector3(.26,-.42,.87),Vector3(-1,.22,-.05),Vector3.ZERO,sleeve)
	kn=Node3D.new()
	vm.add_child(kn)
	kn.add_child(hk)
	var km:=MeshInstance3D.new()
	km.mesh=SBody.M("knife_"+("de" if g.sc.att.kit.begins_with("de") else g.sc.att.kit))
	kn.add_child(km)
	km.name="K"
	kn.visible=false
	gn=Node3D.new()
	vm.add_child(gn)
	gn.add_child(load("res://models/%s.glb"%("stick_grenade" if g.sc.att.nade=="stick" else "f1")).instantiate())
	gn.scale=Vector3.ONE*.85
	gn.visible=false
	mhR=hand("fkm1",Vector3(.22,-.40,.88),Vector3(-1,.05,-.32),Vector3.ZERO,sleeve)
	mhL=hand("fk1",Vector3(-.22,-.40,.88),Vector3(1,.05,-.32),Vector3.ZERO,sleeve)
	for q in [mhR,mhL]:
		vm.add_child(q)
		q.visible=false
var vb:=0.0
func _blood(a:float)->void:
	vb=clampf(a,0,.6)
	for q in vm.find_children("H","MeshInstance3D",true,false):
		q.set_instance_shader_parameter("st",Vector4(.35,.16,vb,0))
	if gunm:
		for q in gunm.find_children("*","MeshInstance3D",true,false):
			q.set_instance_shader_parameter("blood",vb*.9)
	for q in vm.find_children("K","MeshInstance3D",true,false):
		q.set_instance_shader_parameter("blood",vb*1.4)
# --- comandi
func input(e:String)->void:
	if g.over:
		return
	if dy!=null:
		_choice(e)
		return
	if not alive:
		if dead_shown and deadT>4.6 and e=="jump":
			_respawn()
		return
	if gate>0 and not e in ["crouch","prone"]:
		return
	if gr!=null:
		if e in ["fire","melee","knife"]:
			gr.m+=.095 if wpn!="knife" else .12
			shake=maxf(shake,.35)
			if randf()<.4:
				g.snd.play("grunt",null,.5)
		return
	if sheet!=null:
		match e:
			"fire":
				g.cm.ask(sheet.c.x,sheet.c.y)
			"knife","reload":
				g.cm.sel=(g.cm.sel+1)%3
				sheet.queue_redraw()
			"map","aim","use":
				_map(false)
		return
	if e in ["map","spot"]:
		if cls!="comandante":
			g.ui.sub("Solo il comandante può chiamare l’artiglieria")
		elif e=="map":
			_map(true)
		else:
			_spot()
		return
	if seat!=null:
		_seat_in(e)
		return
	if mg!=null:
		if e in ["use","jump"]:
			_leave()
		elif e=="reload":
			_belt()
		elif e=="aim":
			mgaim=not mgaim
		elif e=="crouch":
			_unbolt()
		return
	if mg!=null or turn>0:
		return
	match e:
		"mask":
			if maskW<=0 and thr<=0 and rel<=0 and band<=0:
				maskW=1.5 if not mask else .8
				gate=maskW
				g.snd.play("slide",null,.35,1.5)
		"use":
			_act()
		"reload":
			if wpn=="knife":
				_swap("gun")
			else:
				_reload()
		"melee":
			if wpn=="knife":
				_slash()
			else:
				_stab()
		"knife":
			_swap("gun" if wpn=="knife" else "knife")
		"nade":
			if rel>0:
				rel=0
				g.snd.play("click",null,.4,1.3)
			if thr<=0 and nades_>0:
				thr=.001
				held=true
				cook=0
				gone=false
				g.snd.play("click",null,.6)
		"crouch":
			wc=not wc
			wp=false
		"prone":
			if not wp and mv>.75 and key.get("run",false):
				vel*=1.35
				vy=1.5
				stay=true
				y+=.05
				g.snd.play("slide",null,.7)
				g.snd.play("grunt",null,.3)
			wp=not wp
			wc=false
		"jump":
			_mantle()
		"heal":
			if (hp<100 or arm_>0 or leg_>0) and band<=0:
				if fasce<=0:
					g.ui.sub("Fasce finite: raggiungi l’infermeria")
				else:
					band=2.6
					g.ui.sub("Ti fasci la ferita")
func _respawn()->void:
	spawn()
	for i in 6:
		if g.sol.filter(func(s):return s.team==0).size()+g.queue<g.Q.att+4:
			g.queue+=1
	g.ui.alive()
func _swap(n:String)->void:
	if wpn==n or thr>0 or stabT>0 or sl>0 or mant>0 or band>0:
		return
	wpn=n
	rel=0
	draw=1
	g.snd.play("metal" if n=="knife" else "click",null,.25,1.9)
func _slash()->void:
	if sl>0 or thr>0 or mant>0 or band>0:
		return
	rel=0
	sl=.44
	sd=false
	alt=not alt
	g.snd.play("breath",null,.4,1.9)
func _stab()->void:
	if stabT>0 or thr>0 or mant>0:
		return
	rel=0
	stabT=.62
	sd=false
	rel=0
	g.snd.play("grunt",null,.4)
func _reload()->void:
	if W.id=="flame" or rel>0 or mag>=W.mag or pool<=0 or thr>0:
		return
	rel=W.one if W.one>0 else (W.rel if W.rel>0 else (1.0+(W.mag-mag)*.62 if W.gun=="lebel" else (3.6 if W.gun=="smle" and mag==0 else 2.7)))
	relT=rel
	g.snd.play("bolt",null,.6)
func _front(rng:float,cone:float)->Sol:
	var f:=Vector2(sin(yaw),cos(yaw))
	var b:Sol=null
	var bd:=rng
	for s in g.sol:
		if s.team==1:
			var d:=Vector2(s.x-x,s.z-z)
			var l:=d.length()
			if l<bd and d.dot(f)/maxf(l,.01)>cone and absf(s.y-y)<1.95:
				bd=l
				b=s
	return b
func _cut()->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var b:=_front(1.95,.62)
	if b:
		var back:=sin(b.yaw)*f.x+cos(b.yaw)*f.z>.35
		var th:=back or randf()<.45
		var bo:=SBody.NECK if th else SBody.SPINE
		var p:Vector3=b.b.bone(bo).origin-f*(.07 if th else .13)+Vector3(0,.03,0)
		var pc:=b.pos()
		b.b.wound(SBody.HEAD if th else SBody.CHEST,p,.12 if th else .18)
		g.fx.blood(p,-f*.4+Vector3(0,.3,0),2.4 if th else 1.7)
		g.snd.play("flesh",null,1)
		g.snd.play("gurg" if th else "scream",p,1)
		w.stain(pc.x,pc.z,.7,0,.8)
		var r=g.kill(b,f*.6,rnd(3,7) if th else (rnd(5,16) if randf()<.5 else 0.0),SBody.GUTS if not th and randf()<.35 else 0,1,f*18)
		if th and r:
			g._spurt(r,SBody.NECK,rnd(6,10))
		_blood(vb+.22)
		lens=minf(.8,lens+(.35 if th else .22))
		shake=.3
		return
	_poke(f,1.7)
func _poke(f:Vector3,rng:float)->void:
	for r in g.rag:
		var c:Vector3=r.b.bone(SBody.CHEST).origin
		var d:=c-Vector3(x,c.y,z)
		if d.length()<rng and d.dot(f)>0:
			g.fx.blood(c,Vector3(0,.5,0),1)
			g.snd.play("flesh",null,.9)
			_blood(vb+.12)
			if r.agony>0:
				r.agony=0
				r.crawl=null
				g.snd.play("gurg",c,.8)
			g._wake(r)
			r.b.shove(SBody.CHEST,f*30+Vector3(0,10,0))
			return
	g.snd.play("breath",null,.25,1.7)
func _thrust()->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var b:=_front(2.55 if W.bay else 1.8,.72)
	if not b:
		_poke(f,2)
		return
	var p:Vector3=b.b.bone(SBody.CHEST).origin
	if not W.bay:
		var v:=f*2.2+Vector3(0,.7,0)
		g.snd.play("bone",null,1)
		if randf()<.5:
			var hp2:Vector3=b.b.bone(SBody.HEAD).origin
			g.fx.blood(hp2,f+Vector3(0,.2,0),1.8)
			g._helmet_off(b,f*3+Vector3(0,2,0))
			g.kill(b,v,rnd(4,14) if randf()<.5 else 0.0,0,2,f*26)
		else:
			g.knock(b,v,rnd(1.8,3.4))
		shake=.4
		return
	b.b.wound(SBody.CHEST,p-f*.12,.2)
	g.fx.blood(p,-f*.4+Vector3(0,.2,0),2.2)
	g.snd.play("flesh",null,1)
	g.snd.play("scream",p,1)
	w.stain(b.x,b.z,.8,0,.8)
	g.kill(b,f*1.3,rnd(5,18) if randf()<.6 else 0.0,SBody.GUTS if randf()<.15 else 0,1,f*34)
	_blood(vb+.3)
	lens=minf(.8,lens+.28)
	shake=.4
# --- mitragliatrici
func _near_mg():
	var b=null
	var bd:=1.9
	for m in g.mgs:
		var d:=Vector2(m.x-x,m.z-z).length()
		if d<bd and absf(y-w.h(m.x,m.z))<1.2:
			bd=d
			b=m
	return b
func _mgst(m)->String:
	return "no" if m.team==1 and m.gun!=null else ("turn" if m.team==1 and not m.flip else "ok")
func _use()->void:
	var m=_near_mg()
	if m==null or thr>0 or mant>0 or band>0:
		return
	var s:=_mgst(m)
	if s=="no":
		g.ui.sub("C’è ancora il servente")
		return
	if s=="turn":
		turn=2.4
		tm=m
		g.ui.sub("Giri la mitragliatrice verso il nemico")
		g.snd.play("bolt",null,.7,.7)
		return
	_mount(m)
func _mount(m)->void:
	if m.gun!=null:
		var q:Sol=m.gun
		q.mg=null
		m.gun=null
		q.st="wait"
		q.wait=maxf(0,g.t-g.zero)+rnd(1.5,5)
		q.lane=q.x+rnd(-9,9)
		q.run=true
		q.away=true
		var bd:=1e9
		for l in w.ladders:
			if absf(l[0]-m.x)>4 and absf(l[0]-q.x)<bd:
				bd=absf(l[0]-q.x)
				q.lad=l
	mg=m
	mgaim=false
	x=m.x
	z=m.z
	wc=false
	wp=false
	rel=0
	sl=0
	stabT=0
	yaw=m.dir+clampf(Game.ang(yaw-m.dir),-.9,.9)
	pitch=0
	vel=Vector2.ZERO
	m.jam=0
	g.snd.play("bolt",null,.8,.8)
	for q in [mhR,mhL]:
		q.reparent(m.arm,false)
		q.visible=true
	var gp:Array={"mg08":[Vector3(.045,.03,.44),Vector3(-.045,.03,.44)],"vickers":[Vector3(.045,.0,.44),Vector3(-.045,.0,.44)],"hotchkiss":[Vector3(0,-.10,.41),Vector3(-.04,-.04,.30)]}[m.type]
	mhR.position=gp[0]
	mhL.position=gp[1]
# si stacca il pezzo dal treppiede e lo si porta a spalla
func _unbolt()->void:
	var m=mg
	_leave()
	carry=m
	m.n.visible=false
	g.snd.play("metal",null,.5,.8)
	g.ui.sub("Hai caricato la mitragliatrice in spalla")
func _place()->void:
	var m=carry
	carry=null
	var f:=Vector2(sin(yaw),cos(yaw))
	var px:=x+f.x*.9
	var pz:=z+f.y*.9
	m.x=px
	m.z=pz
	m.gz=pz+f.y*.76
	m.x0=px
	m.dir=yaw
	m.yaw=yaw
	m.pit=0
	m.flip=true
	m.bk=false
	var yy:=w.h(m.x,m.gz)-.06
	m.n.position=Vector3(m.x,yy,m.gz)
	m.n.rotation.y=yaw+PI
	m.y=yy+m.H
	m.n.visible=true
	g.aim_mg(m)
	g.snd.play("thud",null,.8,.8)
	g.ui.sub("Mitragliatrice in postazione")
func _leave()->void:
	mg=null
	g.snd.play("click",null,.5)
	for q in [mhR,mhL]:
		q.reparent(vm,false)
		q.visible=false
func _flip(m)->void:
	m.flip=true
	m.team=0
	var d:=1.0 if m.k>0 else -1.0
	# da un bunker l'arma va portata fuori, sul parapetto opposto
	if m.bk:
		var a:float=m.x+3.4
		var b2:float=m.x-3.4
		m.x=a if not w.steep(a,m.k,1.2) else b2
	var z0:=w.tc(m.x,m.k)
	m.gz=z0+d*1.42
	m.z=z0+d*.66
	m.dir=PI if d<0 else 0.0
	m.yaw=m.dir
	m.pit=0
	var yy:=w.h(m.x,m.gz)-.06
	m.n.position=Vector3(m.x,yy,m.gz)
	m.n.rotation.y=0.0 if d<0 else PI
	m.y=yy+m.H
	g.aim_mg(m)
func _belt()->void:
	var m=mg
	if m.rl>0 or m.ammo>=m.cap or m.belts<=0:
		return
	m.rl=2.1 if m.type=="hotchkiss" else 4.6
	m.rl0=m.rl
	g.snd.play("bolt",null,.8,.75)
func _mg_step(dt:float)->void:
	var m=mg
	var hot:bool=m.type=="hotchkiss"
	x=m.x
	z=m.z
	y=lerpf(y,w.h(x,z),minf(1,dt*10))
	if w.h(m.x,m.gz)<m.y-1.1:
		_leave()
		return
	yaw=m.dir+clampf(Game.ang(yaw-m.dir),-.95,.95)
	pitch=clampf(pitch,-.36,.34)
	m.yaw=yaw
	m.pit=pitch
	ads=lerpf(ads,1.0 if mgaim else 0.0,minf(1,dt*9))
	m.t-=dt
	m.heat=maxf(0,m.heat-dt*(.075 if hot else .05))
	kick=maxf(0,kick-dt*9)
	if m.jam>0:
		m.jam-=dt
		if m.jam<=0:
			g.snd.play("bolt",null,.8)
	if m.rl>0:
		var a:=int(m.rl/.7)
		m.rl-=dt
		if int(m.rl/.7)!=a:
			g.snd.play("bolt" if randf()<.5 else "click",null,.6,.8)
		if m.rl<=0:
			m.rl=0
			m.belts-=1
			m.ammo=m.cap
			g.snd.play("rack",null,.8,.8)
	elif key.get("fire",false) and m.jam<=0 and m.t<=0:
		if m.ammo<=0:
			if m.belts>0:
				_belt()
		else:
			m.t=.128
			if not g.ui.ammo:
				m.ammo-=1
			m.heat+=.0105 if hot else .0052
			kick=1
			g.burst(m,self,yaw+rnd(-.004,.004),pitch+rnd(-.003,.004),.0055+m.heat*.006)
			yaw+=rnd(-.0035,.0035)
			pitch+=rnd(-.0022,.0034)
			shake=maxf(shake,.2)
			if m.heat>1:
				m.jam=3.2 if hot else 2.4
				m.heat=.82
				g.ui.sub("Canna rovente: arma inceppata" if hot else "L’acqua bolle: arma inceppata")
				g.snd.play("click",null,.8)
	if m.heat>.45 and randf()<dt*m.heat*16:
		g.fx.add("smoke",Vector3(m.x+sin(yaw)*rnd(.2,.7),m.y+.08,m.gz+cos(yaw)*rnd(.2,.7)),Vector3(0,.7,0),.05,.55,1.4,Color(.75,.75,.74),.25)
	g.aim_mg(m)
# --- balistica del giocatore
func _shot()->void:
	if wpn=="knife":
		_slash()
		return
	if W.id=="flame":
		return
	if rel>0 and W.one>0 and mag>0:
		rel=0
	if cd>0 or rel>0 or thr>0 or stabT>0 or mant>0:
		return
	if mag<=0:
		cd=.35
		g.snd.play("click",null,.7)
		_reload()
		return
	if not g.ui.ammo:
		mag-=1
	cd=maxf(-.03,cd)+W.cd if W.auto else W.cd
	cyc=cd if W.cyc else 0.0
	b1=false
	kick=W.kick
	hotm=minf(1.0,hotm+(.16 if W.auto else .55))
	var e:=eye()+_lean()
	var dir:=(-g.cam.global_basis.z+g.cam.global_basis.y*swy.y-g.cam.global_basis.x*swy.x).normalized()
	var s:=lerpf(W.sp,W.spA,ads)*(1+mv*1.2)*(1-.35*maxf(crouch,prone))
	g.snd.play(Snd.GUN.get(W.mdl,"smle"),null,.95 if W.auto else 1.2)
	var mz:=gun.to_global(Vector3(0,.018,W.mz))
	g.fx.muzzle(mz,dir,.85,true)
	if W.id=="shotgun":
		_pellets(e,dir,s)
	else:
		g.fire(e,(dir+Vector3(rnd(-s,s),rnd(-s,s),rnd(-s,s))).normalized(),self,0,W.get("pw",.7 if W.id=="smg" else 1.0))
	if W.auto:
		g._casing(gun.to_global(Vector3(.03,.05,-.05)),yaw)
	recoil+=Vector2(rnd(-.008,.008)*(.8 if W.auto else 1.0),.024*(.36 if W.auto else W.kick))
	shake=maxf(shake,.12 if W.auto else .20*W.kick)
	supp=minf(1,supp+.02)
func _pellets(o:Vector3,dir:Vector3,spr:float)->void:
	var M:={}
	for i in 9:
		var d:=(dir+Vector3(randf()+randf()-1,randf()+randf()-1,randf()+randf()-1)*spr).normalized()
		var b=g.ray(o,d,62,self)
		if b==null:
			continue
		var p:Vector3=o+d*b.t
		if b.has("fuel"):
			g.blow_tank(b.fuel,self)
			continue
		if b.has("dep"):
			g._hurt_depot(b.dep,.03)
			continue
		if b.has("g"):
			if i%2:
				g.fx.impact(p,w.normal(p.x,p.z),.8)
		if b.has("g"):
			continue
		var k=b.s if b.has("s") else b.r
		var kk=k.b.get_instance_id()
		if not M.has(kk):
			M[kk]=[k,b.has("r"),[]]
		M[kk][2].append([p,b.bone,d,b.t])
	for kk in M:
		var e=M[kk][0]
		var L:Array=M[kk][2]
		var n:=L.size()
		var t:float=L[0][3]
		var p0:Vector3=L[0][0]
		for q in L:
			e.b.wound(g._bone_of(q[1]),q[0],rnd(.05,.09))
			g.fx.blood(q[0],q[2]+Vector3(0,.1,0),1.1 if n>4 else .7)
			g._wall_blood(q[0],q[2])
		g.snd.play("flesh",p0,1,1,8)
		if M[kk][1]:
			g._wake(e)
			e.b.shove(SBody.CHEST,dir*n*12+Vector3(0,12,0))
			if e.agony>0:
				e.agony=.3
			if n>4 and t<4 and randf()<.6:
				var h:=g._limb_mask(1)&~int(e.b.hide)
				for l in SBody.CHILD:
					if h>>l&1 and l!=2 and not g._parent_hidden(h,l):
						g._gib(e.b,l,dir*3)
				e.b.maim(h)
				g.fx.gore(p0,7,4)
				g._chunk(p0,2,dir*3)
			continue
		var v:=dir*(1.2+n*.42)+Vector3(0,.4+n*.08,0)
		var head:=L.any(func(q):return q[1]==2)
		var h:=0
		if t<5.5 and n>=5:
			if head:
				h|=SBody.SKULL|1<<13
			elif randf()<.55:
				h|=SBody.GUTS
			if randf()<.4:
				h|=g._limb_mask(1)
			g.fx.gore(p0,12,5)
			g.fx.blood(p0,dir+Vector3(0,.2,0),3)
			g._chunk(p0,4,dir*4)
			g.snd.play("gore",p0,1.1,1,8)
		if e.fl and randf()<.12*n:
			g.blow_tank(e,self)
			continue
		if h or n>=3 or head or randf()<.45:
			g.kill(e,v,0.0 if h or n>5 else (rnd(8,34) if randf()<.5 else 0.0),h,2 if head else 1,dir*n*13)
		else:
			e.hp-=20*n
			e.limp=true
			g.knock(e,v*.7+Vector3(0,.8,0),rnd(.9,2.2))
func _flame(dt:float)->void:
	var on:bool=gate<=0 and key.get("fire",false) and wpn=="gun" and fuel>0 and thr<=0 and mant<=0 and stabT<=0 and band<=0 and turn<=0
	g.snd.lv("flame",.75 if on else 0.0)
	dryT-=dt
	if not on:
		if key.get("fire",false) and fuel<=0 and wpn=="gun" and dryT<0:
			dryT=3
			g.ui.sub("Serbatoio vuoto")
			g.snd.play("click",null,.6)
	if not on:
		return
	if not g.ui.ammo:
		fuel=maxf(0,fuel-dt)
	var d:=(-g.cam.global_basis.z+g.cam.global_basis.y*.035).normalized()
	g.fire_.jet(gun.to_global(Vector3(0,.0,W.mz)),d,self,dt)
	kick=maxf(kick,.10+randf()*.08)
	shake=maxf(shake,.10)
func hurt(d:float,from:Vector3,ex:=false,rg:=-1,pw:=1.0)->void:
	if not alive or g.over:
		return
	if g.ui.god:
		lens=minf(1,lens+.12)
		shake=maxf(shake,.4)
		return
	# la corazza protegge finche' regge
	if seat is Tank and not seat.dead:
		shake=maxf(shake,.5)
		return
	lens=minf(1,lens+.3)
	shake=maxf(shake,.8)
	bleed=minf(1,bleed+d/130)
	hitT=0
	var dr:=Vector2(x-from.x,z-from.z).normalized()
	recoil+=Vector2(dr.dot(Vector2(cos(yaw),-sin(yaw)))*.09,rnd(.02,.07))
	if cls=="fiamme" and not ex and rg in [0,1] and burn<=0 and dr.dot(Vector2(sin(yaw),cos(yaw)))>0 and randf()<.35:
		g.fire_.burst(Vector3(x-sin(yaw)*.4,y+1.2,z-cos(yaw)*.4),null)
		g.ui.sub("Il serbatoio ha preso fuoco")
	g.snd.play("flesh",null,.9)
	if d>=300 or rg==2 or burn>0 and rg<0 and hp<=d:
		if rg==2:
			g.snd.play("bone",null,1)
		_die(from,ex)
		return
	if rg<0 and ex:
		rg=[1,1,0,0,2 if d>70 else 1,3,5,7,8,10,11].pick_random()
	if rg==0 or rg==1:
		if randf()<.34 or d<30:
			hp-=rnd(22,38)
			g.ui.sub("Preso di striscio")
		else:
			hp=0
			_down(from,ex,rg,SBody.GUTS if rg==0 and randf()<.45*pw else 0)
			return
	elif rg>2:
		var dm:=pw*rnd(.45,1.45)
		var leg:=rg>=7
		if dm>1.36:
			var h:=0
			for c in SBody.CHILD[rg]:
				h|=1<<c
			hp=0
			_down(from,ex,rg,h)
			return
		if dm>.92:
			g.snd.play("bone",null,1)
			hp-=rnd(24,36)
			if leg:
				leg_=2
				g.ui.sub("Gamba spezzata! Ti reggi a malapena",true)
			else:
				arm_=2
				g.ui.sub("Braccio spezzato! Il fucile non sta fermo",true)
		else:
			hp-=rnd(14,24)
			if leg:
				leg_=maxi(leg_,1)
				g.ui.sub("Colpito alla gamba")
			else:
				arm_=maxi(arm_,1)
				g.ui.sub("Colpito al braccio")
	else:
		hp-=d
	if hp>0:
		g.snd.play("hurt",null,.7)
		return
	_down(from,ex,1,0)
# morte sul colpo
func _die(from:Vector3,ex:bool)->void:
	var h:=0
	if ex and randf()<.65:
		h=g._limb_mask(1+randi()%2)&~(1<<2|1<<13)
	if ex and randf()<.3:
		h|=SBody.GUTS
	_fallen(from,ex,h,0)
	_final("Ucciso")
# il corpo cade: da qui in poi e' un ragdoll come tutti gli altri
func _fallen(from:Vector3,ex:bool,h:int,agony:float)->void:
	if mg!=null:
		_leave()
	if seat!=null:
		leave_seat(true)
	prompt=null
	alive=false
	deadT=0
	# la granata gia' innescata cade dov'e' il corpo, non passa al soldato successivo
	if thr>0 and not gone:
		g.toss(self,eye(),Vector3(rnd(-1,1),1,rnd(-1,1)),g.sc.att.nade,maxf(.3,4.0-cook))
	clean()
	g.snd.play("gore" if ex or h else "gurg",null,.9)
	var d:=Vector3(x-from.x,0,z-from.z).normalized()
	fall=Vector2(d.x,d.z)
	g.snd.lv("flame",0)
	mask=false
	maskW=0
	maskT=0
	g.snd.lv("maskb",0)
	var s:=g._mk(0,x,z,yaw)
	s.y=y
	s.set_meta("pl",true)
	s.b.position.y=y
	if W.id!="rifle":
		g._give(s,W.mdl)
	s.b.wound(SBody.CHEST,s.b.bone(SBody.CHEST).origin-d*.1,.2)
	var r=g.kill(s,d*(1.2 if agony>0 else 2.2)+Vector3(0,3.5 if ex else .3,0),agony,h,1,d*30)
	if burn>0 and r:
		r.burn=14
		s.b.st.w=.8
		s.b.push()
	body=r
	burn=0
	w.stain(x,z,.9,0,.8)
func _final(how:String,black:=false)->void:
	id.t=g.ui.clock()
	id.how=how
	g.fallen.append(id)
	dy=null
	prompt=null
	alive=false
	deadT=4.35 if black and not g.ui.terza else 0.0
	if body!=null:
		body.erase("pl")
		body.agony=0.0
	g.snd.deaf(.9)
	g.ui.dying()
# --- in fin di vita: a terra, cosciente, con poche cose ancora da decidere
func _down(from:Vector3,ex:bool,rg:int,h:int)->void:
	var c:=nades_
	_fallen(from,ex,h,60)
	if body==null:
		_final("Ucciso")
		return
	nades_=c
	hp=0
	dy={"t":0.0,"rg":rg,"call":-99.0,"end":"","et":0.0,"max":rnd(80,115),"cough":1.5}
	body.pl=true
	body.crawl=null
	body.erase("belly")
	if rg==0:
		body.belly=true
	body.sc=1e9
	body.hm=body.b.helmet!=null and body.b.helmet.visible
	# tappo nel colletto: da qui non si deve vedere dentro la giubba vuota
	var at:=BoneAttachment3D.new()
	at.bone_name="neck"
	body.b.sk.add_child(at)
	var sm:=SphereMesh.new()
	sm.radius=.070
	sm.height=.13
	var mi:=MeshInstance3D.new()
	mi.mesh=sm
	var mt:=StandardMaterial3D.new()
	mt.albedo_color=sleeve*.35
	mt.roughness=1.0
	mi.material_override=mt
	mi.position=Vector3(0,-.045,-.005)
	at.add_child(mi)
	body.plug=mi
	_head(outside())
	pitch=clampf(pitch,-.5,.3)
	g.snd.play("scream",null,.55,rnd(.95,1.05))
	g.ui.sub({0:"Colpito al ventre",1:"Colpito al torace"}.get(rg,"Hai perso un arto"),true)
# dagli occhi del ferito la testa non si deve vedere, da fuori e sul corpo rimasto a terra si'
func _head(on:bool)->void:
	if body==null or not body.has("plug") or not is_instance_valid(body.b): return
	if body.get("hv",null)==on: return
	body.hv=on
	for m in body.b.heads:
		m.visible=on and not bool(body.b.hide>>2&1)
	if body.b.helmet:
		body.b.helmet.visible=on and body.hm
	if is_instance_valid(body.plug): body.plug.visible=not on
func _choice(e:String)->void:
	if dy.end!="" or dy.t<1.0:
		return
	match e:
		"endself":
			dy.end="self"
			dy.et=0.0
			g.snd.play("click",null,.9,.8)
		"nade":
			if nades_>0:
				dy.end="nade"
				dy.et=0.0
				nades_-=1
				g.snd.play("click",null,.9)
				g.ui.sub("Tiri la sicura e la tieni stretta",true)
			else:
				g.ui.sub("Non hai più granate")
		"jump":
			if dy.t-dy.call>3.5:
				dy.call=dy.t
				body.call=g.t
				g.snd.play("hurt",null,.9,rnd(.9,1.0))
				g.ui.sub({"uk":"“Stretcher-bearer!”","fr":"“Brancardier!”"}.get(g.sc.att.kit,"“Sanitäter!”"))
func _dying(dt:float)->void:
	if body==null or not is_instance_valid(body.b):
		_final("Morto per le ferite")
		return
	dy.t+=dt
	gasd=maxf(0,gasd-dt*.12)
	var k:float=clampf(dy.t/dy.max,0,1)
	var c:Vector3=body.b.bone(0).origin
	x=c.x
	z=c.z
	y=w.h(x,z)
	g.snd.deaf(.12+.62*k*k)
	lens=maxf(lens,.25)
	hb-=dt
	if hb<0:
		hb=.72+.9*k*k
		g.snd.play("heart",null,.95-.5*k)
	brt-=dt
	if brt<0:
		brt=rnd(1.6,3.0)
		if dy.rg==1:
			g.snd.play("gurg",null,.5)
			lens=minf(.9,lens+.12)
		else:
			g.snd.play("breath" if randf()<.5 else "pain",null,.5)
	# un nemico l'ha finito
	if body.agony<=0:
		g.snd.play("pis",null,.8)
		_final("Finito a terra",true)
		return
	body.agony=60.0
	if dy.end!="":
		dy.et+=dt
		prompt=null
		if dy.end=="self" and dy.et>1.3:
			g.snd.play(Snd.GUN.get(W.mdl,"smle"),null,.9)
			var hd:Vector3=body.b.bone(SBody.HEAD).origin
			g.fx.blood(hd,Vector3(0,1,0),2)
			_final("Si è tolto la vita, ferito a morte",true)
		elif dy.end=="nade" and dy.et>2.6:
			var r=body
			_final("Morto con la propria granata",true)
			g.fer.dying_blast(r)
		return
	if dy.t>dy.max:
		_final("Morto per le ferite")
		return
	var by=body.get("by")
	var near=""
	if by!=null and by.hp>0:
		near="Un medico sta arrivando, a %d m\n"%roundi(Vector2(by.x-x,by.z-z).length())
	prompt=near+"%s chiama un medico     %s sparati     %s"%[Keys.key("jump"),Keys.key("endself"),"%s fatti saltare in aria"%Keys.key("nade") if nades_>0 else ""]
# il medico arriva in tempo
func saved()->void:
	if dy==null:
		return
	var c:Vector3=body.b.bone(0).origin
	g.rag.erase(body)
	g.spurts=g.spurts.filter(func(q):return not is_same(q.r,body))
	body.b.queue_free()
	body=null
	var torn:bool=dy.rg>2
	dy=null
	g.lost-=1
	x=c.x
	z=c.z
	y=w.h(x,z)
	clean()
	alive=true
	prompt=null
	hp=55
	bleed=0
	arm_=0
	leg_=1 if torn else 0
	fasce=maxi(fasce,1)
	# il medico lo rialza: da sdraiato torna in piedi
	wp=false
	wc=false
	prone=1
	vy=0
	wpn="gun"
	lens=.3
	g.snd.deaf(0)
	g.ui.sub("Il medico ti ha rimesso in piedi",true)
func _lean()->Vector3:
	return Vector3(-cos(yaw),0,sin(yaw))*lean*.42-Vector3(0,absf(lean)*.06,0)
func _mantle()->void:
	if mant>0 or vy!=0:
		return
	var f:=Vector2(sin(yaw),cos(yaw))
	var d:=.3
	while d<1.7:
		if w.h(x+f.x*d,z+f.y*d)-y>.6:
			var D:=d
			while D<2.3 and w.h(x+f.x*(D+.2),z+f.y*(D+.2))-w.h(x+f.x*D,z+f.y*D)>.1:
				D+=.15
			D+=.3
			var H:=w.h(x+f.x*D,z+f.y*D)
			if H-y<2.6:
				mant=.001
				m0=Vector3(x,y,z)
				m1=Vector3(x+f.x*D,H,z+f.y*D)
				wp=false
				wc=false
				g.snd.play("grunt",null,.4)
			return
		d+=.15
	if prone<.3 and stam>.12:
		vy=3.3
		y+=.06
		stam-=.07
		g.snd.play("breath",null,.3,1.5)
func _physics_process(dt:float)->void:
	if g==null or get_tree().paused:
		return
	shake=maxf(0,shake-dt*1.7)
	shock=maxf(0,shock-dt*.17)
	supp=maxf(0,supp-dt*.45)
	dirt=maxf(.05,dirt-dt*.03)
	lens=maxf(0,lens-dt*.05)
	g.snd.deaf(shock if alive else .9)
	if dy!=null:
		_dying(dt)
		return
	if not alive:
		# vista da fuori la scena dura di piu'
		deadT+=dt*(.6 if g.ui.terza else 1.0)
		hb-=dt
		if hb<0 and deadT<4.4:
			hb=.75+deadT*.24
			g.snd.play("heart",null,1.0*(1-deadT/5.2))
		if deadT>3.4 and not dead_shown:
			g.snd.master(.08,.8)
		if deadT>4.4 and not dead_shown:
			dead_shown=true
			g.ui.epitaph(id)
		return
	if gr!=null:
		_struggle(dt)
		return
	_wire_cut(dt)
	_tend(dt)
	if g.ui.god:
		hp=100
		burn=0
		bleed=0
		gasd=0
		stam=1
		arm_=0
		leg_=0
	_breathe(dt)
	_pickup(dt)
	_surrender(dt)
	g.marks_show(key.get("look",false))
	if not alive:
		return
	if seat!=null:
		_seat_step(dt)
		return
	var f:=Vector2(sin(yaw),cos(yaw))
	var r:=Vector2(-f.y,f.x)
	var mx:=float(key.get("right",false))-float(key.get("left",false))
	var mz:=float(key.get("fwd",false))-float(key.get("back",false))
	if mg!=null or turn>0:
		mx=0
		mz=0
	var l:=maxf(1,sqrt(mx*mx+mz*mz))
	mx/=l
	mz/=l
	if band>0:
		band-=dt
		if band<=0:
			band=0
			hp=minf(100,hp+45)
			arm_=0
			leg_=0
			bleed=0
			if bfree:
				bfree=false
			else:
				fasce-=1
				g.ui.sub("Ferita fasciata. "+["Era l’ultima fascia","Ti resta una fascia","Ti restano due fasce"][clampi(fasce,0,2)])
			g.snd.play("breath",null,.7)
	if burn>0:
		burn-=dt*(1.0 if prone<.6 else (3.2 if vel.length()<.2 else 5.0))
		hp-=dt*13
		lens=maxf(lens,.2)
		var e:=eye()
		if randf()<dt*24:
			g.fx.add("flame",e+Vector3(rnd(-.4,.4),rnd(-.9,-.3),rnd(-.4,.4))+Vector3(f.x,0,f.y)*.45,Vector3(0,1.6,0),.1,.45,.4,Color(1.2,1,.7),.7)
		if randf()<dt*1.2:
			g.snd.play("hurt",null,.8)
		if hp<=0:
			hurt(1,Vector3(x,y,z+1))
			return
	if not key.get("run",false):
		stay=false
	if not wc and not wp:
		stay=false
	var run:bool=key.get("run",false) and not (stay and slide<=0) and mz>.3 and stam>.05 and not key.get("aim",false) and mg==null and band<=0 and burn<=0 and leg_<2 or burn>0 and mz>.3
	if run and (wc or wp) and slide<=0 and not stay:
		wc=false
		wp=false
	if turn>0:
		turn-=dt
		if turn<=0:
			turn=0
			if turnc!=null:
				turnc.team=0
				g.gn._turn(turnc,PI if turnc.k<0 and g.atk==0 else turnc.dir+PI)
				_sit(turnc)
				turnc=null
			else:
				_flip(tm)
				_mount(tm)
	stam=clampf(stam+(-dt/(6.5 if mask else 11.0) if run and mv>.3 else dt/(13.0 if mask else 9.0)),0,1)
	crouch=lerpf(crouch,1.0 if wc else 0.0,minf(1,dt*8))
	prone=lerpf(prone,1.0 if wp else 0.0,minf(1,dt*5.5))
	slide=maxf(0,slide-dt*1.35)
	lean=lerpf(lean,(float(key.get("leanr",false))-float(key.get("leanl",false))) if not run and prone<.5 else 0.0,minf(1,dt*8))
	ads=lerpf(ads,1.0 if key.get("aim",false) and wpn=="gun" and W.id!="flame" and rel<=0 and thr<=0 and stabT<=0 and mant<=0 and band<=0 and not run else 0.0,minf(1,dt*10))
	var wet:float=g.sc.ground.wet
	var up:=clampf((w.h(x+vel.x*.12,z+vel.y*.12)-w.h(x-vel.x*.12,z-vel.y*.12))/maxf(.24*vel.length(),.05),-.6,.8)
	var v:float=(5.0 if run else 2.6)*(1.1 if wpn=="knife" else 1.0)*Cls.C[cls].v*(1-.45*crouch)*(1-.8*prone)*(1-.45*ads)*(.72 if hp<45 else 1.0)*[1.0,.78,.60][leg_]*(.4 if band>0 else 1.0)*(1-.13*wet)*(1-.45*maxf(0,up)-.12*minf(0,up))
	if mz<0:
		v*=.75
	if w.wire_at(x,z)!=null and (mx!=0 or mz!=0):
		v*=.34
		wt-=dt
		if wt<0:
			wt=1.8
			hp-=3
			lens=minf(1,lens+.05)
			g.snd.play("grunt",null,.4)
			g.ui.sub("Il filo spinato ti trattiene. Tieni premuto %s per tagliarlo"%Keys.key("use"))
			if hp<=0:
				hurt(1,Vector3(x,y,z+1))
				return
	# accelerazione e attrito diversi: si parte pesanti, nel fango si frena piano
	var tv:=(f*mz+r*mx)*v
	var ac:=(7.0 if tv.length()>.1 else 9.0-3.5*wet)*(.25 if vy!=0 else 1.0)
	if slide>0:
		tv=f*(2.0+5.2*slide)
		ac=9
	vel=vel.lerp(tv,minf(1,dt*ac))
	var s0:=vel.length()
	mv=clampf(s0/4.6,0,1)
	if mant>0:
		mant+=dt/(1.05 if m1.y-m0.y>1.2 else .7)
		var q:=minf(1,mant)
		y=lerpf(m0.y,m1.y,smoothstep(0,.72,q))
		x=lerpf(m0.x,m1.x,smoothstep(.38,1,q))
		z=lerpf(m0.z,m1.z,smoothstep(.38,1,q))
		if q>=1:
			mant=0
			land=.35
	else:
		_axis(0,vel.x*dt)
		_axis(1,vel.y*dt)
		var pb:=g.body_push(x,z,y,.30)
		if pb!=Vector2.ZERO:
			var kk:float=minf(pb.length(),dt*3.0)
			var u:=pb.normalized()
			x+=u.x*kk
			z+=u.y*kk
			vel=vel.slide(u)
		for k in g.tanks:
			var q:=k.push(x,z,.30)
			if q!=Vector2.ZERO:
				x+=q.x
				z+=q.y
				if absf(k.v)>.35 and q.length()>.34 and not k.dead and k.team==1 and randf()<dt*3:
					hurt(400,Vector3(k.x,k.y,k.z),true)
					return
		x=clampf(x,-94,94)
		z=clampf(z,g.zmin(x),minf(194,w.line(x,1)+50))
		if push!=Vector3.ZERO:
			vel+=Vector2(push.x,push.z)
			vy=maxf(vy,push.y)
			y+=.2
			push=Vector3.ZERO
		var gy:=w.h(x,z)
		if y>gy+.3 or vy!=0:
			vy-=9.8*dt
			y+=vy*dt
			if y<=gy:
				land=clampf(-vy*.12,0,1)
				if vy<-2.2:
					g.snd.play("land",null,clampf(-vy*.14,.2,.9))
					shake=maxf(shake,clampf(-vy*.09,0,.7))
			if y<=gy:
				if vy<-7.5:
					hurt((-vy-7)*9,Vector3(x,y,z+1))
			if y<=gy:
				y=gy
				vy=0
		else:
			y=lerpf(y,gy,minf(1,dt*14))
	if not alive:
		return
	bob+=s0*dt*(1.72 if run else 2.1)
	if s0>.5 and vy==0 and slide<=0:
		stepd+=s0*dt
	if stepd>(1.25 if run else .85):
		stepd=0
		var tr:=w.in_trench(x,z)
		g.snd.play("wood" if tr>0 and tr!=6 and randf()<.55 else "step",null,(.42 if run else .28)*(1-.5*crouch),1-.15*wet)
	kick=maxf(0,kick-dt*4.5)
	if cd>0:
		cd-=dt
	cyc=maxf(0,cyc-dt)
	var cy:float=1-cyc/W.cd if cyc>0 else 0.0
	if cy>.3 and not b1:
		b1=true
		g.snd.play("rack" if W.id=="shotgun" else "bolt",null,.5)
		g._casing(gun.to_global(Vector3(.03,.05,-.04)),yaw)
	if rel>0:
		var b:=int(rel/.6)
		rel-=dt
		if int(rel/.6)!=b:
			g.snd.play("bolt" if randf()<.5 else "click",null,.6)
		if rel<=0:
			rel=0
			var n:=mini(1 if W.one>0 else W.mag-mag,pool)
			if W.one>0 and mag+n<W.mag and pool-n>0:
				rel=W.one
				relT=rel
			mag+=n
			pool-=n
			g.snd.play("bolt",null,.6)
	if stabT>0:
		stabT=maxf(0,stabT-dt)
		if stabT<.42 and not sd:
			sd=true
			_thrust()
	if thr>0:
		thr=minf(1,thr+dt*(0.0 if held and thr>.45 else 2.2))
		cook+=dt
		if cook>4 and not gone:
			g.toss(self,eye(),Vector3.ZERO,g.sc.att.nade,0)
			nades_-=1
			thr=0
		elif not held and thr>=.75 and not gone:
			gone=true
			if not g.ui.ammo:
				nades_-=1
			var d:=-g.cam.global_basis.z
			g.toss(self,eye()+Vector3(d.x*.4,.15,d.z*.4),d*15+Vector3(0,4.2,0)+Vector3(vel.x,0,vel.y)*.5,g.sc.att.nade,maxf(.2,4.4-cook))
			g.snd.play("breath",null,.4,1.6)
		if thr>=1:
			thr=0
			gone=false
	if sl>0:
		sl=maxf(0,sl-dt)
		if sl<.27 and not sd:
			sd=true
			_cut()
	gate=maxf(0,gate-dt)
	if gate>0:
		clickq=false
	if sheet!=null:
		clickq=false
	if clickq:
		clickq=false
		if mg==null and turn<=0:
			_shot()
	elif gate<=0 and W.auto and key.get("fire",false) and wpn=="gun" and mg==null and turn<=0 and cd<=0 and mag>0:
		_shot()
	if W.id=="flame" and mg==null:
		_flame(dt)
	hitT+=dt
	if bleed>0 and hp<60:
		hp-=dt*bleed*1.1
		if hp<=0:
			hurt(1,Vector3(x,y,z+1))
			return
	elif hitT>7:
		hp=minf(maxf(hp,70),hp+dt*2.2)
	brt-=dt
	if brt<0:
		brt=1.9 if stam<.5 else (2.4 if supp>.3 else 5.0)
		g.snd.play("breath",null,.7 if stam<.5 else .12+supp*.4,1.2 if stam<.5 else 1.0)
	hb-=dt
	if hp<45 and hb<0:
		hb=.75
		g.snd.play("heart",null,.8)
	var m=null if mg!=null else _near_mg()
	prompt=null
	if m!=null and turn<=0:
		prompt={"no":null,"turn":"% per girare la mitragliatrice contro il nemico","ok":"% per dare il cambio al mitragliere" if m.gun!=null else "% per usare la mitragliatrice"}[_mgst(m)]
	if m==null and prompt==null:
		prompt=_around()
	if mg!=null:
		_mg_step(dt)
func _axis(a:int,d:float)->void:
	if absf(d)<1e-5:
		return
	var nx:=x+(d if a==0 else 0.0)
	var nz:=z+(d if a==1 else 0.0)
	var s:=signf(d)*.26
	if w.solid(nx,nz,y,1.72-.6*crouch-1.2*prone) and not w.solid(x,z,y,1.72-.6*crouch-1.2*prone):
		return
	var h:=maxf(w.h(nx+(s if a==0 else 0.0),nz+(s if a==1 else 0.0)),w.h(nx,nz))-y
	if h>.74:
		return
	if vy==0 and h<-.9 and w.wire_at(nx,nz)==null:
		pass
	x=nx
	z=nz
# --- visuale: ogni fotogramma
func _process(dt:float)->void:
	if g==null or get_tree().paused:
		return
	var cam:=g.cam
	var t:=g.t
	recoil=recoil.lerp(Vector2.ZERO,minf(1,dt*7))
	_head(outside())
	if outside():
		_out_cam(dt)
		return
	outT=0
	if dy!=null and body!=null and is_instance_valid(body.b):
		vm.visible=false
		var hb2:Transform3D=body.b.bone(SBody.HEAD)
		var hp3:=hb2*Vector3(0,.15,.13)
		hp3.y=maxf(hp3.y,w.h(hp3.x,hp3.z)+.13)
		cam.position=cam.position.lerp(hp3,minf(1,dt*9))
		pitch=clampf(pitch,-1.0,.9)
		var kk:float=clampf(dy.t/dy.max,0,1)
		cam.rotation=Vector3(pitch+.06*sin(t*.8)+.02*sin(t*2.1),yaw+PI+.05*sin(t*.55),.42+.08*sin(t*.4)+.2*kk)
		cam.fov=lerpf(cam.fov,66,minf(1,dt*3))
		return
	if not alive:
		vm.visible=false
		var q:=minf(1,deadT*1.5)
		var p:=Vector3(x,lerpf(y+1.5,w.h(x,z)+.17,1-(1-q)*(1-q)),z)
		if body!=null and is_instance_valid(body.b):
			var h:Vector3=body.b.bone(SBody.HEAD).origin
			p=p.lerp(h+Vector3(0,.12,0),q)
			p.y=maxf(w.h(p.x,p.z)+.15,p.y)
		cam.position=p
		cam.rotation=Vector3(pitch*(1-q)+q*.12,yaw+PI,q*1.25*(1.0 if fall.x>0 else -1.0))
		return
	var sk:=shake*shake
	if seat!=null:
		_seat_cam(dt,t,sk)
		return
	if mg!=null:
		var m=mg
		vm.visible=false
		var a:=ads
		var sy:float={"mg08":.135,"vickers":.13,"hotchkiss":.079}[m.type]
		var back:=lerpf(.80,.70,a)
		var up:=lerpf(sy+.09,sy+.004,a)
		var k:=kick*.012
		cam.position=Vector3(m.x-sin(yaw)*cos(pitch)*back-sin(yaw)*sin(pitch)*up,m.y-sin(pitch)*back+cos(pitch)*up+k*.25,m.gz-cos(yaw)*cos(pitch)*back-cos(yaw)*sin(pitch)*up)
		cam.rotation=Vector3(pitch+sin(t*47)*.02*sk+k*.18,yaw+PI+sin(t*39)*.018*sk,sin(t*31)*.02*sk)
		cam.fov=lerpf(cam.fov,lerpf(68,44,a),minf(1,dt*10))
		return
	vm.visible=true
	var run:bool=key.get("run",false) and mv>.6 and not key.get("aim",false)
	var B:=1.0 if mv>.06 and vy==0 and slide<=0 else 0.0
	var a2:=1-ads*.75
	var bx:=sin(bob)*.032*B*a2*(1.5 if run else 1.0)
	var by:=-absf(cos(bob))*.050*B*a2*(1.35 if run else 1.0)
	land=maxf(0,land-dt*3.2)
	var ld:=sin(land*PI)*.11
	var r:=Vector3(-cos(yaw),0,sin(yaw))
	cam.position=eye()+_lean()+r*bx+Vector3(0,by-ld,0)
	var sw:=(1.2-stam)*.0036+supp*.004+.0010+aw*.0035
	# gamba ferita: a ogni secondo passo il corpo cede e si sbanda; da fermi si oscilla
	lw=lerpf(lw,[0.0,.6,1.0][leg_]*(1.0-.9*prone),minf(1,dt*4))
	aw=lerpf(aw,[0.0,.6,1.0][arm_]*(1.0-.45*prone-.15*crouch),minf(1,dt*4))
	var lim:=pow(maxf(0,sin(bob*.5)),2)*B
	var stag:=lw*(sin(bob*.5+.6)*.055*B+sin(t*1.15)*.016+sin(t*2.7)*.006)
	cam.position+=Vector3(0,-lim*.085*lw,0)+r*(sin(bob*.5)*.055*B+sin(t*1.15)*.022)*lw
	# braccio ferito: il fucile trema e scivola via, e il colpo va dove punta la canna
	swy=Vector2(sin(t*1.9)*.55+sin(t*3.7+1.3)*.35+sin(t*11.3)*.16,sin(t*1.4+.7)*.6+sin(t*4.3)*.30+sin(t*13.1)*.16)*aw*lerpf(.030,.020,ads)
	var lat:=Vector2(vel.x*r.x+vel.y*r.z,0).x
	cam.rotation=Vector3(clampf(pitch+recoil.y,-1.5,1.5)+sin(t*1.3)*sw+sin(t*47)*.028*sk+(sin(mant*3.1)*-.24 if mant>0 else 0.0)-ld*.35,yaw+PI-recoil.x+cos(t*.9)*sw+sin(t*39)*.022*sk,-lat*.0075+sin(bob)*.007*B+stag-lean*.16+slide*.05+sin(t*31)*.03*sk+sin(t*1.1)*shock*.07)
	_dof()
	cam.fov=lerpf(cam.fov,lerpf(78.0 if run or slide>.2 else 72.0,44.0 if W.id=="rifle" else 52.0,ads),minf(1,dt*11))
	# la canna fuma dopo i colpi
	hotm=maxf(0,hotm-dt*.45)
	if hotm>.12 and gun.visible and randf()<dt*34*hotm and W.id!="flame":
		g.fx.add("smoke",gun.to_global(Vector3(0,.022,W.mz)),Vector3(rnd(-.05,.12),rnd(.18,.42),rnd(-.06,.06)),.008,rnd(.05,.12),rnd(.5,1.1),Color(.60,.59,.57),.16*hotm)
	# arma
	var rl:=minf(1,minf((relT-rel)*4,rel*4)) if rel>0 else 0.0
	var hide:=1.0 if thr>0 or band>0 or turn>0 or maskW>0 else (.8 if mant>0 else 0.0)
	hid=lerpf(hid,hide,minf(1,dt*11))
	rn=lerpf(rn,1.0 if run else 0.0,minf(1,dt*7))
	var st:=0.0
	if stabT>0:
		var q:=1-stabT/.62
		st=-q/.28*.35 if q<.28 else (lerpf(-.35,1,(q-.28)/.17) if q<.45 else 1-(q-.45)/.55)
	var cy:float=1-cyc/W.cd if cyc>0 else 0.0
	var cc:=smoothstep(.18,.3,cy)*(1-smoothstep(.78,.95,cy)) if cyc>0 else 0.0
	var bk:=smoothstep(.22,.4,cy)*(1-smoothstep(.6,.75,cy)) if cyc>0 else 0.0
	lag=lag.lerp(Vector2(clampf(dyaw*3.2,-.06,.06),clampf(dpit*3.2,-.06,.06)),minf(1,dt*8))
	dyaw=0
	dpit=0
	draw=maxf(0,draw-dt*3.4)
	var idle:=sin(t*1.7)*.0022*a2
	var tl:=atan((W.sy-W.fy)/.62)
	gun.position=Vector3(lerpf(.125,0,ads)+bx*.45+lag.x*.4-cc*.02-st*.10,lerpf(-.165,-(W.sy+.25*tl),ads)+by*.32-lag.y*.3-hid*.5-rl*.05+st*.03-rn*.05-draw*.35+idle+ld*.3,lerpf(-.30,-.235,ads)-(.17 if W.id=="pistol" else 0.0)+kick*.055*(1+ads*.3)-st*.42+hid*.1)
	gun.rotation=Vector3(lerpf(.02,tl,ads)+kick*.055*(1-ads*.65)+rl*.32+cc*.07+rn*.22-hid*.5+lag.y*.6-draw*.4,lerpf(.05,0,ads)+lag.x*.9+rn*.62,rl*.38-cc*.13-rn*.15-lag.x*1.2+lean*.05*(1-ads))
	gun.rotation+=Vector3(swy.y,swy.x,swy.x*1.5)
	gun.position+=Vector3(-swy.x*.10,swy.y*.10-aw*.012*(1-ads),0)
	# fucili incrociati durante la lotta
	if gr!=null and wpn!="knife":
		var j2:=sin(t*8.0)*.02
		gun.position=Vector3(.16+j2,-.27+j2*.6,-.34)
		gun.rotation=Vector3(.30+j2,1.02,.18+j2*2)
	var kf:=wpn=="knife"
	gun.visible=not kf and hid<.95
	if pump:
		pump.position.z=bk*.10
	hl.position.z=W.lh+(bk*.10 if W.id=="shotgun" else 0.0)
	hr.visible=not kf and hid<.5 or thr>0
	hr.position=gun.position
	hr.rotation=gun.rotation+Vector3(maxf(0,.098-W.sy)*7.5*ads if W.id!="pistol" else 0.0,0,0)
	var hu:=maxf(cc if W.id!="shotgun" else 0.0,rl)
	if hu>0:
		hr.position+=Vector3(.03,.055+(sin(t*9)*.02 if rel>0 else 0.0),.0)*hu+Vector3(0,0,bk*.07)
	if thr>0 and hid>.3:
		var aa:=thr*2 if thr<.5 else 1-(thr-.5)*2.6
		hr.position=Vector3(.10,-.12+aa*.17,-.38+aa*.20-(.2 if thr>.7 else 0.0))
		hr.rotation=Vector3(.9+aa*.5,0,.2)
		gn.visible=not gone
		gn.transform=Transform3D((hr.basis*Basis(Vector3.RIGHT,-PI/2)).scaled(Vector3.ONE*.85),hr.position+hr.basis*Vector3(-.012,-.012,0))
	else:
		gn.visible=false
	kn.visible=kf and thr<=0 and band<=0
	if kf:
		var S2:=0.0
		if sl>0:
			var q:=1-sl/.44
			S2=-q/.25*.4 if q<.25 else (lerpf(-.4,1,(q-.25)/.25) if q<.5 else 1-(q-.5)/.5)
		var u:=1.0 if alt else 0.0
		kn.position=Vector3(.17+bx*.6+lag.x*.5-(S2*.24 if alt else S2*.12),-.185+by*.4-lag.y*.3-draw*.35+(S2*.05 if alt else 0.0)-rn*.03,-.40-(S2*.16 if alt else S2*.34)+rn*.05)
		kn.rotation=Vector3(.22+(0.0 if alt else -S2*.18)+rn*.3+lag.y*.5,.22+(S2*.95 if alt else S2*.10)+lag.x,.10+(S2*.55 if alt else -S2*.12)-rn*.2)
# --- comandante
func _map(on:bool)->void:
	if on and sheet==null and mg==null and seat==null:
		sheet=Cmd.Sheet.new()
		g.ui.hud.add_child(sheet)
		g.ui.hud.move_child(sheet,0)
		sheet.open(g)
		wc=w.in_trench(x,z)>0
		g.snd.play("slide",null,.35,1.5)
	elif not on and sheet!=null:
		sheet.queue_free()
		sheet=null
		clickq=false
func _spot()->void:
	var o:=eye()
	var d:=-g.cam.global_basis.z
	var t:=w.ground_ray(o,d,420)
	if t<0:
		g.ui.sub("Troppo lontano, o sopra l’orizzonte")
		return
	g.cm.ask(o.x+d.x*t,o.z+d.z*t)
# --- cannoni e carri
func _near_can():
	for c in g.gn.cans:
		if c.hp>0 and Vector2(c.px-x,c.z-z).length()<1.7 and absf(y-w.h(c.px,c.z))<1.2:
			return c
	return null
func _near_tank():
	for k in g.tanks:
		if k.team==0 and not k.dead and k.drv==null and k.dist(Vector3(x,y+1,z))<1.5:
			return k
	return null
func _sit(q)->void:
	seat=q
	szoom=false
	wc=false
	wp=false
	rel=0
	sl=0
	stabT=0
	vel=Vector2.ZERO
	pitch=0
	if q is Tank:
		q.drv=self
		q.sel=0
		yaw=q.yaw
		g.snd.play("metal",null,.6,.7)
		g.ui.hint("%s %s %s %s guida, %s spara, %s arma, %s mira, %s scendi"%[Keys.key("fwd"),Keys.key("left"),Keys.key("back"),Keys.key("right"),Keys.key("fire"),Keys.key("knife"),Keys.key("aim"),Keys.key("use")],12)
	else:
		g.gn.lost(q)
		yaw=q.dir+clampf(Game.ang(yaw-q.dir),-.5,.5)
		g.snd.play("bolt",null,.7,.7)
		g.ui.hint(("%s spara, %s mira"%[Keys.key("fire"),Keys.key("aim")])+("" if q.small else ", %s granata o mitraglia"%Keys.key("knife"))+", %s per lasciare il pezzo."%Keys.key("use"),10)
func leave_seat(force:=false)->void:
	var q=seat
	seat=null
	szoom=false
	if q is Tank:
		q.drv=null
		var e:Vector3=q.global_transform*q.D.door
		x=e.x
		z=e.z
		for k in 6:
			var p:Vector2=q.push(x,z,.35)
			x+=p.x
			z+=p.y
		y=w.h(x,z)
		if not force:
			g.snd.play("metal",null,.6,.8)
	elif q!=null:
		x=q.px
		z=q.z
		y=w.h(x,z)
	vy=0
	vel=Vector2.ZERO
func _seat_in(e:String)->void:
	match e:
		"use","jump":
			leave_seat()
		"aim":
			szoom=not szoom
		"knife","melee":
			if seat is Tank:
				seat.sel=(seat.sel+1)%seat.D.guns.size()
				g.ui.sub(String(seat.D.guns[seat.sel].name).capitalize())
				g.snd.play("click",null,.6,.8)
			elif not seat.small:
				seat.mode="he" if seat.mode=="case" else "case"
				seat.rlt=maxf(seat.rlt,1.6)
				g.ui.sub("Granata esplosiva: contro carri e ripari" if seat.mode=="he" else "Scatola di mitraglia: contro i fanti entro cento metri")
				g.snd.play("bolt",null,.6,.7)
func _seat_step(dt:float)->void:
	prompt=null
	hitT+=dt
	if hitT>7:
		hp=minf(maxf(hp,70),hp+dt*2.2)
	clickq=false
	var on:bool=key.get("fire",false) and gate<=0
	gate=maxf(0,gate-dt)
	if seat is Tank:
		var k:Tank=seat
		if hp<=0 or k.dead:
			leave_seat(true)
			hurt(300,k.position,true)
			return
		x=k.x
		z=k.z
		y=k.y+1.0
		var G:Dictionary=k.D.guns[k.sel]
		var ry:float=Game.ang(yaw-k.yaw)
		var ly:float=G.c+clampf(Game.ang(ry-G.c),-G.a,G.a)
		G.yaw+=clampf(Game.ang(ly-G.yaw),-dt*1.5,dt*1.5)
		# si tiene conto dell'assetto del carro
		var dir:Vector3=k.inv.basis*Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
		G.pit=clampf(atan2(dir.y,Vector2(dir.x,dir.z).length()),-.30,.32)
		sfire-=dt
		if on:
			if G.k=="can":
				if G.cd<=0:
					G.cd=G.rl*.75
					k.shoot(G,.0025)
					shake=maxf(shake,1.0)
			elif sfire<=0:
				sfire=.13
				k.shoot(G,.008)
				shake=maxf(shake,.16)
		shake=maxf(shake,.05+.10*absf(k.v))
		if k.stuck>0:
			prompt=null
	else:
		var c:Dictionary=seat
		if c.hp<=0:
			leave_seat()
			return
		x=c.px
		z=c.z
		y=lerpf(y,w.h(x,z),minf(1,dt*10))
		yaw=c.dir+clampf(Game.ang(yaw-c.dir),-.55,.55)
		pitch=clampf(pitch,-.24,.30)
		c.yaw+=clampf(Game.ang(yaw-c.yaw),-dt*.9,dt*.9)
		# si mira da sopra lo scudo: la canna alza un poco perche' le due linee si incontrino a ottanta metri
		c.pit+=clampf(pitch+(0.0 if c.small else .0075)-c.pit,-dt*.7,dt*.7)
		g.gn._point(c)
		if on and c.rlt<=0:
			if c.ammo<=0:
				g.ui.sub("Munizioni finite")
			else:
				g.gn.fire(c,self,.0015)
func _seat_cam(dt:float,t:float,sk:float)->void:
	var cam:=g.cam
	vm.visible=false
	if seat is Tank:
		var k:Tank=seat
		var e:Vector3=k.global_transform*k.D.eye
		cam.position=cam.position.lerp(e,minf(1,dt*22)) if cam.position.distance_to(e)<3 else e
		cam.rotation=Vector3(clampf(pitch,-.9,.7)+sin(t*47)*.02*sk+sin(t*31)*.0016*absf(k.v),yaw+PI+sin(t*39)*.018*sk,-k.rol*.5*cos(yaw-k.yaw)+sin(t*29)*.02*sk)
		cam.fov=lerpf(cam.fov,26.0 if szoom else 72.0,minf(1,dt*9))
	else:
		var c:Dictionary=seat
		var b:Basis=c.arm.global_basis.orthonormalized()
		var o:Vector3=c.n.global_transform*Vector3(0,c.H,0)
		var up:=lerpf(.42 if c.small else .82,c.sy,1.0 if szoom else 0.0)
		var e:Vector3=o-b.z*(c.back)+b.y*up
		cam.position=cam.position.lerp(e,minf(1,dt*18)) if cam.position.distance_to(e)<3 else e
		cam.rotation=Vector3(pitch+sin(t*47)*.02*sk,yaw+PI+sin(t*39)*.018*sk,sin(t*31)*.02*sk)
		cam.fov=lerpf(cam.fov,22.0 if szoom else 66.0,minf(1,dt*9))
# --- morte vista da fuori: la camera arretra dal viso, gira piano attorno al corpo e segue il mouse
var outT:=0.0
var outP:=Vector3.ZERO
var outC:=Vector3.ZERO
var outA:=0.0
func _dof()->void:
	var at:=g.cam.attributes as CameraAttributesPractical
	if at==null: return
	var on:=ads>.3 and wpn=="gun" and alive and not outside()
	if at.dof_blur_near_enabled!=on: at.dof_blur_near_enabled=on
	if on: at.dof_blur_amount=.055*smoothstep(.3,1.0,ads)
func outside()->bool:
	return g!=null and g.ui.terza and (not alive or dy!=null) and body!=null and is_instance_valid(body.b)
# fra camera e corpo c'e' il tetto di un ricovero o della sua scala
func _covered(p:Vector3,c:Vector3,_inside:bool)->bool:
	var to:=c+Vector3(0,.35,0)
	for b in w.tetti:
		if absf(b.position.x-c.x)<9 and absf(b.position.z-c.z)<9 and b.grow(.12).intersects_segment(p,to):
			return true
	return false
func _out_cam(dt:float)->void:
	var cam:=g.cam
	vm.visible=false
	var c:Vector3=body.b.bone(SBody.CHEST).origin
	if outT==0:
		outP=cam.position
		outC=c
		outA=0
		pitch=0
	outT+=dt
	outA+=dt*.07
	outC=outC.lerp(c,minf(1,dt*6))
	var el:=clampf(.40-pitch*.7,.10,1.15)
	pitch=clampf(pitch,-1.05,.42)
	var best:=outC+Vector3(0,1.6,0)
	var roof:=w.roofed(c.x,c.z)
	# si accorcia la distanza, poi si sale, finche' il corpo e' in vista
	for e2 in [[el,0.0],[minf(1.2,el+.35),0.0],[el,.6],[el,-.6],[1.25,0.0],[el,1.3],[el,-1.3],[el,2.6]]:
		var ok:=false
		var e:float=e2[0]
		var a:float=yaw+outA+e2[1]
		for R in [3.6,3.0,2.4,1.8,1.3]:
			var p:=outC+Vector3(-sin(a)*cos(e)*R,sin(e)*R+.15,-cos(a)*cos(e)*R)
			if roof:
				p.y=minf(p.y,outC.y+1.35)
			if p.y>w.h(p.x,p.z)+.25 and w.los(p,outC+Vector3(0,.45,0)) and not _covered(p,outC,roof):
				best=p
				ok=true
				break
		if ok:
			break
	best.y=maxf(best.y,w.h(best.x,best.z)+.25)
	var k:=smoothstep(0.0,1.0,minf(1,outT/1.3))
	outP=outP.lerp(best,minf(1,dt*(1.5+5.0*k)))
	outP.y=maxf(outP.y,w.h(outP.x,outP.z)+.2)
	cam.position=outP
	var to:=outC+Vector3(0,.15,0)
	if outP.distance_to(to)>.2:
		var q:=Basis.looking_at(to-outP,Vector3.UP).get_rotation_quaternion()
		cam.quaternion=cam.quaternion.slerp(q,minf(1,dt*(3.0+9.0*k)))
	cam.fov=lerpf(cam.fov,58.0,minf(1,dt*2))
func hud()->Array:
	if seat is Tank:
		var w2:Dictionary=seat.D.guns[seat.sel]
		return ["…" if w2.k=="can" and w2.cd>0 else "pronto","","%s — %s, corazza %d%%%s"%[seat.D.name,w2.name,roundi(maxf(0,seat.hp)/seat.D.hp*100),"" if seat.trk else ", cingolo spezzato"]]
	if seat!=null:
		return ["…" if seat.rlt>0 else str(int(seat.ammo)),"colpi","%s — %s"%[seat.name,"mitraglia" if seat.mode=="case" else "granata"]]
	if mg!=null:
		var m=mg
		return ["…" if m.rl>0 else str(m.ammo),"/ %d %s"%[m.belts,"lastrine" if m.type=="hotchkiss" else "nastri"],{"mg08":"MG 08","vickers":"Vickers","hotchkiss":"Hotchkiss Mle 1914"}[m.type]+(" — rovente" if m.heat>.6 else "")]
	if wpn=="knife":
		return ["","",g.sc.att.knife+", fasce %d"%fasce]
	if W.id=="flame":
		return [("%.1f"%fuel if fuel<10 else str(int(fuel))).replace(".",","),"secondi di getto",W.name]
	return [str(mag),"/ %d"%pool,W.name+", fasce %d"%fasce+(", bende per gli altri %d"%bende if cls=="medico" else ("  ·  artiglieria %d / %d / %d"%g.cm.stock[0] if cls=="comandante" else ""))]

# --- corpo a corpo: lui ti e' addosso, vince chi spinge di piu'
var gr=null
func grapple(s:Sol)->void:
	gr={"s":s,"m":.46,"t":0.0,"k":rnd(.17,.27)}
	thr=0
	rel=0
	wc=false
	wp=false
	vel=Vector2.ZERO
	g.snd.play("yell",null,.9)
	g.snd.play("flesh",null,.6)
	shake=1
	g.ui.sub("Corpo a corpo!",true)
func hold_enemy(s:Sol,dt:float)->void:
	var f:=Vector3(sin(yaw),0,cos(yaw))
	var d:float=.86+.05*sin(g.t*9)-(.16*(.5-gr.m) if gr!=null else 0.0)
	s.x=lerpf(s.x,x+f.x*d,minf(1,dt*12))
	s.z=lerpf(s.z,z+f.z*d,minf(1,dt*12))
	s.y=lerpf(s.y,maxf(w.h(s.x,s.z),y-.15),minf(1,dt*12))
	s.yaw=yaw+PI+.10*sin(g.t*7)
	s.want=s.yaw
	s.b.position=s.pos()
	s.b.rotation=Vector3(.05+.04*sin(g.t*8),s.yaw,.07*sin(g.t*6))
	s.b.play("port",.12,2.2)
	s.pose_="port"
	s.b.ap.advance(dt)
	s.b.face(1,0)
func _struggle(dt:float)->void:
	var s:Sol=gr.s
	if s.hp<=0 or s.down>0:
		gr=null
		return
	gr.t+=dt
	gr.m-=dt*gr.k*(1+gr.t*.12)
	y=lerpf(y,w.h(x,z),minf(1,dt*12))
	shake=maxf(shake,.28)
	yaw+=sin(g.t*5.3)*dt*.35
	pitch=lerpf(pitch,-.07,dt*5)
	supp=.4
	stam=maxf(.1,stam-dt*.05)
	mv=0
	if randf()<dt*1.6:
		g.snd.play(["grunt","hurt","breath"].pick_random(),null,.6)
	prompt="Premi %s ripetutamente per liberarti   %s"%[Keys.key("melee"),"█".repeat(clampi(roundi(gr.m*16),0,16))+"░".repeat(clampi(16-roundi(gr.m*16),0,16))]
	var f:=Vector3(sin(yaw),0,cos(yaw))
	if gr.m>=1:
		gr=null
		prompt=null
		var p:Vector3=s.b.bone(SBody.NECK).origin
		s.b.rotation=Vector3(0,s.yaw,0)
		if wpn=="knife" or randf()<.55:
			s.b.wound(SBody.HEAD,p,.13)
			g.fx.blood(p,-f*.5+Vector3(0,.4,0),2.8)
			g.snd.play("gurg",null,1)
			var r=g.kill(s,f*1.2,rnd(4,8),0,1,f*20)
			if r:
				g._spurt(r,SBody.NECK,rnd(6,10))
		else:
			g.snd.play("bone",null,1.1)
			g.fx.gore(p,10,4)
			g._helmet_off(s,f*3+Vector3(0,3,0))
			g.kill(s,f*2,0,SBody.SKULL|1<<13 if randf()<.6 else 0,2,f*30)
		g.snd.play("flesh",null,1)
		_blood(vb+.3)
		lens=minf(.85,lens+.45)
		shake=.9
		stabT=0
		cd=.4
	elif gr.m<=0 or gr.t>8:
		gr=null
		prompt=null
		push+=-f*3.2+Vector3(0,1.6,0)
		s.cd=1.6
		s.b.rotation=Vector3(0,s.yaw,0)
		hurt(rnd(52,96),s.pos())
# --- azioni attorno: ambienti, ricoveri, filo spinato
var cut:=0.0
var cutw=null
func _room():
	for i in w.inter:
		if absf(i.x-x)<2.1 and absf(i.z-z)<1.7:
			return i
	return null
func _dug():
	if nades_<=0 or g.stage!="att" or not g.breach:
		return null
	for d in w.dug:
		if d.size()<4 and int(d[2]) in [g.tgt,g.sup()] and Vector2(d[0]-x,d[1]-z).length()<1.5:
			return d
	return null
func _wire():
	var f:=Vector2(sin(yaw),cos(yaw))
	for d in [0.0,.8,1.5]:
		var q=w.wire_at(x+f.x*d,z+f.y*d)
		if q!=null:
			return q
	return null
func _around():
	if turn>0 or band>0:
		return null
	if carry!=null:
		return "% per piazzare la mitragliatrice"
	var cn=_near_can()
	if cn!=null:
		if cn.team==1:
			return null if cn.gun!=null else "% per girare il cannone contro il nemico"
		return "% per usare il "+cn.name
	var tk=_near_tank()
	if tk!=null:
		return "% per salire sul "+tk.D.name
	var gd=_gun_near()
	if gd!=null:
		var n:String=Cls.gname(g.sc,gd.get_meta("gun"))
		if pick>0:
			return "Raccogli… %d%%"%roundi(pick/.8*100)
		return "% per raccogliere "+n+" ("+["scarico","mezzo carico","carico"][int(gd.get_meta("mag"))]+")"
	var i=_room()
	if i!=null and g.t>i.cd:
		return {"deposito":"% per prendere munizioni e granate","cucina":"% per mangiare e bere qualcosa","infermeria":"% per farti medicare"}[i.t]
	if _dug()!=null:
		return "% per gettare una granata nel ricovero"
	if cls=="medico":
		var r=_hurt_near()
		if r!=null:
			return ("Lo stai fasciando… %d%%"%roundi(tend/2.6*100) if tend>0 else "Tieni premuto % per curare il ferito") if bende>0 else "Bende finite: rifornisciti all’infermeria"
	if _wire()!=null:
		return "Tagli il filo… %d%%"%roundi(cut/1.9*100) if cut>0 else "Tieni premuto % per tagliare il filo spinato"
	return null
# aria, maschera e gas: senza protezione si tossisce, poi bruciano i polmoni
func _breathe(dt:float)->void:
	if maskW>0:
		maskW-=dt
		if maskW<=0:
			mask=not mask
	maskT=move_toward(maskT,1.0 if mask or maskW>0 and not mask and maskW<.55 else 0.0,dt*2.4)
	g.snd.lv("maskb",.55+.25*(1-stam) if mask else 0.0)
	if mask or gasc<.04:
		gasd=maxf(0,gasd-dt*.22)
	else:
		if gasd<.02 and smell<g.t:
			smell=g.t+30
			g.ui.sub("Un odore pungente ti prende alla gola" if g.gas.kind=="cloro" else "Odore di fieno appena tagliato")
		gasd=minf(6,gasd+gasc*dt)
		if gasd>.3 and g.ui.hintT<0 and maskW<=0:
			g.ui.hint("Stai respirando gas. %s per la maschera"%Keys.key("mask"),2)
	if gasd>.35:
		cgh-=dt
		if cgh<0:
			cgh=rnd(1.3,2.6)
			g.snd.play("cough",null,.8)
			recoil+=Vector2(rnd(-.03,.03),-rnd(.02,.05))
			shake=maxf(shake,.45)
	if gasd>1.1 and not mask and gasc>.04:
		hp-=dt*gasc*16
		stam=minf(stam,.35)
		if hp<=0:
			g.snd.lv("maskb",0)
			_down(Vector3(x,y,z+1),false,1,0)
			g.ui.sub("Il gas ti ha bruciato i polmoni",true)
# arma abbandonata a portata di mano
func _gun_near():
	var b=null
	var bd:=2.0
	for d in g.deb:
		if not is_instance_valid(d) or not d.has_meta("gun"):
			continue
		var q:Vector3=d.global_position
		var l:=Vector2(q.x-x,q.z-z).length()
		if l<bd and absf(q.y-y)<1.6:
			bd=l
			b=d
	return b
func _take(d:RigidBody3D)->void:
	var n:String=d.get_meta("gun")
	var k:int=d.get_meta("mag")
	var W2:Dictionary=Cls.pickup(g.sc,n)
	if W2.is_empty():
		return
	# l'arma che avevi resta dov'eri
	if W.id!="flame" and mag+pool>0:
		_drop_mine()
	var o:Dictionary=Cls.from_gun(g.sc,n)
	if not o.is_empty():
		cls=o.cls
		arm=o.arm
	W=W2
	_view()
	wpn="gun"
	mag=[0,int(W.mag*.5),W.mag][k]
	pool=[0,int(W.pool*.25),int(W.pool*.5)][k]
	draw=1
	d.queue_free()
	g.deb.erase(d)
	g.snd.play("bolt",null,.7,.9)
	g.ui.sub("Hai preso %s"%W.name)
func _drop_mine()->void:
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	var ab:AABB=Game._gun_box(gunm)
	b.size=ab.size+Vector3(.02,.02,.02)
	cs.shape=b
	cs.position=ab.get_center()
	rb.add_child(cs)
	rb.mass=4
	var mdl:=Game.weapon_node(W.mdl)
	rb.add_child(mdl)
	g.add_child(rb)
	var f:=Vector3(sin(yaw),0,cos(yaw))
	rb.global_position=eye()+f*.5-Vector3(0,.5,0)
	rb.global_rotation=Vector3(0,yaw,0)
	rb.set_meta("gun",W.get("gun",W.mdl))
	rb.set_meta("mag",2 if mag>W.mag*.5 else (1 if mag+pool>0 else 0))
	g._deb(rb,f*1.2+Vector3(0,.6,0),3)
# alzare le mani: solo se qualcuno ti ha davvero sotto tiro
func _aimed()->Sol:
	for s in g.sol:
		if s.team!=1 or s.hp<=0 or s.st=="evac" or s.med:
			continue
		var d:=Vector2(x-s.x,z-s.z)
		var l:=d.length()
		if l>16 or l<.6:
			continue
		# ti ha davanti e ti sta guardando, oppure ti e' addosso
		if (sin(s.yaw)*d.x+cos(s.yaw)*d.y)/l<(.62 if l>6 else .1):
			continue
		if l<4.5 or w.los(Vector3(s.x,s.y+1.4,s.z),eye()):
			return s
	return null
func _surrender(dt:float)->void:
	if gave or dy!=null:
		return
	var s:=_aimed()
	if s==null:
		give=maxf(0,give-dt*2)
		return
	if not key.get("give",false):
		if give<=0 and g.ui.hintT<0:
			g.ui.hint("Tieni premuto %s per arrenderti"%Keys.key("give"),1.5)
		give=maxf(0,give-dt*2)
		return
	give+=dt
	vel*=.3
	wc=false
	wp=false
	if wpn!="knife" and give>.3:
		hid=1.0
	prompt="Mani in alto… %d%%"%roundi(give/1.6*100)
	if give>1.6:
		_taken_prisoner(s)
func _taken_prisoner(s:Sol)->void:
	gave=true
	prompt=null
	if mag+pool>0 and W.id!="flame":
		_drop_mine()
	mag=0
	pool=0
	nades_=0
	g.snd.play("yell",s.pos()+Vector3(0,1.5,0),.9,.95,10)
	# non tutti fanno prigionieri
	if randf()<.45 or g.stage=="att" and g.breach and randf()<.5:
		g.ui.sub("Non fa prigionieri.",true)
		get_tree().create_timer(1.1,true,false,true).timeout.connect(func():
			if alive:
				hurt(400,s.pos(),false,1,1.0))
		return
	g.ui.sub("Ti portano via disarmato. Per te la guerra è finita.",true)
	g.fallen.append({"n":id.n,"a":id.a,"c":id.c,"m":id.m,"t":g.ui.clock(),"how":"Fatto prigioniero"})
	get_tree().create_timer(2.6,true,false,true).timeout.connect(func():
		if alive and not g.over:
			id.t=g.ui.clock()
			id.how="Fatto prigioniero"
			alive=false
			deadT=4.35
			dead_shown=false
			g.ui.dying())
# rifornimento completo dal menu sviluppatore
func resupply()->void:
	mag=W.mag
	pool=W.pool
	if W.id=="flame":
		fuel=W.fuel
	nades_=maxi(nades_,Cls.C[cls].nades)
	bende=6
	fasce=3
	hp=100
	stam=1
	bleed=0
	gasd=0
	arm_=0
	leg_=0
	rel=0
	if mg!=null:
		mg.ammo=mg.cap
		mg.belts=maxi(mg.belts,4)
		mg.heat=0
		mg.jam=0
	g.snd.play("bolt",null,.7,.9)
	g.ui.sub("Rifornito")
func _hurt_near():
	if cls!="medico":
		return null
	for r in g.rag:
		if r.team==0 and r.agony>1 and not r.old and not r.has("stable") and not r.has("end"):
			var c:Vector3=r.b.bone(SBody.CHEST).origin
			if Vector2(c.x-x,c.z-z).length()<1.9 and absf(c.y-y)<1.8:
				return r
	return null
# raccogliere richiede un attimo, come chinarsi davvero
func _pickup(dt:float)->void:
	if not key.get("use",false) or carry!=null or mg!=null or gate>0 or _room()!=null:
		pick=0
		return
	var d=_gun_near()
	if d==null:
		pick=0
		return
	pick+=dt
	if pick>.8:
		pick=0
		_take(d)
func _tend(dt:float)->void:
	if W.id!="pistol" or not key.get("use",false) or bende<=0 or mg!=null or gate>0:
		tend=0
		return
	var r=_hurt_near()
	if r==null:
		tend=0
		return
	var o:=tend
	tend+=dt
	vel*=.7
	if int(o/.6)!=int(tend/.6):
		g.snd.play("click",null,.4,.6)
		_blood(vb+.03)
	if tend>2.6:
		tend=0
		bende-=1
		g.fer.revive(r)
		g.ui.sub("Fasciato. Non può più combattere, ma vivrà" if r.has("stable") else "Rimesso in piedi")
func _act()->void:
	if carry!=null:
		_place()
		return
	var cn=_near_can()
	if cn!=null and thr<=0 and mant<=0 and band<=0:
		if cn.team==1:
			if cn.gun!=null:
				g.ui.sub("C’è ancora il servente")
				return
			turn=2.8
			turnc=cn
			g.ui.sub("Giri il cannone verso il nemico")
			g.snd.play("trk",null,.0001)
			g.snd.play("bolt",null,.7,.55)
			return
		_sit(cn)
		return
	var tk=_near_tank()
	if tk!=null and thr<=0 and band<=0:
		_sit(tk)
		return
	if cls=="medico" and _hurt_near()!=null:
		return
	if _near_mg()!=null:
		_use()
		return
	var i=_room()
	if i!=null and g.t>i.cd:
		i.cd=g.t+45
		match i.t:
			"deposito":
				pool=W.pool
				if W.id=="flame":
					fuel=W.fuel
				nades_=maxi(nades_,Cls.C[cls].nades)
				g.ui.sub("Hai fatto rifornimento")
				g.snd.play("bolt",null,.8,.8)
				g.snd.play("metal",null,.3,1.5)
			"cucina":
				hp=minf(100,hp+35)
				stam=1
				g.ui.sub("Un sorso di vino e un pezzo di pane")
				g.snd.play("click",null,.5,.7)
			"infermeria":
				hp=100
				bleed=0
				gasd=0
				band=1.4
				bfree=true
				arm_=0
				leg_=0
				bende=6
				fasce=3
				g.ui.sub("Ti steccano, ti fasciano e ti danno tre fasce")
		return
	var d=_dug()
	if d!=null:
		nades_-=1
		g.mine_dugout(d)
		g.ui.sub("Granata nel ricovero!")
func _wire_cut(dt:float)->void:
	if not key.get("use",false) or mg!=null or turn>0 or band>0 or gate>0:
		cut=0
		return
	var q=_wire()
	if q==null or _near_mg()!=null or _room()!=null or cls=="medico" and _hurt_near()!=null:
		cut=0
		return
	var o:=cut
	cut+=dt
	vel*=.8
	if int(o/.45)!=int(cut/.45):
		g.snd.play("click",null,.8,1.3)
		g.snd.play("metal",null,.18,2.2)
	if cut>1.9:
		cut=0
		var f:=Vector2(sin(yaw),cos(yaw))
		w.cut_wire(x+f.x*1.1,z+f.y*1.1,1.9)
		g.ui.sub("Varco aperto")
