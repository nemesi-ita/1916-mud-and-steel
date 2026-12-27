class_name Game extends Node3D
# La battaglia: assalitori, difensori, balistica, esplosioni, corpi, obiettivi
const R4:=SBody.CHILD
const LIMBS:=[3,5,7,10,4,6,8,11]
const NAMES:=preload("res://src/names.gd").N
# segmenti colpibili: osso A, osso B, raggio, regione
const HB:=[[SBody.NECK,SBody.HEAD,.115,2],[SBody.HIPS,SBody.NECK,.175,1],[SBody.UPL,SBody.LOL,.068,3],[SBody.LOL,SBody.HAL,.058,4],[SBody.UPR,SBody.LOR,.068,5],[SBody.LOR,SBody.HAR,.058,6],[SBody.THL,SBody.SHL,.095,7],[SBody.SHL,SBody.FTL,.07,8],[SBody.THR,SBody.SHR,.095,10],[SBody.SHR,SBody.FTR,.07,11]]
var sc:Dictionary
var Q:Dictionary
var qi:=1
var w:World
var fx:FX
var snd:Snd
var ui
var cam:Camera3D
var pl:Player
var env:Dictionary
var mist:FogVolume=null
var art:Art
var fer:Fer
var gas:Gas
var gn:Guns
var cm:Cmd
var tanks:Array[Tank]=[]
var tskip=null # carro che sta sparando: il suo colpo non tocca il proprio scafo
var fire_:Fire
var t:=0.0
var zero:=30.0
var sol:Array[Sol]=[]
var rag:Array[Dictionary]=[]
# i morti restano sul campo a centinaia: chi e' fermo si guarda solo se serve, e si trova dalla casella in cui giace
var mossi:Array=[] # corpi che si muovono o soffrono ancora
var celle:={} # casella di sei metri -> corpi fermi nel raggio di tre
var rgi:=0
var tolti:=0 # corpi levati dal campo per far posto
func _posa(r:Dictionary,c:Vector3)->void:
	r.zz=true
	r.cp=c
	r.b.riposa()
	r.ce=[]
	for a in range(floori((c.x-3.0)/6.0),floori((c.x+3.0)/6.0)+1): for b in range(floori((c.z-3.0)/6.0),floori((c.z+3.0)/6.0)+1):
		var k:=Vector2i(a,b)
		if not celle.has(k): celle[k]=[]
		celle[k].append(r)
		r.ce.append(k)
func _desta(r:Dictionary)->void:
	if not r.has("zz"): return
	r.erase("zz")
	r.erase("cf")
	for k in r.ce:
		var l:Array=celle.get(k,[])
		for i in l.size():
			if is_same(l[i],r):
				l.remove_at(i)
				break
	r.erase("ce")
	mossi.append(r)
# i corpi fermi che un raggio puo' incontrare: si seguono le caselle, non tutto il campo
func _lungo(o:Vector3,d:Vector3,L:float)->Array:
	var out:=[]
	if celle.is_empty(): return out
	rgi+=1
	var h:=Vector2(d.x,d.z).length()
	var n:=ceili(L*h/4.0)
	var lk:=Vector2i(99999,0)
	for i in n+1:
		var t:=minf(L,i*4.0/maxf(h,.01))
		var k:=Vector2i(floori((o.x+d.x*t)/6.0),floori((o.z+d.z*t)/6.0))
		if k==lk: continue
		lk=k
		for r in celle.get(k,[]):
			if r.get("rg",-1)!=rgi:
				r.rg=rgi
				out.append(r)
	return out
var mgs:Array[Dictionary]=[]
var nades:Array=[]
var flares:Array=[]
var spurts:Array=[]
var deb:Array[RigidBody3D]=[]
var over:=0
var ot:=0.0
var killed:=0
var lost:=0
var fallen:Array=[]
var res:=18.0
var breach:=false
var brt:=0.0
var left:=99
var obj:Array=["",""]
var wh:=0
var farT:=1.0
var rt:=14.0
var rd:=6.0
var lamp:OmniLight3D
const Umano:=preload("res://src/umano.gd")
var um:Umano # gesti, trasporto dei caduti, resa, carica
const OUTS:=["evac","resa","pris"] # chi non combatte piu'
const Orizz:=preload("res://src/orizz.gd")
var oz:Orizz # boschi, rovine, fumi e meteo oltre il campo
var lt:=0.0
var smT:=0.0
var lastSay:=-9.0
var gibmesh:={}
var gibn:=0
var queue:=0
var qt:=0.0
static var wmats:={}
var pre:=[]
var marks:Node3D # segni che indicano le due trincee, mostrati col tasto apposito
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
static func ang(a:float)->float:
	return atan2(sin(a),cos(a))
func setup(scn:String,quality:int,q:Dictionary,s:Snd,u,cls:String,arm:String)->void:
	Q=q
	qi=quality
	snd=s
	ui=u
	SBody.lodk=Q.lod
	fer=Fer.new(self)
	um=Umano.new(self)
	w=World.new()
	add_child(w)
	w.load_world(scn,Q)
	sc=w.sc
	rov=sc.get("rov",false)
	if rov:
		stage="def"
		atk=1
		own=-1
		tgt=1
		sg=-1.0
	gsc=sc
	env=Env.make(self,sc.look,qi,sc.id,sc.ground.wet)
	Env.cinema(env,Q.get("cin",false),sc.look.sunI)
	if qi>1:
		mist=Env.mist(self,sc.look,env.grade,w.hmap)
	oz=Orizz.new()
	add_child(oz)
	oz.setup(w,sc.look,sc.id,qi)
	SBody.prep(sc,Q.i>1)
	fire_=Fire.new()
	fire_.g=self
	cam=Camera3D.new()
	if qi>1:
		# mirando, solo l'arma vicinissima all'occhio va fuori fuoco
		var at:=CameraAttributesPractical.new()
		at.dof_blur_near_distance=.34
		at.dof_blur_near_transition=.18
		cam.attributes=at
	cam.fov=72
	cam.near=.04
	cam.far=1700
	add_child(cam)
	cam.current=true
	snd.cam=cam
	var li:=AudioListener3D.new()
	cam.add_child(li)
	li.make_current()
	fx=FX.new()
	add_child(fx)
	fx.setup(self)
	lamp=OmniLight3D.new()
	# fiamma di candela vista da un occhio che si e' abituato: calda, non arancione
	lamp.light_color=Color(1,.76,.50)
	lamp.light_size=.055
	lamp.shadow_blur=1.8
	lamp.omni_range=7.5
	lamp.shadow_enabled=qi>1
	lamp.visible=false
	add_child(lamp)
	_wicks()
	mt=Meteo.new(self,bool(ui.meteo))
	# solo muscoli e ossa: teschio, cervello, occhi, mani e piedi non devono uscire da una ferita qualsiasi
	for m in World.model_mesh("goreskel"):
		var gn2:String=(m[0].resource_name as String).to_lower()
		if "muscles" in gn2 or "bone_" in gn2 or "buttocks" in gn2: gibmesh[gibmesh.size()]=m
	for k in w.mgx:
		for x in w.mgx[k]:
			_add_mg(k,x)
	var def:int=Q.def
	for i in def:
		var em:=mgs.filter(func(m):return m.team==1-atk and absi(m.k)!=3)
		_spawn_def(em[i] if i<mini(3,em.size()) else null,true,(-2 if i>=def*.72 else -1)*(-1 if rov else 1))
	if rov:
		# la prima ondata e' gia' ammassata nella trincea di fronte
		var n0:=int(Q.att)
		for i in int(n0*.42):
			_spawn_wave()
			sol[-1].wait=rnd(0,6)
		waves=[int(n0*.16),int(n0*.42),int(n0*.50)]
	for m in mgs:
		if rov: break
		if m.team==0:
			var a:=_mk(0,m.x,m.z,PI)
			if a:
				a.st="mg"
				m.gun=a
				a.mg=m
				a.brave=1
		break
	if not rov:
		for i in Q.att: _spawn_att(true)
	fer.refill(true)
	for i in int(sc.ground.get("dead",6)*Q.dead):
		_old_body()
	for p in w.wards:
		_patient(p,0 if p.z>0 else 1)
	for e in w.racks:
		_rack(e[0],e[1],e[2])
	cm=Cmd.new(self)
	pl=Player.new()
	add_child(pl)
	pl.setup(self,cls,arm)
	art=Art.new(self)
	gn=Guns.new(self)
	gn.place()
	_spawn_tanks()
	um.nurses()
	cm.officers(true)
	gas=Gas.new(self)
	camp=true
	_rear()
	_build_marks()
	for i in 6:
		w.update(cam.position)
# fa compilare materiali e particelle dietro la schermata di caricamento
func warm()->void:
	var f:=Vector3(sin(pl.yaw),0,cos(pl.yaw))
	var c:=pl.eye()+f*1.6
	for k in fx.P:
		fx.add(k,c,Vector3.ZERO,.02,.02,.4,Color.WHITE,.05)
	for k in [sc.att.kit,sc.def.kit]:
		var b:=SBody.new()
		add_child(b)
		b.setup(k,.5)
		b.global_position=c+Vector3(0,-1.2,0)
		b.maim(SBody.GUTS)
		get_tree().create_timer(.6).timeout.connect(b.queue_free)
	fx.decal(Vector3(c.x,w.h(c.x,c.z),c.z),Vector3.UP,.3)
	fx.light(c,.5,3,.4)
	_chunk(c,3,Vector3.ZERO)
# --- mitragliatrici
func _add_mg(k:int,x:float)->void:
	var team:=1 if k<0 else 0
	var type:String=(sc.def if team else sc.att).mg
	var d:=-1.0 if k>0 else 1.0
	var z0:=w.tc(x,k)
	var gz:=z0+d*1.56
	var y:=w.h(x,gz)-.06
	var n:=Node3D.new()
	add_child(n)
	n.position=Vector3(x,y,gz)
	n.rotation.y=0.0 if d<0 else PI
	var arm:=Node3D.new()
	n.add_child(arm)
	var H:=.50
	if type=="mg08":
		for e in World.model_mesh("mg08"):
			var top:bool=e[0].get_aabb().position.y>.2
			var m:=MeshInstance3D.new()
			m.mesh=e[0]
			m.transform=e[1]
			(arm if top else n).add_child(m)
			m.position+=Vector3(0,-.46 if top else 0.0,.10)
			H=.46
	elif type=="vickers":
		var m:Node3D=World.scn("vickers").instantiate()
		arm.add_child(m)
		m.position=Vector3(0,0,-.12)
		var b:=MeshInstance3D.new()
		b.mesh=SBody.M("vickers_base")
		n.add_child(b)
	else:
		for e in [["hotchkiss_gun",arm],["hotchkiss_base",n]]:
			var m:=MeshInstance3D.new()
			m.mesh=SBody.M(e[0])
			e[1].add_child(m)
	arm.position.y=H
	mgs.append({"k":k,"team":team,"type":type,"x":x,"z":z0+d*.80,"gx":x,"gz":gz,"k0":k,"bk0":k in w.forti,"y":y+H,"n":n,"arm":arm,"dir":PI if d<0 else 0.0,"gun":null,"t":0.0,"b":0,"q":null,"yaw":PI if d<0 else 0.0,"pit":0.0,"cap":24 if type=="hotchkiss" else 250,"ammo":24 if type=="hotchkiss" else 250,"belts":14 if type=="hotchkiss" else 4,"heat":0.0,"jam":0.0,"rl":0.0,"rl0":1.0,"flip":false,"H":H,"x0":x,"bk":k in w.forti})
func aim_mg(m:Dictionary)->void:
	m.arm.rotation=Vector3(m.pit,ang(m.yaw-m.dir),0)
func burst(m:Dictionary,s,yaw:float,pit:float,spr:float)->void:
	var d:=Vector3(sin(yaw)*cos(pit)+(randf()+randf()-1)*spr,sin(pit)+(randf()+randf()-1)*spr*.8,cos(yaw)*cos(pit)+(randf()+randf()-1)*spr).normalized()
	var o:=Vector3(m.gx,m.y+.03,m.gz)+d*(1.5 if m.bk and not m.flip else .86)
	fx.muzzle(o,d,1.25,s==pl)
	snd.play(Snd.GUN.get(m.type,"vic"),o,.80,1.0,25)
	fire(o,d,s,0,1.15)
	if s==pl or randf()<.3:
		_casing(o-d*.75,m.yaw,1.0,true)
func _casing(p:Vector3,yaw:float,k:=1.0,fissa:=false)->void:
	fx.casing(p,Vector3(-cos(yaw)*rnd(1,2),rnd(1.0,1.9),sin(yaw)*rnd(1,2)),k,fissa)
# --- creazione
func _mk(team:int,x:float,z:float,yaw:float)->Sol:
	var k:Dictionary=sc.def if team else sc.att
	var s:=Sol.new()
	s.team=team
	s.x=x
	s.z=z
	s.y=w.h(x,z)
	s.rm=w.sotto(x,z,s.y)
	s.yaw=yaw
	s.want=yaw
	s.cd=rnd(.5,4)
	s.th=randf()*.2
	s.seed=randf()
	s.lane=x
	s.nade=2 if team else 1
	s.gt=k.gun
	s.acc=randf()*.09
	s.fb=rnd(.5,2)
	s.b=SBody.new()
	add_child(s.b)
	s.b.setup(k.kit,randf())
	s.b.st.y=.30+.38*sc.ground.wet+randf()*.2
	s.b.push()
	s.b.position=s.pos()
	s.b.rotation.y=yaw
	_give(s,s.gt)
	s.b.play("idle",0)
	s.b.ap.advance(0)
	sol.append(s)
	return s
# alcuni modelli hanno tacca e mirino fuori asse: li si riporta sulla linea dell'occhio
static func _aim_fix(n:String,s:Node3D)->Node3D:
	# misurato sui modelli: centro della tacca e lama del mirino cadono tutti e due sullo zero
	var e:Array=({"chauchat":[.0196,.0031],"lebel":[.0003,.0002]}).get(n,[])
	if e.is_empty():
		return s
	var o:=Node3D.new()
	s.position=Vector3(e[0],0,0)
	s.rotation=Vector3(0,e[1],0)
	o.add_child(s)
	return o
static var gsc:Dictionary={}
static var gtpl:={} # un modello pronto per arma: agli altri uomini basta una copia
static var gtsc:={}
static func weapon_node(n:String)->Node3D:
	if not is_same(gtsc,gsc):
		for k in gtpl: gtpl[k].free()
		gtpl.clear()
		gtsc=gsc
	if not gtpl.has(n): gtpl[n]=_weapon_new(n)
	return gtpl[n].duplicate()
func _exit_tree()->void:
	for k in gtpl: gtpl[k].free()
	gtpl.clear()
	gtsc={}
static func _weapon_new(n:String)->Node3D:
	var o:=_weapon_raw(n)
	if not gsc.is_empty():
		Arms.skin(n,o,gsc)
		var c:=Arms.sling(n,o)
		if c:
			o.add_child(c)
		var mi:=Arms.sights(n)
		if mi: o.add_child(mi)
	return o
static func _weapon_raw(n:String)->Node3D:
	if n=="lance":
		var m:=MeshInstance3D.new()
		m.mesh=SBody.M("lance")
		return m
	var s:Node3D=World.scn(("smle2" if n=="smle" else n)).instantiate()
	if n=="smle":
		var bb:Node3D=World.scn("smle2b").instantiate()
		bb.position=Vector3(0,-.016,-.946)
		s.add_child(bb)
	if n in ["smle","lewis","chauchat","webley","luger"]:
		# metallo brunito: niente riflessi da specchio
		for mi:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				var o:Material=mi.mesh.surface_get_material(i)
				if not o is StandardMaterial3D:
					continue
				var k:="%s%d"%[n,o.get_instance_id()]
				if not wmats.has(k):
					var a:StandardMaterial3D=o.duplicate()
					a.metallic=minf(a.metallic,.55)
					a.metallic_specular=.35
					wmats[k]=a
				mi.set_surface_override_material(i,wmats[k])
		return _aim_fix(n,s)
	if n=="ruby":
		for mi:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count():
				var o:Material=mi.mesh.surface_get_material(i)
				var wood:bool=o.resource_name=="Material"
				var k:="ruby%s"%wood
				if not wmats.has(k):
					var a:=StandardMaterial3D.new()
					a.albedo_color=Color(.11,.06,.035) if wood else Color(.075,.08,.09)
					a.metallic=0.0 if wood else .75
					a.roughness=.6 if wood else .36
					wmats[k]=a
				mi.set_surface_override_material(i,wmats[k])
		return s
	if n=="m1897":
		for mi:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
			var k:String="m1897"+mi.name
			if not wmats.has(k):
				var a:StandardMaterial3D=mi.get_active_material(0).duplicate()
				a.metallic=.35 if not "Culata_low" in mi.name else 0.0
				a.normal_enabled=false
				a.roughness_texture=null
				a.roughness=.46
				a.albedo_color=Color(.42,.38,.36)
				wmats[k]=a
			mi.material_override=wmats[k]
	if n in ["lebel","g98"]:
		for mi:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
			if not wmats.has(n):
				var a:StandardMaterial3D=mi.get_active_material(0).duplicate()
				a.albedo_color={"lebel":Color(.52,.44,.38),"g98":Color(.85,.78,.72)}[n]
				wmats[n]=a
			mi.material_override=wmats[n]
		var b:Node3D=World.scn("bayonet").instantiate()
		b.position={"g98":Vector3(0,-.088,-.80),"lebel":Vector3(0,-.074,-.84)}[n]
		for mi:MeshInstance3D in b.find_children("*","MeshInstance3D",true,false):
			if not wmats.has("baionetta"):
				var a:StandardMaterial3D=mi.get_active_material(0).duplicate()
				a.albedo_color=Color(.62,.56,.50)
				a.metallic=.55
				wmats["baionetta"]=a
			mi.material_override=wmats["baionetta"]
		s.add_child(b)
		return _aim_fix(n,s)
	return s
func _give(s:Sol,n:String)->void:
	if s.b.gun:
		s.b.gun.queue_free()
	s.gt=n
	s.b.gun=weapon_node(n)
	s.b.gunat.add_child(s.b.gun)
	for m in s.b.gun.find_children("*","GeometryInstance3D",true,false):
		m.visibility_range_end=140*Q.lod
		m.layers=SBody.UOMO
func _flamer(s:Sol)->void:
	s.fl=true
	s.fuel=16
	s.nade=0
	s.brave=.95
	s.run=true
	_give(s,"lance")
	var a:=BoneAttachment3D.new()
	a.bone_name="chest"
	s.b.sk.add_child(a)
	var m:=MeshInstance3D.new()
	m.mesh=SBody.M("tank")
	m.position=Vector3(0,.10,-.27)
	a.add_child(m)
	a.set_meta("tank",true)
	s.tank=a
func _spawn_def(mg,init:bool,ln:=-1)->Sol:
	if mg!=null:
		ln=mg.k
	var dt_:=1-atk
	var x:=0.0
	for i in 40:
		x=rnd(-60,60)
		if not w.steep(x,ln,.6) and not sol.any(func(s):return s.team==dt_ and s.ln==ln and absf(s.x-x)<1.7):
			break
	if mg!=null:
		x=mg.x
	var sx:=x
	var sz:=w.tc(x,ln)+.80*sg
	if not init:
		var d:Array=w.dug.filter(func(d):return d.size()<4 and int(d[2]) in [tgt,sup()] and Vector2(d[0]-pl.x,d[1]-pl.z).length()>(9 if dt_==1 else 5))
		if d.is_empty():
			return null
		var e=d.pick_random()
		sx=e[0]
		sz=e[1]
	var s:=_mk(dt_,sx,sz,0)
	s.st="hold"
	s.ln=ln
	s.slot=x
	s.ty=0.0 if sg>0 else PI
	s.cd=rnd(1,5)
	if mg!=null:
		mg.gun=s
		s.mg=mg
	return s
func _spawn_att(init:bool)->Sol:
	var x:=rnd(-55,55)
	if init and randf()<sc.field.get("out",0.0):
		var s:=_mk(0,x,w.line(x,-1)+rnd(88,120),PI)
		s.st="out"
		s.wait=rnd(0,3)
		s.lane=clampf(x+rnd(-6,6),-70,70)
		s.brave=randf()
		return s
	var back:=not init or randf()<.22
	var s:=_mk(0,x,w.tc(x,2 if back else 1)+(.2 if back else rnd(-.1,.6)),PI)
	var bd:=1e9
	for l in w.ladders:
		var d:float=absf(l[0]-x)+randf()*5
		if d<bd:
			bd=d
			s.lad=l
	s.wait=rnd(0,7) if init else rnd(1,6)
	s.lane=clampf(x+rnd(-9,9),-72,72)
	s.run=randf()>sc.walk
	s.brave=randf()
	if fer.short_():
		fer.medic(s)
		return s
	if randf()<.4 and sol.filter(func(q):return q.team==0 and q.fl).size()<int(sc.att.get("fl",1)):
		_flamer(s)
	return s
func _fresh()->void:
	if own==1:
		var s:=_spawn_att(false)
		if s:
			s.wait=t-zero+rnd(3,11)
	else:
		var x:=rnd(-50,50)
		var s:=_mk(0,x,w.tc(x,own),PI)
		s.brave=randf()
		_start(s,t-zero+rnd(2,8))
# ferito vero sulla barella, bendato e cosciente
# fucile in piedi contro la parete: si prende come quelli a terra
func _rack(p:Vector3,gt:String,yaw:float)->void:
	var rb:=RigidBody3D.new()
	var g2:=weapon_node(gt)
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	var ab:AABB=_gun_box(g2)
	b.size=ab.size+Vector3(.02,.02,.02)
	cs.shape=b
	cs.position=ab.get_center()
	rb.add_child(cs)
	rb.add_child(g2)
	rb.mass=4
	rb.freeze=true
	rb.collision_layer=4
	rb.collision_mask=1
	add_child(rb)
	rb.global_position=p
	rb.global_rotation=Vector3(1.36,yaw,0)
	rb.set_meta("gun",gt)
	rb.set_meta("mag",2 if randf()<.6 else 1)
	for q in g2.find_children("*","GeometryInstance3D",true,false):
		q.visibility_range_end=26.0*Q.lod
	deb.append(rb)
func _patient(p:Vector3,tm:int)->void:
	var s:=_mk(tm,p.x,p.z,rnd(-.2,.2))
	sol.erase(s)
	s.b.play("idle",0)
	s.b.ap.advance(randf())
	s.b.ap.pause()
	s.b.gun.queue_free()
	s.b.gun=null
	if s.b.helmet:
		s.b.helmet.visible=false
	var hid:int=[0,0,1<<14,1<<8|1<<9,1<<9].pick_random()
	if hid:
		s.b.maim(hid)
	s.b.rotation=Vector3(-PI/2,s.yaw,0)
	s.b.position=p+Vector3(0,.13,.88)
	for i in 3:
		s.b.wound([SBody.CHEST,SBody.SPINE,SBody.HEAD,SBody.UPL].pick_random(),s.b.bone(SBody.CHEST)*Vector3(rnd(-.15,.15),rnd(-.2,.2),.12),rnd(.08,.16))
	s.b.face(.5,.3)
	rag.append({"b":s.b,"team":tm,"t":9.0,"old":false,"agony":1e9,"pool":4,"kit":s.b.kit,"still":0.0,"burn":0.0,"sc":rnd(3,12),"crawl":null,"fl":false,"bn":1,"sm":0.0,"stable":true,"judged":true,"bed":true})
func _old_body()->void:
	var x:=rnd(-70,70)
	var z:=lerpf(w.line(x,-1)+6,w.line(x,1)-8,randf())
	var tm:=(1 if randf()<.85 else 0) if sc.id=="somme_de" else (0 if randf()<.7 else 1)
	if rov: tm=1-tm
	var s:=_mk(tm,x,z,randf()*6.28)
	var hid:=0
	if randf()<.45:
		hid|=_limb_mask(1+randi()%2)
	if randf()<.2:
		hid|=SBody.GUTS
	if randf()<.12:
		hid|=SBody.SKULL|1<<13
	sol.erase(s)
	s.b.play(["idle","sprint","jog","crouch","climb"].pick_random(),0)
	s.b.ap.advance(randf())
	s.b.gun.queue_free()
	s.b.gun=null
	w.need(x,z)
	s.b.st=Vector4(randf(),.95,.15+randf()*.25,0)
	s.b.maim(hid)
	s.b.wound(2,s.b.bone(2)*Vector3(rnd(-.1,.1),.1,.14),rnd(.12,.25))
	s.b.ap.pause()
	s.b.lay(w,0)
	w.stain(x,z,rnd(.5,1.1),0,.5)
	rag.append({"b":s.b,"team":tm,"t":0.0,"old":true,"agony":0.0,"pool":3,"kit":s.b.kit,"still":0.0,"burn":0.0,"sc":2.0,"crawl":null,"fl":false,"bn":1})
# --- balistica
func ray(o:Vector3,d:Vector3,mx:float,sh,skip=null): # null oppure {t, g | s+bone | pl}
	var best=null
	var bt:=mx
	var gt:=w.ground_ray(o,d,mx)
	if gt>0:
		bt=gt
		best={"t":gt,"g":true}
	var fr:=Engine.get_physics_frames()
	for s in sol:
		var ex:=s.x-o.x
		var ez:=s.z-o.z
		var ek:=ex*d.x+ez*d.z
		if ek<-1.3 or ek>bt+1.3 or absf(ex*d.z-ez*d.x)>1.4:
			continue
		if not is_same(s,sh) and not is_same(s,skip) and s.hp>0:
			var r=_test(o,d,bt,s.b,Vector3(s.x,s.y+.95,s.z),1.25)
			if r!=null:
				bt=r[0]
				best={"t":bt,"s":s,"bone":r[1]}
	for q in w.inter:
		if q.t!="deposito" or q.has("doom"):
			continue
		var e:=Vector3(q.x,q.y+.4,q.z)-o
		var k:=e.dot(d)
		if k>.5 and k<bt+.6 and (e-d*k).length()<.62:
			bt=minf(bt,k)
			best={"t":bt,"dep":q}
	for k in tanks:
		if k!=tskip:
			var r:=k.hit_ray(o,d,bt)
			if not r.is_empty():
				bt=r[0]
				best={"t":bt,"tk":k,"n":r[1]}
	# serbatoi dei lanciafiamme: anche su chi e' gia' a terra
	for q in _tanks():
		if is_same(q[1],sh):
			continue
		var e:Vector3=q[0]-o
		var k:=e.dot(d)
		if k>.2 and k<bt+.2 and (e-d*k).length()<.17:
			bt=k-.1
			best={"t":bt,"fuel":q[1]}
	for r in mossi+_lungo(o,d,bt):
		if (not r.old or sh==pl) and not is_same(r,skip) and is_instance_valid(r.b):
			var c:Vector3
			# posizione calcolata una volta per fotogramma: lo shrapnel lancia decine di raggi insieme
			if r.has("zz") or r.get("cf",-1)==fr:
				c=r.cp
			else:
				c=r.b.bone(0).origin
				r.cf=fr
				r.cp=c
			var kk:=(c-o).dot(d)
			if kk<-1.0 or kk>bt+1.3 or (o+d*kk).distance_squared_to(c)>1.5:
				continue
			var h=_test(o,d,bt,r.b,c,1.2)
			if h!=null:
				bt=h[0]
				best={"t":bt,"r":r,"bone":h[1]}
	if sh!=pl and pl.alive and not pl.seat is Tank:
		var e:=pl.eye()
		var c:=e-o
		var L:=d.x*d.x+d.z*d.z
		var k:=(c.x*d.x+c.z*d.z)/L
		if k>0:
			var y:=o.y+d.y*k-k*k*7.6e-6
			var q:=Vector2(c.x-d.x*k,c.z-d.z*k).length()
			if k<bt and q<(.38 if pl.prone>.5 else .24) and y<e.y+.13 and y>pl.y:
				var fy:=(y-pl.y)/maxf(e.y+.13-pl.y,.25)
				var rg:=2
				if pl.prone>.5:
					rg=[1,1,0,3,5,7,10,2].pick_random()
				elif fy<.50:
					rg=[7,8,10,11].pick_random()
				elif fy<.885:
					rg=(0 if fy<.66 else 1) if q<.165 else ([4,6] if fy<.66 else [3,5]).pick_random()
				best={"t":k,"pl":true,"head":rg==2,"rg":rg}
			elif k<bt+4 and q<3 and absf(y-e.y)<2.5 and sh is Sol and sh.team==1:
				pl.supp=minf(1,pl.supp+.16)
				var np:=Vector3(o.x+d.x*k,y,o.z+d.z*k)
				if randf()<.9:
					# vicina: schiocco dell'onda d'urto; piu' larga o stanca: l'aria che fischia
					if q<1.5 or randf()<.45:
						snd.play("crack",np,.9,1,6)
					else:
						snd.play("whiz",np,.8,1,6)
	return best
