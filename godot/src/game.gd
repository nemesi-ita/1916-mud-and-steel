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
	w=World.new()
	add_child(w)
	w.load_world(scn,Q)
	sc=w.sc
	gsc=sc
	env=Env.make(self,sc.look,qi,sc.id)
	Env.cinema(env,Q.get("cin",false))
	if qi>1:
		mist=Env.mist(self,sc.look,env.grade,w.hmap)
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
	lamp.light_color=Color(1,.62,.30)
	lamp.omni_range=7.5
	lamp.shadow_enabled=qi>1
	lamp.visible=false
	add_child(lamp)
	for m in World.model_mesh("goreskel"):
		gibmesh[gibmesh.size()]=m
	for k in w.mgx:
		for x in w.mgx[k]:
			_add_mg(k,x)
	var def:int=Q.def
	for i in def:
		var em:=mgs.filter(func(m):return m.team==1 and m.k!=-3)
		_spawn_def(em[i] if i<mini(3,em.size()) else null,true,-2 if i>=def*.72 else -1)
	for m in mgs:
		if m.team==0:
			var a:=_mk(0,m.x,m.z,PI)
			if a:
				a.st="mg"
				m.gun=a
				a.mg=m
				a.brave=1
		break
	for i in Q.att:
		var a0:=_spawn_att(true)
	fer.refill(true)
	for i in int(sc.ground.get("dead",6)*Q.dead):
		_old_body()
	for p in w.wards:
		_patient(p,0 if p.z>0 else 1)
	for e in w.racks:
		_rack(e[0],e[1],e[2])
	pl=Player.new()
	add_child(pl)
	pl.setup(self,cls,arm)
	art=Art.new(self)
	gn=Guns.new(self)
	gn.place()
	_spawn_tanks()
	cm=Cmd.new(self)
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
	var gz:=z0+d*1.42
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
		var m:Node3D=load("res://models/vickers.glb").instantiate()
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
	mgs.append({"k":k,"team":team,"type":type,"x":x,"z":z0+d*.66,"gz":gz,"y":y+H,"n":n,"arm":arm,"dir":PI if d<0 else 0.0,"gun":null,"t":0.0,"b":0,"q":null,"yaw":PI if d<0 else 0.0,"pit":0.0,"cap":24 if type=="hotchkiss" else 250,"ammo":24 if type=="hotchkiss" else 250,"belts":14 if type=="hotchkiss" else 4,"heat":0.0,"jam":0.0,"rl":0.0,"rl0":1.0,"flip":false,"H":H,"x0":x,"bk":k in [-1,-3]})
func aim_mg(m:Dictionary)->void:
	m.arm.rotation=Vector3(m.pit,ang(m.yaw-m.dir),0)
func burst(m:Dictionary,s,yaw:float,pit:float,spr:float)->void:
	var d:=Vector3(sin(yaw)*cos(pit)+(randf()+randf()-1)*spr,sin(pit)+(randf()+randf()-1)*spr*.8,cos(yaw)*cos(pit)+(randf()+randf()-1)*spr).normalized()
	var o:=Vector3(m.x,m.y+.03,m.gz)+d*(1.5 if m.bk and not m.flip else .86)
	fx.muzzle(o,d,1.25,s==pl)
	snd.play(Snd.GUN.get(m.type,"vic"),o,.80,1.0,25)
	fire(o,d,s,0,1.15)
	if s==pl or randf()<.3:
		_casing(o-d*.75,m.yaw)
func _casing(p:Vector3,yaw:float,k:=1.0)->void:
	fx.casing(p,Vector3(-cos(yaw)*rnd(1,2),rnd(1.0,1.9),sin(yaw)*rnd(1,2)),k)
# --- creazione
func _mk(team:int,x:float,z:float,yaw:float)->Sol:
	var k:Dictionary=sc.def if team else sc.att
	var s:=Sol.new()
	s.team=team
	s.x=x
	s.z=z
	s.y=w.h(x,z)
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
	var e:Array=({"chauchat":[.0070,-.0175],"lebel":[.0064,.0062]}).get(n,[])
	if e.is_empty():
		return s
	var o:=Node3D.new()
	s.position=Vector3(e[0],0,0)
	s.rotation=Vector3(0,e[1],0)
	o.add_child(s)
	return o
static var gsc:Dictionary={}
static func weapon_node(n:String)->Node3D:
	var o:=_weapon_raw(n)
	if not gsc.is_empty():
		Arms.skin(n,o,gsc)
		var c:=Arms.sling(n,o)
		if c:
			o.add_child(c)
	return o
