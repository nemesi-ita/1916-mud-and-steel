class_name Gas
# Due gas diversi. Granate al fosgene: incolore, quasi invisibile, si riconosce dall'odore e dai sintomi.
# Bombole sulla Somme: meta' cloro e meta' fosgene, nube pallida giallo-verde che sbiadisce diluendosi.
# Gas: Pesa piu' dell'aria: scivola nelle buche e ristagna in trincea
var g:Game
var w:World
var puffs:Array=[] # {p, r, rm, c, t, life, v, fog}
var shells:Array=[] # [secondi all'impatto, x, z]
var ev=null # attacco in programma: {t, kind, line, team}
var wind:=Vector3.ZERO
var alarm:=0.0 # quanto dura ancora l'allarme
var gong:=0.0
var tick:=0.0
var warned:=false
var kind:="" # gas prevalente nell'ultimo punto misurato
static var mmesh:={}
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
func _init(game:Game)->void:
	g=game
	w=g.w
# decide se in questa fase ci sara' il gas, e da che parte
func plan()->void:
	ev=null
	warned=false
	var id:String=g.sc.id
	var pr:float={"somme_uk":.35,"somme_de":.35,"verdun_de":.40,"verdun_fr":.50}.get(id,.35)
	if randf()>pr:
		return
	wind=Vector3(rnd(-.5,.5),0,rnd(-.45,.45))
	if g.stage=="def":
		# il contrattacco arriva dietro le granate a gas
		ev={"t":g.zero-rnd(9,15),"kind":"shell","line":g.tgt,"team":1}
	elif id=="somme_uk" and not g.rov and g.atk==0 and g.tgt==-1:
		wind=Vector3(rnd(-.25,.25),0,-2.7)
		ev={"t":g.zero-rnd(18,25),"kind":"cloud","line":g.tgt,"team":0}
	elif randf()<.55:
		# il difensore colpisce chi si sta preparando a uscire
		ev={"t":g.zero-rnd(4,16),"kind":"shell","line":g.own,"team":1-g.atk}
	else:
		ev={"t":g.zero-rnd(10,18),"kind":"shell","line":g.tgt,"team":g.atk}
func start(kind:String,line:int)->void:
	if kind=="cloud":
		# bombole portate di notte nella terra di nessuno
		for r in 4:
			for i in 13:
				var x:=-66.0+i*11.0+rnd(-3,3)
				var z:=w.line(x,line)+88+r*7+rnd(-3,3)
				puff(Vector3(x,w.h(x,z)+.6,z),rnd(7,10.5),rnd(.45,.7),rnd(72,96),wind*rnd(.86,1.12),r*4.5,true)
		g.snd.play("hiss",Vector3(g.cam.global_position.x,w.h(0,0),w.line(0,line)+95),1.3,.8,60)
		g.ui.sub("Aprono le bombole: il gas va verso di loro",true)
		return
	var n:=18+g.qi*3
	var cx:=clampf((g.pl.x if absf(g.pl.z-w.tc(g.pl.x,line))<45 else 0.0)+rnd(-10,10),-50,50)
	for i in n:
		var x:=clampf(cx+randfn(0,1)*21,-88,88)
		shells.append([1.4+i*rnd(.7,1.15),x,w.tc(x,line)+randfn(0,1)*4.5])
func puff(p:Vector3,rm:float,c:float,life:float,v:Vector3,delay:=0.0,cl:=false)->void:
	var f:FogVolume=null
	if g.qi>0 and cl:
		f=FogVolume.new()
		f.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
		var m:=FogMaterial.new()
		m.density=0
		m.albedo=_tint(0.0)
		m.edge_fade=.75
		m.height_falloff=.25
		f.material=m
		f.size=Vector3.ONE
		f.visible=false
		g.add_child(f)
	puffs.append({"p":p,"r":.8,"rm":rm,"c":c,"t":-delay,"life":life,"v":v,"fog":f,"cl":cl})
# cloro vicino alle bombole, poi l'aria lo diluisce fino a una foschia quasi bianca
func _tint(u:float)->Color:
	var c:=Color(.66,.70,.43).lerp(Color(.70,.71,.64),smoothstep(0.0,.55,u))
	return c if g.sc.look.sunI<2 else c*.60
# concentrazione in un punto: conta anche la quota, chi sta in alto respira meglio
func conc(x:float,y:float,z:float)->float:
	var s:=0.0
	var top:=0.0
	for q in puffs:
		if q.t<=0:
			continue
		var dx:float=x-q.p.x
		var dz:float=z-q.p.z
		var d2:=dx*dx+dz*dz
		if d2<q.r*q.r:
			var up:float=y-q.p.y
			var a:float=q.k*smoothstep(1.0,.45,sqrt(d2)/q.r)*smoothstep(3.0,1.2,up)*(1.15 if up<.2 else 1.0)
			s+=a
			if a>top:
				top=a
				kind="cloro" if q.cl else "fosgene"
	return minf(1.4,s)