# [posizione, uomo o corpo] di ogni serbatoio ancora intero
var tkf:=-1
var tkl:=[]
func _tanks()->Array:
	# si ricalcola una volta per fotogramma: i colpi al secondo sono centinaia
	if tkf==Engine.get_physics_frames():
		return tkl
	tkf=Engine.get_physics_frames()
	var o:=[]
	tkl=o
	for s in sol:
		if s.fl and s.hp>0:
			o.append([s.b.bone(SBody.CHEST)*Vector3(0,.10,-.27),s])
	for r in rag:
		if r.get("fl",false) and is_instance_valid(r.b):
			o.append([r.b.bone(SBody.CHEST)*Vector3(0,.10,-.27),r])
	if pl.alive and pl.W.id=="flame" and pl.fuel>0 and pl.seat==null:
		var f:=Vector2(sin(pl.yaw),cos(pl.yaw))
		o.append([Vector3(pl.x-f.x*.27,pl.eye().y-.45,pl.z-f.y*.27),pl])
	return o
# il serbatoio cede: olio e azoto in pressione, il portatore non ha scampo
func blow_tank(q,own=null)->void:
	var p:Vector3
	if q is Player:
		p=Vector3(q.x,q.y+1.2,q.z)
		q.fuel=0
		q.rotta=true
	elif q is Sol:
		if not q.fl or q.hp<=0:
			return
		p=q.b.bone(SBody.CHEST).origin
		q.fl=false
		q.set_meta("rotto",true)
		_strip_tank(q.b)
		q.b.st.w=.7
		var r=kill(q,Vector3(rnd(-1,1),1.8,rnd(-1,1)),0,_limb_mask(1) if randf()<.7 else 0,1,Vector3(0,20,0))
		if r:
			r.fl=false
			r.burn=rnd(14,24)
			_dilania(r,p)
	else:
		if not q.get("fl",false):
			return
		q.fl=false
		var ar=q.b.get_meta("arma") if q.b.has_meta("arma") else null
		if is_instance_valid(ar) and ar.has_meta("gun"):
			ar.remove_meta("gun")
			_rottame(ar)
		p=q.b.bone(SBody.CHEST).origin
		_strip_tank(q.b)
		_wake(q)
		q.agony=0
		q.burn=rnd(14,24)
		q.b.st.w=.8
		q.b.maim((_limb_mask(1) if randf()<.7 else 0)&~int(q.b.hide))
		_dilania(q,p)
	fx.gore(p,16,5)
	fire_.burst(p,own)
	for i in 26:
		fx.add("flame",p+FX.rv(.5),Vector3(rnd(-3,3),rnd(3,11),rnd(-3,3)),.5,rnd(1.6,3.4),rnd(.4,.9),Color(1.5,1.15,.8))
	for i in 9:
		fx.add("smoke",p+Vector3(0,rnd(.5,2),0),Vector3(rnd(-.6,.9),rnd(2,5),rnd(-.6,.6)),.8,rnd(3,5.5),rnd(5,10),Color(.035,.032,.03),.8)
	snd.play("bma",p,1.0,1.15,22)
	boom.call_deferred(p.x,p.z,.46,own,60.0,p.y)
	if q is Player:
		pl.hurt(500,p,true)
# il serbatoio scoppia sulla schiena: ventre e busto a brandelli, i resti volano
func _dilania(r:Dictionary,p:Vector3)->void:
	var c:=p-Vector3(0,.9,0)+FX.rv(.25)*Vector3(1,0,1)
	var v:=Vector3(rnd(-2.5,2.5),rnd(3.0,4.5),rnd(-2.5,2.5))
	fx.gore(p,40,7)
	fx.blood(p,Vector3.UP,5)
	guts(p,v*.5+Vector3(0,1.5,0))
	_chunk(p,9,Vector3(0,4,0))
	for i in 5: w.stain(p.x+rnd(-1.8,1.8),p.z+rnd(-1.8,1.8),rnd(.6,1.4),.2,.85)
	if _spezza(r,p,v):
		# il fuoco e i brandelli restano sul busto, il bacino cade altrove
		rag[-1].burn=r.burn*.6
		lancia(rag[-1],c,.5,false,.8)
	else: r.b.maim(SBody.GUTS&~int(r.b.hide))
	lancia(r,c,.5,false,1.1)
func _strip_tank(b:SBody)->void:
	for a in b.sk.get_children():
		if a is BoneAttachment3D and a.has_meta("tank"):
			a.queue_free()
func _test(o:Vector3,d:Vector3,bt:float,b:SBody,c:Vector3,rr:float):
	var k:=(c-o).dot(d)
	if k<-1 or k>bt+1.3:
		return null
	var oy:=o-Vector3(0,k*k*7.6e-6,0)
	if (oy+d*k).distance_squared_to(c)>rr*rr:
		return null
	var best=null
	for e in HB:
		if b.hide>>e[3]&1:
			continue
		var A:=b.bone(e[0])
		var p0:=A.origin
		var p1:=b.bone(e[1]).origin
		if e[3]==2:
			p1=b.bone(SBody.HEAD)*Vector3(0,.15,.02)
		var pts:=Geometry3D.get_closest_points_between_segments(oy,oy+d*(bt+.5),p0,p1)
		var g2:=pts[0].distance_to(pts[1])
		if g2>=e[2]:
			continue
		var tt:=(pts[0]-oy).length()-sqrt(maxf(0,e[2]*e[2]-g2*g2))*.9
		if tt<=.12 or tt>=bt:
			continue
		var rg:int=e[3]
		if rg==1 and (pts[1]-p0).length()<.21:
			rg=0
		bt=tt
		best=[tt,rg]
	return best
func fire(o:Vector3,d:Vector3,sh,rico:=0,pw:=1.0)->void:
	var skip=null
	for i in 2:
		var b=ray(o,d,40.0 if rico else 380.0,sh,skip)
		if b==null:
			return
		var p:Vector3=o+d*b.t-Vector3(0,b.t*b.t*7.6e-6,0)
		if b.has("g"):
			var n:Vector3=w.hitn if w.hitn!=null else w.normal(p.x,p.z)
			# il colpo incontra prima il pelo dell'acqua, poi il fondo
			if w.hitn==null and d.y<-.02 and not w.pools.is_empty():
				var wl:=w.acqua(p.x,p.z)
				if wl>p.y: p-=d*minf((wl-p.y)/-d.y,1.2)
			fx.impact(p,(n-d*.35).normalized())
			if randf()<.45 and fx.near(p,45):
				snd.play("dirt" if randf()<.5 else "thud",p,.35,1.25,4)
			if rico==0 and b.t>12 and randf()<.16 and d.dot(n)>-.28:
				snd.play("ric",p,.7,1,7)
				fire(p+Vector3(0,.06,0),(d.bounce(n)+FX.rv(.12)).normalized(),sh,1,pw)
			if sh is Player or (sh is Sol and sh.team==0):
				for q in sol:
					if q.team==1 and absf(q.x-p.x)<3 and absf(q.z-p.z)<4:
						q.supp=minf(4,q.supp+(2.2 if sh==pl else 1.3))
			elif sh is Sol and randf()<.5:
				# anche i tuoi sentono i colpi vicini: chi e' allo scoperto cerca la buca piu' vicina
				for q in sol:
					if q.team==0 and q.st=="adv" and absf(q.x-p.x)<2 and absf(q.z-p.z)<2.5: q.supp=minf(1.6,q.supp+.5)
			return
		if b.has("tk"):
			# il piombo non buca la corazza: scintille e rimbalzi
			if fx.near(p,70):
				for j4 in 4:
					fx.add("spark",p,b.n*rnd(2,6)+FX.rv(4),.006,.003,rnd(.1,.35),Color(1,.7,.35))
				if randf()<.5:
					snd.play("clang",p,.5,rnd(1.0,1.5),6)
				if randf()<.22:
					snd.play("ric",p,.6,1,7)
			b.tk.damage(.0035*pw,p,sh)
			return
		if b.has("fuel"):
			snd.play("clang",p,.8,1.2,8)
			fx.impact(p,-d,.6)
			blow_tank(b.fuel,sh)
			return
		if b.has("dep"):
			_hurt_depot(b.dep,.05*pw)
			return
		var pk:=pw*(1.12 if b.t<25 else (1.0 if b.t<110 else .85))*(.5 if rico else 1.0)
		if b.has("pl"):
			pl.hurt(60,o,false,b.rg,pk)
			return
		var tgt=b.s if b.has("s") else b.r
		hit(tgt,b.bone,p,d,sh,b.has("r"),pk)
		if randf()>.4*pw:
			return
		skip=tgt
func _bone_of(rg:int)->int:
	return SBody.RBONE[rg]
func hit(s,bn:int,p:Vector3,d:Vector3,sh,dead:bool,pw:=1.0)->void:
	# chi e' in ginocchio con le mani alzate non lo colpisce per caso un soldato: solo chi ha deciso di farlo
	if not dead and s is Sol and s.st in ["resa","pris"] and sh is Sol and not s.has_meta("cond"): return
	fx.blood(p,d,2.2 if bn==2 else 1.3)
	snd.play("flesh",p,.75,1,6)
	s.b.wound(_bone_of(bn),p,.10 if bn==2 else rnd(.09,.17))
	w.stain(p.x+d.x*1.2,p.z+d.z*1.2,rnd(.25,.6),0,.75,0,.5,atan2(d.x,d.z))
	_wall_blood(p,d)
	if dead:
		_wake(s)
		# solo la quantita' di moto vera del proiettile: prima una raffica sollevava i morti da terra
		s.b.shove({2:SBody.HEAD,1:SBody.CHEST,0:SBody.HIPS}.get(bn,_bone_of(bn)),d*rnd(6,10)*pw)
		if bn==2:
			var h2:=fer.capo(s.b,p,d,1)
			if h2&1<<13: _helmet_off(s,d*1.4+Vector3(rnd(-1,1),rnd(1,2.4),rnd(-1,1)))
			if h2:
				s.b.maim(h2)
				if h2&1<<2: _spurt(s,SBody.NECK,rnd(3,7))
		if bn>=3 and pw*rnd(.4,1.4)>1.3 and not (s.b.hide>>bn&1):
			var h:=fer.tear(s,bn,p,d,true)&((1<<20)-1)&~int(s.b.hide)
			s.b.maim(h)
			_spurt(s,_bone_of(bn),rnd(2,5))
		if s.agony>0 and not s.has("pl") and (bn==2 or randf()<.7):
			s.agony=0
			s.crawl=null
			snd.play("gurg",p,.7)
		return
	if s.st in ["resa","pris"] and (sh is Player or sh is Sol): s.set_meta("fuc",true)
	if s.fl and bn<=1 and randf()<(.55 if sin(s.yaw)*d.x+cos(s.yaw)*d.z>.2 else .12):
		var q:Vector3=s.b.bone(SBody.CHEST).origin
		blow_tank(s,sh)
		return
	fer.wound(s,bn,p,d,pw)
# sangue sulla parete dietro l'uomo colpito
func _wall_blood(p:Vector3,d:Vector3)->void:
	if not fx.near(p,28):
		return
	var g:=w.ground_ray(p,d,3.2)
	if g>0:
		var q:=p+d*g
		fx.decal(q,w.normal(q.x,q.z),rnd(.6,1.4))
func knock(s:Sol,v:Vector3,tm:float)->void:
	if s.down>0 or s.mg!=null or s.st=="climb" or s.burn>0:
		return
	var act:=0
	for q in sol:
		if q.b.sim:
			act+=1
	if act>9:
		s.supp=maxf(s.supp,1.5)
		return
	s.down=tm
	s.thr=0
	s.stT=0
	w.need(s.x,s.z)
	s.b.ragdoll(v)
# chi cade muore in pochi secondi; solo chi ha un medico vicino resta in bilico abbastanza da essere raggiunto
func _short(s:Sol,a:float,bn:=1)->float:
	if a<=0 or s.has_meta("pl"): return a
	if s.burn>0: return minf(a,4.0)
	if a>14 and randf()<.5:
		if s.team==0 and pl.alive and pl.cls=="medico" and Vector2(pl.x-s.x,pl.z-s.z).length()<30: return 22.0
		for q in sol:
			if q.med and q.team==s.team and q!=s and Vector2(q.x-s.x,q.z-s.z).length()<13: return 15.0
	# colpito a un arto resta cosciente piu' a lungo: si stringe la ferita, chiama, si trascina
	if bn>=3 and randf()<.6: return minf(a,rnd(10,26))
	if bn<2 and randf()<.25: return minf(a,rnd(6,13))
	return minf(a,rnd(1.5,6.0))
func kill(s:Sol,v:Vector3,agony:=0.0,hid:=0,bn:=1,imp:=Vector3.ZERO):
	if s.morto:
		return null
	s.morto=true
	s.hp=-999
	var a0:=agony
	agony=_short(s,agony,bn)
	if s.st in ["resa","pris"] and s.has_meta("fuc"):
		um.fucilati[1-s.team]+=1
		if s.team==1 and pl.alive and Vector2(pl.x-s.x,pl.z-s.z).length()<14: ui.sub("Aveva le mani alzate")
	sol.erase(s)
	var burst:=(hid>>20&1)==1
	hid&=(1<<20)-1
	if s.mg!=null:
		s.mg.gun=null
		s.mg=null
	if s.cn!=null:
		s.cn.gun=null
		s.cn=null
	if s.team:
		killed+=1
	else:
		lost+=1
	if not s.nogun:
		drop_gun(s,v*.6)
	w.need(s.x,s.z)
	for l in SBody.CHILD:
		if hid>>l&1 and l!=2 and not _parent_hidden(hid,l) and not burst:
			_gib(s.b,l,v)
	if hid>>13&1 or hid>>2&1:
		_helmet_off(s,v*.6+Vector3(rnd(-1,1),rnd(1.2,2.8),rnd(-1,1)))
	if hid:
		s.b.maim(hid)
	if hid&SBody.GUTS:
		guts(s.b.bone(SBody.HIPS)*Vector3(0,.16,.16),v*.5+Vector3(0,.6,0))
	s.b.face(1.0 if agony>0 else (.35 if randf()<.4 else 0.0),0.0 if agony>0 else (.35 if randf()<.5 else 1.0))
	var fly:=v.length()>4.0 or imp.y>40.0
	var canned:bool=s.b.sim==null and not fx.near(s.pos(),85.0 if fly else SIMR)
	if canned:
		s.b.ap.pause()
	elif s.b.sim==null:
		s.b.ragdoll(v,{2:SBody.HEAD}.get(bn,_bone_of(bn) if SBody.PB.any(func(e):return e[0]==_bone_of(bn)) else SBody.CHEST),imp)
	else:
		s.b.shove(SBody.CHEST,imp+v*20)
	var r:={"b":s.b,"team":s.team,"t":0.0,"old":false,"agony":agony,"pool":0,"kit":s.b.kit,"still":0.0,"burn":0.0,"sc":rnd(1,3),"crawl":null,"fl":s.fl,"bn":bn,"sm":0.0,"nade":s.nade,"dir":(Vector3(v.x,0,v.z)+Vector3(rnd(-.3,.3),0,rnd(-.3,.3))).normalized()}
	r.fly=fly
	if s.burn>0: r.ust=true # ustionato: non si trasporta
	if s.med: r.medico=true
	rag.append(r)
	mossi.append(r)
	if canned:
		s.b.lay(w,rnd(.6,.9))
	if s.team==1 and agony>0 and s.nade>0 and s.burn<=0 and randf()<.05 and Vector2(pl.x-s.x,pl.z-s.z).length()<9:
		toss(s,s.pos()+Vector3(0,.6,0),Vector3(rnd(-.4,.4),.5,rnd(-.4,.4)),sc.def.nade,3.6)
		ui.sub("Ha una granata in mano!",true)
	if a0>14 and agony>3 and bn!=0 and randf()<.3 and not (hid>>3&3):
		r.crawl=Vector3(rnd(-.4,.4),0,-1.0 if s.team else 1.0).normalized()
	for l in SBody.CHILD:
		if hid>>l&1 and not _parent_hidden(hid,l):
			_spurt(r,_bone_of(l) if l!=2 else SBody.NECK,rnd(4,10))
	var p:=s.pos()+Vector3(0,1.4,0)
	if agony>0:
		# un grido, non un coro: meta' cade con un gemito soffocato
		if s.has_meta("pl") or randf()<.42:
			snd.play("scream",p,1,rnd(.88,1.1),12)
		else:
			snd.play("hurt" if randf()<.6 else "gurg",p,.85,1,9)
		if randf()<.15:
			say(_cry(s.team),p)
	elif randf()<.5:
		snd.play("hurt" if randf()<.6 else "gurg",p,.85,1,9)
	if rag.size()>int(Q.rag):
		_cull_body()
	return r
func _parent_hidden(hid:int,l:int)->bool:
	var p:int={4:3,6:5,8:7,11:10}.get(l,-1)
	return p>=0 and (hid>>p&1)==1
# il corpo a terra e' un ostacolo: restituisce lo spostamento per uscirne
func body_push(x:float,z:float,y:float,r:float)->Vector2:
	var o:=Vector2.ZERO
	for q in mossi+celle.get(Vector2i(floori(x/6.0),floori(z/6.0)),[]):
		if not is_instance_valid(q.b):
			continue
		var c:Vector3=q.cp if q.has("zz") else q.b.global_position
		if absf(c.x-x)>3.0 or absf(c.z-z)>3.0 or absf(c.y-y)>2.6:
			continue
		# i corpi fermi non cambiano posa: i segmenti si calcolano una volta sola
		if q.b.sim!=null or not q.has("segc"):
			q.segc=q.b.segs()
		for e in q.segc:
			var a:Vector3=e[0]
			var b:Vector3=e[1]
			# gambe e braccia si scavalcano: ferma solo un busto che ti arriva alla cintola
			if e[3]==0 or maxf(a.y,b.y)<y+.85 or minf(a.y,b.y)>y+1.7:
				continue
			var d:=Vector2(b.x-a.x,b.z-a.z)
			var L:=d.length_squared()
			var p:=Vector2(x-a.x,z-a.z)
			var t:float=0.0 if L<1e-4 else clampf(p.dot(d)/L,0,1)
			var q2:=p-d*t
			var l:=q2.length()
			var rr:float=e[2]+r
			if l<rr:
				o+=(q2/maxf(l,.001))*(rr-l)
	# non si resta mai incastrati: la spinta ha un limite
	return o.limit_length(.22)
func _cull_body()->void:
	var bi:=-1
	var bd:=-1.0
	# chi e' appena caduto e chi e' sotto gli occhi del giocatore non si tocca: prima il piu' lontano spariva mentre moriva
	var cp:=cam.global_position
	for i in rag.size()-6:
		var r0:Dictionary=rag[i]
		var q0:Vector3=r0.cp if r0.has("zz") else r0.b.global_position
		var d:float=q0.distance_to(cp)+(20 if r0.old else 0)
		if not r0.has("zz") or d<12.0 or cam.is_position_in_frustum(q0+Vector3(0,.3,0)) or cam.is_position_in_frustum(q0+Vector3(0,.3,0)+(cp-q0).normalized()*4.0): continue
		# mai il giocatore ne chi un medico sta curando: resterebbe un soldato senza corpo
		if d>bd and not rag[i].has("pl") and not (rag[i].has("by") and rag[i].by!=null and rag[i].by.hp>0):
			bd=d
			bi=i
	if bi>=0:
		var r=rag[bi]
		spurts=spurts.filter(func(q):return not is_same(q.r,r))
		_desta(r)
		mossi.erase(r)
		tolti+=1
		r.b.queue_free()
		rag.remove_at(bi)
func _cry(tm:int)->String:
	var k:String=(sc.def if tm else sc.att).kit
	return (["Mother...","Stretcher-bearer!","Water...","I can’t feel my legs"] if k=="uk" else (["Maman...","Brancardier!","À boire...","Mes jambes!"] if k=="fr" else ["Mutter...","Sanitäter!","Wasser...","Hilfe!"])).pick_random()
func _spurt(r,bone:int,tm:float)->void:
	spurts.append({"r":r,"b":bone,"t":tm,"a":0.0})
func _limb_mask(n:int)->int:
	var h:=0
	var o:=LIMBS.duplicate()
	o.shuffle()
	if randf()<.13:
		o.push_front(2)
	for i in n:
		for c in SBody.CHILD[o[i]]:
			h|=1<<c
	return h
# arto staccato: copia del corpo in posa rigida, con visibile solo quella parte
func _gib(b:SBody,l:int,v:Vector3)->void:
	if gibn>=4 or not fx.near(b.global_position,48):
		return
	gibn+=1
	var g:=SBody.new()
	add_child(g)
	g.setup(b.kit,b.st.x)
	g.st=b.st
	g.st.z=.35
	for i in b.sk.get_bone_count():
		g.sk.set_bone_pose_position(i,b.sk.get_bone_pose_position(i))
		g.sk.set_bone_pose_rotation(i,b.sk.get_bone_pose_rotation(i))
	g.global_transform=b.global_transform
	var keep:=0
	for c in SBody.CHILD[l]:
		keep|=1<<c
	g.hide=((1<<16)-1)&~keep
	if g.helmet:
		g.helmet.visible=l==2
	g.push()
	var gm:=g._mi(SBody.M(b.kit+"_gore"),0,30*Q.lod,false)
	gm.material_override=SBody.mats.carne
	g.push()
	var bo:int=_bone_of(l)
	var a:=b.bone(bo).origin
	var e:Vector3=b.bone({3:SBody.HAL,4:SBody.HAL,5:SBody.HAR,6:SBody.HAR,7:SBody.FTL,8:SBody.FTL,10:SBody.FTR,11:SBody.FTR,2:SBody.HEAD}[l]).origin
	if l==2:
		e=a+Vector3(0,.16,0)
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var c:=CapsuleShape3D.new()
	c.radius=.055 if l!=2 else .10
	c.height=maxf((e-a).length()+.08,c.radius*2.1)
	cs.shape=c
	rb.add_child(cs)
	rb.mass=4
	add_child(rb)
	var dn:=(e-a).normalized()
	rb.global_transform=Transform3D(Basis(Quaternion(Vector3.UP,dn if absf(dn.y)<.999 else Vector3(.02,1,0).normalized())),(a+e)*.5)
	g.reparent(rb,true)
	_deb(rb,v*1.6+Vector3(rnd(-3,3),rnd(2.5,6.5),rnd(-3,3)),14,1.15)
	rb.set_meta("bl",3.0)
func _deb(rb:RigidBody3D,v:Vector3,av:float,fr:=.8)->void:
	rb.collision_layer=4
	rb.collision_mask=1
	var pm:=PhysicsMaterial.new()
	pm.friction=fr
	pm.bounce=.12
	rb.physics_material_override=pm
	rb.linear_velocity=v
	rb.angular_velocity=FX.rv(av)
	rb.continuous_cd=false
	rb.angular_damp=1.2
	w.need(rb.global_position.x,rb.global_position.z)
	deb.append(rb)
	if deb.size()>int(Q.deb):
		# i fucili nelle rastrelliere non contano: riempivano da soli il limite, e le armi appena cadute sparivano
		var n:=0
		var bi:=-1
		var bs:=-1e9
		var cp:=cam.global_position
		for i in deb.size()-1:
			var r:=deb[i]
			if r.freeze or r.has_meta("rel"): continue
			n+=1
			var sc2:=minf(40.0,r.global_position.distance_to(cp))+(14.0 if r.sleeping else 0.0)-(26.0 if r.has_meta("gun") else 0.0)+(8.0 if r.has_meta("bl") else 0.0)-i*.04
			if sc2>bs:
				bs=sc2
				bi=i
		if n>=int(Q.deb) and bi>=0:
			deb[bi].queue_free()
			deb.remove_at(bi)
# pezzi anatomici: costole, ossa, muscoli, cervello, intestini
func guts(p:Vector3,v:Vector3)->void:
	if not fx.near(p,45) or gutn>3:
		return
	gutn+=1
	var rb:=RigidBody3D.new()
	var mi:=MeshInstance3D.new()
	var e:Array=World.model_mesh("guts")[0]
	var m:=StandardMaterial3D.new()
	m.albedo_texture=World.tx("flesh.png")
	m.uv1_triplanar=true
	m.uv1_scale=Vector3.ONE*7
	m.albedo_color=Color(1,.72,.66)
	m.roughness=.16
	mi.material_override=m
	mi.mesh=e[0]
	var bb:AABB=e[0].get_aabb()
	mi.basis=e[1].basis.scaled(Vector3.ONE*rnd(2.0,2.8))
	mi.position=-(mi.basis*bb.get_center())
	rb.add_child(mi)
	mi.visibility_range_end=50
	var cs:=CollisionShape3D.new()
	var s:=BoxShape3D.new()
	s.size=(Transform3D(mi.basis,Vector3.ZERO)*bb).size.max(Vector3.ONE*.08)
	cs.shape=s
	rb.add_child(cs)
	rb.mass=3.5
	add_child(rb)
	rb.global_position=p
	rb.set_meta("bl",6.0)
	_deb(rb,v+Vector3(rnd(-1,1),rnd(.3,1.6),rnd(-1,1)),3,1.5)
var gutn:=0
func _chunk(p:Vector3,n:int,v:Vector3)->void:
	if not fx.near(p,45):
		return
	for i in n:
		var rb:=RigidBody3D.new()
		var mi:=MeshInstance3D.new()
		var e:Array
		var r:=randf()
		if false:
			e=World.model_mesh("guts")[0]
			var m:=StandardMaterial3D.new()
			m.albedo_texture=World.tx("flesh.png")
			m.uv1_triplanar=true
			m.uv1_scale=Vector3.ONE*7
			m.albedo_color=Color(1,.72,.66)
			m.roughness=.16
			mi.material_override=m
			mi.scale=Vector3.ONE*rnd(.8,1.35)
		else:
			e=gibmesh[randi()%gibmesh.size()]
			mi.scale=Vector3.ONE*rnd(.45,.85)
		mi.mesh=e[0]
		var bb:AABB=e[0].get_aabb()
		mi.basis=e[1].basis*mi.basis
		mi.position=-(mi.basis*bb.get_center())
		rb.add_child(mi)
		mi.visibility_range_end=45
		var cs:=CollisionShape3D.new()
		var s:=BoxShape3D.new()
		s.size=(Transform3D(mi.basis,Vector3.ZERO)*bb).size.max(Vector3.ONE*.04).min(Vector3.ONE*.45)
		cs.shape=s
		rb.add_child(cs)
		rb.mass=1.5
		add_child(rb)
		rb.global_position=p+FX.rv(.15)
		rb.set_meta("bl",2.0)
		_deb(rb,v+Vector3(rnd(-3,3),rnd(1.5,6),rnd(-3,3)),16,1.2)