static func _weapon_raw(n:String)->Node3D:
	if n=="lance":
		var m:=MeshInstance3D.new()
		m.mesh=SBody.M("lance")
		return m
	var s:Node3D=load("res://models/%s.glb"%("smle2" if n=="smle" else n)).instantiate()
	if n=="smle":
		var bb:Node3D=load("res://models/smle2b.glb").instantiate()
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
		var b:Node3D=load("res://models/bayonet.glb").instantiate()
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
	var sz:=w.tc(x,ln)+.66*sg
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
	for r in rag:
		if (not r.old or sh==pl) and not is_same(r,skip):
			var c:Vector3
			# posizione calcolata una volta per fotogramma: lo shrapnel lancia decine di raggi insieme
			if r.get("cf",-1)==fr:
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
	elif q is Sol:
		if not q.fl or q.hp<=0:
			return
		p=q.b.bone(SBody.CHEST).origin
		q.fl=false
		_strip_tank(q.b)
		q.b.st.w=.7
		var r=kill(q,Vector3(rnd(-2,2),4.5,rnd(-2,2)),0,SBody.GUTS|(_limb_mask(1) if randf()<.6 else 0),1,Vector3(0,60,0))
		if r:
			r.fl=false
			r.burn=rnd(14,24)
	else:
		if not q.get("fl",false):
			return
		q.fl=false
		p=q.b.bone(SBody.CHEST).origin
		_strip_tank(q.b)
		_wake(q)
		q.agony=0
		q.burn=rnd(14,24)
		q.b.st.w=.8
		q.b.maim((SBody.GUTS|(_limb_mask(1) if randf()<.6 else 0))&~int(q.b.hide))
		q.b.shove(SBody.CHEST,Vector3(rnd(-30,30),150,rnd(-30,30)))
	fx.gore(p,16,5)
	fire_.burst(p,own)
	for i in 26:
		fx.add("flame",p+FX.rv(.5),Vector3(rnd(-3,3),rnd(3,11),rnd(-3,3)),.5,rnd(1.6,3.4),rnd(.4,.9),Color(1.5,1.15,.8))
	for i in 9:
		fx.add("smoke",p+Vector3(0,rnd(.5,2),0),Vector3(rnd(-.6,.9),rnd(2,5),rnd(-.6,.6)),.8,rnd(3,5.5),rnd(5,10),Color(.035,.032,.03),.8)
	snd.play("bma",p,1.0,1.15,22)
	boom.call_deferred(p.x,p.z,.46,own,60.0)
	if q is Player:
		pl.hurt(500,p,true)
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
	fx.blood(p,d,2.2 if bn==2 else 1.3)
	snd.play("flesh",p,.75,1,6)
	s.b.wound(_bone_of(bn),p,.10 if bn==2 else rnd(.09,.17))
	w.stain(p.x+d.x*1.2,p.z+d.z*1.2,rnd(.25,.6),0,.75,0,.5,atan2(d.x,d.z))
	_wall_blood(p,d)
	if dead:
		_wake(s)
		s.b.shove({2:SBody.HEAD,1:SBody.CHEST,0:SBody.HIPS}.get(bn,_bone_of(bn)),d*rnd(18,34)+Vector3(0,6,0))
		if bn>=3 and pw*rnd(.4,1.4)>1.3 and not (s.b.hide>>bn&1):
			var h:=fer.tear(s,bn,p,d,true)&((1<<20)-1)&~int(s.b.hide)
			s.b.maim(h)
			_spurt(s,_bone_of(bn),rnd(2,5))
		if s.agony>0 and not s.has("pl") and (bn==2 or randf()<.7):
			s.agony=0
			s.crawl=null
			snd.play("gurg",p,.7)
		return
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
func _short(s:Sol,a:float)->float:
	if a<=0 or s.has_meta("pl"): return a
	if s.burn>0: return minf(a,4.0)
	if a>14 and randf()<.5:
		if s.team==0 and pl.alive and pl.cls=="medico" and Vector2(pl.x-s.x,pl.z-s.z).length()<30: return 22.0
		for q in sol:
			if q.med and q.team==s.team and q!=s and Vector2(q.x-s.x,q.z-s.z).length()<13: return 15.0
	return minf(a,rnd(1.5,6.0))
func kill(s:Sol,v:Vector3,agony:=0.0,hid:=0,bn:=1,imp:=Vector3.ZERO):
	if s.hp<=-900:
		return null
	s.hp=-999
	var a0:=agony
	agony=_short(s,agony)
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
		drop_gun(s,v)
	w.need(s.x,s.z)
	for l in SBody.CHILD:
		if hid>>l&1 and l!=2 and not _parent_hidden(hid,l) and not burst:
			_gib(s.b,l,v)
	if hid>>13&1 or hid>>2&1:
		_helmet_off(s,v+Vector3(rnd(-1,1),rnd(2,5),rnd(-1,1)))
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
	rag.append(r)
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
	for q in rag:
		if not is_instance_valid(q.b):
			continue
		var c:Vector3=q.b.global_position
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
	for i in rag.size()-6:
		var d:float=rag[i].b.global_position.distance_to(cam.global_position)+(20 if rag[i].old else 0)
		# mai il giocatore ne chi un medico sta curando: resterebbe un soldato senza corpo
		if d>bd and not rag[i].has("pl") and not (rag[i].has("by") and rag[i].by!=null and rag[i].by.hp>0):
			bd=d
			bi=i
	if bi>=0:
		var r=rag[bi]
		spurts=spurts.filter(func(q):return not is_same(q.r,r))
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
		var bi:=0
		for i in deb.size()-20:
			if deb[i].sleeping:
				bi=i
				break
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
	m.albedo_texture=load("res://tex/flesh.png")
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
		if r<.18:
			e=World.model_mesh("brain")[0]
			mi.scale=Vector3.ONE*rnd(.5,.8)
		elif false:
			e=World.model_mesh("guts")[0]
			var m:=StandardMaterial3D.new()
			m.albedo_texture=load("res://tex/flesh.png")
			m.uv1_triplanar=true
			m.uv1_scale=Vector3.ONE*7
			m.albedo_color=Color(1,.72,.66)
			m.roughness=.16
			mi.material_override=m
			mi.scale=Vector3.ONE*rnd(.8,1.35)
		else:
			e=gibmesh[2+randi()%(gibmesh.size()-2)]
			mi.scale=Vector3.ONE*rnd(.7,1.0)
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
	rb.set_meta("gun",gt)
	rb.set_meta("mag",randi()%3)
	add_child(rb)
	rb.global_transform=tf
	g.reparent(rb,true)
	for q in g.find_children("*","GeometryInstance3D",true,false):
		q.visibility_range_end=55.0*Q.lod
	_deb(rb,Vector3(v.x*.8+rnd(-1,1),rnd(.6,2.2)+v.y*.4,v.z*.8+rnd(-1,1)),5)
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
func fling(p:Vector3,k:float)->void:
	for e in w.broken:
		var tf:Transform3D=e[1]
		var d:=tf.origin-p
		d.y=0
		var l:=maxf(d.length(),.3)
		var f:float=(5.5 if e[0]=="bag" else 10.0)*k/(.7+l*.55)
		var rb:=RigidBody3D.new()
		var mi:=MeshInstance3D.new()
		if not w.meshes.has(e[0]):
			continue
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
	r.erase("segc")
	r.erase("fly")
	r.b.lay(w,T)
	r.still=0