func impact(x:float,z:float)->void:
	var p:=Vector3(x,w.h(x,z)+.4,z)
	g.snd.play("thud",p,1.1,.75,15)
	g.snd.play("hiss",p,.8,rnd(.85,1.1),10)
	# carica di scoppio minima: un tonfo, un po' di terra e fumo grigio che svanisce subito
	g.fx.impact(p,Vector3.UP,1.5)
	for i in 5:
		g.fx.add("smoke",p,Vector3(rnd(-1.6,1.6),rnd(.4,1.6),rnd(-1.6,1.6)),.25,rnd(.8,1.5),rnd(1.2,2.4),Color(.50,.49,.46),.35)
	puff(p,rnd(5.2,7.6),rnd(.6,.95),rnd(42,64),wind*rnd(.7,1.2))
	if g.pl.alive and Vector2(g.pl.x-x,g.pl.z-z).length()<1.4:
		g.pl.hurt(60,p,true)
func update(dt:float)->void:
	if ev!=null and g.t>ev.t:
		start(ev.kind,ev.line)
		ev=null
	for s in shells:
		var o:float=s[0]
		s[0]-=dt
		if o>1.35 and s[0]<=1.35:
			g.snd.incoming(Vector3(s[1],w.h(s[1],s[2])+14,s[2]),.65,1.25,1.35)
		if s[0]<=0:
			impact(s[1],s[2])
	shells=shells.filter(func(s):return s[0]>0)
	for q in puffs:
		q.t+=dt
		if q.t<=0:
			continue
		var low:=w.in_trench(q.p.x,q.p.z)>0
		q.r=lerpf(.8,q.rm,1-exp(-q.t*.28))
		# in trincea ristagna, allo scoperto il vento la porta via
		q.p+=q.v*dt*(.22 if low and q.v.length()<2 else 1.0)
		q.p.y=lerpf(q.p.y,w.h(q.p.x,q.p.z)+(.5 if not low else .7),minf(1,dt*1.6))
		var u:float=q.t/q.life
		q.k=q.c*smoothstep(0,.05,u)*(1-smoothstep(.55,1.0,u))*pow(q.rm*.45/maxf(q.r,q.rm*.45),.6)
		var near:bool=g.fx.near(q.p,66)
		if q.fog:
			q.fog.visible=near
			if near:
				q.fog.position=q.p+Vector3(0,.55,0)
				q.fog.size=Vector3(q.r*2.1,3.6,q.r*2.1)
				q.fog.material.density=q.k*lerpf(.40,.20,u)
				q.fog.material.albedo=_tint(u)
		if q.cl and near and randf()<dt*(1.1 if q.fog else 4.0)*g.Q.part:
			var a:=randf()*6.28
			var d:float=q.r*sqrt(randf())*.85
			var p:=Vector3(q.p.x+cos(a)*d,0,q.p.z+sin(a)*d)
			p.y=w.h(p.x,p.z)+rnd(.15,.8)
			g.fx.add("smoke",p,q.v*.6+Vector3(rnd(-.25,.25),rnd(-.05,.14),rnd(-.25,.25)),.9,rnd(1.8,3.4),rnd(4,8),_tint(u)*rnd(.75,.95),.22*minf(1,q.k*1.6))
	for q in puffs:
		if q.t>q.life and q.fog:
			q.fog.queue_free()
	puffs=puffs.filter(func(q):return q.t<=q.life)
	alarm=maxf(0,alarm-dt)
	gong-=dt
	if alarm>0 and gong<0:
		gong=rnd(3.6,5.2)
		var k:=g.own if g.atk==0 else g.tgt
		var x:=clampf(g.pl.x+rnd(-26,26),-80,80)
		g.snd.play("gong",Vector3(x,w.h(x,w.tc(x,k))+1.2,w.tc(x,k)),1.0,rnd(.94,1.05),18)
	tick-=dt
	if tick<0:
		tick=.25
		_men(.25)
	_player(dt)
# ogni uomo: maschera in ritardo, tosse, soffocamento
func _men(dt:float)->void:
	if puffs.is_empty() and shells.is_empty():
		for s in g.sol:
			if s.mask:
				s.mt+=dt
				if s.mt>12:
					_mask(s,false)
		return
	for s in g.sol.duplicate():
		if s.hp<=0:
			continue
		var c:=conc(s.x,s.y+(1.0 if s.crouch or s.down>0 else 1.5),s.z)
		if s.mask:
			s.mt=0.0 if c>.03 else s.mt+dt
			if s.mt>18+s.seed*14:
				_mask(s,false)
			continue
		if s.don<=0:
			# si accorge quando la nube e' vicina o suona l'allarme; qualcuno ha perso la maschera
			var near:=c>.02 or alarm>0 and puffs.any(func(q):return q.t>0 and Vector2(q.p.x-s.x,q.p.z-s.z).length()<q.r+13)
			if near:
				s.don=rnd(1.2,5.0) if randf()>.09 else 1e9
				if randf()<.3:
					g.say({"uk":"Gas! Gas! Gas!","fr":"Les gaz ! Les masques !"}.get(s.b.kit,"Gas! Masken auf!"),s.pos()+Vector3(0,1.5,0))
		else:
			s.don-=dt
			if s.don<=0:
				_mask(s,true)
				continue
		if c>.08:
			s.gd+=c*dt
			s.supp=maxf(s.supp,.8)
			if randf()<dt*.5:
				g.snd.play("cough",s.pos()+Vector3(0,1.5,0),.9,rnd(.9,1.1),8)
				s.yelT=.6
			if s.gd>3.6+s.seed*3:
				var r=g.kill(s,Vector3(rnd(-.4,.4),0,rnd(-.4,.4)),rnd(22,60),0,1)
				if r:
					r.cough=.6
					r.crawl=null
					r.belly=true
		else:
			s.gd=maxf(0,s.gd-dt*.15)