# pezzi di cervello: meta' o quarti, tagliati dal modello. In tutto non piu' di mezzo per testa
const Taglio:=preload("res://src/taglio.gd")
static var polpa:StandardMaterial3D
static func _spicchio(n:String,k:int)->Array:
	if polpa==null:
		polpa=StandardMaterial3D.new()
		polpa.albedo_color=Color(.44,.21,.18)
		polpa.albedo_texture=World.tx("flesh.png")
		polpa.uv1_scale=Vector3.ONE*2.0
		polpa.roughness=.22
	var e:Array=World.model_mesh("brain")[0] if n!="cranio" else World.model_mesh("goreskel").filter(func(m):return (m[0].resource_name as String).to_lower().contains("skull"))[0]
	var L:=Vector3.RIGHT if e[0].get_aabb().size.x<=e[0].get_aabb().size.z else Vector3.BACK
	var F:=Vector3.BACK if L==Vector3.RIGHT else Vector3.RIGHT
	var s:=1.0 if k%2 else -1.0
	var t:=1.0 if k%4<2 else -1.0
	var P:Array
	match n:
		"mezzo": P=[[L*s+F*.12,.04]]
		"quarto": P=[[L*s+F*.10,.05],[F*t+Vector3.UP*.25,.06]]
		_: P=[[L*s+Vector3.UP*.3,.16],[F*t+Vector3.UP*.4*s,.18],[Vector3.UP*(1.0 if k<4 else .2)+L*s*.3,.12]]
	return [Taglio.pezzo("%s%d"%[n,k],e[0],P,polpa if n!="cranio" else null),e[1]]
func _pezzetto(e:Array,p:Vector3,v:Vector3,k:float,bl:float,mass:float)->void:
	var me:Mesh=e[0]
	if me.get_surface_count()==0: return
	var rb:=RigidBody3D.new()
	var mi:=MeshInstance3D.new()
	mi.mesh=me
	var bb:=me.get_aabb()
	mi.basis=(e[1] as Transform3D).basis.scaled(Vector3.ONE*k)
	mi.position=-(mi.basis*bb.get_center())
	mi.visibility_range_end=40
	rb.add_child(mi)
	var cs:=CollisionShape3D.new()
	var s:=BoxShape3D.new()
	s.size=(Transform3D(mi.basis,Vector3.ZERO)*bb).size.max(Vector3.ONE*.03)*.9
	cs.shape=s
	rb.add_child(cs)
	rb.mass=mass
	add_child(rb)
	rb.global_position=p
	rb.set_meta("bl",bl)
	_deb(rb,v,9,1.4)
func _cervello(b:SBody,p:Vector3,v:Vector3,q:float)->void:
	if not fx.near(p,45): return
	q=minf(q,b.cer)
	while q>=.24:
		var mz:=q>=.49 and randf()<.6
		var k:=randi()%(2 if mz else 4)
		_pezzetto(_spicchio("mezzo" if mz else "quarto",k),p+FX.rv(.03),v+Vector3(rnd(-.8,.8),rnd(.6,2.4),rnd(-.8,.8)),rnd(.92,1.0),2.0,.4)
		q-=.5 if mz else .25
		b.cer-=.5 if mz else .25
# schegge di teschio
func _cranio(p:Vector3,v:Vector3,n:int)->void:
	if not fx.near(p,40): return
	for i in n: _pezzetto(_spicchio("cranio",randi()%8),p+FX.rv(.05),v*rnd(.5,1.3)+Vector3(rnd(-1.6,1.6),rnd(.6,3.0),rnd(-1.6,1.6)),rnd(.75,1.0),1.4,.3)
# corpo spezzato in vita da uno scoppio in pieno: il busto da una parte, bacino e gambe dall'altra, tutti e due cadono davvero
const SOTTO:=1|1<<7|1<<8|1<<9|1<<10|1<<11|1<<12
const SOPRA:=1<<1|1<<2|1<<3|1<<4|1<<5|1<<6|1<<13|1<<14|1<<15|SBody.SKULL
func _spezza(r:Dictionary,c:Vector3,v:Vector3)->bool:
	var b:SBody=r.b
	if b.meta_!=0 or b.sim==null or b.hide&(1|1<<1): return false
	var g2:=SBody.new()
	add_child(g2)
	g2.setup(b.kit,b.st.x)
	g2.st=b.st
	g2.cer=0.0
	b.freeze()
	for i in b.sk.get_bone_count():
		g2.sk.set_bone_pose_position(i,b.sk.get_bone_pose_position(i))
		g2.sk.set_bone_pose_rotation(i,b.sk.get_bone_pose_rotation(i))
	g2.global_transform=b.global_transform
	var gia:=b.hide
	b.held=false
	b.meta_=1
	g2.meta_=-1
	b.maim(SOTTO|SBody.GUTS)
	g2.maim(SOPRA|SBody.GUTS|gia&SOTTO)
	if g2.helmet: g2.helmet.visible=false
	if g2.gun: g2.gun=null
	b.st.z=maxf(b.st.z,.5)
	g2.st.z=.5
	b.push()
	g2.push()
	_moncone(b,true)
	_moncone(g2,false)
	var lat:=Vector3(v.z,0,-v.x).normalized() if Vector2(v.x,v.z).length()>.2 else FX.rv(1)*Vector3(1,0,1)
	b.ragdoll(v*.8+lat*rnd(.5,1.6)+Vector3(0,rnd(.6,2.0),0))
	g2.ragdoll(v*.45-lat*rnd(.4,1.3)+Vector3(0,rnd(.1,.9),0))
	r.mezzo=true
	r.dir=lat
	r.t=minf(r.t,.02) # anche un morto di prima torna a cadere
	r.erase("segc")
	r.agony=0
	var q:={"b":g2,"team":r.team,"t":0.0,"old":false,"agony":0.0,"pool":0,"kit":b.kit,"still":0.0,"burn":r.burn,"sc":9.0,"crawl":null,"fl":false,"bn":0,"sm":0.0,"nade":0,"dir":-lat,"mezzo":true,"fly":true}
	rag.append(q)
	mossi.append(q)
	var p:=b.bone(SBody.SPINE).origin
	fx.gore(p,34,6)
	fx.blood(p,Vector3.UP,4)
	guts(p,v*.3+Vector3(0,1,0))
	snd.play("gore",p,1.2,.85,10)
	for i in 4: w.stain(p.x+rnd(-1.4,1.4),p.z+rnd(-1.4,1.4),rnd(.6,1.4),0,.9)
	_spurt(r,SBody.CHEST,rnd(3,7))
	_spurt(q,SBody.HIPS,rnd(3,7))
	return true
# carne viva, vertebre e intestini dove il corpo si e' aperto
static var strappo:ArrayMesh
func _moncone(b:SBody,busto:bool)->void:
	if strappo==null:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var R2:=[0.0,.35,.7,1.0,1.04]
		var Y:=[.030,.018,.026,.0,-.05]
		var N2:=FastNoiseLite.new()
		N2.seed=5
		N2.frequency=1.6
		var at:=func(j:int,i:int)->Vector3:
			var a2:=(i%22)*TAU/22
			var k:=1.0+.10*N2.get_noise_2d(cos(a2)*3.0,sin(a2)*3.0+j)
			return Vector3(cos(a2)*.150*R2[j]*k,Y[j]+(.035*N2.get_noise_3d(cos(a2)*4.0*R2[j],sin(a2)*4.0*R2[j],7.0) if j<4 else .0),sin(a2)*.108*R2[j]*k)
		for j in 4: for i in 22:
			for q in [[j,i],[j+1,i],[j+1,i+1],[j,i],[j+1,i+1],[j,i+1]]:
				var u:Vector3=at.call(q[0],q[1])
				st.set_uv(Vector2(u.x,u.z)*6.0)
				st.add_vertex(u)
		st.index()
		st.generate_normals()
		st.generate_tangents()
		strappo=st.commit()
	var m:=StandardMaterial3D.new()
	m.albedo_texture=World.tx("flesh.png")
	m.albedo_color=Color(.80,.46,.42)
	m.roughness=.18
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	var a:=BoneAttachment3D.new()
	a.bone_name="spine" if busto else "hips"
	b.sk.add_child(a)
	var i2:=MeshInstance3D.new()
	i2.mesh=strappo
	i2.material_override=m
	i2.visibility_range_end=45
	a.add_child(i2)
	i2.position=Vector3(0,.035 if busto else .085,.0)
	if busto: i2.rotation.x=PI
	# due vertebre che spuntano
	var os:=StandardMaterial3D.new()
	os.albedo_color=Color(.62,.50,.38)
	os.roughness=.45
	for k in 2:
		var v:=MeshInstance3D.new()
		var cy:=CylinderMesh.new()
		cy.top_radius=.017
		cy.bottom_radius=.021
		cy.height=.022
		cy.radial_segments=9
		v.mesh=cy
		v.material_override=os
		v.visibility_range_end=30
		v.position=Vector3(.004*k,.040+k*.026,-.055)
		v.rotation=Vector3(.12*k,0,.10)
		i2.add_child(v)
	var gm:Array=World.model_mesh("guts")[0]
	var gu2:=MeshInstance3D.new()
	gu2.mesh=gm[0]
	var gb:AABB=gm[0].get_aabb()
	gu2.basis=(gm[1] as Transform3D).basis.scaled(Vector3(1.15,.75,.95))
	gu2.position=Vector3(.01,.030,.030)-gu2.basis*gb.get_center()
	gu2.material_override=m
	gu2.visibility_range_end=40
	i2.add_child(gu2)
func _helmet_off(s,v:Vector3)->void:
	var h:Node3D=s.b.helmet
	if h==null or not h.visible:
		return
	var tf:=h.global_transform
	h.visible=false
	s.b.helmet=null
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var c:=SphereShape3D.new()
	c.radius=.12
	cs.shape=c
	cs.position=Vector3(0,.13,0)
	rb.add_child(cs)
	rb.mass=1.1
	var m:=SBody.helm_mesh(s.b.kit)
	rb.add_child(m)
	add_child(rb)
	rb.global_transform=tf.orthonormalized()
	_deb(rb,v,9,.6)
	if randf()<.6:
		snd.play("metal",tf.origin,.5,1.4,5)
# arma distrutta dal fuoco: annerita, e nessuno la puo' piu' raccogliere
static var bruc:StandardMaterial3D
func _rottame(n:Node)->void:
	if bruc==null:
		bruc=StandardMaterial3D.new()
		bruc.albedo_color=Color(.028,.024,.021)
		bruc.roughness=.92
		bruc.metallic=.25
	for q in n.find_children("*","GeometryInstance3D",true,false): q.material_override=bruc
func drop_gun(s,v:Vector3)->void:
	s.nogun=true
	var g:Node3D=s.b.gun
	if g==null:
		return
	var gt:String=s.gt
	var tf:=g.global_transform.orthonormalized()
	s.b.gun=null
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	var ab:AABB=_gun_box(g)
	b.size=ab.size+Vector3(.02,.02,.02)
	cs.shape=b
	cs.position=ab.get_center()
	rb.add_child(cs)
	rb.mass=4
	if s is Sol and s.has_meta("rotto"): _rottame(g)
	else: rb.set_meta("gun",gt)
	rb.set_meta("mag",randi()%3)
	s.b.set_meta("arma",rb)
	add_child(rb)
	rb.global_transform=tf
	g.reparent(rb,true)
	for q in g.find_children("*","GeometryInstance3D",true,false):
		q.visibility_range_end=55.0*Q.lod
	_deb(rb,Vector3(v.x*.8+rnd(-.7,.7),rnd(.1,1.0)+v.y*.4,v.z*.8+rnd(-.7,.7)),4)
# ingombro reale dell'arma, calcolato una volta per modello
static var gbox:={}
static func _gun_box(g:Node3D)->AABB:
	var k:=g.name
	if gbox.has(k):
		return gbox[k]
	var bb:AABB
	var first:=true
	for mi:MeshInstance3D in g.find_children("*","MeshInstance3D",true,false):
		var q:AABB=mi.transform*mi.get_aabb()
		bb=q if first else bb.merge(q)
		first=false
	if first:
		bb=AABB(Vector3(-.03,-.06,-.6),Vector3(.06,.12,1.2))
	gbox[k]=bb
	return bb
# il colpo sul tetto: prima si incrina e lascia cadere terra, poi le travi cedono e seppellisce chi sta sotto
# qualcuno di vivo sotto questo tetto?
func _abitato(rm:Dictionary)->bool:
	if not rm.has("n") or rm.has("nicchia"): return false
	return pl.alive and absi(pl.rm)==rm.n or sol.any(func(s):return absi(s.rm)==rm.n)
func _roof_hit(i:int,p:float,c:Vector3)->void:
	var f:Dictionary=w.rfs[i]
	# il solaio regge finche' c'e' dentro qualcuno: da fuori si puo' far crollare solo un ricovero vuoto
	f.hp=maxf(f.hp-p,.2) if c.y>f.und and _abitato(f.room) else f.hp-p
	fx.cave(Vector3(c.x,f.und-.1,c.z),1.3)
	snd.play("wood",c,1.3,.6,14)
	snd.play("dirt",c,1.0,.7,10)
	if pl.alive and absf(pl.x-f.x)<f.hw and absf(pl.z-f.z)<f.hd+1.0 and pl.y<f.und:
		pl.shake=maxf(pl.shake,1.2)
		pl.dirt=minf(1.1,pl.dirt+.5)
	if f.hp>0: return
	_blow(i,c,clampf(p,.5,1.6))
# un tetto salta: travi spezzate, sacchi e terra partono dal punto dello scoppio e l'onda li spinge via
func _blow(i:int,c:Vector3,k:float)->void:
	var f:Dictionary=w.rfs[i]
	if f.get("gone",false): return
	var rm:Dictionary=f.room
	var rw:float=float(rm.get("w",2.4))*.5+.3
	var rd:float=float(rm.get("d",1.6))*.5+.3
	var top:Vector3=Vector3(rm.x,f.und,rm.z)
	var under:bool=c.y<f.und # scoppio da dentro: tutto verso l'alto
	var T:=w.cave_in(i)
	w.collapse(rm.x,rm.z,clampf(maxf(rw,rd),1.4,2.4))
	if not rm.has("nicchia"): w.collapse(rm.x,(rm.z0+rm.z2)*.5,1.2)
	w.inter=w.inter.filter(func(q):return not (absf(q.x-rm.x)<.6 and absf(q.z-rm.z)<1.2))
	if rm.has("zt"): w.dug=w.dug.filter(func(q):return not (is_equal_approx(q[0],rm.x) and is_equal_approx(q[1],rm.zt)))
	fling(top,1.2*k)
	fx.cave(top,2.6)
	fx.cave(top+Vector3(0,.8,0),1.8*k)
	snd.play("wood",c,1.6,.45,22)
	snd.play("wood",top,1.4,.7,20)
	for s in sol.duplicate():
		if absf(s.x-rm.x)<rw and absf(s.z-rm.z)<rd and s.y<f.und:
			kill(s,Vector3(0,-1,0),0,0,1)
	if pl.alive and absf(pl.x-rm.x)<rw and absf(pl.z-rm.z)<rd and pl.y<f.und:
		pl.hurt(400,c,true)
	var n:=0
	for t in T:
		if n>=(26 if qi>1 else 14): break
		var s:Vector3=t.basis.get_scale()
		var L:=s.x
		var cut:=2 if L>1.5 and randf()<.75 else 1
		var u:Vector3=t.basis.x.normalized()
		for j in cut:
			n+=1
			var q:Vector3=t.origin+u*(L*(j+.5)/cut-L*.5)
			var d:=q-(c-Vector3(0,.8 if under else -.2,0))
			var sp:=k*rnd(5.0,9.5)/(1.0+d.length()*.28)
			var v:=(d.normalized()+Vector3(rnd(-.25,.25),rnd(.35,.9),rnd(-.25,.25)))*sp
			var z:=Vector3(L/cut,s.y,s.z)
			var rb:=_fall(w.trunk(),w._surf("tronco"),Transform3D(t.basis.orthonormalized(),q+Vector3(0,.12,0)),z,Vector3.ZERO,420.0*z.x*z.y*z.z,v,rnd(3,8))
			rb.get_child(0).scale=z
	for j in int(26*k):
		var a:=randf()*TAU
		fx.add("clod",top+Vector3(cos(a)*rw*.7,.4,sin(a)*rd*.7),Vector3(cos(a)*rnd(2,8),rnd(4,12),sin(a)*rnd(2,8))*k,rnd(.05,.20),.03,rnd(1.4,3.0),fx.dirt*rnd(.6,1.2))
	if d_cam(c)<60: ui.sub("Un deposito è crollato" if rm.has("nicchia") else "Un ricovero è crollato")
func _fall(me:Mesh,mt:Material,tf:Transform3D,size:Vector3,ce:Vector3,mass:float,v:Vector3,av:float)->RigidBody3D:
	var rb:=RigidBody3D.new()
	var mi:=MeshInstance3D.new()
	mi.mesh=me
	mi.material_override=mt
	rb.add_child(mi)
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=size.clamp(Vector3.ONE*.04,Vector3.ONE*9)
	cs.shape=b
	cs.position=ce
	rb.add_child(cs)
	rb.mass=clampf(mass,1.0,260.0)
	add_child(rb)
	rb.global_transform=tf
	_deb(rb,v,av)
	return rb
# oggetti rimasti senza appoggio: cadono con la fisica e, quando si fermano, tornano parte del mondo
var posa:Array=[]
var cade:Array=[] # chi cade senza fisica: quando i pezzi sono troppi, o lontani, basta il volo e l'appoggio
func _loose(dt:float)->void:
	var mxp:int=[26,40,60,80][qi]
	var vis:={}
	for e in w.loose:
		var m:Dictionary=e[0]
		var i:int=e[1]
		# lo stesso pezzo puo' essere segnalato due volte nello stesso istante, o essere gia' in volo
		var k:=Vector2i(m.nn.get_instance_id() if is_instance_valid(m.nn) else 0,i)
		if vis.has(k) or m.p[i].y<-50: continue
		vis[k]=true
		var t:Transform3D=e[2]
		var v:Vector3=e[3] if e.size()>3 else Vector3(rnd(-.25,.25),0,rnd(-.25,.25))
		var av:float=e[4] if e.size()>4 else .7
		if posa.size()>=mxp or not fx.near(t.origin,46):
			_cade(m,i,t,v,av)
			continue
		var s:=t.basis.get_scale()
		var bb:AABB=m.mm.mesh.get_aabb()
		var mt:Material=null
		if is_instance_valid(m.nn): mt=m.nn.material_override
		var sz:=bb.size*s
		var rb:=_fall(m.mm.mesh,mt,t.orthonormalized(),sz,bb.get_center()*s,{"bag":20.0,"log":60.0,"strut":18.0,"plank":3.0,"asse":3.0,"post":7.0}.get(m.kind,clampf(sz.x*sz.y*sz.z*320.0,.5,220.0)),v,av)
		rb.get_child(0).scale=s
		var q:=t
		q.origin.y=-99
		w.si(m,i,q)
		m.p[i]=Vector3(t.origin.x,-99,t.origin.z)
		posa.append({"rb":rb,"m":m,"i":i,"t":0.0,"s":s})
	w.loose.clear()
	for n in w.fallb:
		if not is_instance_valid(n): continue
		var bm:Mesh=n.mesh
		var bs:=bm.get_aabb()
		var tf:Transform3D=n.global_transform
		n.visible=false
		var rb:=_fall(bm,n.material_override,tf.orthonormalized(),bs.size,bs.get_center(),4.0,Vector3(rnd(-1,1),rnd(1,3),rnd(-1,1)),5)
		for c in n.get_children(): c.reparent(rb,false)
		n.queue_free()
	w.fallb.clear()
	var k:=posa.size()
	while k>0:
		k-=1
		var e:Dictionary=posa[k]
		if not is_instance_valid(e.rb) or e.rb.is_queued_for_deletion():
			# tolto dalla fisica per far posto ad altri: non sparisce, finisce di cadere
			if e.has("u"): _cade(e.m,e.i,e.u,Vector3.ZERO,1.0)
			posa.remove_at(k)
			continue
		e.t+=dt
		var rb:RigidBody3D=e.rb
		e.u=Transform3D(rb.global_transform.basis.orthonormalized().scaled_local(e.s),rb.global_position)
		if e.t>1.0 and (rb.sleeping or rb.linear_velocity.length()<.05 and rb.angular_velocity.length()<.08) or e.t>9:
			if w.poggia(e.m.mm.mesh.get_aabb(),e.u): _posato(e.m,e.i,e.u)
			else: _cade(e.m,e.i,e.u,Vector3.ZERO,.5)
			deb.erase(rb)
			rb.queue_free()
			posa.remove_at(k)
	_cadono(dt)
func _posato(m:Dictionary,i:int,t:Transform3D)->void:
	w.si(m,i,t)
	m.p[i]=t.origin
	if not m.bb.has_point(t.origin):
		m.bb=m.bb.expand(t.origin)
		w._segna(m)
# volo semplice: gravita', giro su se stesso, e alla fine disteso sul suolo com'e' inclinato li'
func _cade(m:Dictionary,i:int,t:Transform3D,v:Vector3,av:float)->void:
	m.p[i]=Vector3(t.origin.x,-99,t.origin.z)
	var bb:AABB=m.mm.mesh.get_aabb()
	var s:=t.basis.get_scale()
	cade.append({"m":m,"i":i,"p":t*bb.get_center(),"c":bb.get_center(),"b":t.basis.orthonormalized(),"s":s,"sz":bb.size*s,"v":v,"w":FX.rv(av),"t":0.0,"f":null})
func _cadono(dt:float)->void:
	var k:=cade.size()
	while k>0:
		k-=1
		var e:Dictionary=cade[k]
		e.t+=dt
		if e.f==null:
			e.v.y-=9.8*dt
			var q:Vector3=e.p+e.v*dt
			var hh:float=minf(e.sz.x,minf(e.sz.y,e.sz.z))*.5
			if w.gy(q.x,q.z,e.p.y+.2)>e.p.y+.12:
				# una parete: rimbalza e scende
				e.v.x*=-.25
				e.v.z*=-.25
				q=e.p+Vector3(0,e.v.y*dt,0)
			e.p=q
			e.b=(Basis.from_euler(e.w*dt)*e.b).orthonormalized()
			var g0:=w.gy(q.x,q.z,q.y+.4)
			if q.y<=g0+hh+.02 or e.t>6.0:
				e.p.y=maxf(q.y,g0+hh)
				e.f=_steso(e,g0)
				e.t=0.0
		var B:Basis=e.b
		var p:Vector3=e.p
		if e.f!=null:
			var u:=minf(1.0,e.t/.16)
			B=Basis(Quaternion(e.b).slerp(Quaternion(e.f.basis),u))
			p=(e.p as Vector3).lerp(e.f.origin,u)
			if u>=1.0:
				var bf:=B.scaled_local(e.s)
				_posato(e.m,e.i,Transform3D(bf,p-bf*e.c))
				cade.remove_at(k)
				continue
		var b2:=B.scaled_local(e.s)
		w.si(e.m,e.i,Transform3D(b2,p-b2*e.c))
# la faccia piu' larga va a terra: si gira il pezzo quel tanto che basta perche' il suo spessore segua la pendenza
func _steso(e:Dictionary,g0:float)->Transform3D:
	var a:int=(e.sz as Vector3).min_axis_index()
	var n:=w.normal(e.p.x,e.p.z)
	var u:Vector3=e.b[a]
	if u.dot(n)<0: u=-u
	var ax:=u.cross(n)
	var B:Basis=e.b
	if ax.length()>.001: B=Basis(ax.normalized(),u.angle_to(n))*B
	return Transform3D(B.orthonormalized(),Vector3(e.p.x,g0,e.p.z)+n*(e.sz[a]*.5+.004))
func fling(p:Vector3,k:float)->void:
	for e in w.broken:
		if not w.meshes.has(e[0]): continue
		var tf:Transform3D=e[1]
		var d:=tf.origin-p
		d.y=0
		var l:=maxf(d.length(),.3)
		var f:float=(5.5 if e[0]=="bag" else 10.0)*k/(.7+l*.55)
		var rb:=RigidBody3D.new()
		var mi:=MeshInstance3D.new()
		mi.mesh=w.meshes[e[0]]
		mi.material_override=w.mats_kind[e[0]]
		mi.scale=tf.basis.get_scale()
		rb.add_child(mi)
		var cs:=CollisionShape3D.new()
		var b:=BoxShape3D.new()
		b.size={"plank":Vector3(.6,.2,.04),"bag":Vector3(.54,.17,.28),"post":Vector3(.08,1.6,.08),"duck":Vector3(.54,.07,.6),"wattle":Vector3(1.1,1.4,.06),"iron":Vector3(1.1,1.4,.05),"strut":Vector3(2.5,.12,.12),"log":Vector3(2.5,.24,.24),"ladder":Vector3(.5,2.5,.08),"frame":Vector3(1.3,1.7,.2),"door":Vector3(.9,1.5,.06)}.get(e[0],Vector3(.5,.3,.3))
		cs.shape=b
		rb.add_child(cs)
		rb.mass={"plank":3,"bag":20,"post":5,"duck":5,"wattle":6,"iron":7,"strut":14,"log":40,"ladder":9,"frame":22,"door":8}.get(e[0],6.0)
		add_child(rb)
		rb.global_transform=tf.orthonormalized()
		rb.position.y+=.1
		_deb(rb,Vector3(d.x/l*f*rnd(.4,1),f*rnd(.7,1.5),d.z/l*f*rnd(.4,1)),12)
	w.broken.clear()
const SIMR:=48.0 # oltre questa distanza la caduta e' un'animazione, non fisica
# distende il corpo sul terreno, qualunque sia la posa
func _lay(r,T:float)->void:
	_desta(r)
	r.erase("segc")
	r.erase("fly")
	r.erase("molle")
	r.b.lay(w,T)
	r.still=0
# la direzione piu' vicina a quella del colpo in cui c'e' posto per un uomo disteso
func _libera(c:Vector3,d:Vector3)->Vector3:
	var g0:=w.hb(c.x,c.z,c.y)
	var best:=d
	var bs:=1e9
	for a in [0.0,.55,-.55,1.1,-1.1,1.65,-1.65,2.3,-2.3,PI]:
		var u:=d.rotated(Vector3.UP,a)
		if u.length()<.1: u=Vector3(sin(a),0,cos(a))
		var s:=absf(a)*.12
		for q in [.45,.9,1.35]: s+=clampf(w.hb(c.x+u.x*q,c.z+u.z*q,c.y)-g0-.12,0.0,1.4)
		if s<bs-.01:
			bs=s
			best=u
	return best
# il suolo gli e' mancato sotto: da vicino con la fisica, da lontano senza
func _drop(r)->void:
	if fx.near(r.b.bone(0).origin,SIMR):
		_wake(r)
	else:
		_lay(r,.5)