# il suolo gli e' mancato sotto: da vicino con la fisica, da lontano senza
func _drop(r)->void:
	if fx.near(r.b.bone(0).origin,SIMR):
		_wake(r)
	else:
		_lay(r,.5)
func _wake(r)->void:
	if not r.b.lay_.is_empty():
		r.b.lay_step(9)
	r.erase("segc")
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
	rb.global_position=Vector3(m.x,m.y+.3,m.gz)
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
	q.hp=q.get("hp",1.7)-k
	var c:=Vector3(q.x,q.y+.6,q.z)
	fx.impact(c+FX.rv(.4),Vector3.UP,1.0)
	if q.hp<=0:
		q.doom=true
		doom.append({"q":q,"t":rnd(2.6,3.8),"n":0.0})
		snd.play("cook",c,1.2,1,20)
		if d_cam(c)<45:
			ui.sub("Il deposito sta per saltare! Via!",true)
	elif q.hp<1.0 and not q.has("smk"):
		q.smk=true
		snd.play("hiss",c,.7,.8,9)
		if d_cam(c)<30:
			ui.sub("Le casse hanno preso fuoco")
func _depots(dt:float)->void:
	for q in w.inter:
		if q.t!="deposito" or not q.has("smk"):
			continue
		var c:=Vector3(q.x,q.y+.5,q.z)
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
	var d:=d_cam(c)
	if d<70:
		snd.play("mega",null,clampf(1.25-d/90,.5,1.0),1)
	else:
		snd.play("megam",c,1.2,1,80)
	boom(q.x,q.z,2.7)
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
func boom(x:float,z:float,p:=1.0,own=null,N:=-1.0)->void:
	var sh:=p>.5
	var y:=w.h(x,z)
	var wet:float=sc.ground.wet
	var r:=(1.55*p+.55)*(1+wet*.25)+rnd(-.15,.35)
	var c:=Vector3(x,y,z)
	if sh:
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
				if Vector2(s.x-x,s.z-z).length()<1.2+p*.7 and w.in_trench(s.x,s.z)>0:
					kill(s,Vector3(0,1,0),0,0,1)
			if pl.alive and Vector2(pl.x-x,pl.z-z).length()<2.6 and w.in_trench(pl.x,pl.z)>0:
				pl.dirt=1.1
				pl.y=maxf(pl.y,w.h(pl.x,pl.z))
			for m in mgs.duplicate():
				if not m.bk and Vector2(m.x-x,m.gz-z).length()<2.0+p*.6:
					_wreck_mg(m)
	else:
		w.stain(x,z,1.1,.7,0,.3)
		if w.in_trench(x,z)==0:
			w.crater(x,z,.62,.2)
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
			kill(s,v,0.0 if h&(1<<2|SBody.SKULL|SBody.GUTS) else (rnd(6,26) if randf()<.3 else 0.0),h,1,v*14)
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
				var r3=kill(s,v,0.0 if dead and randf()<.6 else rnd(14,75),h,1,v*8)
				if r3 and r3.agony>0 and randf()<.4:
					r3.cough=1.0
			else:
				s.hp-=45
				s.limp=true
				knock(s,v*.6+Vector3(0,1,0),rnd(1,3))
			snd.play("flesh",q,.8)
		else:
			s.supp=maxf(s.supp,clampf(26*p/(d+4),0,4)*(.4+.6*cv))
			if d<kr*2.6 and cv>.3:
				knock(s,v*.7+Vector3(0,1.6,0),rnd(1.2,3.6))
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
			var dd:=Vector2(q.x-x,q.z-z).length()
			if dd<2.2+p*2.0:
				_hurt_depot(q,(p if sh else .34)*clampf(1.35-dd/(2.6+p*2.0),.25,1.0))
	for r2 in rag:
		var q:Vector3=r2.b.bone(0).origin
		var d:=(q-c).length()
		if d<kr*1.8:
			_wake(r2)
			r2.agony=0
			r2.crawl=null
			var k:=7.5*p/(1+d*.8)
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
	for g in deb:
		var d:=g.global_position.distance_to(c)
		if d<kr*2.2:
			g.freeze=false
			g.sleeping=false
			var k:=9*p/(1+d)
			g.linear_velocity+=Vector3((g.position.x-x)*k*.5,k*rnd(.7,1.3),(g.position.z-z)*k*.5)
			g.angular_velocity=FX.rv(14)
	if pl.alive:
		var e:=pl.eye()
		var d:=e.distance_to(c)
		pl.shake=maxf(pl.shake,clampf(18*p/(d+3),0,1.7))
		var cv:=_cover(o,pl)
		if d<16*p:
			pl.shock=maxf(pl.shock,clampf(1.2-d/(14*p),0,1)*(.45+.55*cv))
			pl.dirt=minf(1.1,pl.dirt+clampf(1-d/(13*p),0,.8))
			snd.play("dirt",null,.5)
		if d<kr*(.5+.5*cv):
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
				if absf(m.x-x)<6 and absf(m.gz-z)<24:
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
	for i in 36:
		var u:=(D0+Vector3(rnd(-.3,.3),rnd(-.2,.2),rnd(-.3,.3))).normalized()
		var q=ray(s.p,u,70,self)
		if q==null:
			continue
		var p:Vector3=s.p+u*q.t
		if q.has("pl"):
			if randf()<.6 and not w.roofed(pl.x,pl.z):
				pl.hurt(50,s.p,true,q.rg,.7)
		elif q.has("s"):
			if not w.roofed(p.x,p.z) and not (q.s.team and t<zero+1.5):
				hit(q.s,q.bone,p,u,self,false,.75)
		elif q.has("g") and i%2==0:
			fx.impact(p,Vector3.UP)