func _mask(s:Sol,on:bool)->void:
	s.mask=on
	s.don=0
	s.mt=0
	if not on:
		if s.b.has_meta("mk"):
			s.b.get_meta("mk").queue_free()
			s.b.remove_meta("mk")
		return
	var a:=BoneAttachment3D.new()
	a.bone_name="head"
	s.b.sk.add_child(a)
	a.add_child(mesh(s.b.kit))
	s.b.set_meta("mk",a)
# maschere del 1916: cappuccio PH inglese, Gummimaske tedesca col filtro, M2 francese
static func mesh(kit:String)->Node3D:
	var n:=Node3D.new()
	n.position=Vector3(0,-.050,-.004)
	var de:=kit.begins_with("de")
	var mat:=func(c:Color,r:float,m:float)->StandardMaterial3D:
		var k:=str(c)+str(r)
		if not mmesh.has(k):
			var q:=StandardMaterial3D.new()
			q.albedo_color=c
			q.roughness=r
			q.metallic=m
			q.cull_mode=BaseMaterial3D.CULL_DISABLED
			mmesh[k]=q
		return mmesh[k]
	var cloth:StandardMaterial3D=mat.call(Color(.27,.27,.20) if de else (Color(.40,.38,.29) if kit=="uk" else Color(.46,.44,.34)),.9,0.0)
	var add:=func(me:Mesh,m:Material,t:Transform3D)->void:
		var i:=MeshInstance3D.new()
		i.mesh=me
		i.material_override=m
		i.transform=t
		i.visibility_range_end=70
		n.add_child(i)
	var sp:=SphereMesh.new()
	sp.radius=1
	sp.height=2
	sp.radial_segments=20
	sp.rings=12
	if kit=="uk":
		add.call(sp,cloth,Transform3D(Basis.from_scale(Vector3(.103,.150,.118)),Vector3(0,.062,.018)))
		add.call(sp,cloth,Transform3D(Basis.from_scale(Vector3(.125,.060,.120)),Vector3(0,-.062,.012)))
	else:
		add.call(sp,cloth,Transform3D(Basis.from_scale(Vector3(.084,.112,.072)),Vector3(0,.058,.062)))
		if not de:
			add.call(sp,cloth,Transform3D(Basis.from_scale(Vector3(.052,.062,.070)),Vector3(0,.018,.105)))
	var cy:=CylinderMesh.new()
	cy.top_radius=.027
	cy.bottom_radius=.029
	cy.height=.014
	cy.radial_segments=18
	var gl:=CylinderMesh.new()
	gl.top_radius=.022
	gl.bottom_radius=.022
	gl.height=.018
	gl.radial_segments=18
	for e in [-1,1]:
		var b:=Basis(Vector3.UP,e*.30)*Basis(Vector3.RIGHT,PI/2)
		var p:=Vector3(e*.034,.088,.132 if not de else .127)
		add.call(cy,mat.call(Color(.12,.11,.09),.5,.6),Transform3D(b,p))
		add.call(gl,mat.call(Color(.03,.035,.03),.08,.3),Transform3D(b,p+Vector3(e*.001,0,.003)))
	if de:
		var c:=CylinderMesh.new()
		c.top_radius=.040
		c.bottom_radius=.036
		c.height=.062
		add.call(c,mat.call(Color(.24,.26,.20),.55,.4),Transform3D(Basis(Vector3.RIGHT,PI/2+.35),Vector3(0,.002,.160)))
	elif kit=="uk":
		var c:=CylinderMesh.new()
		c.top_radius=.010
		c.bottom_radius=.012
		c.height=.05
		add.call(c,mat.call(Color(.25,.08,.06),.7,0.0),Transform3D(Basis(Vector3.RIGHT,PI/2+.6),Vector3(0,.012,.150)))
	return n
func _player(dt:float)->void:
	var p:=g.pl
	var e:=p.eye()
	p.gasc=conc(p.x,e.y,p.z) if not puffs.is_empty() else 0.0
	# allarme: il gas e' caduto dove c'e' il giocatore o i suoi
	if not warned and not puffs.is_empty():
		for q in puffs:
			if q.t>0 and Vector2(q.p.x-p.x,q.p.z-p.z).length()<q.rm+17:
				warned=true
				alarm=22
				gong=0
				g.ui.sub("Gas!",true)
				g.ui.hint("%s per indossare la maschera"%Keys.key("mask"),9)
				break