func _wake(r)->void:
	_desta(r)
	if not r.b.lay_.is_empty():
		r.b.lay_step(9)
	r.erase("segc")
	r.erase("ge")
	r.erase("molle")
	if r.b.sim==null and fx.near(r.b.bone(0).origin,95):
		r.b.held=false
		w.need(r.b.bone(0).origin.x,r.b.bone(0).origin.z)
		r.b.ragdoll(Vector3.ZERO)
		r.still=0
		r.t=minf(r.t,1.0)
# mitragliatrice colpita in pieno: il pezzo vola via
func _wreck_mg(m:Dictionary)->void:
	if pl.mg==m:
		pl._leave()
	if pl.carry==m: pl._mani(null)
	if m.gun!=null:
		m.gun.mg=null
	mgs.erase(m)
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=Vector3(.25,.25,1.0)
	cs.shape=b
	rb.add_child(cs)
	rb.mass=30
	add_child(rb)
	rb.global_position=Vector3(m.gx,m.y+.3,m.gz)
	m.arm.reparent(rb,true)
	_deb(rb,Vector3(rnd(-3,3),rnd(3,6),rnd(-3,3)),7,1.0)
	m.n.queue_free()
# riparo distrutto: il tetto si spezza, le pareti crollano su chi c'e' dentro
func _break(q:Dictionary)->void:
	var c:Vector3=q.bb.get_center()
	for m in mgs.duplicate():
		if m.bk and absf(m.x0-q.x)<.5 and absf(m.gz-c.z)<4 and not m.flip:
			_wreck_mg(m)
	for s in sol.duplicate():
		if s.x>q.bb.position.x-.2 and s.x<q.bb.end.x+.2 and s.z>q.bb.position.z-.2 and s.z<q.bb.end.z+.2 and s.y<q.bb.end.y:
			fx.gore(s.pos()+Vector3(0,1,0),10,4)
			kill(s,FX.rv(1.5),0.0 if randf()<.6 else rnd(20,60),_limb_mask(1) if randf()<.5 else 0,1)
	var inside:bool=pl.alive and pl.x>q.bb.position.x-.1 and pl.x<q.bb.end.x+.1 and pl.z>q.bb.position.z-.1 and pl.z<q.bb.end.z+.1 and pl.y<q.bb.end.y-.5
	for e in w.break_block(q):
		var rb:=RigidBody3D.new()
		var cs:=CollisionShape3D.new()
		var b:=BoxShape3D.new()
		b.size=e.size*.92
		cs.shape=b
		rb.add_child(cs)
		e.node.reparent(rb,false)
		e.node.transform=Transform3D()
		rb.mass=clampf(e.size.x*e.size.y*e.size.z*2000,20,900)
		add_child(rb)
		rb.global_transform=e.tf
		_deb(rb,(e.tf.origin-c).normalized()*rnd(.8,2.6)+Vector3(0,rnd(.4,2.4),0),1.6,1.0)
	var rm:=World.model_mesh("rubble") if q.mt=="cemento" else World.model_mesh("sticks")
	for i in 16:
		var rb:=RigidBody3D.new()
		var e:Array=rm[randi()%rm.size()]
		var mi:=MeshInstance3D.new()
		mi.mesh=e[0]
		var k:=rnd(.45,1.5) if q.mt=="cemento" else rnd(.8,1.7)
		mi.transform=Transform3D(e[1].basis.scaled(Vector3.ONE*k),Vector3.ZERO)
		var mt:StandardMaterial3D=e[0].surface_get_material(0).duplicate()
		mt.albedo_color=Color(.50,.47,.43)
		mi.material_override=mt
		rb.add_child(mi)
		var cs:=CollisionShape3D.new()
		var b:=BoxShape3D.new()
		b.size=(Transform3D(mi.basis,Vector3.ZERO)*e[0].get_aabb()).size*.8
		cs.shape=b
		rb.add_child(cs)
		rb.mass=30
		add_child(rb)
		rb.global_position=c+Vector3(rnd(-1.8,1.8),rnd(-.2,1.4),rnd(-2,2))
		_deb(rb,Vector3(rnd(-4,4),rnd(2,7),rnd(-4,4)),6,1.0)
	fx.cave(c,3.4)
	fx.cave(c+Vector3(0,1,0),2.4)
	snd.play("bmc",c,1.1,.85,26)
	snd.play("thud",c,1.5,.45,20)
	if fx.near(c,40):
		ui.sub("Il bunker è crollato" if q.mt=="cemento" else "Il riparo è crollato")
	if inside:
		pl.hurt(400,c,true)
# --- depositi di munizioni: ogni colpo li indebolisce, alla fine saltano tutti insieme
var doom:Array=[]
func _hurt_depot(q:Dictionary,k:float)->void:
	if q.has("doom"):
		return
	q.hp=q.get("hp",1.0)-k
	var c:=Vector3(q.x,q.y+.6,q.z)
	fx.impact(c+FX.rv(.4),Vector3.UP,1.0)
	if q.hp<=0:
		q.doom=true
		doom.append({"q":q,"t":rnd(2.6,3.8),"n":0.0})
		snd.play("cook",c,1.2,1,20)
		if d_cam(c)<45:
			ui.sub("Il deposito sta per saltare! Via!",true)
	elif q.hp<.45 and not q.has("smk"):
		# le casse bruciano: da qui in poi e' solo questione di secondi
		q.smk=rnd(6,12)
		snd.play("hiss",c,.7,.8,9)
		if d_cam(c)<30:
			ui.sub("Le casse hanno preso fuoco: il deposito salterà!",true)
func _depots(dt:float)->void:
	for q in w.inter:
		if q.t!="deposito" or not q.has("smk"):
			continue
		var c:=Vector3(q.x,q.y+.5,q.z)
		if not q.has("doom"):
			q.smk-=dt
			if q.smk<=0: _hurt_depot(q,9.0)
		# nelle fiamme non ci sta nessuno: chi e' troppo vicino prende fuoco
		if pl.alive and pl.burn<=0 and Vector2(pl.x-q.x,pl.z-q.z).length()<.95 and absf(pl.y-q.y)<1.2: fire_.ignite_p(2.5)
		for s in sol:
			if s.burn<=0 and s.hp>0 and absf(s.x-q.x)<float(q.get("hw",1.0)) and absf(s.z-q.z)<.75 and absf(s.y-q.y)<1.2 and randf()<dt*2.5: fire_.ignite(s,null)
		if fx.near(c,110) and randf()<dt*(34.0 if q.has("doom") else 9.0):
			fx.add("smoke",c+FX.rv(.6),Vector3(rnd(-.2,.4),rnd(1.2,2.8),rnd(-.3,.3)),.3,rnd(1.2,2.6),rnd(2.5,6),Color(.10,.09,.08),.7)
			fx.add("flame",c+FX.rv(.7),Vector3(0,rnd(.6,1.8),0),.12,rnd(.3,.8),rnd(.25,.6),Color(1.2,.95,.65),.9)
	for e in doom:
		e.t-=dt
		var q:Dictionary=e.q
		var c:=Vector3(q.x,q.y+.6,q.z)
		# cartucce che scoppiano una dopo l'altra
		e.n-=dt
		if e.n<0:
			e.n=rnd(.03,.12)
			var d:=Vector3(rnd(-1,1),rnd(.1,1.2),rnd(-1,1)).normalized()
			fx.add("spark",c,d*rnd(8,26),.012,.004,rnd(.2,.7),Color(1,.6,.25))
			fx.add("flash",c+FX.rv(.7),Vector3.ZERO,.05,.22,.05,Color(1,.7,.4))
			if randf()<.12:
				fire(c+d*.8,d,self,0,.7)
		if e.t<=0:
			_mega(q)
	doom=doom.filter(func(e):return e.t>0)
func _mega(q:Dictionary)->void:
	w.inter.erase(q)
	var c:=Vector3(q.x,q.y+.5,q.z)
	# prima volano via tutti i tetti attorno, spinti dall'onda
	for i in w.rfs.size():
		var f:Dictionary=w.rfs[i]
		if f.main and not f.get("gone",false) and Vector2(f.x-q.x,f.z-q.z).length()<6.0 and (Vector2(f.x-q.x,f.z-q.z).length()<2.0 or not _abitato(f.room)): _blow(i,c,2.4 if Vector2(f.x-q.x,f.z-q.z).length()<2.0 else 1.5)
	var d:=d_cam(c)
	if d<70:
		snd.play("mega",null,clampf(1.25-d/90,.5,1.0),1)
	else:
		snd.play("megam",c,1.2,1,80)
	boom(q.x,q.z,3.0,null,-1.0,q.y)
	w.collapse(q.x,q.z,5.2)
	fling(c,2.4)
	fx.cave(c,5.5)
	fx.light(c+Vector3(0,3,0),70,70,.9)
	for i in 60:
		fx.add("flame",c+FX.rv(1.4)+Vector3(0,1,0),Vector3(rnd(-7,7),rnd(5,24),rnd(-7,7)),1.2,rnd(4,8.5),rnd(.5,1.3),Color(1.7,1.2,.75))
	for i in 46:
		var a:=randf()*TAU
		var h:=randf()
		fx.add("smoke",c+Vector3(cos(a)*h*2,1+h*4,sin(a)*h*2),Vector3(cos(a)*(5-3*h),7+h*19,sin(a)*(5-3*h)),2.0,rnd(7,13),rnd(9,19),Color(.10,.09,.082)*rnd(.6,1.5),.85)
	for i in 34:
		var a:=i*TAU/34
		fx.add("smoke",c+Vector3(cos(a),.3,sin(a))*2,Vector3(cos(a)*rnd(17,25),.6,sin(a)*rnd(17,25)),1.2,rnd(4,7),rnd(2.2,4.5),fx.dust,.6)
	for i in 120:
		fx.add("clod",c,Vector3(rnd(-13,13),rnd(11,31),rnd(-13,13)),rnd(.05,.26),.03,rnd(2.6,5.0),fx.dirt*rnd(.6,1.2))
	pl.shake=maxf(pl.shake,clampf(2.4-d/70,0,2.0))
	pl.shock=maxf(pl.shock,clampf(1.25-d/46,0,1))
	pl.dirt=minf(1.1,pl.dirt+clampf(1.2-d/40,0,1))
	# proiettili scagliati attorno che esplodono per conto loro
	for i in 7:
		var a:=randf()*TAU
		var r:=rnd(5,17)
		get_tree().create_timer(rnd(.35,3.4),false).timeout.connect(func():
			if is_inside_tree() and over<2:
				boom(q.x+cos(a)*r,q.z+sin(a)*r,rnd(.45,.95)))
# --- esplosioni
func _area(s)->float:
	return lerpf(lerpf(.62,.36,pl.crouch),.11,pl.prone) if s is Player else (.16 if s.down>0 else (.34 if s.crouch else .62))
func _cover(o:Vector3,s)->float:
	if w.roofed(s.x,s.z) and not w.roofed(o.x,o.z):
		return .03
	var c:float=clampf(pl.crouch+pl.prone*1.4,0,1.4) if s is Player else (1.0 if s.crouch else 0.0)
	var n:=0.0
	for y in [1.5-.75*c,1.05-.5*c,.55-.2*c]:
		if w.los(o+Vector3(0,.15,0),Vector3(s.x,s.y+y,s.z)):
			n+=.335
	return minf(1,n)
# --- onda d'urto: chi e' vicino viene sollevato e scagliato via, tutto intero e girando su se stesso
func _onda(p:float,sh:bool)->float: return 3.0+3.4*p if sh else 3.9
func lancia(r:Dictionary,c:Vector3,p:float,sh:bool,k:=1.0)->void:
	var b:SBody=r.b
	if not is_instance_valid(b) or b.sim==null: return
	var q:=b.bone(SBody.HIPS if b.meta_<=0 else SBody.CHEST).origin
	var R:=_onda(p,sh)
	var d:=(q-c).length()
	if d>=R: return
	# solo una parete o un argine vero riparano: l'orlo della buca appena scavata no
	if d>1.2 and not w.los(c+Vector3(0,1.1,0),q+Vector3(0,.7,0)): k*=.35
	var f:=pow(1.0-d/R,.55)*k*rnd(.85,1.15)
	if f<.08: return
	var su:=f*(6.6 if not sh else 6.6+3.2*p)
	var fu:=f*(3.2 if not sh else 3.0+2.2*p)
	var u:=q-c
	u.y=0
	u=u.normalized() if u.length()>.25 else FX.rv(1)*Vector3(1,0,1)
	var V:=u*fu+Vector3(0,su,0)
	var ax:=Vector3(u.z,0,-u.x)*rnd(1.0,3.2)*f+FX.rv(1.2)*f
	for o in b.pbs:
		var pb:PhysicalBone3D=b.pbs[o]
		if pb.collision_layer==0: continue
		pb.linear_velocity=V+ax.cross(pb.global_position-q)+FX.rv(.5)*f
		pb.angular_velocity=ax
		# nel primo istante niente urti: l'orlo della buca e gli altri corpi lo tenevano giu'
		pb.collision_mask=0
	r.sal=[t,su]
	r.volo=t+su/4.9+.1
	r.fly=true
	r.still=0
	r.t=minf(r.t,.5)
	r.erase("segc")
	r.erase("dl")
# Y = quota da cui arriva: un proietto dal cielo scoppia sul tetto del ricovero, una granata lanciata dentro scoppia dentro
func boom(x:float,z:float,p:=1.0,own=null,N:=-1.0,Y:=1e9)->void:
	var sh:=p>.5
	var y:=w.gy(x,z,Y)
	var rf:=w.rfi(x,z)
	var onroof:=rf>0 and y>w.h(x,z)+.5
	var ci:=absi(w.sotto(x,z,y+.1)) # ricovero in cui e' scoppiata: chi sta nella camera di un altro non sente che la botta
	var wet:float=sc.ground.wet
	var r:=(1.55*p+.55)*(1+wet*.25)+rnd(-.15,.35)
	var c:=Vector3(x,y,z)
	if onroof:
		_roof_hit(rf-1,p if sh else p*.25,c)
	elif sh:
		w.crater(x,z,r,r*.36)
		fling(c,p)
		if w.wear(x,z,p):
			w.collapse(x,z,1.5+p*.9)
			fling(c,p)
			fx.cave(c,1.5+p*.9)
			snd.play("dirt",c,1.3,.6,14)
			for i in 3:
				snd.play("wood",c+FX.rv(1.0),1.2,.55,12)
			for s in sol.duplicate():
				if Vector2(s.x-x,s.z-z).length()<1.2+p*.7 and s.rm<=0 and w.in_trench(s.x,s.z)>0:
					kill(s,Vector3(0,1,0),0,0,1)
			if pl.alive and pl.rm<=0 and Vector2(pl.x-x,pl.z-z).length()<2.6 and w.in_trench(pl.x,pl.z)>0:
				pl.dirt=1.1
				pl.y=maxf(pl.y,w.h(pl.x,pl.z))
			for m in mgs.duplicate():
				if m!=pl.carry and not m.bk and Vector2(m.gx-x,m.gz-z).length()<2.0+p*.6:
					_wreck_mg(m)
	else:
		if rf>0 and w.rfs[rf-1].main and not w.rfs[rf-1].room.has("nicchia"):
			var rm:Dictionary=w.rfs[rf-1].room
			w.wreck_room(rm,c+Vector3(0,.3,0),1.0)
			_wicks()
			fx.cave(Vector3(rm.x,w.rfs[rf-1].und-.1,rm.z),1.4)
			for d in w.dug:
				if d.size()<4 and rm.has("zt") and is_equal_approx(d[0],rm.x) and is_equal_approx(d[1],rm.zt):
					d.append(true)
					if stage=="att" and int(d[2])<0: res=maxf(0,res-1)
			# alla terza bomba cede anche il solaio
			if int(rm.rotto)>=3: _roof_hit(rf-1,2.0,Vector3(x,w.rfs[rf-1].und-.6,z))
		w.stain(x,z,1.1,.7,0,.3)
		if w.in_trench(x,z)==0:
			w.crater(x,z,.62,.2)
	if not sh: w._unboard(x,z,1.0)
	w.urto(c+Vector3(0,.2,0),1.7+1.9*p if sh else 2.3,p if sh else .75,ci)
	for q in w.blocks.duplicate():
		if x>q.bb.position.x-1.3 and x<q.bb.end.x+1.3 and z>q.bb.position.z-1.3 and z<q.bb.end.z+1.3:
			q.hp-=p*(1.25 if p>1.4 else 1.0) if sh else .12
			fx.cave(Vector3(x,q.bb.end.y,z),1.2)
			snd.play("wood" if q.mt=="tronchi" else "thud",c,1.4,.5,16)
			if q.hp<=0:
				_break(q)
			else:
				w.crack(q,Vector3(x,y,z))
	fx.explode(c,p,wet,not sh)
	if sh:
		# campagna, obice, pesante: tre famiglie di boati, mai due uguali di seguito
		snd.play("bma" if p<.9 else ("bmb" if p<1.3 else "bmc"),c,1.0+p*.2,rnd(.92,1.07),22+p*11)
		if d_cam(c)<40:
			snd.play("dirt",c,.9,.7,9)
	else:
		snd.play("gren",c,1.1,rnd(.92,1.08),16)
	var kr:=1.8+2.3*p if sh else 1.8
	if N<0:
		N=900*pow(p,2.4)*(1-.42*wet) if sh else 150.0
	var o:=c+Vector3(0,.25 if sh else .35,0)
	for s in sol.duplicate():
		var d:=(Vector3(s.x,s.y+.8,s.z)-c).length()
		if d>42*maxf(p,.6) or (s.team and t<zero+1.5):
			continue
		if s.rm>0 and s.rm!=ci:
			if d<14*p: s.supp=maxf(s.supp,.5)
			continue
		var cv:=_cover(o,s)
		var k:=1/(d+.4)
		var v:=Vector3((s.x-x)*k*(10*p/(1+d*.35)),7.5*p/(1+d*.42),(s.z-z)*k*(10*p/(1+d*.35)))
		var q:Vector3=Vector3(s.x,s.y+1,s.z)
		if d<kr*(.55+.45*cv):
			var f:=1-d/kr
			var n:=2+randi()%4 if f>.55 else (1+randi()%2 if f>.2 else randi()%2)
			var h:=_limb_mask(n)
			if randf()<.35+f*.3:
				h|=SBody.GUTS
			if randf()<f*.6:
				h|=SBody.SKULL|1<<13
			fx.blood(q,Vector3.UP,3+4*f)
			fx.gore(q,int(8+f*26),4+5*f)
			_chunk(q,int(2+f*7),v*.5)
			for i in 4:
				w.stain(s.x+rnd(-2,2)*f,s.z+rnd(-2,2)*f,rnd(.5,1.4),0,.8)
			s.b.st.w=rnd(0,.35)*p
			s.b.blood(.35+.25*f)
			if h&SBody.SKULL:
				s.b.hh=2
				_cervello(s.b,s.b.bone(SBody.HEAD).origin,v*.4,.5 if f>.6 else .25)
				_cranio(s.b.bone(SBody.HEAD).origin,v*.4,2)
			# in pieno, o con la granata fra i piedi, il corpo puo' spezzarsi in due
			var due:=f>.62 and randf()<(.55 if sh else .20)
			if due: h&=~(SOTTO|SBody.GUTS)
			if not sh: v*=.45
			var r4=kill(s,v,0.0 if due or h&(1<<2|SBody.SKULL|SBody.GUTS) else (rnd(6,26) if randf()<.3 else 0.0),h,1,v*6)
			if due and r4!=null and _spezza(r4,c,v): lancia(rag[-1],c,p,sh)
			if r4!=null: lancia(r4,c,p,sh)
			snd.play("gore",q,1.1,1,9)
			if pl.alive and Vector2(pl.x-s.x,pl.z-s.z).length()<4.5:
				pl.lens=minf(1,pl.lens+.5)
			continue
		var lam:=N*_area(s)*cv/(12.57*d*d)
		var n:=0
		var L:=exp(-lam)
		var u:=randf()
		while u>L and n<6:
			u*=randf()
			n+=1
		if n:
			var dead:=false
			var h:=0
			for i in n:
				var bn:int=[1,1,1,0,2,7,10,8,11,3,5,4].pick_random()
				var pp:Vector3=s.b.bone(_bone_of(bn)).origin+FX.rv(.08)
				s.b.wound(_bone_of(bn),pp,rnd(.10,.21))
				fx.blood(pp,(q-c).normalized(),1.6)
				if bn<=2 and randf()<.62:
					dead=true
				elif bn>2 and d<7*p and randf()<.30:
					h|=fer.tear(s,bn,pp,(q-c).normalized(),randf()<.4)
			if d<9*p and randf()<.4:
				h|=_limb_mask(1)
			if randf()<.2:
				h|=SBody.GUTS
			if dead or h or n>2 or randf()<.55:
				var r3=kill(s,v*(1.0 if sh else .4),0.0 if dead and randf()<.6 else rnd(14,75),h,1,v*3)
				if r3 and r3.agony>0 and randf()<.4:
					r3.cough=1.0
				if r3: lancia(r3,c,p,sh)
			else:
				s.hp-=45
				s.limp=true
				knock(s,v*(.6 if sh else .3)+Vector3(0,.6 if sh else .2,0),rnd(1,3))
			snd.play("flesh",q,.8)
		else:
			s.supp=maxf(s.supp,clampf(26*p/(d+4),0,4)*(.4+.6*cv))
			if d<kr*2.6 and cv>.3:
				knock(s,v*(.7 if sh else .35)+Vector3(0,1.6 if sh else .5,0),rnd(1.2,3.6))
	for k in tanks:
		if not k.dead:
			var dd:=k.dist(c+Vector3(0,.4,0))
			var rr:=.7+p*1.25
			if dd<rr:
				k.damage((p*1.45 if p>.9 else (p*.75 if sh else .13))*(1.0-.6*dd/rr),c,own)
	gn.hurt(c,p if sh else p*.45)
	for q in _tanks():
		if q[0].distance_to(c+Vector3(0,.4,0))<kr*1.25+.4:
			get_tree().create_timer(rnd(.05,.35),false).timeout.connect(blow_tank.bind(q[1],own))
	for q in w.inter.duplicate():
		if q.t=="deposito":
			# due granate dentro, oppure qualche colpo d'artiglieria in pieno: da vicino si scheggia soltanto
			var dd:=Vector2(q.x-x,q.z-z).length()
			var ins:bool=absf(q.x-x)<float(q.get("hw",1.0))+.15 and absf(q.z-z)<.95
			if ins: _hurt_depot(q,clampf(p*.36,.20,1.2) if sh else .52)
			elif sh and dd<1.8+p: _hurt_depot(q,p*.14)
	for r2 in rag.duplicate():
		if r2.t<=0.0 and not r2.old: continue # ucciso adesso da questo stesso scoppio: la spinta l'ha gia' avuta
		var q:Vector3=r2.cp if r2.has("zz") else r2.b.bone(0).origin
		var d:=(q-c).length()
		# chi sta sotto un altro tetto non sente la spinta
		if d<maxf(kr*1.8,_onda(p,sh)) and (ci==0 or absi(w.sotto(q.x,q.z,q.y))==ci):
			_wake(r2)
			if d<kr*1.8:
				r2.agony=0
				r2.crawl=null
			var k:=(7.5 if sh else 3.6)*p/(1+d*.8)
			if d<kr*.5 and sh and r2.b.sim!=null and randf()<.35: _spezza(r2,c,(q-c).normalized()*k*.5)
			for b in [SBody.CHEST,SBody.HIPS,SBody.THL,SBody.THR]:
				r2.b.shove(b,((q-c)*k*.7+Vector3(rnd(-1.4,1.4),k*rnd(.7,1.5),rnd(-1.4,1.4)))*rnd(6,14))
			if d<kr*1.05 and randf()<.8:
				var h:int=_limb_mask(1+randi()%3)&~r2.b.hide
				for l in SBody.CHILD:
					if h>>l&1 and l!=2 and not _parent_hidden(h,l):
						_gib(r2.b,l,Vector3(rnd(-3,3),rnd(2,5),rnd(-3,3)))
				r2.b.maim(h|(SBody.GUTS if randf()<.4 else 0))
				fx.gore(q,12,6)
				_chunk(q,3,Vector3.UP*2)
			lancia(r2,c,p,sh)
	for g in deb:
		var d:=g.global_position.distance_to(c)
		if d<kr*2.2:
			g.freeze=false
			g.sleeping=false
			var k:=9*p/(1+d)
			if g.has_meta("rel"):
				# un cannone pesa piu' di una tonnellata: si scuote, non vola
				g.linear_velocity+=Vector3((g.position.x-x)*k*.05,k*.16,(g.position.z-z)*k*.05)
				g.angular_velocity+=FX.rv(.7)
				continue
			g.linear_velocity+=Vector3((g.position.x-x)*k*.5,k*rnd(.7,1.3),(g.position.z-z)*k*.5)
			g.angular_velocity=FX.rv(14)
	if pl.alive:
		var e:=pl.eye()
		var d:=e.distance_to(c)
		pl.shake=maxf(pl.shake,clampf(18*p/(d+3),0,1.7))
		var sal:bool=pl.rm>0 and pl.rm!=ci
		var cv:=0.0 if sal else _cover(o,pl)
		if d<16*p:
			pl.shock=maxf(pl.shock,clampf(1.2-d/(14*p),0,1)*(.45+.55*cv))
			pl.dirt=minf(1.1,pl.dirt+clampf(1-d/(13*p),0,.8))
			snd.play("dirt",null,.5)
		if sal: pass
		elif d<kr*(.5+.5*cv):
			pl.hurt(400,c,true)
		else:
			var lam:=N*_area(pl)*cv/(12.57*d*d)
			if randf()>exp(-lam):
				pl.hurt(rnd(28,95),c,true)
			elif d<kr*2.4 and cv>.3:
				pl.push+=Vector3((e.x-x)/d*5*p,2.2,(e.z-z)/d*5*p)
# un carro per fazione. Fuori epoca o fuori luogo in tutte e quattro le battaglie: si possono togliere dal menu
func _spawn_tanks()->void:
	if not ui.carri or over>0:
		return
	for tm in 2:
		if tanks.any(func(k):return k.team==tm and not k.dead):
			continue
		if tm==1 and stage=="att" and t>zero:
			continue
		var kd:String=Tank.KIND[(sc.def if tm else sc.att).kit]
		var ln2:=(own if atk==tm else tgt)
		var fz:=-1.0 if tm==0 else 1.0
		var best=null
		var bs:=-1e9
		for i in 90:
			var x:=rnd(-44,44)
			# chi attacca parte davanti alla propria linea, chi difende tiene il carro poco dietro
			var z:=w.line(x,ln2)+fz*(rnd(8,13) if atk==tm else rnd(-17,-11))
			var bad:=0.0
			for a in 14:
				var r:=5.4 if a%2 else 3.0
				var q:=Vector2(x+cos(a*TAU/14)*r,z+sin(a*TAU/14)*r)
				if w.in_trench(q.x,q.y)>0 or w.roofed(q.x,q.y):
					bad+=30
				bad+=absf(w.h(q.x,q.y)-w.h(x,z))
			for m in mgs:
				if absf(m.gx-x)<6 and absf(m.gz-z)<24:
					bad+=9
			for c in gn.cans:
				if absf(c.x-x)<7:
					bad+=9
			bad+=Vector2(x-pl.x,z-pl.z).length()*.02
			if -bad>bs:
				bs=-bad
				best=Vector2(x,z)
		var k:=Tank.new()
		add_child(k)
		k.setup(self,tm,kd,best.x,best.y,0.0 if fz>0 else PI)
		tanks.append(k)
		w.hulls.append(k)