func dud(s:Dictionary)->void:
	fx.impact(s.p,Vector3.UP,2.4)
	snd.play("thud",s.p,1.5,.6,16)
	w.stain(s.p.x,s.p.z,.7,.15,0,.6)
	if pl.alive and Vector2(pl.x-s.p.x,pl.z-s.p.z).length()<14:
		pl.shake=maxf(pl.shake,.5)
func flare(p:Vector3)->void:
	flares.append({"p":p,"v":Vector3(rnd(-2,2),34,rnd(2,6)),"t":0.0})
	snd.play("smg",p,.6,.5,14)
func toss(own,p:Vector3,v:Vector3,type:String,fuse:float)->void:
	var m:="stick_grenade" if type=="stick" else "f1"
	var n:Node3D=load("res://models/%s.glb"%m).instantiate()
	add_child(n)
	n.position=p
	nades.append({"n":n,"p":p,"v":v,"f":fuse,"own":own,"type":type,"r":FX.rv(12)})
func say(tx:String,p:Vector3,big:=false)->void:
	if p.distance_to(cam.global_position)<(60 if big else 16) and lastSay<t-1.6:
		lastSay=t
		ui.sub(tx)
func shoot(s:Sol,tp:Vector3,sig:float)->void:
	var o:=Vector3(s.x+sin(s.yaw)*.75,s.y+(1.0 if s.crouch else 1.46),s.z+cos(s.yaw)*.75)
	var d:=(tp-o).normalized()
	sig*=(1+s.acc_+(.8 if s.med else 0.0))*(1.3 if s.mask else 1.0)*(1+minf(1.5,s.gd*.6))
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
			ui.go()
	if wh==2 and t>Z+1.5:
		wh=3
		snd.play("warcry",Vector3(pl.x+rnd(-12,12),pl.y+2,w.tc(pl.x,own)),1.1,1,30)
		for i in 7:
			snd.play("yell",Vector3(pl.x+rnd(-20,20),pl.y+1.5,pl.z+rnd(-3,1)),1.0,1,14)
	art.update(dt)
	gas.update(dt)
	fire_.update(dt)
	_bombs(dt)
	_depots(dt)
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
			if m.team==atk or m.gun!=null or m==pl.mg or not m.k in [tgt,sup()] or absf(ang(m.dir-(0.0 if sg>0 else PI)))>.5 or atk==0 and res<=0:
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
	for s in sol.duplicate():
		if s.hp>0:
			_step(s,dt)
	_bodies(dt)
	_objective(dt)
	if over==1:
		ot+=dt
		if ot>9:
			over=2
			ui.end()