func d_cam(p:Vector3)->float:
	return p.distance_to(cam.global_position)
func airburst(s:Dictionary)->void:
	fx.air(s.p)
	snd.play("airb",s.p,1.0,1.0,27)
	var a:=atan2(s.V.x,s.V.z)
	var D0:=Vector3(sin(a)*.86,-.51,cos(a)*.86)
	for i in 36: palle.append([s.p,(D0+Vector3(rnd(-.3,.3),rnd(-.2,.2),rnd(-.3,.3))).normalized(),null,i%2==0])
# pallette di shrapnel e mitraglia dei cannoni: a decine nello stesso istante fermavano il gioco. Si calcolano otto per passo,
# in un decimo di secondo sono tutte arrivate
var palle:Array=[]
func _palle()->void:
	var n:=mini(palle.size(),8 if palle.size()<90 else 16)
	for i in n:
		var e:Array=palle[i]
		if e[2]!=null: fire(e[0],e[1],e[2],0,e[3])
		else: _palletta(e[0],e[1],e[3])
	palle=palle.slice(n)
func _palletta(o:Vector3,u:Vector3,seg:bool)->void:
	var q=ray(o,u,70,self)
	if q==null: return
	var p:Vector3=o+u*q.t
	if q.has("pl"):
		if randf()<.6 and not w.roofed(pl.x,pl.z): pl.hurt(50,o,true,q.rg,.7)
	elif q.has("s"):
		if not w.roofed(p.x,p.z) and not (q.s.team and t<zero+1.5): hit(q.s,q.bone,p,u,self,false,.75)
	elif q.has("g") and seg: fx.impact(p,Vector3.UP)
func dud(s:Dictionary)->void:
	fx.impact(s.p,Vector3.UP,2.4)
	snd.play("thud",s.p,1.5,.6,16)
	w.stain(s.p.x,s.p.z,.7,.15,0,.6)
	if pl.alive and Vector2(pl.x-s.p.x,pl.z-s.p.z).length()<14:
		pl.shake=maxf(pl.shake,.5)
# fiammella visibile in ogni lume, anche in quelli che in quel momento non fanno luce
func _wicks()->void:
	if w.lamps.is_empty(): return
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	var s:=SphereMesh.new()
	s.radius=.009
	s.height=.040
	s.radial_segments=6
	s.rings=4
	var mt:=StandardMaterial3D.new()
	mt.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.albedo_color=Color(1,.72,.36)*7.0
	s.material=mt
	m.mesh=s
	var A:Array=w.lamps+w.wicks
	if is_instance_valid(wkn): wkn.queue_free()
	m.instance_count=A.size()
	for i in A.size(): m.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*(1.0 if i<w.lamps.size() else .7)),A[i]))
	var o:=MultiMeshInstance3D.new()
	o.multimesh=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	wkn=o
var wkn:MultiMeshInstance3D=null
func flare(p:Vector3)->void:
	flares.append({"p":p,"v":Vector3(rnd(-2,2),34,rnd(2,6)),"t":0.0})
	snd.play("smg",p,.6,.5,14)
# granate difettose, con i guasti documentati nel 1915-16 (le percentuali sono una stima, vedi FONTI.md):
# cieca = l'innesco umido o il percussore non accendono; lunga = la miccia cova e scoppia in ritardo; corta = scoppia prima del
# tempo; debole = parte il detonatore ma non la carica
const DIF:={"mills":{"cieca":.045,"lunga":.012,"corta":.014,"debole":.010},"stick":{"cieca":.050,"lunga":.022,"corta":.006,"debole":.018},"f1":{"cieca":.065,"lunga":.020,"corta":.009,"debole":.012}}
func _difetto(type:String)->String:
	var k:float=1.0+.45*float(sc.ground.wet)+.35*mt.v.p # l'umido fa cilecca
	var u:=randf()
	for d in DIF.get(type,DIF.f1):
		u-=DIF.get(type,DIF.f1)[d]*(k if d!="corta" else 1.0)
		if u<0: return d
	return ""
func toss(own,p:Vector3,v:Vector3,type:String,fuse:float,dif="?")->void:
	if dif is String and dif=="?": dif=_difetto(type) if fuse>.6 else ""
	if dif=="corta": fuse=minf(fuse,rnd(.65,1.5))
	var m:="stick_grenade" if type=="stick" else "f1"
	var n:Node3D=World.scn(m).instantiate()
	add_child(n)
	n.position=p
	nades.append({"n":n,"p":p,"v":v,"f":fuse,"own":own,"type":type,"r":FX.rv(12),"dif":dif,"t":0.0})
func say(tx:String,p:Vector3,big:=false)->void:
	if p.distance_to(cam.global_position)<(60 if big else 16) and lastSay<t-1.6:
		lastSay=t
		ui.sub(tx)
func shoot(s:Sol,tp:Vector3,sig:float)->void:
	var o:=Vector3(s.x+sin(s.yaw)*.75,s.y+(1.0 if s.crouch else 1.46),s.z+cos(s.yaw)*.75)
	# niente colpi contro la parete: se la canna non ha la via libera si aspetta
	if w.clr(o.x,o.z,o.y)<0 or not w.los(o,tp):
		s.cd=minf(s.cd,rnd(.35,.7))
		return
	var d:=(tp-o).normalized()
	# i primi colpi a un bersaglio appena scorto sono tirati in fretta; chi e' stanco o sotto tiro sbaglia di piu'
	var me:=pl.alive and absf(tp.x-pl.x)<1.5 and absf(tp.z-pl.z)<1.5
	sig*=(2.0 if me else 1.25)*(1.0+1.5*exp(-(t-s.v0)/1.7))*(1.0+.35*minf(2.0,s.supp))
	sig*=mt.vis()*(1+s.acc_+(.8 if s.med else 0.0))*(1.3 if s.mask else 1.0)*(1+minf(1.5,s.gd*.6))
	d=(d+Vector3(randf()+randf()+randf()-1.5,(randf()+randf()+randf()-1.5)*.75,randf()+randf()+randf()-1.5)*1.15*sig).normalized()
	var pis:bool=s.med or s.cmd
	fx.muzzle(o+d*.2,d,.5 if pis else 1.0)
	if pis:
		snd.play("pis",o,.85,1.0,14)
	else:
		snd.play(Snd.GUN.get(s.gt,"smle"),o,.86,1,21)
	s.fire_t=1.25
	fire(o-d*.5,d,s,0,.5 if pis else 1.0)
func tired()->float:
	return 1+clampf((t-zero-25)/130,0,1.3)
# --- aggiornamento
var pari:=false
func _physics_process(dt:float)->void:
	if get_tree().paused or over>=2:
		return
	t+=dt
	var Z:=zero
	if wh==0 and t>Z-1.2:
		wh=1
		for i in range(-2,3):
			snd.play("whistle",Vector3(i*17+rnd(-4,4),pl.y+1.5,w.tc(0,own)),1.2,1.0 if atk==0 else .86,34)
	if wh==1 and t>Z-.6:
		wh=2
		if atk==0:
			ui.sub(sc.shout[0],true)
			if pl.cls=="comandante": ui.hint("L’assalto è partito. %s apre la carta, %s chiede il tiro sul punto che guardi."%[Keys.key("map"),Keys.key("spot")],9)
			elif pl.bt==null: ui.go()
	if wh==2 and t>Z+1.5:
		wh=3
		snd.play("warcry",Vector3(pl.x+rnd(-12,12),pl.y+2,w.tc(pl.x,own)),1.1,1,30)
		for i in 7:
			snd.play("yell",Vector3(pl.x+rnd(-20,20),pl.y+1.5,pl.z+rnd(-3,1)),1.0,1,14)
	art.update(dt)
	gas.update(dt)
	fire_.update(dt)
	if spe!=null: spe.osserva(dt)
	_bombs(dt)
	_depots(dt)
	if not palle.is_empty(): _palle()
	gn.update(dt)
	cm.update(dt)
	for k in tanks:
		k.step(dt)
	farT-=dt
	if farT<0:
		farT=rnd(.6,2.8)
		# il fronte non tace mai: boati lontani di ogni calibro, partenze, fucileria dei settori vicini
		var q:=Vector3(rnd(-1,1),0,rnd(-1,1)).normalized()*rnd(320,760)+Vector3(0,20,0)
		snd.play(["bma_f","bmb_f","bmb_f","bmc_f","gunf","boomf"].pick_random(),q,1.25,rnd(.86,1.14),130)
	skT-=dt
	if skT<0:
		skT=rnd(2.2,7.5)
		snd.play("skirm",cam.global_position+Vector3([-1,1].pick_random()*rnd(150,330),4,rnd(-160,120)),rnd(.35,.8),rnd(.92,1.08),75)
	_flares(dt)
	_nades(dt)
	_loose(dt)
	medT-=dt
	if medT<0:
		medT=.8
		fer.refill()
	rt-=dt
	if t>Z and rt<0:
		rt=5
		if atk==0 and count(0)<Q.att*.8 and over==0:
			queue+=3
		elif atk==1:
			rt=7
			if count(0)<int(Q.def)+2:
				_spawn_def(null,false,tgt)
		if randf()<.5 and atk==0:
			ui.sub(sc.shout.pick_random())
	qt-=dt
	gibn=0
	gutn=0
	if queue>0 and qt<0 and atk==0:
		qt=.15
		queue-=1
		_fresh()
	aqt-=dt
	if aq>0 and aqt<0 and atk==1:
		aqt=.16
		aq-=1
		_spawn_wave()
	rd-=dt
	if t>Z and rd<0:
		rd=rnd(3,6)
		var df:=sol.filter(func(s):return s.team!=atk)
		for m in mgs:
			if m.team==atk or m.gun!=null or m==pl.mg or m==pl.carry or not m.k in [tgt,sup()] or absf(ang(m.dir-(0.0 if sg>0 else PI)))>.5 or atk==0 and res<=0:
				continue
			var bd:=26.0
			var c=null
			for s in df:
				if s.mg==null and absf(s.x-m.x)<bd:
					bd=absf(s.x-m.x)
					c=s
			if c!=null:
				m.gun=c
				c.mg=m
				c.ln=m.k
		if atk==0 and df.size()<Q.def and res>=1:
			res-=1
			_spawn_def(null,false,tgt if randf()<.6 or sup()==0 else sup())
	um.carriers(dt)
	um.surrender_check(dt)
	# chi e' lontano si muove a trenta passi al secondo invece di sessanta, a turno: a cinquanta metri non si vede
	pari=not pari
	var cp:=cam.global_position
	var lungo:bool=pl.peri!=null and not pl.guarda
	for s:Sol in sol.duplicate():
		if s.hp<=0:
			# nessuno resta in piedi senza vita: chi non e' ancora caduto cade adesso
			if s.morto: sol.erase(s)
			else: kill(s,Vector3(rnd(-.3,.3),0,rnd(-.3,.3)),0,0,1)
			continue
		var far:=not lungo and s.down<=0 and s.st!="climb" and (s.x-cp.x)*(s.x-cp.x)+(s.z-cp.z)*(s.z-cp.z)>2100.0
		if not far:
			_step(s,dt+s.arr)
			s.arr=0.0
		elif (int(s.seed*1000.0)%2==0)==pari:
			_step(s,dt+s.arr)
			s.arr=0.0
		else: s.arr+=dt
	um.late(dt)
	_bodies(dt)
	_passi_acqua(dt)
	_objective(dt)
	if pl.bt!=null and over==0:
		var bq:Array=pl.bt.b.queue
		obj=["Batteria, tremila metri dietro la prima linea",(obj[0]+". " if t>=zero else "L’assalto parte fra %d s. "%ceili(zero-t))+("Un ordine da eseguire" if not bq.is_empty() else "")]
	if pl.cls=="comandante" and pl.alive and over==0: obj=cm.compito()
	if over==1:
		ot+=dt
func _process(dt:float)->void:
	if get_tree().paused:
		return
	w.ferme=pl.guarda or pl.bt!=null and pl.bt.seg!=null
	w.update(cam.global_position)
	fx.update(dt)
	_weather(dt)
	if mist:
		var c:=cam.global_position
		mist.position=Vector3(snappedf(c.x,.5),w.h(c.x,c.z)+1.0,snappedf(c.z,.5))
	Env.adapt(env,w.roofed(cam.global_position.x,cam.global_position.z) and cam.global_position.y<w.h(cam.global_position.x,cam.global_position.z)+2.2,dt)
	oz.update(dt,cam.global_position,env["in"]>.25)
	snd.room(env["in"])
	lt-=dt
	if lt<0:
		lt=.4
		# all'aperto la candela si vede solo dalla porta: oltre i sedici metri si spegne, sfumando
		var fuori:bool=env["in"]<=0.0
		var bd:=16.0 if fuori else 26.0
		lamp.visible=false
		for q in w.lamps:
			var d:=Vector2(q.x-pl.x,q.z-pl.z).length()
			if d<bd:
				bd=d
				lamp.visible=true
				lamp.position=q
		# da fuori non si vede che ombra fa un uomo a lume di candela, ma ridisegnarla costa sei vedute a fotogramma
		lamp.shadow_caster_mask=0xFFFFFFFF&~SBody.UOMO if fuori else 0xFFFFFFFF
		lumev=not fuori or not lamp.visible or _lume_in_vista(lamp.position)
	lume=move_toward(lume,1.0 if lumev else 0.0,dt*3.0)
	if lume<=0.0: lamp.visible=false
	lamp.light_energy=(2.2+.25*sin(t*11)+.2*sin(t*23.7))*lume
	if env["in"]<=0.0 and lamp.visible: lamp.light_energy*=smoothstep(16.0,12.0,Vector2(lamp.position.x-pl.x,lamp.position.z-pl.z).length())
# la candela del ricovero vicino: da fuori resta accesa solo se si vede lei o lo spazio che rischiara attorno
var lume:=1.0
var lumev:=true
func _lume_in_vista(q:Vector3)->bool:
	var o:=cam.global_position
	if o.distance_to(q)<5.0: return true
	for d in [Vector3.ZERO,Vector3(2.5,0,0),Vector3(-2.5,0,0),Vector3(0,0,2.5),Vector3(0,0,-2.5),Vector3(0,0,5),Vector3(0,0,-5)]:
		if w.los(q,q+d) and w.los(o,q+d): return true # ci arriva la luce e ci arriva lo sguardo
	return false
func _flares(dt:float)->void:
	for f in flares:
		f.t+=dt
		f.v.y-=(18.0 if f.t<1.6 else (0.0 if f.v.y<-2.2 else 9.0))*dt
		f.p+=f.v*dt*Vector3(1,1,.4)
		if f.t>.35:
			fx.add("spark",f.p,Vector3(0,.2,0),.25,.15,.12,Color(2,.25,.12))
			fx.light(f.p,14,95,.12,Color(1,.2,.1))
			if randf()<.3:
				fx.add("smoke",f.p,FX.rv(.2),.12,1.1,2.6,Color(.5,.2,.18),.35)
	flares=flares.filter(func(f):return f.t<8)
func _nades(dt:float)->void:
	_rilanci(dt)
	for n in nades.duplicate():
		n.f-=dt
		n.t+=dt
		n.v.y-=9.8*dt
		var np:Vector3=n.p+n.v*dt
		if not w.blocks.is_empty() and w.box_ray(n.p,np)!=null:
			n.v=n.v.bounce(w.hitn)*.35
		else:
			n.p=np
		var h:=w.gy(n.p.x,n.p.z,n.p.y+.3)+.04
		# sotto un tetto la granata rimbalza sulle travi
		var ce:=w.cei(n.p.x,n.p.z,n.p.y)
		if n.p.y>ce-.06 and n.v.y>0:
			n.p.y=ce-.06
			n.v.y*=-.3
		if n.p.y<h:
			if h-n.p.y>.3:
				n.v.x*=-.3
				n.v.z*=-.3
				n.p+=n.v*dt*2
			else:
				n.p.y=h
				n.v.y*=-.28
				n.v.x*=.55
				n.v.z*=.55
				n.r*=.5
				if not n.has("vista"): _vista(n)
				if ui.acqua and not n.has("aq") and w.acqua(n.p.x,n.p.z)>n.p.y-.05:
					n.aq=true
					fx.spruzzo(n.p,.8)
					snd.play("acqua",n.p,.6,rnd(.8,1.0),6)
				if absf(n.v.y)>1:
					snd.play("thud",n.p,.4,1.5,4)
		n.n.position=n.p
		n.n.rotation+=n.r*dt
		if n.f<0 and n.dif=="lunga":
			# la miccia cova: sembra spenta, poi scoppia
			n.dif=""
			n.f=rnd(1.8,6.0)
			snd.play("hiss",n.p,.45,1.4,4)
		elif n.f<0 and n.dif in ["cieca","debole"]:
			nades.erase(n)
			if n.dif=="debole": _sfiata(n)
			_resta(n)
		elif n.f<0:
			nades.erase(n)
			n.n.queue_free()
			boom(n.p.x,n.p.z,.48,n.own,70.0 if n.type=="stick" else 165.0,n.p.y)
# non e' scoppiata: resta li', un ferro come gli altri, che cade e rotola
func _resta(n:Dictionary)->void:
	var rb:=RigidBody3D.new()
	var cs:=CollisionShape3D.new()
	var b:=BoxShape3D.new()
	b.size=Vector3(.06,.06,.36) if n.type=="stick" else Vector3(.065,.10,.065)
	cs.shape=b
	rb.add_child(cs)
	rb.mass=.7
	add_child(rb)
	rb.global_position=n.p
	n.n.reparent(rb,true)
	_deb(rb,n.v*.5,1)
	if n.dif=="cieca" and pl.alive and Vector2(pl.x-n.p.x,pl.z-n.p.z).length()<6: ui.sub("Non è scoppiata")
# parte solo il detonatore: una fiammata, un sibilo, qualche scheggia
func _sfiata(n:Dictionary)->void:
	snd.play("pis",n.p,.7,.55,12)
	snd.play("hiss",n.p,.8,.9,8)
	fx.add("flash",n.p,Vector3.ZERO,.12,.5,.06,Color(1,.8,.5))
	for i in 9: fx.add("smoke",n.p,Vector3(rnd(-.7,.7),rnd(.5,2.2),rnd(-.7,.7)),.10,rnd(.5,1.1),rnd(1.2,2.6),Color(.60,.58,.54),.6)
	for i in 8: fx.add("spark",n.p,FX.rv(5)+Vector3(0,3,0),.008,.003,rnd(.2,.5),Color(1,.6,.25))
	if pl.alive and pl.eye().distance_to(n.p)<2.0 and randf()<.5: pl.hurt(rnd(14,26),n.p,true,[7,8,10,11].pick_random(),.4)
	for s in sol.duplicate():
		if s.pos().distance_to(n.p)<1.0 and randf()<.6:
			s.hp-=30
			s.supp=2
			if s.hp<=0: kill(s,Vector3.ZERO,rnd(6,20),0,7)
			else: knock(s,Vector3.ZERO,rnd(.8,1.6))
# granata appena caduta: di rado un soldato che l'ha fra i piedi trova il coraggio di ributtarla
var ril:Array=[]
func _vista(n:Dictionary)->void:
	n.vista=true
	if n.f<1.35: return
	for s in sol:
		if s.hp<=0 or s.down>0 or s.thr>0 or s.gu>0 or s.burn>0 or s.limp or s.arm>0 or s.mg!=null or s.cn!=null or s.med or s.st in ["climb","evac","resa","pris"]: continue
		if absf(s.y-n.p.y)>.7 or Vector2(s.x-n.p.x,s.z-n.p.z).length()>1.35: continue
		if randf()>.07: continue
		_ributta(s,n)
		return
func _ributta(s:Sol,n:Dictionary)->void:
	nades.erase(n)
	n.n.visible=false
	var tx:float=s.x+sin(s.yaw)*13.0
	var tz:float=s.z+cos(s.yaw)*13.0
	if n.own is Player or n.own is Sol:
		tx=n.own.x
		tz=n.own.z
	s.want=atan2(tx-s.x,tz-s.z)
	s.tsp=0
	s.rel=true # la granata non e' delle sue: non parte quella dell'animazione
	s.thr=.18
	ril.append({"s":s,"n":n,"t":.42,"to":Vector2(tx,tz)})
func _rilanci(dt:float)->void:
	for e in ril.duplicate():
		e.t-=dt
		var s:Sol=e.s
		var n:Dictionary=e.n
		n.f-=dt
		if e.t>0 and s.hp>0 and n.f>0:
			s.want=atan2(e.to.x-s.x,e.to.y-s.z)
			s.tsp=0
			continue
		ril.erase(e)
		n.n.visible=true
		n.erase("vista")
		n.own=s
		if s.hp<=0 or n.f<=0:
			n.p=s.pos()+Vector3(0,.6,0) if s.hp>0 else n.p
			n.v=Vector3.ZERO
		else:
			var d:Vector2=e.to-Vector2(s.x,s.z)
			var L:=clampf(d.length(),5.0,24.0)
			d=d.normalized()
			var v:=sqrt(9.8*L)
			n.p=Vector3(s.x,s.y+1.85,s.z)
			n.v=Vector3(d.x*v*.71,v*.68,d.y*v*.71)
			if fx.near(n.p,20): ui.sub("L’ha ributtata indietro!")
		nades.append(n)
var medT:=0.0
var skT:=3.0
func _bodies(dt:float)->void:
	for q in spurts:
		q.t-=dt
		q.a+=dt
		var pu:=pow(maxf(0,sin(q.a*9.4)),4)*minf(1,q.t*.25)
		if q.a<dt*1.5 and is_instance_valid(q.r.b):
			snd.play("gush",q.r.b.bone(q.b).origin,.7,1,5)
		if pu>.12 and randf()<.8 and is_instance_valid(q.r.b):
			var tf:Transform3D=q.r.b.bone(q.b)
			var d:Vector3=(tf.origin-q.r.b.bone(SBody.CHEST).origin).normalized()
			fx.spurt(tf.origin,(d+Vector3(0,.35,0)).normalized(),pu)
	spurts=spurts.filter(func(q):return q.t>0 and is_instance_valid(q.r.b))
	var nsim:=0
	var nmo:=0
	# crateri e frane: chi era appoggiato li' torna a muoversi, anche rottami e armi
	for q in w.moved:
		fx.smosso(q)
		for r in rag:
			if not is_instance_valid(r.b) or r.b.sim!=null: continue
			var c1:Vector3=r.cp if r.has("zz") else r.b.bone(0).origin
			if Vector2(c1.x-q.x,c1.z-q.y).length()<q.z+1.0:
				r.chk=.1
				r.erase("try")
		for g in deb:
			if is_instance_valid(g) and Vector2(g.global_position.x-q.x,g.global_position.z-q.y).length()<q.z+.6:
				g.freeze=false
				g.sleeping=false
		for m in mgs.duplicate():
			if m==pl.carry or Vector2(m.gx-q.x,m.gz-q.y).length()>q.z: continue
			var ny:=w.h(m.gx,m.gz)-.06
			var gi:float=m.y-m.H-ny
			if gi>.75: _wreck_mg(m)
			elif gi>.03:
				m.y=ny+m.H
				var tw:=create_tween()
				tw.tween_property(m.n,"position:y",ny,.05+sqrt(gi*.2))
		for c in gn.cans:
			if Vector2(c.x-q.x,c.gz-q.y).length()>q.z: continue
			var ny:=w.h(c.x,c.gz)-(.04 if c.small else .06)
			if c.n.position.y>ny+.03 and c.hp>0:
				c.y=ny+c.H
				var tw:=create_tween()
				tw.tween_property(c.n,"position:y",ny,.05+sqrt((c.n.position.y-ny)*.2))
	w.moved.clear()
	mossi.clear()
	var fz:=Engine.get_physics_frames()
	for r in rag.duplicate():
		if not is_instance_valid(r.b):
			continue
		if r.has("zz"):
			if r.b.sim==null and r.agony<=0 and r.burn<=0 and not r.has("chk") and not r.has("carried") and r.b.lay_.is_empty() and ((fz+int(r.zf))&31 or r.has("molle") or not fx.near(r.cp,70)):
				continue
			_desta(r)
		else: mossi.append(r)
		r.t+=dt
		if r.has("carried") and r.b.sim==null and r.b.lay_.is_empty() and um.jobs.any(func(j):return is_same(j.r,r) and j.ph!="va"):
			r.agony=maxf(0,r.agony-dt) if not r.has("stable") else r.agony
			continue
		r.b.lay_step(dt)
		# il suolo sotto di lui e' cambiato: ricade
		if r.has("chk"):
			r.chk-=dt
			if r.chk<0:
				r.erase("chk")
				if r.b.sim==null and not r.has("bed") and not r.has("ge") and (not r.b.lies(w) or r.b.clearance(w).x<-.12):
					_drop(r)
		var b:SBody=r.b
		var c:=b.bone(0).origin
		# qualunque cosa l'abbia ucciso mentre faceva un gesto, il gesto finisce li'
		if r.agony<=0 and r.has("ge"):
			r.erase("ge")
			_drop(r)
		if r.agony<=0 and b.sim==null and nmo<2 and not r.has("molle") and not r.has("bed") and b.lay_.is_empty() and fx.near(c,70):
			r.molle=true
			nmo+=1
			if b.molle(w): r.erase("segc")
		if not r.old:
			if r.t>1.2 and r.pool<4 and r.t>r.pool*3+1.2:
				r.pool+=1
				var q:=b.bone(SBody.HEAD if r.bn==2 else SBody.CHEST).origin
				w.stain(q.x+rnd(-.1,.1),q.z+rnd(-.1,.1),.3+r.pool*.19,0,.8)
				if r.pool==1:
					fx.pool(Vector3(q.x,w.h(q.x,q.z),q.z),rnd(1.1,2.1))
			if r.burn>0:
				r.burn-=dt
				fire_.flames(b.bone(SBody.CHEST).origin,c,dt,minf(1,r.burn*.12))
			if r.agony>0:
				r.agony-=dt
				r.sc-=dt
				r.still=0
				fer.dying(r,dt)
				nsim+=int(b.sim!=null)
				var ges:=um.wounded(r,dt) if r.agony>0 else false
				if not ges and b.sim==null and r.agony>0 and not r.has("stable") and nsim<13 and fx.near(c,24):
					_wake(r)
				if r.sc<0 and int(r.get("moan",0))<1:
					r.sc=rnd(4,9)
					r.moan=1
					snd.play(["scream","pain","agony"].pick_random() if r.agony>9 and randf()<.5 else "pain",b.bone(SBody.HEAD).origin,.85,rnd(.88,1.08),9)
					b.face(rnd(.4,1),0)
					if randf()<.12:
						say(_cry(r.team),c)
				if b.sim and not r.has("stable"):
					_writhe(r,dt)
				if r.agony<=0 and r.has("ge"):
					# le forze se ne vanno: il corpo si abbandona
					r.erase("ge")
					_drop(r)
				if r.agony<=0:
					b.face(.25,.35 if randf()<.6 else 1.0)
					if randf()<.3: snd.play("gurg",c,.6)
		if b.sim and r.has("sal"):
			var et:float=t-r.sal[0]
			var su:float=clampf(.55/maxf(r.sal[1],1.0),.08,.20)
			for o in b.pbs:
				var pb:PhysicalBone3D=b.pbs[o]
				if pb.collision_layer==0: continue
				if et<su: pb.linear_velocity.y=maxf(pb.linear_velocity.y,(r.sal[1]-9.8*et)*.8)
				else: pb.collision_mask=1|2
			if et>=su: r.erase("sal")
		if b.sim:
			b.unsink(w,dt)
			_guazzo(r,b,c,dt)
			var hc:=c.y-w.hb(c.x,c.z,c.y)
			var ritto:bool=hc>.42 and b.dritto(w)
			if float(r.get("volo",0.0))>t: r.still=0
			elif (r.t<3.0 and hc>.42 or ritto) and r.has("dir"):
				if not r.has("dl") or ritto and fmod(r.t,1.2)<dt:
					# contro una parete la testa faceva da puntello: si cade dalla parte libera
					r.dl=true
					r.dir=_libera(c,r.dir)
				r.still=0
				b.buckle(dt,r.dir)
			if ritto and r.t>4.5:
				_lay(r,.6)
				continue
			if b.meta_==1 and r.t<6.0 and b.rovescia(dt,r.dir): r.still=0
			if b.still():
				r.still+=dt
			else:
				r.still=maxf(0,r.still-dt*.5)
			var far:=not fx.near(c,(85.0 if r.t<4 and r.get("fly",false) else SIMR) if r.agony<=0 else 34.0)
			if far or c.y<w.h(c.x,c.z)-1.2:
				_lay(r,.7)
			elif r.still>.8 or r.agony<=0 and r.t>7.0+r.get("ext",0.0) or r.agony>0 and nsim>13 and not r.has("pl"):
				# si ferma solo se bacino, busto e testa poggiano; altrimenti una spinta di lato, poi si distende
				if r.has("bed") or b.lies(w):
					b.freeze()
					r.segc=b.segs()
				elif int(r.get("try",0))<3 and r.still>.8:
					r.try=int(r.get("try",0))+1
					r.still=.2
					r.ext=r.get("ext",0.0)+1.2
					var u:=b.bone(SBody.CHEST).origin-c
					u.y=0
					var sd:Vector3=u.normalized() if u.length()>.12 else FX.rv(1)
					sd=(sd+Vector3(sd.z,0,-sd.x)*rnd(-.8,.8))*Vector3(1,0,1)
					b.shove(SBody.CHEST,sd*46+Vector3(0,6,0))
					b.shove(SBody.HEAD,sd*9)
				elif r.agony<=0 or r.still>.8:
					_lay(r,.55)
		elif r.agony<=0 and r.burn<=0 and (r.old or r.pool>=4) and not r.has("zz") and b.lay_.is_empty() and not r.has("chk") and not r.has("ge") and not r.has("bed") and not r.has("carried") and (r.has("molle") or not fx.near(c,70)):
			r.zf=randi()&31
			_posa(r,c)
	aqT-=dt
	var ac:bool=ui.acqua and aqT<0 and not w.pools.is_empty()
	if ac: aqT=.05
	for g in deb:
		if ac and not g.sleeping and not g.freeze: _tuffo(g)
		if g.has_meta("bl"):
			var k:float=g.get_meta("bl")
			if k>0:
				g.set_meta("bl",k-dt)
				if randf()<.35 and g.linear_velocity.length()>1.5:
					fx.add("drop",g.global_position,g.linear_velocity*.4+FX.rv(.6),.012,.005,.7,Color(.22,.008,.006))
					if randf()<.05:
						w.stain(g.global_position.x,g.global_position.z,rnd(.12,.35),0,.6)
var aqT:=0.0
var psT:=0.0
# un corpo che cade nella pozza alza l'acqua, e finche' si muove la increspa
func _guazzo(r:Dictionary,b:SBody,c:Vector3,dt:float)->void:
	if not ui.acqua or w.pools.is_empty() or not fx.near(c,45): return
	r.aq=float(r.get("aq",0.0))-dt
	if r.aq>0: return
	for o in [SBody.CHEST,SBody.HIPS,SBody.HEAD,SBody.SHL,SBody.SHR,SBody.LOL,SBody.LOR]:
		if not b.pbs.has(o) or b.pbs[o].collision_layer==0: continue
		var p:Vector3=b.pbs[o].global_position
		var v:float=b.pbs[o].linear_velocity.length()
		if v<.55: continue
		var wl:=w.acqua(p.x,p.z)
		if p.y>wl+.16 or p.y<wl-.6: continue
		var gr:bool=o==SBody.CHEST or o==SBody.HIPS
		fx.onda(p.x,p.z,clampf(v*(.55 if gr else .26),.22,2.0))
		r.aq=.11
		if gr and v>1.3 and t>float(r.get("aqs",-9.0))+1.0:
			r.aqs=t
			fx.spruzzo(Vector3(p.x,wl,p.z),clampf(v*.75,1.0,2.6))
			snd.play("tonfo",p,clampf(v*.32,.4,1.1),rnd(.9,1.1),8)
		return
# rottami, armi, pezzi: un tuffo solo, quando toccano il pelo dell'acqua
func _tuffo(g:RigidBody3D)->void:
	var p:=g.global_position
	if not fx.near(p,32): return
	var v:=g.linear_velocity.length()
	if v<1.0: return
	var wl:=w.acqua(p.x,p.z)
	var giu:bool=p.y<wl+.06
	if giu and not g.has_meta("aq"):
		g.set_meta("aq",true)
		var k:=clampf(sqrt(g.mass)*.16*v*.4,.3,1.8)
		fx.spruzzo(Vector3(p.x,wl,p.z),k)
		snd.play("acqua" if g.mass<15 else "tonfo",p,clampf(k*.5,.2,.9),rnd(.85,1.15),5)
	elif not giu and g.has_meta("aq"): g.remove_meta("aq")
# chi cammina nell'acqua la muove
func _passi_acqua(dt:float)->void:
	psT-=dt
	if psT>0 or not ui.acqua or w.pools.is_empty(): return
	psT=.17
	for s in sol:
		if s.sp<.5 or not fx.near(s.pos(),26): continue
		if w.acqua(s.x,s.z)>s.y-.02: fx.onda(s.x+rnd(-.15,.15),s.z+rnd(-.15,.15),clampf(s.sp*.16,.22,.7))
	if pl.alive and pl.vel.length()>.4 and w.acqua(pl.x,pl.z)>pl.y-.02: fx.onda(pl.x+rnd(-.15,.15),pl.z+rnd(-.15,.15),clampf(pl.vel.length()*.18,.22,.8))
# spasmi e strisciamento: impulsi veri sul ragdoll
func _writhe(r:Dictionary,dt:float)->void:
	var b:SBody=r.b
	var k:=minf(1,r.agony)
	var T:float=r.t
	if r.crawl!=null:
		var g:=maxf(0,sin(T*2.1+b.st.x*9))*k
		b.shove(SBody.CHEST,(r.crawl*52+Vector3(0,14,0))*g*dt*6)
		b.shove(SBody.LOL if sin(T*2.1)>0 else SBody.LOR,(r.crawl*10+Vector3(0,3,0))*g*dt*8)
		b.shove(SBody.HEAD,Vector3(0,9,0)*dt*4*k)
		r.sm-=dt
		if r.sm<0:
			r.sm=.8
			var c:=b.bone(0).origin
			w.stain(c.x,c.z,.26,0,.6,0,1.6,atan2(r.crawl.x,r.crawl.z))
	elif r.has("belly"):
		# le mani premono sul ventre, le ginocchia si raccolgono
		var q:=b.bone(SBody.HIPS)*Vector3(0,.14,.13)
		for e in [SBody.LOL,SBody.LOR]:
			b.shove(e,(q-b.bone(e).origin).limit_length(.5)*rnd(1.0,2.2)*k*60*dt)
		if randf()<dt*2.2:
			b.shove([SBody.SHL,SBody.SHR].pick_random(),(b.bone(SBody.CHEST).origin-b.bone(0).origin+Vector3(0,.4,0))*rnd(8,18)*k)
		if randf()<dt*1.5:
			b.shove(SBody.HEAD,FX.rv(1)*8*k)
	else:
		if randf()<dt*3.2:
			b.shove([SBody.SHL,SBody.SHR,SBody.THL,SBody.THR].pick_random(),(Vector3(0,1,0)+FX.rv(.7))*rnd(7,17)*k)
		if randf()<dt*3.5:
			var h:=b.bone(SBody.CHEST)
			b.shove([SBody.LOL,SBody.LOR].pick_random(),(h*Vector3(0,0,.2)-h.origin+FX.rv(.4))*rnd(6,14)*k)
		if randf()<dt*1.6:
			b.shove(SBody.HEAD,FX.rv(1)*8*k)
# --- obiettivo: conquistare, poi svuotare
func _objective(dt:float)->void:
	if over:
		return
	if stage=="def":
		_defend(dt)
		return
	var de:=count(1)
	var me:=pl.alive and todo(pl)<2.5 and w.in_trench(pl.x,pl.z)>0
	# l'artigliere sta alla batteria: la trincea la prendono e la tengono i fanti
	if pl.bt!=null or pl.cls=="comandante": me=breach and sol.any(func(s):return s.team==0 and s.st=="storm" and w.in_trench(s.x,s.z)>0)
	if t<zero:
		obj=["Attendi il fischio","%d s"%ceili(zero-t)+("" if absf(pl.z-w.tc(pl.x,own))<9 else ". Raggiungi la linea di partenza, a %d m"%roundi(absf(pl.z-w.tc(pl.x,own))))]
		return
	if not breach:
		var at:=0
		for s in sol:
			if s.team==0 and s.st=="storm":
				at+=1
		brt=brt+dt if me or at>=2 else maxf(0,brt-dt)
		left=99
		obj=["Assalta la trincea nemica","%d m"%maxi(0,roundi(todo(pl)))]
		if brt>(.8 if me else 4.0) and t>zero+4:
			breach=true
			res=minf(4,floorf(res))
			_garrison()
			ui.sub("Sei dentro. Ora svuotala!" if me else "I tuoi sono dentro. Raggiungili!",true)
			snd.play("whistle",null,.35)
		return
	left=de+int(res)+arrivo
	var h:=""
	if left>0:
		h="Resta 1 nemico" if left==1 else "Restano %d nemici"%left
		if left<=4 and me:
			var bd:=1e9
			var b:Sol=null
			for s in sol:
				if s.team and not s.st in OUTS:
					var d:=Vector2(s.x-pl.x,s.z-pl.z).length()
					if d<bd:
						bd=d
						b=s
			if b:
				var a:=ang(atan2(b.x-pl.x,b.z-pl.z)-pl.yaw)
				h+=", il più vicino a %d m %s"%[roundi(bd),"davanti" if absf(a)<.7 else ("alle tue spalle" if absf(a)>2.4 else ("a sinistra" if a>0 else "a destra"))]
	obj=["Svuota la trincea" if me or left==0 else "Entra e svuota la trincea",h if left else "Raggiungi la trincea"]
	if left==0 and me:
		if camp:
			_taken()
		else:
			_finish(true)
var arrivo:=0 # uomini che stanno ancora prendendo posto
# pochi per passo: crearne diciassette insieme fermava il gioco proprio all'arrivo nella trincea
func _garrison()->void:
	arrivo+=1
	var st0:=stage
	var tg0:=tgt
	var n:=13 if Q.att>45 else (11 if Q.att>30 else 8)
	# due uomini dietro ogni barricata
	for b in w.bars:
		if absf(b.z-w.tc(b.x,tgt))>36 or tgt==last() and b.k!=last():
			continue
		for e in [1.0,-1.0]:
			var px:float=b.x+b.u.x*1.05*e
			var pz:float=b.z+b.u.y*1.05*e
			if Vector2(px-pl.x,pz-pl.z).length()<11 or randf()<.38 or sol.any(func(s):return s.team==0 and Vector2(s.x-px,s.z-pz).length()<8):
				continue
			var s:=_mk(1,px,pz,atan2(-b.u.x*e,-b.u.y*e))
			s.st="hold"
			s.ln=tgt
			s.slot=px
			s.nade=2
			s.gar={"x":px,"z":pz,"t":t+rnd(110,190),"yaw":atan2(-b.u.x*e,-b.u.y*e)}
	var C:=[]
	for r in w.rooms:
		if (int(r.k)==tgt or int(r.k)==sup()) and absf(r.x)<60:
			for a in [-1.0,1.0]:
				C.append([r.x+a*(r.w*.5-.75),r.z-r.s*.2,2.0])
	for q in w.nodes:
		var k:=int(q.y)
		if absf(q.x)<62 and (k==5 and tgt==-1 and q.z<w.tc(q.x,-1)-3 and q.z>w.tc(q.x,-2)-2 or k==sup() and sup()!=0 or k==tgt and tgt==last()):
			C.append([q.x,q.z,1.3 if k==5 else .7])
	var k:=0
	for i in 400:
		if k>=n:
			break
		var c=C.pick_random()
		if randf()*2>c[2]:
			continue
		if Vector2(c[0]-pl.x,c[1]-pl.z).length()<13 or sol.any(func(s):return Vector2(s.x-c[0],s.z-c[1]).length()<(3.2 if s.team else 9.0)):
			continue
		var s:=_mk(1,c[0],c[1],0)
		s.st="hold"
		s.ln=sup() if sup()!=0 else tgt
		s.slot=c[0]
		s.nade=1
		s.gar={"x":c[0],"z":c[1],"t":t+rnd(45,110)}
		if k==0 and int(sc.def.get("fl",0))>0:
			_flamer(s)
		elif k in [1,2]:
			fer.medic(s)
		k+=1
		await get_tree().physics_frame
		if stage!=st0 or tgt!=tg0 or over>0: break
	arrivo-=1
	for s in sol:
		if s.team and s.gar==null and s.mg==null and s.ln==sup():
			s.gar={"x":s.x,"z":s.z,"t":t+rnd(50,120)}
func c0()->Vector3: return cam.global_position
const Meteo:=preload("res://src/meteo.gd")
var mt:Meteo
func _weather(dt:float)->void:
	mt.update(dt)
	snd.lv("rain",(.10+.34*mt.v.p)*(.45 if w.roofed(c0().x,c0().z) else 1.0) if mt.v.p>.03 else 0.0)
	var k:String="snow" if mt.v.v>.05 else ("rain" if mt.v.p>.05 else "")
	var c:=cam.global_position
	# da alta in su pioggia e neve le disegna orizz.gd: queste occupavano centinaia di particelle di fumo
	if k!="" and oz.prec==null and randf()<maxf(mt.v.v,mt.v.p)+.2:
		for i in (3 if k=="snow" else 5):
			var p:=c+Vector3(rnd(-13,13),rnd(1,8),rnd(-13,13))
			if k=="snow":
				fx.add("smoke",p,Vector3(rnd(.3,1.2),-1.4,.3),.010,.014,3.0,Color(1.6,1.6,1.7),3.0)
			else:
				fx.add("drop",p,Vector3(.6,-9.5,.2),.0045,.0045,.7,Color(.55,.56,.58,.35))
	smT-=dt
	if smT<0:
		smT=.6
		var x:=c.x+rnd(-45,45)
		var z:=c.z+rnd(-45,45)
		fx.add("smoke",Vector3(x,w.h(x,z)+.7,z),Vector3(.5,.12,.2),2.0,rnd(5,8),rnd(8,13),Color(.42,.41,.39),.16)
# --- soldati: movimento a ogni passo, decisioni a turni
func _step(s:Sol,dt:float)->void:
	if pl.imp!=null and is_same(pl.imp.s,s):
		if pl.alive and pl.dy==null:
			pl.hold_imp(s,dt)
			return
		# chi lo teneva sulla lama e' caduto: il nemico ne muore anche lui, non resta in piedi a gridare
		pl.imp=null
		s.b.rotation=Vector3(0,s.yaw,0)
		kill(s,Vector3(rnd(-.4,.4),0,rnd(-.4,.4)),rnd(8,20),0,1)
		return
	if not is_instance_valid(s.b) or s.b.is_queued_for_deletion():
		sol.erase(s)
		s.morto=true
		s.hp=-999
		if s.mg!=null: s.mg.gun=null
		if s.cn!=null: s.cn.gun=null
		return
	if ui.frozen and s.team==1 and s.down<=0 and pl.gr==null:
		s.tsp=0
		s.sp=0
		_anim(s)
		s.b.ap.advance(dt)
		return
	var b:=s.b
	var dcam:=Vector2(s.x-cam.position.x,s.z-cam.position.z).length()
	if s.down>0:
		s.down-=dt
		if s.down<=0:
			_rise(s)
		return
	if pl.gr!=null and is_same(pl.gr.s,s):
		if pl.alive and pl.dy==null:
			pl.hold_enemy(s,dt)
			return
		pl.gr=null
		s.b.rotation=Vector3(0,s.yaw,0)
	if s.burn>0:
		fire_.burning(s,dt)
		if s.hp<=0:
			return
	elif _suicide(s,dt):
		if s.hp<=0:
			return
	else:
		s.acc+=dt
		s.cd-=dt
		s.supp=maxf(0,s.supp-dt)
		s.fire_t=maxf(0,s.fire_t-dt)
		_timed(s,dt)
		if s.hp<=0:
			return
		if s.acc>.085:
			_think(s,s.acc)
			s.acc=0
			if s.hp<=0 or s.down>0:
				return
	# spostamento
	var ox:=s.x
	var oz:=s.z
	s.sp=lerpf(s.sp,s.tsp,minf(1,dt*5))
	if s.gu>0:
		s.gu-=dt
		s.sp=0
	if s.sp>.05 and s.st!="climb":
		var nx:=s.x+s.dx*s.sp*dt
		var nz:=s.z+s.dz*s.sp*dt
		var hh:=w.gy(nx+s.dx*.25,nz+s.dz*.25,s.y+.25)
		var it:=w.in_trench(s.x,s.z)>0
		if s.vault>0:
			s.vault-=dt
			s.x=nx
			s.z=nz
		elif hh-s.y>.7 and it and w.bar_near(nx,nz,1.6)!=null:
			s.vault=1.15
		elif not it and w.solid(nx,nz,s.y):
			s.x+=signf(s.x-w.blocks.reduce(func(a,b):return b if absf(b.x-s.x)<absf(a.x-s.x) else a).x+.01)*dt*2.4
		elif hh-s.y>.8 and it:
			# la parete non si attraversa: si scivola lungo il fosso, si torna verso il corridoio, alla fine ci si arrampica
			s.stuck+=dt
			var i:=w.node(s.x,s.z)
			var gx:=w.gy(nx+s.dx*.25,s.z,s.y+.25)-s.y
			var gz:=w.gy(s.x,nz+s.dz*.25,s.y+.25)-s.y
			if s.stuck>3.0:
				s.stuck=0
				s.vault=1.0
			elif gx<.7 and absf(s.dx)>.25: s.x=nx
			elif gz<.7 and absf(s.dz)>.25: s.z=nz
			elif i>=0:
				var n:=w.nodes[i]
				var l:=maxf(.01,Vector2(n.x-s.x,n.z-s.z).length())
				var ux:=s.x+(n.x-s.x)/l*dt*2.2
				var uz:=s.z+(n.z-s.z)/l*dt*2.2
				if w.gy(ux,uz,s.y+.25)-s.y<.8:
					s.x=ux
					s.z=uz
		else:
			s.x=nx
			s.z=nz
	if not tanks.is_empty() and s.st!="climb":
		for k in tanks:
			var q:=k.push(s.x,s.z,.28)
			if q!=Vector2.ZERO:
				var u:=q.limit_length(dt*4.5)
				s.x+=u.x
				s.z+=u.y
	if s.st!="climb" and s.vault<=0 and dcam<42 and (Engine.get_physics_frames()+int(s.seed*97.0))%3==0 and w.in_trench(s.x,s.z)>0: _scosta(s,dt*3.0);_largo(s,dt*3.0)
	if s.st!="climb": _soglia(s,ox,oz)
	_avanza(s,dt)
	if s.st=="climb":
		s.ct+=dt/1.25
		s.want=PI if sg>0 else 0.0
		var k:=minf(1,s.ct)
		s.z=s.z0-smoothstep(.45,1.0,k)*1.35*sg
		s.y=lerpf(s.y0,w.h(s.x,s.z0-1.35*sg),smoothstep(0,.8,k))
		if k>=1:
			s.st="adv"
			s.x=clampf(s.x,-90,90)
	else:
		var gy:=w.gy(s.x,s.z,s.y+.25)
		s.vy=s.vy-9.8*dt if gy<s.y-.35 else 0.0
		s.y=maxf(gy,s.y+s.vy*dt) if s.vy!=0 else lerpf(s.y,gy,minf(1,dt*12))
	s.yaw+=ang(s.want-s.yaw)*minf(1,dt*7)
	b.position=Vector3(s.x,s.y,s.z)
	b.rotation.y=s.yaw+(PI if s.has_meta("back") else 0.0)
	_anim(s)
	# i lontani aggiornano l'animazione meno spesso
	s.skipf+=1
	var n:=1 if dcam<35 else (2 if dcam<70 else 4)
	s.spawnt+=dt
	if s.skipf>=n or s.blend.size()>0:
		b.ap.advance(s.spawnt)
		if s.st=="resa" or s.st=="pris": um.hands_up(s,s.spawnt)
		elif s.gt in Umano.PST and s.gu<=0 and s.burn<=0 and s.stT<=0 and s.thr<=0 and s.st!="climb" and not s.has_meta("job"): um.pistol(s)
		s.spawnt=0
		s.skipf=0
	if s.blend.size()>0:
		s.bk-=dt*1.8
		if s.bk<=0:
			s.blend=[]
		else:
			var k:=smoothstep(0.0,1.0,s.bk)
			for i in 21:
				b.sk.set_bone_pose_rotation(i,b.sk.get_bone_pose_rotation(i).slerp(s.blend[i],k))
			b.sk.set_bone_pose_position(0,b.sk.get_bone_pose_position(0).lerp(s.blend[21],k))
	if dcam<22:
		s.yelT-=dt
		s.scr=lerpf(s.scr,1.0 if s.yelT>0 else (.55 if s.charge else 0.0)+(.4 if s.supp>1 else 0.0),dt*6)
		s.blk-=dt
		if s.blk<0:
			s.blk=rnd(1.5,5)
		b.face(s.scr,1.0 if s.blk<.12 else (.4 if s.supp>1 else 0.0))
# due compagni non stanno nello stesso punto: si fanno largo di lato, piu' piano di quanto camminano, cosi' nessuno resta spinto indietro
func _largo(s:Sol,dt:float)->void:
	if s.rm!=0 or s.mg!=null or s.cn!=null or s.st=="evac" or s.has_meta("job"): return
	for q in sol:
		if q==s or q.team!=s.team or absf(q.x-s.x)>.5 or absf(q.z-s.z)>.5 or absf(q.y-s.y)>1.0 or q.down>0: continue
		var d:=Vector2(s.x-q.x,s.z-q.z)
		var l:=d.length()
		if l>.5: continue
		d=d/l if l>.02 else Vector2(cos(s.seed*40.0),sin(s.seed*40.0))
		var k:=.45*dt
		if w.gy(s.x+d.x*(k+.3),s.z+d.y*(k+.3),s.y+.25)-s.y<.5 and w.rfi(s.x+d.x*k,s.z+d.y*k)==0:
			s.x+=d.x*k
			s.z+=d.y*k
		return
# chi vuole camminare ma non si sposta: prima cerca un altro passaggio, poi scavalca la sponda
func _avanza(s:Sol,dt:float)->void:
	if s.tsp<.3 or s.st=="climb" or s.vault>0 or s.gu>0 or s.charge and s.st!="adv":
		s.avT=0.0
		s.avX=s.x
		s.avZ=s.z
		if s.tsp<.3 and s.st!="climb" and s.gu<=0: s.avT=-.4
		return
	s.avT+=dt
	if s.avT<1.3: return
	var d:=Vector2(s.x-s.avX,s.z-s.avZ).length()
	s.avT=0.0
	s.avX=s.x
	s.avZ=s.z
	if d>.45:
		s.avN=0
		return
	s.avN+=1
	if s.avN%3==0 and w.in_trench(s.x,s.z)>0 and s.rm==0:
		s.via=null
		s.vault=1.2
		return
	var a:=w.node(s.x,s.z)
	if a<0: return
	# un punto del camminamento poco lontano, raggiungibile in linea retta; altrimenti il centro del corridoio
	var L:=[]
	for j in w.nodes.size():
		var n=w.nodes[j]
		var l:=Vector2(n.x-s.x,n.z-s.z).length()
		if l>1.5 and l<7.0 and w.walk(s.x,s.z,n.x,n.z): L.append(n)
	s.via=L.pick_random() if not L.is_empty() else w.nodes[a]
	s.viaT=2.6
# le spalle hanno uno spessore: chi sfiora la parete ne viene scostato, invece di infilarci un braccio
func _scosta(s:Sol,dt:float)->void:
	var ux:=0.0
	var uz:=0.0
	for i in 8:
		var a:=i*TAU/8
		var c:=cos(a)
		var n:=sin(a)
		if w.gy(s.x+c*.34,s.z+n*.34,s.y+.25)-s.y>.75:
			ux-=c
			uz-=n
	var l:=sqrt(ux*ux+uz*uz)
	if l<.3: return
	var k:=minf(1.1*dt,.07)/l
	if w.gy(s.x+ux*k*3.0,s.z+uz*k*3.0,s.y+.25)-s.y<.5:
		s.x+=ux*k
		s.z+=uz*k
# pareti e tetti dei ricoveri: si passa solo dalla porta
func _soglia(s:Sol,ox:float,oz:float)->void:
	if s.rm==0 and w.rfi(s.x,s.z)==0 and w.rfi(ox,oz)==0: return
	var P:=w.porta(ox,oz,s.y,s.x,s.z)
	if P.x!=s.x or P.y!=s.z: s.vault=0.0
	s.x=P.x
	s.z=P.y
	if w.sali: s.y=maxf(s.y,w.rfs[w.rfi(s.x,s.z)-1].und-.40)
	s.rm=w.sotto(s.x,s.z,s.y)
# separati da un tetto o da una parete: niente mischia e niente lame attraverso il solaio
func divisi(a,b)->bool:
	if absi(a.rm)==absi(b.rm): return a.rm==0 and absf(a.y-b.y)>2.6
	if a.rm<=0 and b.rm<=0: return absf(a.y-b.y)>1.5
	return true
# si rialza: dalla posa del ragdoll si fonde nell'animazione
func _rise(s:Sol)->void:
	var b:=s.b
	var h:=b.bone(0)
	var hd:=b.bone(SBody.HEAD).origin
	var f:=hd-h.origin
	b.freeze()
	var gl:=b.sk.global_transform*b.sk.get_bone_global_pose(0)
	var old:=[]
	for i in 21:
		old.append(b.sk.get_bone_pose_rotation(i))
	s.x=h.origin.x
	s.z=h.origin.z
	# chi era caduto sul tetto resta sul tetto
	s.y=w.gy(s.x,s.z,h.origin.y+.3)
	s.rm=w.sotto(s.x,s.z,s.y)
	s.yaw=atan2(-f.x,-f.z)
	s.want=s.yaw
	b.position=Vector3(s.x,s.y,s.z)
	b.rotation=Vector3(0,s.yaw,0)
	var lo:=b.sk.global_transform.affine_inverse()*gl
	old[0]=lo.basis.get_rotation_quaternion()
	old.append(lo.origin)
	s.blend=old
	s.bk=1.0
	b.held=false
	s.gu=1.2
	b.play("getup",0,1.25,true)
	s.pose_="getup"
	s.down=0