func _process(dt:float)->void:
	if get_tree().paused:
		return
	w.update(cam.global_position)
	fx.update(dt)
	_weather(dt)
	if mist:
		var c:=cam.global_position
		mist.position=Vector3(snappedf(c.x,.5),w.h(c.x,c.z)+1.0,snappedf(c.z,.5))
	Env.adapt(env,w.roofed(cam.global_position.x,cam.global_position.z) and cam.global_position.y<w.h(cam.global_position.x,cam.global_position.z)+2.2,dt)
	lt-=dt
	if lt<0:
		lt=.4
		var bd:=26.0
		lamp.visible=false
		for q in w.lamps:
			var d:=Vector2(q.x-pl.x,q.z-pl.z).length()
			if d<bd:
				bd=d
				lamp.visible=true
				lamp.position=q
	lamp.light_energy=2.2+.25*sin(t*11)+.2*sin(t*23.7)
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
	for n in nades.duplicate():
		n.f-=dt
		n.v.y-=9.8*dt
		var np:Vector3=n.p+n.v*dt
		if not w.blocks.is_empty() and w.box_ray(n.p,np)!=null:
			n.v=n.v.bounce(w.hitn)*.35
		else:
			n.p=np
		var h:=w.h(n.p.x,n.p.z)+.04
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
				if absf(n.v.y)>1:
					snd.play("thud",n.p,.4,1.5,4)
		n.n.position=n.p
		n.n.rotation+=n.r*dt
		if n.f<0:
			nades.erase(n)
			n.n.queue_free()
			boom(n.p.x,n.p.z,.48,n.own,70.0 if n.type=="stick" else 165.0)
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
	# crateri e frane: chi era appoggiato li' torna a muoversi, anche rottami e armi
	for q in w.moved:
		for r in rag:
			if is_instance_valid(r.b) and r.b.sim==null and Vector2(r.b.bone(0).origin.x-q.x,r.b.bone(0).origin.z-q.y).length()<q.z+1.0:
				r.chk=.1
				r.erase("try")
		for g in deb:
			if is_instance_valid(g) and Vector2(g.global_position.x-q.x,g.global_position.z-q.y).length()<q.z+.6:
				g.freeze=false
				g.sleeping=false
	w.moved.clear()
	for r in rag.duplicate():
		if not is_instance_valid(r.b):
			continue
		r.t+=dt
		r.b.lay_step(dt)
		# il suolo sotto di lui e' cambiato: ricade
		if r.has("chk"):
			r.chk-=dt
			if r.chk<0:
				r.erase("chk")
				if r.b.sim==null and not r.has("bed") and (not r.b.lies(w) or r.b.clearance(w).x<-.12):
					_drop(r)
		var b:SBody=r.b
		var c:=b.bone(0).origin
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
				if b.sim==null and r.agony>0 and not r.has("stable") and nsim<13 and fx.near(c,24):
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
				if r.agony<=0:
					b.face(.25,.35 if randf()<.6 else 1.0)
					if randf()<.3: snd.play("gurg",c,.6)
		if b.sim:
			b.unsink(w,dt)
			var hc:=c.y-w.hs(c.x,c.z)
			if r.t<3.0 and hc>.42 and r.has("dir"):
				r.still=0
				b.buckle(dt,r.dir)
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
	for g in deb:
		if g.has_meta("bl"):
			var k:float=g.get_meta("bl")
			if k>0:
				g.set_meta("bl",k-dt)
				if randf()<.35 and g.linear_velocity.length()>1.5:
					fx.add("drop",g.global_position,g.linear_velocity*.4+FX.rv(.6),.012,.005,.7,Color(.22,.008,.006))
					if randf()<.05:
						w.stain(g.global_position.x,g.global_position.z,rnd(.12,.35),0,.6)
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
	left=de+int(res)
	var h:=""
	if left>0:
		h="Resta 1 nemico" if left==1 else "Restano %d nemici"%left
		if left<=4 and me:
			var bd:=1e9
			var b:Sol=null
			for s in sol:
				if s.team and s.st!="evac":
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
func _garrison()->void:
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
			for a in [-1.4,1.4]:
				C.append([r.x+a,r.z-r.s*.2,2.0])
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
	for s in sol:
		if s.team and s.gar==null and s.mg==null and s.ln==sup():
			s.gar={"x":s.x,"z":s.z,"t":t+rnd(50,120)}
func _weather(dt:float)->void:
	var k:String=sc.get("weather","")
	var c:=cam.global_position
	if k!="":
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
	if not is_instance_valid(s.b) or s.b.is_queued_for_deletion():
		sol.erase(s)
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
		pl.hold_enemy(s,dt)
		return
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
	s.sp=lerpf(s.sp,s.tsp,minf(1,dt*5))
	if s.gu>0:
		s.gu-=dt
		s.sp=0
	if s.sp>.05 and s.st!="climb":
		var nx:=s.x+s.dx*s.sp*dt
		var nz:=s.z+s.dz*s.sp*dt
		var hh:=w.h(nx+s.dx*.25,nz+s.dz*.25)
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
			s.stuck+=dt
			var i:=w.node(s.x,s.z)
			if i>=0 and s.stuck<1.2:
				var n:=w.nodes[i]
				var l:=maxf(.01,Vector2(n.x-s.x,n.z-s.z).length())
				s.x+=(n.x-s.x)/l*dt*2.2
				s.z+=(n.z-s.z)/l*dt*2.2
			else:
				s.x=nx
				s.z=nz
				if s.stuck>1.6:
					s.stuck=0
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
		var gy:=w.h(s.x,s.z)
		s.vy=s.vy-9.8*dt if gy<s.y-.35 else 0.0
		s.y=maxf(gy,s.y+s.vy*dt) if s.vy!=0 else lerpf(s.y,gy,minf(1,dt*12))
	s.yaw+=ang(s.want-s.yaw)*minf(1,dt*7)
	b.position=Vector3(s.x,s.y,s.z)
	b.rotation.y=s.yaw
	_anim(s)
	# i lontani aggiornano l'animazione meno spesso
	s.skipf+=1
	var n:=1 if dcam<35 else (2 if dcam<70 else 4)
	s.spawnt+=dt
	if s.skipf>=n or s.blend.size()>0:
		b.ap.advance(s.spawnt)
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
	s.y=w.h(s.x,s.z)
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
	s.pose_=n
	if s.b.gun:
		s.b.gun.visible=s.mg==null or n!="mg"