func _anim(s:Sol)->void:
	var n:=""
	var sp:=1.0
	var bl:=.22
	if s.gu>0:
		return
	if s.sui>0:
		n="cower"
	elif s.burn>0:
		n="burn"
	elif s.st=="climb" or s.vault>0:
		n="climb"
	elif s.stT>0:
		n="stab"
		bl=.08
	elif s.thr>0:
		n="throw"
		bl=.12
	elif s.mg!=null and absf(s.x-s.mg.x)<.4:
		n="mg"
	elif s.sp>.35:
		if s.limp:
			n="limp"
			sp=s.sp/.98
		elif s.crouch and s.sp<2.4:
			n="cwalk"
			sp=s.sp/.95
		elif s.charge and s.sp>1.4:
			n="charge"
			sp=s.sp/3.3
		elif s.sp>4.0:
			n="sprint"
			sp=s.sp/5.0
		elif s.sp>2.1:
			n="jog"
			sp=s.sp/3.2
		else:
			n="walk"
			sp=s.sp/1.35
	elif s.fire_t>0:
		n="caim_fire" if s.crouch else "aim_fire"
		bl=.06
	elif s.aim:
		n="caim" if s.crouch else "aim"
	elif s.supp>1.6 and s.crouch:
		n="cower"
	elif s.crouch:
		n="crouch"
	elif s.charge:
		n="charge"
		sp=.01
		n="idle"
	else:
		n="port" if s.seed>.5 else "idle"
	var once:=n in ["climb","stab","throw","aim_fire","caim_fire"]
	if n!=s.pose_ or once and s.b.cur!=n or n.ends_with("_fire") and s.fire_t>1.24:
		s.b.play(n,bl,clampf(sp,.4,1.9) if not once else (1.0 if n!="throw" else 1.5),once)
	else:
		s.b.ap.speed_scale=clampf(sp,.4,1.9) if not once else s.b.ap.speed_scale
	if s.has_meta("back") and n in ["walk","cwalk"]: s.b.ap.speed_scale=-absf(s.b.ap.speed_scale)
	s.pose_=n
	if s.b.gun:
		if not s.gt in Umano.PST: s.b.gun.visible=(s.mg==null or n!="mg") and not s.has_meta("back") and not s.has_meta("spalla")
# fendenti e lanci: istanti precisi
func _timed(s:Sol,dt:float)->void:
	if s.stT>0:
		s.stT-=dt
		if s.sv!=null and s.stT<.30:
			var f=s.sv
			s.sv=null
			var me:bool=f is Player
			var d:=Vector2(f.x-s.x,f.z-s.z).length()
			if d<2.2 and not divisi(s,f) and w.los(Vector3(s.x,s.y+1.35,s.z),Vector3(f.x,f.y+(.7 if me and f.prone>.5 or not me and f.crouch else 1.2),f.z)) and randf()<(.95 if s.has_meta("chg") else .78):
				if me:
					if f.alive and f.gr==null and f.mg==null and f.prone<.5 and f.mant<=0 and randf()<.20:
						f.grapple(s)
					elif f.alive and f.gr==null:
						f.stab(s,s.has_meta("chg"))
				elif f.hp>0 and f.down<=0:
					var v:=Vector3(sin(s.yaw),0,cos(s.yaw))
					# la testa uccide, il resto indebolisce: servono piu' colpi
					var tx:=randf()
					var bo:int=SBody.HEAD if tx<.10 else (SBody.SPINE if tx<.72 else [SBody.UPL,SBody.UPR,SBody.THL,SBody.THR].pick_random())
					var p:Vector3=f.b.bone(bo).origin
					f.b.wound(SBody.CHEST if bo==SBody.SPINE else bo,p-v*.12,.17)
					fx.blood(p,v*.4+Vector3(0,.1,0),1.8)
					snd.play("flesh",p,1,1,7)
					w.stain(f.x,f.z,.5,0,.8)
					f.hp-=999.0 if bo==SBody.HEAD else (rnd(55,95) if s.has_meta("chg") else rnd(24,46))
					if s.has_meta("chg") and randf()<.4 and not s.nogun:
						# la baionetta non esce: un colpo a bruciapelo per liberarla
						var o2:=p-v*.6
						fx.muzzle(o2,v)
						snd.play(Snd.GUN.get(s.gt,"smle"),o2,.9,1,20)
						fx.gore(p,8,4)
						f.hp-=80.0
						v*=2.2
					if f.hp<=0: kill(f,v*1.2,0.0 if bo==SBody.HEAD else (rnd(4,16) if randf()<.55 else 0.0),SBody.GUTS if randf()<.12 else 0,2 if bo==SBody.HEAD else 1,v*12)
					else:
						stagger(f,v)
						if bo in [SBody.THL,SBody.THR] and randf()<.5: f.set_meta("gin",rnd(4,8))
			s.remove_meta("chg") if s.has_meta("chg") else null
	if s.thr>0:
		s.thr=minf(1.01,s.thr+dt*1.15)
		if s.thr>.55 and not s.rel:
			s.rel=true
			var d:=s.tg-Vector2(s.x,s.z)
			var L:=maxf(d.length(),.1)
			var v:=sqrt(9.8*maxf(L,3))
			toss(s,Vector3(s.x,s.y+1.85,s.z),Vector3(d.x/L*v*.71,v*.68,d.y/L*v*.71),(sc.def if s.team else sc.att).nade,rnd(2.2,3.6))
		if s.thr>1:
			s.thr=0
# una lama che non uccide: il corpo si piega un istante, poi risponde
func stagger(s:Sol,v:Vector3)->void:
	s.supp=minf(1.0,s.supp+.3)
	s.yelT=.7
	s.cd=minf(maxf(s.cd,.35),.9)
	s.stT=0
	s.x+=v.x*.18
	s.z+=v.z*.18
	if s.mg==null and s.gu<=0:
		s.gu=.32
		s.b.play("hit",.05,1.0,true)
		s.pose_="hit"
	snd.play("hurt",s.pos()+Vector3(0,1.5,0),.85,rnd(.9,1.1),9)
# chi puo' essere un bersaglio, per fazione: l'elenco si rifa' una volta per passo, non a ogni domanda
var vivi:=[[],[]]
var vivT:=-1.0
func _foe(s:Sol)->Array:
	# la risposta vale un istante: chi ha il nemico lontano non lo cerca di nuovo a ogni riga del suo ragionamento
	if t<s.foT:
		var f=s.foR[0]
		# anche "non vedo nessuno" e' una risposta: rifarla a ogni riga costava quattro sguardi alla volta
		if f==null: return s.foR
		if is_instance_valid(f) and (f.alive if f is Player else f.hp>0 and not f.st in OUTS): return s.foR
	var R:=_foe2(s)
	s.foR=R
	s.foT=t+(.08 if R[1]<9.0 else (.14 if R[1]<30.0 else (rnd(.25,.42) if vicino<45.0 else rnd(.5,.85))))
	return R
var vicino:=0.0 # quanto era lontano il nemico piu' vicino, visto o no: chi e' lontano da tutti si guarda attorno meno spesso
func _foe2(s:Sol)->Array:
	if vivT!=t:
		vivT=t
		vivi=[[],[]]
		for q in sol: if q.hp>0 and not q.st in OUTS: vivi[q.team].append(q)
	# si reagisce solo a chi si vede: dal piu' vicino in poi, i primi quattro si guardano davvero, il resto non conta
	var X:=s.x
	var Z:=s.z
	var L:Array=vivi[1-s.team]
	var n:=L.size()
	var me:bool=s.team==1 and pl.alive and not pl.seat is Tank and pl.bt==null
	var D:=PackedFloat32Array()
	D.resize(n+1)
	for i in n:
		var q:Sol=L[i]
		D[i]=sqrt((q.x-X)*(q.x-X)+(q.z-Z)*(q.z-Z))*(3.0 if q.st=="wait" else (1.6 if q.med else 1.0)) if q.hp>0 else 1e9
	D[n]=Vector2(pl.x-X,pl.z-Z).length()*1.25 if me else 1e9
	vicino=1e9
	var tanti:=4
	for k in 4:
		if k>=tanti: break
		var bi:=-1
		var bd:=130.0
		for i in n+1:
			if D[i]<bd:
				bd=D[i]
				bi=i
		if bi<0: break
		D[bi]=1e9
		if k==0:
			vicino=bd
			# chi aspetta nel proprio fosso non scruta la terra di nessuno
			if bd>30.0 and s.st in ["wait","lad"] and s.supp<=0: break
			if bd>45.0: tanti=2
		var q=pl if bi==n else L[bi]
		if vede(s,q):
			visto(s,q)
			return [q,bd]
	# chi e' appena sparito dietro un angolo si sente ancora: un attimo, poi lo si perde
	var u=s.vq
	if u!=null and t-s.vt<1.4 and is_instance_valid(u) and (u.alive if u is Player else u.hp>0 and not u.st in OUTS):
		return [u,Vector2(u.x-X,u.z-Z).length()]
	return [null,1e9]
# un uomo vede davanti a se' e di lato; alle spalle solo chi gli e' quasi addosso, oppure se gli stanno sparando.
# Terra, pareti, tetti, bunker e carri fermano lo sguardo
func vede(s:Sol,q)->bool:
	var dx:float=q.x-s.x
	var dz:float=q.z-s.z
	var d:=sqrt(dx*dx+dz*dz)
	if d<.7: return not divisi(s,q)
	if (s.rm!=0 or q.rm!=0) and divisi(s,q) and absi(s.rm)!=absi(q.rm) and (s.rm>0 or q.rm>0): return false
	if d>2.6 and s.supp<.5 and (sin(s.yaw)*dx+cos(s.yaw)*dz)/d<-.20: return false
	var eye:=Vector3(s.x,s.y+(1.12 if s.crouch else 1.58),s.z)
	if q is Player:
		# sdraiato e lontano e' una sagoma fra le zolle
		if q.prone>.7 and d>22 and randf()<.6: return false
		var h:float=q.eye().y-q.y
		return w.los(eye,Vector3(q.x,q.y+h*.96,q.z)) or d<60 and w.los(eye,Vector3(q.x,q.y+h*.62,q.z))
	var c:=.62 if q.crouch else 1.0
	return w.los(eye,Vector3(q.x,q.y+1.52*c,q.z)) or d<45 and w.los(eye,Vector3(q.x,q.y+1.0*c,q.z))
# prima di mirare bisogna accorgersi del bersaglio: un attimo di reazione, poi la mira si assesta
func visto(s:Sol,q)->void:
	if not is_same(s.vq,q) or t-s.vt>2.5:
		s.v0=t
		s.vq=q
		s.cd=maxf(s.cd,rnd(.45,1.25))
	s.vt=t
	s.vx=q.x
	s.vz=q.z
# senza un nemico in vista si perlustra: la zona dove e' probabile che stia, non il punto esatto
func cerca(s:Sol,v:float)->void:
	if s.wp!=null and Vector2(s.wp.x-s.x,s.wp.z-s.z).length()<1.0: s.wp=null
	if s.wp==null or randf()<.004:
		var L:Array=vivi[1-s.team]
		var cx:=s.x+rnd(-20,20)
		var cz:=s.z+rnd(-8,8)
		if t-s.vt<20 and s.vq!=null:
			cx=s.vx
			cz=s.vz
		elif not L.is_empty():
			var bd:=1e9
			for i in 5:
				var q:Sol=L.pick_random()
				var d:=Vector2(q.x-s.x,q.z-s.z).length()
				if d<bd:
					bd=d
					cx=q.x
					cz=q.z
			cx+=rnd(-9,9)
			cz+=rnd(-9,9)
		var a:=w.node(s.x,s.z)
		var bd2:=1e9
		for i in 40:
			var j:=randi()%w.nodes.size()
			var n:=w.nodes[j]
			if int(n.y)==7: continue
			var e:=Vector2(n.x-s.x,n.z-s.z).length()
			if e<3 or e>42 or a>=0 and w.step_to(a,j)<0: continue
			var d:=Vector2(n.x-cx,n.z-cz).length()
			if d<bd2:
				bd2=d
				s.wp=n
	if s.wp!=null: _trek(s,s.wp.x,s.wp.z,v)
func _go(s:Sol,x:float,z:float,v:float)->bool:
	var X=w.varco(s.x,s.z,s.y,s.rm,x,z) if s.rm!=0 or w.rfi(x,z)>0 else null
	if X!=null: x=X.x;z=X.y
	var dx:=x-s.x
	var dz:=z-s.z
	var d:=sqrt(dx*dx+dz*dz)
	if d<.12:
		return true
	s.want=atan2(dx,dz)
	# dentro la trincea nessuno corre: si avanza a passo coperto, si scatta solo negli ultimi metri
	if s.burn<=0 and w.in_trench(s.x,s.z)>0:
		v=minf(v,2.3 if s.rush else (1.9 if t<zero or s.med or s.mg!=null or s.st=="evac" else (1.05 if s.st=="storm" else 1.35)))
	s.tsp=v*(.45 if s.limp else 1.0)*(.88 if s.mask else (.6 if s.gd>1.5 else 1.0))
	s.dx=dx/d
	s.dz=dz/d
	return d<.35 and X==null
func _trek(s:Sol,x:float,z:float,v:float)->bool:
	var d:=Vector2(x-s.x,z-s.z).length()
	if d<.3:
		return true
	if w.in_trench(s.x,s.z)==0 or d<5 and w.walk(s.x,s.z,x,z):
		return _go(s,x,z,v)
	var a:=w.node(s.x,s.z)
	var b:=w.node(x,z)
	if a<0 or b<0:
		return _go(s,x,z,v)
	var n:=w.step_to(a,b)
	if n<0:
		return _go(s,x,z,v)
	if n==a:
		_go(s,x,z,v)
		return false
	var n2:=w.step_to(n,b)
	var A:=w.nodes[n]
	var B:=w.nodes[n if n2<0 else n2]
	if n2>=0 and w.walk(s.x,s.z,B.x,B.z):
		_go(s,B.x,B.z,v)
	elif w.walk(s.x,s.z,A.x,A.z):
		_go(s,A.x,A.z,v)
	else:
		_go(s,w.nodes[a].x,w.nodes[a].z,v)
	return false
func _melee(s:Sol,f,d:float)->void:
	s.want=atan2(f.x-s.x,f.z-s.z)
	s.charge=true
	s.rush=d<4.5
	if d>1.75:
		_trek(s,f.x,f.z,2.4 if s.team!=atk else 2.8)
		return
	# messo alle strette, raramente sceglie di morire portandosi dietro chi ha davanti
	if s.team==1 and not s.rolled and s.nade>0:
		s.rolled=true
		if randf()<(.10 if s.hp<100 else .035):
			s.sui=2.3
			snd.play("yell",s.pos()+Vector3(0,1.5,0),1.2,.9,12)
			if f is Player:
				ui.sub("Ha tirato la sicura! Allontanati!",true)
			return
	s.tsp=0
	if s.cd<0 and s.stT<=0:
		s.cd=rnd(1,1.9)
		s.stT=.62
		s.sv=f
		if randf()<.6:
			snd.play("yell",Vector3(s.x,s.y+1.5,s.z),.8,1,9)
func _face(s:Sol,f)->void:
	s.want=atan2(f.x-s.x,f.z-s.z)
func _aimh(f)->float:
	return f.y+(((.3 if f.prone>.5 else (.75 if f.crouch>.5 else 1.15))) if f is Player else (.72 if f.crouch else 1.15))
func _flame_ai(s:Sol,dt:float)->bool:
	if not s.fl or s.fuel<=0 or not s.st in ["adv","storm","hold"]:
		return false
	s.fp-=dt
	var F:=_foe(s)
	var f=F[0]
	var d:float=F[1]
	var X:=0.0
	var Y:=0.0
	var Z:=0.0
	if f!=null and d<16:
		X=f.x
		Z=f.z
		Y=f.y+1
	elif s.team==atk and s.st=="adv" and todo(s)<15:
		X=s.x+sin(t*1.3+s.seed*9)*3
		Z=w.tc(X,tgt)
		Y=w.h(X,Z)+1.2
	else:
		return false
	var D:=Vector2(X-s.x,Z-s.z).length()
	if D<2.2:
		return false
	if s.fj<=0 and s.fp>=0:
		return false
	if s.fj<=0:
		var ux:=(X-s.x)/D
		var uz:=(Z-s.z)/D
		if f!=null and (t-s.vt>.5 or not w.los(Vector3(s.x,s.y+1.35,s.z),Vector3(X,Y+.1,Z))):
			return false
		# mai contro la parete che ha davanti
		var lib:=w.ground_ray(Vector3(s.x,s.y+1.25,s.z),Vector3(X-s.x,Y-s.y-1.15,Z-s.z).normalized(),4.0)
		if lib>0 and lib<3.4 and D>lib+.8:
			return false
		for q in sol:
			if q!=s and q.team==s.team:
				var k:=(q.x-s.x)*ux+(q.z-s.z)*uz
				if k>.4 and k<D+3 and absf((q.x-s.x)*uz-(q.z-s.z)*ux)<1.1+k*.06:
					s.fp=.5
					return false
		s.fj=rnd(.9,2.1)
	s.fj-=dt
	if s.fj<=0:
		s.fp=rnd(.7,1.8)
	s.fuel-=dt
	s.want=atan2(X-s.x,Z-s.z)+sin(t*5)*.05
	s.tsp=0
	s.aim=false
	s.charge=true
	if absf(ang(s.want-s.yaw))<.35 and s.b.gun:
		var el:=atan2(Y-s.y-1.15,D)+D*.0085
		var dd:=Vector3(sin(s.yaw)*cos(el),sin(el),cos(s.yaw)*cos(el))
		fire_.jet(s.b.gun.global_position+dd*.9+Vector3(0,.1,0),dd,s,dt)
		if fmod(t,.5)<dt:
			snd.play("smg",s.pos(),.0001)
	return true
func _think(s:Sol,dt:float)->void:
	s.tsp=0
	s.crouch=false
	s.aim=false
	s.charge=false
	s.rush=false
	if s.gu>0 or s.stT>0 or s.thr>0:
		return
	if s.via!=null:
		s.viaT-=dt
		if s.viaT<=0 or s.st in ["resa","pris","climb"] or _go(s,s.via.x,s.via.z,2.0): s.via=null
		else: return
	if um.resa(s,dt) or um.nurse(s,dt) or um.fuga(s,dt) or um.gin(s,dt) or _via_fuoco(s) or um.busy(s,dt) or um.post(s,dt) or um.judge(s,dt) or um.charge(s,dt):
		return
	if s.st=="evac":
		fer.evac(s,dt)
		return
	var T:=t
	var L:=s.ln
	if s.mg==null and (t>zero-2 or s.med and pl.dy!=null) and (s.med or s.st=="storm" or s.st=="hold"):
		var F0:=_foe(s)
		if s.med and fer.medic_ai(s,dt,F0[1]):
			return
		if fer.execute(s,dt,F0[1]):
			return
	if s.mg!=null:
		var m:Dictionary=s.mg
		var F:=_foe(s)
		var h:=Vector2(s.x-m.x,s.z-m.z).length()
		if F[1]<3.5:
			_melee(s,F[0],F[1])
		elif h>.22:
			_trek(s,m.x,m.z,3.0 if h>2 else 1.4)
		else:
			s.want=m.yaw
		if h<=.4 and F[1]>=3.5:
			_run_mg(m,s,dt)
		return
	if s.cn!=null:
		gn.crew(s,dt)
		return
	if _anti_tank(s,dt):
		return
	if _flame_ai(s,dt):
		return
	if s.team==atk:
		if s.st=="hold":
			s.st="wait"
		if s.st=="out":
			s.crouch=true
			if T>zero+s.wait:
				s.st="adv"
		elif s.st=="wait" and s.cmd:
			# il comandante resta al telefono, nella linea di partenza
			if Vector2(s.x-s.lad[0],s.z-s.lad[1]).length()>1.6:
				_trek(s,s.lad[0],s.lad[1]+1.0*sg,1.8)
			else:
				s.want=PI if sg>0 else 0.0
				s.crouch=t<zero
				s.up=1.0
		elif s.st=="wait":
			if s.away:
				_trek(s,s.lad[0],s.lad[1]+1.0*sg,4.4 if s.has_meta("rit") and out(s) else 1.9 if Vector2(s.x-s.lad[0],s.z-s.lad[1]).length()>8 else 1.8)
			if T>zero and T>zero+s.wait:
				s.st="lad"
		elif s.st=="lad":
			var lx:float=s.lad[0]
			var lz:float=s.lad[1]
			var q:=sol.any(func(o):return o!=s and o.st=="climb" and o.lad==s.lad)
			var ok:=_trek(s,lx,lz+(.9 if q else .05)*sg,2.5)
			s.ht+=dt
			# se la strada e' ostruita sale dal punto in cui si trova
			if s.ht>9 and not q:
				ok=true
			if not q and (ok or Vector2(s.x-lx,s.z-lz).length()<.42):
				s.ht=0
				s.st="climb"
				s.ct=0
				s.y0=s.y
				s.z0=s.z
		elif s.st=="adv":
			um.assault(s,dt)
		elif s.st=="storm":
			var F:=_foe(s)
			var f=F[0]
			var d:float=F[1]
			if f!=null and d<90:
				if d<2.6:
					_melee(s,f,d)
				elif d<16 and s.cd<.4 and w.los(Vector3(s.x,s.y+1.4,s.z),Vector3(f.x,f.y+1.2,f.z)):
					_face(s,f)
					s.aim=true
					if s.cd<0:
						s.cd=rnd(1.4,2.6)
						shoot(s,Vector3(f.x,_aimh(f),f.z),.03)
				elif s.nade>0 and d>6 and d<16 and not divisi(s,f) and randf()<dt*.16 and not sol.any(func(q):return q.team==s.team and Vector2(q.x-f.x,q.z-f.z).length()<4) and (s.team==1 or Vector2(pl.x-f.x,pl.z-f.z).length()>6):
					s.nade-=1
					s.rel=false
					s.tg=Vector2(s.vx,s.vz)
					s.thr=.01
					_face(s,f)
				else:
					s.crouch=true
					s.psd-=dt
					if s.psd<0:
						s.psd=rnd(2.4,5.5)
						s.psu=rnd(.7,2.0)
					if s.psu>0:
						s.psu-=dt
						s.aim=true
					else:
						_trek(s,f.x,f.z,1.05)
			else: cerca(s,1.5)
	else:
		var F:=_foe(s)
		var f=F[0]
		var d:float=F[1]
		s.fb-=dt
		if L==tgt and sup()!=0 and s.fb<0 and s.gar==null:
			s.fb=1.2
			var a:=0
			var e:=0
			for q in sol:
				if absf(q.x-s.x)<26:
					a+=int(q.team==atk and q.st=="storm")
					e+=int(q.team!=atk and q.ln==tgt)
			if a>=3 and a>e and randf()<.6:
				s.ln=sup()
				for i in 30:
					s.slot=clampf(s.x+rnd(-22,22),-60,60)
					if not w.steep(s.slot,sup(),.6) and not sol.any(func(q):return q!=s and q.ln==s.ln and absf(q.slot-s.slot)<1.5):
						break
		if f!=null and d<3:
			_melee(s,f,d)
		elif s.gar!=null:
			var eye:=Vector3(s.x,s.y+1.45,s.z)
			if f!=null and d<22 and w.los(eye,Vector3(f.x,_aimh(f),f.z)):
				_face(s,f)
				s.aim=true
				if s.cd<0:
					s.cd=rnd(1.5,2.9)
					shoot(s,Vector3(f.x,_aimh(f),f.z),.034)
			elif f!=null and s.nade>0 and d>5 and d<15 and s.supp<1 and not divisi(s,f) and randf()<dt*.09:
				s.nade-=1
				s.rel=false
				s.tg=Vector2(f.x,f.z)
				s.thr=.01
				_face(s,f)
			elif f!=null and T>s.gar.t:
				_trek(s,f.x,f.z,1.8)
			elif left<=4 or T>s.gar.t:
				cerca(s,1.3)
			elif Vector2(s.x-s.gar.x,s.z-s.gar.z).length()>.7:
				_trek(s,s.gar.x,s.gar.z,1.3)
			else:
				s.crouch=true
				if s.gar.has("yaw"):
					s.want=s.gar.yaw
				if f!=null and d<30:
					var a:=w.node(s.x,s.z)
					var b:=w.node(f.x,f.z)
					if a>=0 and b>=0:
						var n:=w.step_to(a,b)
						if n>=0 and n!=a:
							var n2:=w.step_to(n,b)
							var q:=w.nodes[n if n2<0 else n2]
							s.want=atan2(q.x-s.x,q.z-s.z)
							s.aim=d<14
		elif f!=null and d<13 and (f.z-w.tc(f.x,L))*sg<7:
			_face(s,f)
			s.aim=w.los(Vector3(s.x,s.y+1.4,s.z),Vector3(f.x,f.y+1.2,f.z))
			if not s.aim:
				_trek(s,f.x,f.z,2)
			elif s.cd<0:
				s.cd=rnd(1.6,3)
				shoot(s,Vector3(f.x,_aimh(f),f.z),.045)
		else:
			var X:=s.slot
			var sz:=w.tc(X,L)+.86*sg
			var h:=Vector2(s.x-X,s.z-sz).length()
			if h>.35:
				_trek(s,X,sz,3.0 if h>3 else 1.6)
				return
			s.want=s.ty
			if T<zero+s.seed*7 or s.supp>.3:
				s.crouch=true
				s.up=0
				return
			s.up-=dt
			if s.up<-s.hd:
				s.up=rnd(4,11)
				s.hd=rnd(1,3.2)
			if s.up<0:
				s.crouch=true
				return
			s.aim=true
			s.th-=dt
			if s.th<0:
				s.th=.6
				s.tq=_target(s)
			var q=s.tq
			if q!=null and is_instance_valid(q) and (q is Player or q.hp>0):
				s.ty=atan2(q.x-s.x,q.z-s.z)
				var dd:=Vector2(q.x-s.x,q.z-s.z).length()
				if s.cd<0:
					s.cd=rnd(3.4,6.8)
					if dd>13 and dd<24 and s.nade>0 and randf()<.35:
						s.nade-=1
						s.rel=false
						s.tg=Vector2(q.x,q.z)
						s.thr=.01
					else:
						# chi corre e' difficile da prendere, chi sta fermo allo scoperto no
						shoot(s,Vector3(q.x,_aimh(q),q.z),.0182*(1.0+(.12*q.vel.length() if q is Player else .34*q.sp))*tired()*((1.0 if q is Player else 1.3) if s.team==1 else 1.4))
						s.tq=null
# fante davanti a un carro nemico: bombe a mano sotto la pancia, oppure via dalla sua strada
# via dai depositi in fiamme: stanno per saltare
func _via_fuoco(s:Sol)->bool:
	for q in w.inter:
		if q.has("smk") and s.st!="climb":
			var d:=Vector2(s.x-q.x,s.z-q.z)
			if d.length()<9.0:
				if not s.has_meta("vf"):
					var bd:=1e9
					for n in w.nodes:
						var l:=Vector2(n.x-q.x,n.z-q.z).length()
						if l>13 and l<22:
							var e:=Vector2(n.x-s.x,n.z-s.z).length()
							if e<bd: bd=e;s.set_meta("vf",Vector2(n.x,n.z))
				if s.has_meta("vf"):
					var V:Vector2=s.get_meta("vf")
					s.rush=true
					_trek(s,V.x,V.y,4.6)
					return true
	if s.has_meta("vf"): s.remove_meta("vf")
	return false