# fendenti e lanci: istanti precisi
func _timed(s:Sol,dt:float)->void:
	if s.stT>0:
		s.stT-=dt
		if s.sv!=null and s.stT<.30:
			var f=s.sv
			s.sv=null
			var me:bool=f is Player
			var d:=Vector2(f.x-s.x,f.z-s.z).length()
			if d<2.2 and randf()<.72:
				if me:
					if f.alive and f.gr==null and f.mg==null and f.prone<.5 and f.mant<=0 and randf()<.55:
						f.grapple(s)
					elif f.alive and f.gr==null:
						f.hurt(rnd(45,80),Vector3(s.x,s.y,s.z))
				elif f.hp>0 and f.down<=0:
					var v:=Vector3(sin(s.yaw),0,cos(s.yaw))
					var p:Vector3=f.b.bone(SBody.SPINE).origin
					f.b.wound(SBody.CHEST,p-v*.12,.2)
					fx.blood(p,v*.4+Vector3(0,.1,0),1.8)
					snd.play("flesh",p,1,1,7)
					w.stain(f.x,f.z,.6,0,.8)
					kill(f,v*1.2,rnd(4,16) if randf()<.55 else 0.0,SBody.GUTS if randf()<.12 else 0,1,v*30)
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
func _foe(s:Sol)->Array:
	var b=null
	var bd:=1e9
	for q in sol:
		if q.team!=s.team and q.st!="evac":
			var d:=sqrt((q.x-s.x)*(q.x-s.x)+(q.z-s.z)*(q.z-s.z))*(3.0 if q.st=="wait" else (1.6 if q.med else 1.0))
			if d<bd:
				bd=d
				b=q
	if s.team==1 and pl.alive and not pl.seat is Tank:
		var d:=Vector2(pl.x-s.x,pl.z-s.z).length()*1.25
		if d<bd:
			bd=d
			b=pl
	return [b,bd]
func _go(s:Sol,x:float,z:float,v:float)->bool:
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
	return d<.35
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
		if D>7 and f!=null and not w.los(Vector3(s.x,s.y+1.5,s.z),Vector3(X,Y+.3,Z)):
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
				_trek(s,s.lad[0],s.lad[1]+1.0*sg,1.9 if Vector2(s.x-s.lad[0],s.z-s.lad[1]).length()>8 else 1.8)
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
			var fz:=w.tc(s.x,tgt)
			var dz:=(s.z-fz)*sg
			var v:=(3.5 if atk==0 else 2.5) if s.run else 1.7
			if dz<95:
				s.run=true
			var cu=art.curtain(s.x)
			if cu!=null and s.z<cu+34 and dz>30:
				v=0
				s.crouch=true
			if dz<(34 if atk==0 else 20):
				v=4.6 if atk==0 else 3.6
				s.charge=true
				if not s.yell and dz<27:
					s.yell=true
					s.yelT=1.7
					snd.play("yell",Vector3(s.x,s.y+1.5,s.z),1.0,rnd(.92,1.08),13)
			if s.cov>0 and s.hole!=null and Vector2(s.hole.x-s.x,s.hole.y-s.z).length()>.5:
				s.ht+=dt
				if s.ht>3:
					s.hole=null
					s.ht=0
				else:
					_go(s,s.hole.x,s.hole.y,3.6)
			elif s.cov>0:
				s.ht=0
				s.cov-=dt
				s.crouch=true
				var F:=_foe(s)
				var f=F[0]
				if f!=null:
					_face(s,f)
					if F[1]<190 and s.supp<=0:
						s.aim=true
						if s.cd<0:
							s.cd=rnd(1.8,3.6)
							if w.los(Vector3(s.x,s.y+1.1,s.z),Vector3(f.x,f.y+1.5,f.z)):
								shoot(s,Vector3(f.x,f.y+1.5,f.z),.0062)
			else:
				if (s.supp>.4 or randf()<dt*.12) and s.brave<.8 and dz>12:
					s.cov=rnd(2.5,7)
					var bh:=w.h(s.x,s.z)-.12
					s.hole=null
					for q in 9:
						var a:=randf()*6.28
						var e:=rnd(1,5.5)
						var X:=s.x+cos(a)*e
						var Z:=s.z+sin(a)*e
						var H:=w.h(X,Z)
						if H<bh and w.wire_at(X,Z)==null:
							bh=H
							s.hole=Vector2(X,Z)
				s.th-=dt
				if s.th<0 and dz>8:
					s.th=rnd(.5,.9)
					if s.brave>.18 and [s.z-1*sg,s.z-4*sg,s.z-7*sg].any(func(zz):return w.wire_at(s.lane,zz)!=null):
						for k in range(1,22):
							var done:=false
							for q in [1,-1]:
								var xx:=clampf(s.lane+q*k*1.4,-88,88)
								if not done and not [-1,-4,-7,-10].any(func(o):return w.wire_at(xx,s.z+o*sg)!=null):
									s.lane=xx
									done=true
							if done:
								break
				if w.wire_at(s.x,s.z)!=null:
					v*=.16
					s.crouch=true
					if randf()<dt*.5:
						snd.play("grunt",s.pos()+Vector3(0,1,0),.5)
				if dz<26 and dz>9 and s.nade>0 and randf()<dt*.35:
					s.nade-=1
					s.rel=false
					s.tg=Vector2(s.x+rnd(-2,2),fz+rnd(-1,1))
					s.thr=.01
					s.want=PI if sg>0 else 0.0
				if dz<1.35 or dz<14 and w.in_trench(s.x,s.z)>0:
					s.st="storm"
				elif s.thr<=0:
					var ax:=signf(s.lane-s.x)*minf(1,absf(s.lane-s.x)*.3) if absf(s.lane-s.x)>.4 else 0.0
					_go(s,s.x+ax*2.2,s.z-2*sg,v)
			var N:=_foe(s)
			if N[1]<3.2:
				_melee(s,N[0],N[1])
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
				elif s.nade>0 and d>6 and d<16 and randf()<dt*.16 and not sol.any(func(q):return q.team==s.team and Vector2(q.x-f.x,q.z-f.z).length()<4) and (s.team==1 or Vector2(pl.x-f.x,pl.z-f.z).length()>6):
					s.nade-=1
					s.rel=false
					s.tg=Vector2(f.x,f.z)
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
			else:
				if s.wp==null or randf()<dt*.16:
					for i in 25:
						var n:=w.nodes[randi()%w.nodes.size()]
						if todo(n)<2 and absf(todo(n))<40 and int(n.y)!=7 and Vector2(n.x-s.x,n.z-s.z).length()<34:
							s.wp=n
							break
				if s.wp!=null and Vector2(s.wp.x-s.x,s.wp.z-s.z).length()>.8:
					_trek(s,s.wp.x,s.wp.z,1.5)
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
			elif f!=null and s.nade>0 and d>5 and d<15 and s.supp<1 and randf()<dt*.09:
				s.nade-=1
				s.rel=false
				s.tg=Vector2(f.x,f.z)
				s.thr=.01
				_face(s,f)
			elif f!=null and (left<=4 or T>s.gar.t):
				_trek(s,f.x,f.z,2.1)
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
			var sz:=w.tc(X,L)+.70*sg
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
						shoot(s,Vector3(q.x,_aimh(q),q.z),.0182*tired()*((1.0 if q is Player else 1.3) if s.team==1 else 1.4))
						s.tq=null
# fante davanti a un carro nemico: bombe a mano sotto la pancia, oppure via dalla sua strada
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
		if q.team==atk and q.st!="wait" and q.st!="lad" and out(q):
			c.append([Vector2(q.x-s.x,q.z-s.z).length()*rnd(.6,1.5),q])
	if atk==0 and pl.alive and not pl.seat is Tank and (out(pl) or pl.mg!=null or pl.seat!=null) and not (pl.prone>.7 and randf()<.6):
		c.append([Vector2(pl.x-s.x,pl.z-s.z).length()*rnd(.6,1.5),pl])
	c.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(4,c.size()):
		var q=c[i][1]
		var eye:=Vector3(s.x,s.y+1.55,s.z)
		if s.mg!=null:
			var m:Dictionary=s.mg
			if absf(ang(atan2(q.x-m.x,q.z-m.gz)-m.dir))>(.62 if m.bk and not m.flip else .95):
				continue
			if m.bk and not m.flip:
				eye=Vector3(m.x,m.y+.03,m.gz+cos(m.dir)*1.5)
		if w.los(eye,Vector3(q.x,_aimh(q)+.15,q.z)):
			return q
	return null
func _target_a(m:Dictionary)->Variant:
	var c:=[]
	for q in sol:
		if q.team!=atk and (q.up>0 or q.mg!=null) and q.down<=0:
			c.append([Vector2(q.x-m.x,q.z-m.gz).length()*rnd(.6,1.6),q])
	c.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(5,c.size()):
		var q=c[i][1]
		var dx:float=q.x-m.x
		var dz:float=q.z-m.gz
		var L:=sqrt(dx*dx+dz*dz)
		if absf(ang(atan2(dx,dz)-m.dir))>.95 or not w.los(Vector3(m.x,m.y+.05,m.gz),Vector3(q.x,q.y+1.5,q.z)):
			continue
		var safe:=func(x:float,z:float)->bool:
			var k:float=((x-m.x)*dx+(z-m.gz)*dz)/L
			return k<0 or k>L or absf((x-m.x)*dz-(z-m.gz)*dx)/L>1.2+k*.03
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
			var dx:float=e.x-m.x
			var dz:float=e.z-m.gz
			m.yaw=atan2(dx,dz)+sin(t*2.3+m.x)*.035*(1.0 if s.team!=atk else .4)
			m.pit=atan2(ty-m.y,sqrt(dx*dx+dz*dz))
			aim_mg(m)
			burst(m,s,m.yaw,m.pit,(.015 if m.q is Player else .020)*tired())
		else:
			m.q=_target(s) if s.team!=atk else _target_a(m)
			m.b=int(rnd(12,34)) if m.q!=null else 0
			m.t=rnd(.7,2.4) if m.q!=null else .6

# --- fasi della battaglia: chi attacca (atk), da quale linea (own) e quale linea e' contesa (tgt)
# le linee sono 1 e 2 per i tuoi, -1, -2 e -3 per il nemico; sg vale 1 se l'attacco va verso il nord della mappa
var atk:=0
var own:=1
var tgt:=-1
var sg:=1.0
var stage:="att"
var camp:=false
var grip:=1.0
var wave:=0
var waves:Array=[]
var wavet:=0.0
var endt:=0.0
var aq:=0 # attaccanti ancora da far uscire
var aqt:=0.0
var lostg:=false
var bomb:Array=[] # ricoveri minati dal giocatore
func sup()->int:
	# linea di riserva di chi difende la linea contesa
	if tgt==1: return 2
	if stage=="def": return -1 if tgt==-2 else 0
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
	return own if stage=="att" else {-2:-1,-3:-2,-1:1,1:2}.get(tgt,tgt)