func _anti_tank(s:Sol,dt:float)->bool:
	for k in tanks:
		if k.team==s.team or k.dead:
			continue
		var dx:=s.x-k.x
		var dz:=s.z-k.z
		var d:=sqrt(dx*dx+dz*dz)
		if d>17:
			continue
		if s.nade>0 and d>5.5 and randf()<dt*.22 and not s.med:
			s.nade-=1
			s.rel=false
			s.tg=Vector2(k.x,k.z)
			s.thr=.01
			s.want=atan2(-dx,-dz)
			return true
		if d<7.5 and absf(k.v)>.25 and w.in_trench(s.x,s.z)==0 and s.st!="climb":
			var a:=dx*cos(k.yaw)-dz*sin(k.yaw)
			var sd:=signf(a) if a!=0 else 1.0
			_go(s,s.x+cos(k.yaw)*sd*3,s.z-sin(k.yaw)*sd*3,4.2)
			return true
	return false
func _target(s)->Variant:
	var c:=[]
	for q in sol:
		if q.team==atk and q.st!="wait" and q.st!="lad" and not q.st in OUTS and out(q):
			c.append([Vector2(q.x-s.x,q.z-s.z).length()*rnd(.6,1.5),q])
	if atk==0 and pl.alive and not pl.seat is Tank and (out(pl) or pl.mg!=null or pl.seat!=null) and not (pl.prone>.7 and randf()<.6):
		c.append([Vector2(pl.x-s.x,pl.z-s.z).length()*rnd(.6,1.5),pl])
	c.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(4,c.size()):
		var q=c[i][1]
		var eye:=Vector3(s.x,s.y+1.55,s.z)
		if s.mg!=null:
			var m:Dictionary=s.mg
			if absf(ang(atan2(q.x-m.gx,q.z-m.gz)-m.dir))>(.62 if m.bk and not m.flip else .95):
				continue
			if m.bk and not m.flip:
				eye=Vector3(m.gx,m.y+.03,m.gz+cos(m.dir)*1.5)
		elif (q.z-s.z)*sg<-3.0: continue
		if w.los(eye,Vector3(q.x,_aimh(q)+.15,q.z)):
			visto(s,q)
			return q
	return null
func _target_a(m:Dictionary)->Variant:
	var c:=[]
	for q in sol:
		if q.team!=atk and (q.up>0 or q.mg!=null) and q.down<=0 and not q.st in OUTS:
			c.append([Vector2(q.x-m.gx,q.z-m.gz).length()*rnd(.6,1.6),q])
	c.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(5,c.size()):
		var q=c[i][1]
		var dx:float=q.x-m.gx
		var dz:float=q.z-m.gz
		var L:=sqrt(dx*dx+dz*dz)
		if absf(ang(atan2(dx,dz)-m.dir))>.95 or not w.los(Vector3(m.gx,m.y+.05,m.gz),Vector3(q.x,q.y+1.5,q.z)):
			continue
		var safe:=func(x:float,z:float)->bool:
			var k:float=((x-m.gx)*dx+(z-m.gz)*dz)/L
			return k<0 or k>L or absf((x-m.gx)*dz-(z-m.gz)*dx)/L>1.2+k*.03
		if sol.all(func(f):return f.team!=atk or not f.st in ["adv","storm","out"] or safe.call(f.x,f.z)) and (atk==1 or not out(pl) or safe.call(pl.x,pl.z)):
			return q
	return null
func _run_mg(m:Dictionary,s:Sol,dt:float)->void:
	m.heat=maxf(0,m.heat-dt*.05)
	if t<zero+3.5 and s.team!=atk or s.supp>1.2:
		return
	m.t-=dt
	while m.t<0:
		if m.b>0:
			m.b-=1
			m.t+=.125
			var e=m.q
			if e==null or not (e is Player or e.hp>0):
				m.b=0
				break
			var ty:float=e.y+((.25 if pl.prone>.5 else (.8 if pl.crouch>.5 else 1.05)) if e is Player else (1.0 if m.team==1 else 1.45))
			var dx:float=e.x-m.gx
			var dz:float=e.z-m.gz
			m.yaw=atan2(dx,dz)+sin(t*2.3+m.x)*.035*(1.0 if s.team!=atk else .4)
			m.pit=atan2(ty-m.y,sqrt(dx*dx+dz*dz))
			if m.has("er"):
				m.er*=.90
				m.yaw+=m.er.x
				m.pit+=m.er.y
			aim_mg(m)
			burst(m,s,m.yaw,m.pit,(.022 if m.q is Player else .022)*(1.0+(.08*m.q.vel.length() if m.q is Player else m.q.sp*(.50+22.0/maxf(10.0,Vector2(m.q.x-m.gx,m.q.z-m.gz).length()))))*tired())
		else:
			m.q=_target(s) if s.team!=atk else _target_a(m)
			m.b=int(rnd(10,26)) if m.q!=null else 0
			m.er=Vector2(rnd(-1,1),rnd(-.35,.6))*(.050 if m.q is Player else .018)
			m.t=(rnd(.7,2.4) if m.q is Player else rnd(1.4,3.8)) if m.q!=null else .6

# --- fasi della battaglia: chi attacca (atk), da quale linea (own) e quale linea e' contesa (tgt)
# le linee sono 1 e 2 per i tuoi, -1, -2 e -3 per il nemico; sg vale 1 se l'attacco va verso il nord della mappa
var atk:=0
var own:=1
var tgt:=-1
var sg:=1.0
var stage:="att"
var camp:=false
var rov:=false # si gioca dalla parte di chi, quel giorno, fu attaccato
var grip:=1.0
var wave:=0
var waves:Array=[]
var wavet:=0.0
var endt:=0.0
var aq:=0 # attaccanti ancora da far uscire
var aqt:=0.0
var lostg:=false
var spe=null # batteria che il comandante puo' guardare
var bomb:Array=[] # ricoveri minati dal giocatore
func sup()->int:
	# linea di riserva di chi difende la linea contesa
	if stage=="def":
		if tgt==1: return 2
		if tgt==2: return 3 if w.ln.has(3) else 0
		return -1 if tgt==-2 else 0
	return -2 if tgt==-1 else 0
# ultima linea nemica, linea da tenere contro il contrattacco e punto da cui il nemico ritorna
func last()->int: return -3 if w.ln.has(-3) else -2
func keep()->int: return last()+1
func rear()->int: return -3 if w.ln.has(-3) else -4
# dove non c'e' una terza linea il contrattacco parte dal terreno dietro la seconda, fin quasi al bordo del campo
func _rear()->void:
	if w.ln.has(-3) or w.ln.has(-4): return
	for d in [w.ln,w.tr,w.fl]:
		var a:PackedFloat32Array=d[-2].duplicate()
		if not is_same(d,w.fl):
			for i in a.size(): a[i]=maxf(-193.0,a[i]-44.0)
		d[-4]=a
func todo(s)->float: # metri che mancano a un attaccante per arrivare alla linea contesa
	return (s.z-w.tc(s.x,tgt))*sg
func out(q)->bool: # e' uscito dalla linea di partenza
	return (w.tc(q.x,own)-q.z)*sg>1.5
func zmin(x:float)->float:
	return w.line(x,-3)-42 if w.ln.has(-3) else maxf(-198.0,minf(w.line(x,-1)-58,w.line(x,-4)-5))
func home()->int:
	# si rientra dalla trincea da cui e' partito l'attacco, o da quella subito dietro la linea che si difende
	# in difesa si rientra direttamente nella trincea da tenere
	return own if stage=="att" else tgt
func count(tm:int)->int:
	var n:=0
	for s in sol:
		n+=int(s.team==tm and s.hp>0 and not s.st in OUTS and not s.has_meta("inf") and not (tm==1 and s.has_meta("hq") and tgt!=last()))
	return n
func _slot(s:Sol,k:int)->void:
	s.ln=k
	for i in 40:
		s.slot=clampf(s.x+rnd(-14-i,14+i),-60,60)
		if not w.steep(s.slot,k,.6) and not sol.any(func(q):return q!=s and q.ln==k and q.st=="hold" and absf(q.slot-s.slot)<1.5):
			break
func _begin(kind:String,a:int,o:int,tg:int,prep:float)->void:
	stage=kind
	atk=a
	own=o
	tgt=tg
	sg=1.0 if a==0 else -1.0
	zero=t+prep
	breach=false
	brt=0
	wh=0
	left=99
	grip=1.0
	wave=0
	endt=0
	rt=6
	rd=8
	art.reset()
	gas.plan()
	_build_marks.call_deferred()
	for m in mgs:
		if m.gun!=null:
			m.gun.mg=null
			m.gun=null
	for c in gn.cans:
		gn.lost(c)
	cm.refill()
	_spawn_tanks.call_deferred()
	var n:=0
	for s in sol:
		if s.st in OUTS:
			continue
		for k in ["job","rit"]: if s.has_meta(k): s.remove_meta(k)
		s.gar=null
		s.cov=0
		s.ex=null
		s.pat=null
		s.ht=0
		s.hole=null
		s.yell=false
		s.tq=null
		s.up=0
		s.wp=null
		s.supp=0
		if s.st=="climb":
			s.y=w.h(s.x,s.z)
		if s.team==atk:
			_start(s,rnd(0,5))
		else:
			s.st="hold"
			s.ty=0.0 if sg>0 else PI
			n+=1
			# quelli in piu' restano di riserva sulla linea dietro
			_slot(s,sup() if sup()!=0 and (n>int(Q.def) or randf()<.2) else tgt)
# manda un uomo alla linea di partenza e lo prepara a uscire
func _start(s:Sol,wt:float)->void:
	s.st="wait"
	s.away=true
	s.run=true
	s.wait=wt
	var x:=clampf(s.x+rnd(-8,8),-62,62)
	for i in 40:
		if not w.steep(x,own,.6) and not w.bunk.any(func(b):return absf(b-x)<2.6):
			break
		x+=.4
	s.lad=[x,w.tc(x,own)-sg*.72]
	s.lane=clampf(x+rnd(-9,9),-70,70)
	if own==1 and atk==0:
		var bd:=1e9
		for l in w.ladders:
			var d:float=absf(l[0]-x)+randf()*5
			if d<bd:
				bd=d
				s.lad=l
# segni lungo la trincea da prendere e lungo la propria, visibili anche attraverso il terreno
func _build_marks()->void:
	if marks:
		marks.queue_free()
	marks=Node3D.new()
	marks.visible=false
	add_child(marks)
	for e in [[tgt if stage=="att" else own,Color(.95,.18,.12),"Trincea nemica"],[home(),Color(.45,.78,1.0),"La tua trincea" if stage=="att" else "La trincea da tenere"]]:
		var k:int=e[0]
		if not w.ln.has(k):
			continue
		var m:=StandardMaterial3D.new()
		m.albedo_color=e[1]
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.no_depth_test=true
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		m.render_priority=2
		var q:=QuadMesh.new()
		q.size=Vector2(.5,3.0)
		var tf:Array[Transform3D]=[]
		for i in 24:
			var x:float=-92.0+i*8.0
			var z:float=w.tc(x,k)
			tf.append(Transform3D(Basis(),Vector3(x,w.h(x,z)+2.4,z)))
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.mesh=q
		mm.instance_count=tf.size()
		for i in tf.size():
			mm.set_instance_transform(i,tf[i])
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=mm
		mi.material_override=m
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb=AABB(Vector3(-100,-40,-200),Vector3(200,90,400))
		marks.add_child(mi)
		for i in 5:
			var x:float=-72.0+i*36.0
			var z:float=w.tc(x,k)
			var l:=Label3D.new()
			l.text=e[2]
			l.font_size=34
			l.pixel_size=.0012
			l.modulate=e[1]
			l.outline_size=10
			l.outline_modulate=Color(0,0,0,.85)
			l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
			l.no_depth_test=true
			l.fixed_size=true
			l.render_priority=3
			l.position=Vector3(x,w.h(x,z)+3.4,z)
			l.set_meta("k",k)
			l.set_meta("t",e[2])
			marks.add_child(l)
	for q in w.hq+[{"tm":0,"mira":true,"peri":Vector3.ZERO}]:
		if q.tm!=0: continue
		var l:=Label3D.new()
		l.font_size=36
		l.pixel_size=.0012
		l.modulate=Color(1.0,.82,.38)
		l.outline_size=10
		l.outline_modulate=Color(0,0,0,.85)
		l.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test=true
		l.fixed_size=true
		l.render_priority=4
		l.position=Vector3(q.peri.x,w.h(q.peri.x,q.peri.z)+3.0,q.peri.z)
		if q.has("mira"):
			l.set_meta("mira",true)
			l.modulate=Color(1.0,.45,.28)
			l.visible=false
		else: l.set_meta("hq",q)
		marks.add_child(l)
# aggiorna le distanze quando si tiene premuto il tasto
func marks_show(on:bool)->void:
	if marks==null:
		return
	if on:
		var best:={}
		for c in marks.get_children():
			if c is Label3D and c.has_meta("hq"):
				# solo chi comanda sa dov'e' il posto di comando
				var q:Dictionary=c.get_meta("hq")
				c.visible=pl.cls=="comandante" and not q.r.get("gone",false)
				c.text="Il tuo rifugio, con il periscopio: %d m"%roundi(Vector2(q.peri.x-pl.x,q.peri.z-pl.z).length())
			elif c.has_meta("mira"):
				c.visible=pl.cls=="comandante" and cm.mira!=null
				if c.visible:
					c.position=Vector3(cm.mira.x,w.h(cm.mira.x,cm.mira.z)+3.2,cm.mira.z)
					c.text="Da battere: %s, %s — %d m"%[cm.mira.t,Cmd._grid(cm.mira.x,cm.mira.z),roundi(Vector2(cm.mira.x-pl.x,cm.mira.z-pl.z).length())]
			elif c is MultiMeshInstance3D: c.visible=pl.cls!="comandante"
			elif c is Label3D and pl.cls=="comandante": c.visible=false
			elif c is Label3D:
				var k:int=int(c.get_meta("k"))
				var dx:float=absf(c.position.x-pl.x)
				if not best.has(k) or dx<best[k][0]:
					best[k]=[dx,c]
				c.visible=false
		for k in best:
			var c:Label3D=best[k][1]
			var d:=roundi(absf(pl.z-w.tc(pl.x,k)))
			c.text="%s — %d m"%[c.get_meta("t"),d]
			c.visible=true
	marks.visible=on
# scorciatoie del menu sviluppatore
func dev_wipe()->void:
	for s in sol.duplicate():
		if s.team==1:
			kill(s,Vector3(rnd(-.4,.4),.2,rnd(-.4,.4)),0,0,1)
	res=0
func dev_jump()->void:
	var k:int=tgt if stage=="att" else own
	var x:float=clampf(pl.x,-60,60)
	pl.x=x
	pl.z=w.tc(x,k)+.3*sg
	pl.y=w.h(pl.x,pl.z)
	pl.vel=Vector2.ZERO
	pl.vy=0
	ui.sub("Sei nella trincea" if stage=="att" else "Sei sulla linea nemica")
func _foe_name()->String:
	return {"uk":"britannico","fr":"francese"}.get(sc.def.kit,"tedesco")
func _foes()->String:
	return {"uk":"britannici","fr":"francesi"}.get(sc.def.kit,"tedeschi")
# uomini gia' appostati nella linea da assalire, piu' una riserva nei ricoveri
func _man(k:float)->void:
	res=maxf(8,Q.def*.7)
	arrivo+=1
	var tg0:=tgt
	for i in maxi(0,int(Q.def*k)-maxi(0,count(1)-int(Q.def*.5))):
		_spawn_def(null,false,tgt)
		await get_tree().physics_frame
		if tgt!=tg0: break
	arrivo-=1
# trincea svuotata: si passa alla difesa
func _taken()->void:
	if tgt==last():
		_finish(true)
		return
	var n:=int(Q.att)
	waves=[int(n*.36),int(n*.43),int(n*.50)]
	if tgt>0:
		# una linea propria ripresa: il nemico ritenta da quella di prima
		waves=[int(n*.36),int(n*.46)]
		_begin("def",1,tgt-1 if tgt>1 else -1,tgt,46)
		ui.sub("La trincea è di nuovo vostra. I %s ci riproveranno."%_foes(),true)
		return
	_begin("def",1,rear(),keep(),52)
	ui.sub("Trincea presa. I %s torneranno a riprendersela."%_foes(),true)
	ui.hint("Rifornisciti nei depositi, gira le mitragliatrici catturate, copri %s."%("la seconda linea" if keep()==-2 else "la trincea conquistata"),12)
func _held()->void:
	if tgt==keep():
		_begin("att",0,keep(),last(),34)
		_man(.6)
		ui.sub("Contrattacco respinto. Si va avanti!",true)
		ui.hint("La terza linea è a cinquanta metri. Preparati a uscire." if last()==-3 else "Ripiegano nella seconda linea, qui dietro. Preparati a riprenderla.",10)
	elif tgt>1:
		_begin("att",0,tgt,tgt-1,34)
		_man(.6)
		ui.sub("Li avete fermati. Ora riprendete la linea perduta!",true)
		ui.hint("La trincea che vi hanno preso è qui davanti. Preparati a uscire.",10)
	elif rov:
		_begin("att",0,1,-1,40)
		_man(.7)
		ui.sub("L’attacco è spezzato. Ora tocca a voi!",true)
		ui.hint("Contrattacco: si esce al fischio verso la trincea dei %s."%_foes(),10)
	else:
		_begin("att",0,1,-1,34)
		_man(.7)
		ui.sub("Avete tenuto. Si riparte all’assalto.",true)
		ui.hint("Torna nella tua prima linea e attendi il fischio.",10)
func _fallen()->void:
	if tgt==keep():
		var n:=int(Q.att)
		# chi e' gia' dentro fa parte della prima ondata
		waves=[maxi(3,int(n*.55)-count(1)),int(n*.46),int(n*.56)]
		_begin("def",1,-1,1,48)
		_unflip()
		ui.sub("La trincea è perduta. Ripiegate!",true)
		ui.hint("Torna alla tua trincea di partenza prima che arrivino.",12)
		snd.play("whistle",null,.5)
	elif rov and tgt>0 and w.ln.has(tgt+1):
		var n:=int(Q.att)
		waves=[maxi(3,int(n*.40)-count(1)),int(n*.36),int(n*.42)]
		_begin("def",1,tgt,tgt+1,44)
		ui.sub("La linea è caduta. Ripiegate su quella dietro!",true)
		ui.hint("%s mostra la trincea da tenere: raggiungila per i camminamenti."%Keys.key("look"),12)
		snd.play("whistle",null,.5)
	else:
		_finish(false)
func _finish(win:bool)->void:
	over=1
	ot=0
	lostg=not win
	obj=["Trincea svuotata" if win else "La trincea è perduta",""]
	ui.sub("Non risponde più nessuno. La trincea è vostra." if win else "Non è rimasto nessuno a difenderla.",true)
# le mitragliatrici riprese dal nemico tornano al loro posto
func _unflip()->void:
	for m in mgs:
		if m.k0<0 and m.flip and m!=pl.mg and m!=pl.carry:
			m.flip=false
			m.k=m.k0
			m.bk=m.bk0 and w.blocks.any(func(q):return absf(q.x-m.x0)<.5 and q.k==m.k0)
			m.gx=m.x0
			m.team=1
			m.x=m.x0
			var z0:=w.tc(m.x,m.k)
			m.gz=z0+1.56
			m.z=z0+.80
			m.dir=0.0
			m.yaw=0.0
			m.pit=0.0
			var yy:=w.h(m.x,m.gz)-.06
			m.n.position=Vector3(m.x,yy,m.gz)
			m.n.rotation.y=PI
			m.y=yy+m.H
			aim_mg(m)
func _spawn_wave()->void:
	var x:=rnd(-52,52)
	# mai addosso al giocatore che si e' spinto oltre la linea
	for i in 12:
		if pl==null or Vector2(x-pl.x,w.tc(x,own)-pl.z).length()>26: break
		x=rnd(-60,60)
	var s:=_mk(1,x,w.tc(x,own)+rnd(-.3,.3),0)
	s.brave=randf()
	_start(s,maxf(0,t-zero)+rnd(.5,7))
	s.nade=2
	if fer.wm<fer.nmed():
		fer.wm+=1
		fer.medic(s)
	elif randf()<.12 and sol.filter(func(q):return q.team==1 and q.fl).size()<2:
		_flamer(s)
# attaccante vero: chi e' gia' uscito dalla sua trincea o sta per farlo. Comandanti, infermieri, serventi e chi resta
# di guarnigione non contano: tenevano aperta l'ondata senza che arrivasse piu' nessuno
func viene(s:Sol)->bool:
	if s.team!=atk or s.hp<=0 or s.st in OUTS or s.st=="fuga" or s.has_meta("hq") or s.has_meta("inf") or s.has_meta("rit"): return false
	if s.st in ["adv","storm","climb"] or out(s): return true
	if s.cmd or s.mg!=null or s.cn!=null or not s.st in ["wait","lad","out"]: return false
	var m:=zero+s.wait-t
	return m<14.0 and m>-24.0
# chi non ce l'ha fatta torna indietro: a vista ripiega davvero, lontano dagli occhi sparisce nella nebbia
func _ritirata()->void:
	for s in sol.duplicate():
		if s.team!=atk or s.hp<=0 or s.st in OUTS or s.has_meta("rit") or not out(s) and s.st!="climb": continue
		if s.down>0 or s.burn>0: continue
		if d_cam(s.pos())>70 and not cam.is_position_in_frustum(s.pos()+Vector3(0,1,0)):
			sol.erase(s)
			s.morto=true
			s.hp=-999
			if s.mg!=null: s.mg.gun=null
			if s.cn!=null: s.cn.gun=null
			s.b.queue_free()
			continue
		s.set_meta("rit",true)
		if s.mg!=null:
			s.mg.gun=null
			s.mg=null
		if s.cn!=null:
			s.cn.gun=null
			s.cn=null
		s.hole=null
		s.pat=null
		s.ex=null
		s.fl=false if s.fl and s.tank==null else s.fl
		_start(s,1e6)
# tenuta della trincea durante il contrattacco
func _defend(dt:float)->void:
	var name2:String={-2:"la seconda linea",-1:"la trincea conquistata",2:"la seconda linea",3:"la terza linea"}.get(tgt,"la tua trincea")
	if t<zero:
		var far:=absf(pl.z-w.tc(pl.x,tgt))
		obj=["Prepara la difesa",("Contrattacco" if tgt<0 or not rov else "Attacco")+" fra %d s"%ceili(zero-t)+(". Raggiungi %s, a %d m"%[name2,roundi(far)] if far>6 else "")]
		return
	var inv:=0
	var en:=0
	var dfd:=0.0
	for s in sol:
		if s.team==atk:
			if viene(s):
				en+=1
				if absf(todo(s))<9 and w.in_trench(s.x,s.z)>0 and s.st=="storm":
					inv+=1
		elif not s.st in OUTS and absf(s.z-w.tc(s.x,tgt))<7:
			dfd+=1
	if pl.alive and absf(pl.z-w.tc(pl.x,tgt))<9:
		dfd+=3
	var rate:=inv-.42*dfd if inv>0 else -.8
	if grip<=.02 and dfd>=1.0:
		# finche' c'e' chi resiste nella linea, si combatte fino all'ultimo
		rate=minf(rate,-.3)
	grip=clampf(grip-dt*clampf(rate*.0085*26.0/maxf(26.0,Q.att),-.03,.036),0,1)
	left=en+aq
	wavet-=dt
	if wave<waves.size() and (wave==0 or left<=3 or wavet<0):
		aq+=int(waves[wave])
		fer.wm=0
		wave+=1
		wavet=78
		snd.play("whistle",Vector3(rnd(-30,30),w.h(0,w.tc(0,own))+2,w.tc(0,own)),1.3,.86,40)
		snd.play("warcry",Vector3(rnd(-25,25),w.h(0,w.tc(0,own))+2,w.tc(0,own)),1.3,.92,42)
		ui.sub(["Arrivano!","Un’altra ondata!","Ultima ondata, tenete!"][mini(wave-1,2)],true)
	obj=["Respingi il contrattacco" if tgt==keep() else ("Difendi la tua trincea" if tgt<2 else "Difendi "+name2),"Ondata %d di %d, %d nemici all’attacco. Trincea tenuta al %d%%"%[wave,waves.size(),left,roundi(grip*100)]]
	if inv>0 and grip<.5 and randf()<dt*.12:
		ui.sub("Sono dentro! Ricacciateli!")
	if grip<=0 and (dfd<1.0 or inv>=3 and dfd<2.0):
		_fallen()
	elif wave>=waves.size() and aq==0 and left<=maxi(1,int(Q.att*.12)):
		endt+=dt
		if left<=0 or endt>9:
			_ritirata()
			# si riparte quando fuori non c'e' piu' nessuno; chi e' rimasto nella sua trincea la difendera'
			if endt>4 and not sol.any(func(s):return s.team==atk and s.hp>0 and out(s) and not s.st in OUTS and todo(s)<absf(w.tc(s.x,own)-w.tc(s.x,tgt))*.8) or endt>30:
				_held()
# granata dentro un ricovero: spegne una riserva nemica
func mine_dugout(d:Array)->void:
	bomb.append([d,2.0])
	snd.play("click",null,.6)
func _room_of(d:Array):
	for r in w.rooms: if r.has("zt") and is_equal_approx(r.x,d[0]) and is_equal_approx(r.zt,d[1]): return r
	return null
func _bombs(dt:float)->void:
	for b in bomb:
		b[1]-=dt
		if b[1]>0: continue
		var r=_room_of(b[0])
		if r==null or r.get("gone",false): continue
		boom(r.x+rnd(-.4,.4),r.z+rnd(-.3,.3),.5,pl,170.0,r.f+.4)
		var dr:=signf(r.z0-r.z2)
		var p:=Vector3(r.x,r.f0+.7,r.z0)
		# la vampa e il fumo escono dalla scala
		for i in 16: fx.add("smoke",p,Vector3(rnd(-.5,.5),rnd(.3,1.4),dr*rnd(1.5,5.0)),.25,rnd(1.0,2.4),rnd(1.5,4.0),fx.dust*.7,.85)
		for i in 10: fx.add("flame",p,Vector3(rnd(-.4,.4),rnd(0,.8),dr*rnd(2,5)),.15,.7,.25,Color(1.4,1.1,.8))
		pl.shake=maxf(pl.shake,.5)
		if randf()<.7: snd.play("scream",p,.9,.9,9)
	bomb=bomb.filter(func(b):return b[1]>0)
# un uomo senza scampo tiene la granata stretta al petto: raro, ma succede
func _suicide(s:Sol,dt:float)->bool:
	if s.sui>0:
		s.sui-=dt
		s.tsp=0
		s.crouch=true
		s.supp=3
		if randf()<dt*9:
			fx.add("smoke",s.pos()+Vector3(0,.9,0),Vector3(0,.8,0),.03,.3,.8,Color(.7,.7,.7),.4)
		if s.sui<=0:
			var p:=s.pos()
			kill(s,Vector3(0,3,0),0,_limb_mask(3)|SBody.GUTS,1,Vector3(0,60,0))
			_chunk(p+Vector3(0,1,0),6,Vector3(0,3,0))
			boom(p.x,p.z,.48,s,190,p.y)
		return true
	return false