func count(tm:int)->int:
	var n:=0
	for s in sol:
		n+=int(s.team==tm and s.st!="evac")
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
		if s.st=="evac":
			continue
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
	for e in [[tgt,Color(.95,.18,.12),"Trincea nemica" if atk==0 else ("La trincea da tenere" if stage=="def" else "Trincea nemica")],[home(),Color(.45,.78,1.0),"La tua trincea"]]:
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
# aggiorna le distanze quando si tiene premuto il tasto
func marks_show(on:bool)->void:
	if marks==null:
		return
	if on:
		var best:={}
		for c in marks.get_children():
			if c is Label3D:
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
	for i in int(Q.def*k): _spawn_def(null,false,tgt)
# trincea svuotata: si passa alla difesa
func _taken()->void:
	if tgt==last():
		_finish(true)
		return
	var n:=int(Q.att)
	waves=[int(n*.36),int(n*.43),int(n*.50)]
	_begin("def",1,rear(),keep(),52)
	ui.sub("Trincea presa. I %s torneranno a riprendersela."%_foes(),true)
	ui.hint("Rifornisciti nei depositi, gira le mitragliatrici catturate, copri %s."%("la seconda linea" if keep()==-2 else "la trincea conquistata"),12)
func _held()->void:
	if tgt==keep():
		_begin("att",0,keep(),last(),34)
		_man(.6)
		ui.sub("Contrattacco respinto. Si va avanti!",true)
		ui.hint("La terza linea è a cinquanta metri. Preparati a uscire." if last()==-3 else "Ripiegano nella seconda linea, qui dietro. Preparati a riprenderla.",10)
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
		if m.k<0 and m.flip and m!=pl.mg:
			m.flip=false
			m.team=1
			m.x=m.x0
			var z0:=w.tc(m.x,m.k)
			m.gz=z0+1.42
			m.z=z0+.66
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
		if Vector2(x-pl.x,w.tc(x,own)-pl.z).length()>26: break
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
# tenuta della trincea durante il contrattacco
func _defend(dt:float)->void:
	var name2:String={-2:"la seconda linea",-1:"la trincea conquistata"}.get(tgt,"la tua trincea")
	if t<zero:
		var far:=absf(pl.z-w.tc(pl.x,tgt))
		obj=["Prepara la difesa","Contrattacco fra %d s"%ceili(zero-t)+(". Raggiungi %s, a %d m"%[name2,roundi(far)] if far>6 else "")]
		return
	var inv:=0
	var en:=0
	var dfd:=0.0
	for s in sol:
		if s.team==atk and s.st!="evac":
			en+=1
			if absf(todo(s))<9 and w.in_trench(s.x,s.z)>0 and s.st=="storm":
				inv+=1
		elif absf(s.z-w.tc(s.x,tgt))<7:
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
	obj=["Respingi il contrattacco" if tgt==keep() else "Difendi la tua trincea","Ondata %d di %d, restano %d nemici. Trincea tenuta al %d%%"%[wave,waves.size(),left,roundi(grip*100)]]
	if inv>0 and grip<.5 and randf()<dt*.12:
		ui.sub("Sono dentro! Ricacciateli!")
	if grip<=0 and (dfd<1.0 or inv>=3 and dfd<2.0):
		_fallen()
	elif wave>=waves.size() and aq==0 and left<=maxi(1,int(Q.att*.12)):
		endt+=dt
		if left<=0 or endt>9:
			# i pochi rimasti tornano indietro e spariscono nella nebbia
			for s in sol.duplicate():
				if s.team==1:
					if Vector2(s.x-pl.x,s.z-pl.z).length()>28 or left<=2:
						sol.erase(s)
						s.hp=-999
						if s.mg!=null:
							s.mg.gun=null
						s.b.queue_free()
			if count(1)==0 or endt>30:
				_held()
# granata dentro un ricovero: spegne una riserva nemica
func mine_dugout(d:Array)->void:
	bomb.append([d,1.7])
	d.append(true)
	res=maxf(0,res-1)
	snd.play("click",null,.6)
func _bombs(dt:float)->void:
	for b in bomb:
		b[1]-=dt
		if b[1]<=0:
			var p:=Vector3(b[0][0],w.h(b[0][0],b[0][1])+.7,b[0][1])
			var dz:=-signf(b[0][2])*(-1.0)
			snd.play("gren",p,1.1,.7,18)
			fx.light(p,9,9,.25)
			for i in 14:
				fx.add("smoke",p,Vector3(rnd(-.7,.7),rnd(.2,1.2),dz*rnd(1.5,4.5)),.25,rnd(1.0,2.2),rnd(1.5,3.5),fx.dust*.7,.85)
			for i in 12:
				fx.add("flame",p,Vector3(rnd(-.5,.5),rnd(0,.8),dz*rnd(2,5)),.15,.7,.25,Color(1.4,1.1,.8))
			fx.gore(p,8,4)
			pl.shake=maxf(pl.shake,.5)
			snd.play("scream",p,.9,.9,9)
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
			boom(p.x,p.z,.48,s,190)
		return true
	return false
