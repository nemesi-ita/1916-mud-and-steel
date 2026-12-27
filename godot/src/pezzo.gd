extends Node3D
# La postazione vera della batteria, montata solo quando un giocatore la serve: piazzola, due pezzi, serventi, munizioni,
# paletti di puntamento, telefono. Muove la squadra e gestisce comandi, visuale e pannello degli strumenti
const Batt:=preload("res://src/batt.gd")
var g:Game
var b:Batt
var pl:Player
var c:=Vector3.ZERO # centro della piazzola
var fw:=Vector3(0,0,-1) # verso il fronte
var gun:={} # "field","how" -> pezzo
var crew:Array=[]
var sit:=true
var zoom:=false
var kick:=0.0
var hop:=0.0
var ld:=1.0 # avanzamento del caricamento
var panel:Pannello
var cbT:=40.0
var fly:Array=[] # proietti che si allontanano, visibili per un istante da dietro il pezzo
var R:=RandomNumberGenerator.new()
static func rnd(a:float,b2:float)->float: return a+randf()*(b2-a)
static func site(w:World,tm:int)->Array:
	# il punto piu' piano fra settecento e mille metri dietro la linea
	var s:=1.0 if tm==0 else -1.0
	var best=null
	var bs:=1e9
	for i in 21:
		for j in 9:
			var x:=-150.0+i*15.0
			var z:=s*(640.0+j*45.0)
			var lo:=1e9
			var hi:=-1e9
			for a in 12:
				for r in [10.0,22.0,34.0]:
					var y:=w.hx(x+cos(a*TAU/12)*r,z+sin(a*TAU/12)*r)
					lo=minf(lo,y)
					hi=maxf(hi,y)
			# meglio se da li' si intravede il fronte
			var q:=hi-lo-clampf((w.hx(x,z)-w.h(0,0))*.05,-1.0,1.2)
			if q<bs: bs=q;best=[x,z,34.0,hi+.10]
	return best
var osp:=false # solo da guardare: la squadra lavora per il comandante
func setup(game:Game,batt:Batt,p:Player,ospite:=false)->void:
	osp=ospite
	g=game
	b=batt
	pl=p
	R.seed=77
	var w:=g.w
	w.pad=site(w,b.tm)
	c=Vector3(w.pad[0],w.pad[3],w.pad[1])
	fw=(Vector3(0,c.y,0)-c)*Vector3(1,0,1)
	fw=fw.normalized()
	_ground()
	gun.field=_piece(b.P.field.t,Vector3(-6.5,0,0))
	gun.how=_piece(b.P.how.t,Vector3(6.5,0,1.0))
	_dress()
	_crew()
	if osp:
		sit=false
		b.k=1
		b.az=0
		b.el=b.lay(0,g.w.tc(0,g.tgt),1)[1]
		did=Didascalia.new()
		did.z=self
		did.ft=g.ui.theme.default_font
		did.set_anchors_preset(Control.PRESET_FULL_RECT)
		did.mouse_filter=Control.MOUSE_FILTER_IGNORE
		did.visible=false
		g.ui.hud.add_child(did)
		return
	panel=Pannello.new()
	panel.z=self
	panel.ft=g.ui.theme.default_font
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.mouse_filter=Control.MOUSE_FILTER_IGNORE
	g.ui.hud.add_child(panel)
	g.ui.hud.move_child(panel,0)
	b.man=p
	b.az=0
	b.el=b.lay(0,g.w.tc(0,g.tgt),b.k)[1]
	b._announce()
func close()->void:
	if seg!=null: _seg_end()
	if not osp and b.man==pl: b.man=null
	if is_instance_valid(did): did.queue_free()
	if is_instance_valid(panel): panel.queue_free()
	g.w.pad=null
	queue_free()
# assi della piazzola: r = destra, f = verso il fronte
func at(x:float,z:float,y:=0.0)->Vector3:
	var r:=Vector3(-fw.z,0,fw.x)
	var q:=c+r*x+fw*z
	q.y=g.w.hx(q.x,q.z)+y
	return q
func yaw0()->float: return atan2(fw.x,fw.z)
func _ground()->void:
	var w:=g.w
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=110
	var S:=72.0
	for j in n+1: for i in n+1:
		var x:=(float(i)/n-.5)*S
		var z:=(float(j)/n-.5)*S
		var e:=maxf(absf(x),absf(z))/(S*.5)
		var y:=w.hx(c.x+x,c.z+z)+.05-smoothstep(.93,1.0,e)*.6
		st.set_uv(Vector2(x,z))
		st.add_vertex(Vector3(x,y-c.y,z))
	for j in n: for i in n:
		var a:=j*(n+1)+i
		for q in [a,a+1,a+n+1,a+1,a+n+2,a+n+1]: st.add_index(q)
	st.generate_normals()
	var m:=MeshInstance3D.new()
	m.mesh=st.commit()
	var gr:Dictionary=w.sc.ground
	var s:=ShaderMaterial.new()
	s.shader=load("res://shaders/piazzola.gdshader")
	var base:="burned_ground_01" if gr.snow>.3 else "brown_mud_03"
	for e in [["ta",w._t(base+"_d")],["na",w._t(base+"_n")],["ma",w._t(base+"_m")],["tb",w._t("snow_02_d" if gr.snow>.3 else "sparse_grass_d")],["chalk",gr.chalk],["grass",maxf(gr.grass,.0)],["snow",gr.snow],["wet",gr.wet]]: s.set_shader_parameter(e[0],e[1])
	m.material_override=s
	m.position=c
	add_child(m)
	var body:=StaticBody3D.new()
	body.collision_layer=1
	body.collision_mask=0
	var cs:=CollisionShape3D.new()
	var bx:=BoxShape3D.new()
	bx.size=Vector3(70,2,70)
	cs.shape=bx
	body.add_child(cs)
	body.position=c-Vector3(0,.98,0)
	add_child(body)
func _piece(t:String,p:Vector3)->Dictionary:
	var d:Dictionary=Forge.cannon(t,g.sc)
	add_child(d.n)
	d.n.position=at(p.x,p.z)
	d.n.rotation.y=yaw0()
	d.home=d.n.position
	d.px=p
	d.kick=0.0
	return d
func _add(m:Mesh,mt:Material,T:Array,far:=90.0)->void:
	if T.is_empty(): return
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=m
	mm.instance_count=T.size()
	for i in T.size(): mm.set_instance_transform(i,T[i])
	var i:=MultiMeshInstance3D.new()
	i.multimesh=mm
	if mt: i.material_override=mt
	i.visibility_range_end=far
	add_child(i)
func _model(n:String,T:Array)->void:
	for e in World.model_mesh(n): _add(e[0],null,T.map(func(t):return t*e[1]))
func _dress()->void:
	var w:=g.w
	var Y:=yaw0()
	# parapetti di sacchi attorno ai due pezzi, aperti dietro
	var B:=[]
	for q in [gun.field,gun.how]:
		for l in 4:
			for i in range(-9,10):
				var a:=(i+(.5 if l%2 else 0.0))*.175
				if absf(a)<.24 and l>0: continue
				var o:=at(q.px.x+sin(a)*3.35,q.px.z+cos(a)*3.35)
				B.append(Transform3D(Basis(Vector3.UP,Y-a+R.randf_range(-.08,.08)),o+Vector3(0,.09+l*.20,0)))
	_add(w.meshes["bag"],w.mats_kind["bag"],B)
	# assito sotto le ruote e la coda, casse, proietti in fila, bossoli e cariche
	var wood:=w._surf("legno")
	var bm:=BoxMesh.new()
	var W2:=[]
	for q in [gun.field,gun.how]:
		for i in 13: W2.append(Transform3D(Basis(Vector3.UP,Y+R.randf_range(-.03,.03))*Basis.from_scale(Vector3(2.7,.07,.22)),at(q.px.x,q.px.z+1.0-i*.27,.03)))
	for s in 2:
		for i in 6: W2.append(Transform3D(Basis(Vector3.UP,Y)*Basis.from_scale(Vector3(.09,.09,2.2)),at(1.0-2.0*s+(i%2)*.8*(1-2*s),-3.0,.05)))
	_add(bm,wood,W2)
	var cr:=[]
	for i in 9: cr.append(Transform3D(Basis(Vector3.UP,Y+PI*.5+R.randf_range(-.1,.1)),at(-9.6+(i%3)*.75,-3.6-(i/3)*.1,(i/3)*.32)))
	_model("old_military_crate",cr)
	var bk:=[]
	for i in 3: bk.append(Transform3D(Basis(Vector3.UP,R.randf()*6),at(R.randf_range(-2,2),R.randf_range(-6,-4))))
	_model("wooden_bucket_01",bk)
	_model("shovel",[Transform3D(Basis.from_euler(Vector3(1.2,Y,0)).scaled(Vector3.ONE*1.6),at(3.2,-.8,.4)),Transform3D(Basis.from_euler(Vector3(1.25,Y+1,0)).scaled(Vector3.ONE*1.6),at(-3.0,-.6,.4))])
	# proietti: colore secondo tipo e nazione
	for i in 3: _shells(i)
	# paletti di puntamento bianchi e rossi, a cinquanta e cento metri dietro il collimatore
	for q in [gun.field,gun.how]:
		for d in [18.0,30.0]:
			var f:=Forge.new()
			for s in 5:
				f.col=Color(.42,.05,.035,0) if s%2 else Color(.62,.60,.55,0)
				f.tube(Vector3(0,s*.38,0),Vector3(0,(s+1)*.38,0),.022,.022,8)
			var i:=MeshInstance3D.new()
			i.mesh=f.done(Forge.mat(0,g.sc,-9.0))
			i.position=at(q.px.x+.55,q.px.z+d)
			add_child(i)
	# telefono e tavoletta di tiro sotto un telo mimetico
	var tb:=Transform3D(Basis(Vector3.UP,Y+.3),at(0,-5.4))
	_model("wooden_table_02",[tb])
	World.Comando.phone(w,at(-.35,-5.4,.80),Y+.2)
	var old:=w.get_child(-1)
	w.remove_child(old)
	add_child(old)
	World.Comando.paper(w,_table(),at(.25,-5.4,.815),Vector2(.50,.36),Basis(Vector3.UP,Y+PI+.25)*Basis(Vector3.RIGHT,-PI*.5))
	old=w.get_child(-1)
	w.remove_child(old)
	add_child(old)
	var pol:=[]
	for e in [[-3.2,-3.9],[3.2,-3.9],[-3.2,-7.4],[3.2,-7.4]]: pol.append(Transform3D(Basis.from_scale(Vector3(.08,2.5,.08)),at(e[0],e[1],1.25)))
	_add(bm,wood,pol)
	_net(at(0,-5.6,2.35),7.4,4.4)
	# alberi scheggiati e siepe che nascondono la piazzola
	for i in 9:
		var a:=PI+R.randf_range(-1.35,1.35)
		var d:=R.randf_range(15,24)
		_model("tree_stump_01" if i%2 else "dead_tree_trunk",[Transform3D(Basis(Vector3.UP,R.randf()*6).scaled(Vector3.ONE*R.randf_range(.9,1.5)),at(sin(a)*d,cos(a)*d,-.05))])
	if w.sc.ground.grass>0: _tufts()
func _tufts()->void:
	var m:=ShaderMaterial.new()
	m.shader=load("res://shaders/ciuffi.gdshader")
	var T:=[]
	for i in 2600:
		var a:=R.randf()*TAU
		var d:=6.5+27.0*sqrt(R.randf())
		var x:=sin(a)*d
		var z:=cos(a)*d
		if absf(x)<11.5 and z<3.0 and z>-9: continue
		if g.w.noise.get_noise_2d((c.x+x)*.4,(c.z+z)*.4)<-.15: continue
		T.append(Transform3D(Basis(Vector3.UP,R.randf()*6).scaled(Vector3.ONE*R.randf_range(.8,1.7)),at(x,z,.02)))
	_add(g.w._tuft(16,3,.0062,1.0,2),m,T,60)
func _net(p:Vector3,wx:float,wz:float)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n:=16
	for j in n+1: for i in n+1:
		var u:=float(i)/n
		var v:=float(j)/n
		st.set_uv(Vector2(u,v)*Vector2(wx,wz))
		st.add_vertex(Vector3((u-.5)*wx,-.35*sin(u*PI)*sin(v*PI)+.10*g.w.noise.get_noise_2d(u*6,v*6),(v-.5)*wz))
	for j in n: for i in n:
		var a:=j*(n+1)+i
		for q in [a,a+1,a+n+1,a+1,a+n+2,a+n+1]: st.add_index(q)
	st.generate_normals()
	var m:=MeshInstance3D.new()
	m.mesh=st.commit()
	var s:=ShaderMaterial.new()
	s.shader=load("res://shaders/rete.gdshader")
	m.material_override=s
	m.position=p
	m.rotation.y=yaw0()
	add_child(m)
# tavola di tiro battuta a macchina
func _table()->ImageTexture:
	var I:=Image.create(100,72,true,Image.FORMAT_RGB8)
	I.fill(Color(.66,.61,.48))
	for j in 14:
		for q in 4: I.fill_rect(Rect2i(8+q*23,8+j*4,12+(j*q)%6,1),Color(.12,.10,.08))
	I.generate_mipmaps()
	return ImageTexture.create_from_image(I)
var smesh:=[]
func shell_mesh(i:int)->Mesh:
	var f:=Forge.new()
	var how:=i>0
	var r:=.076 if how else .040
	var L:=.62 if how else .27
	var col:Color={"uk":[Color(.045,.045,.042,0),Color(.42,.30,.05,0),Color(.36,.25,.04,0)],"fr":[Color(.20,.07,.05,0),Color(.42,.33,.08,0),Color(.33,.26,.07,0)],"de":[Color(.10,.14,.19,0),Color(.16,.17,.17,0),Color(.12,.13,.13,0)]}[b.kit][i]
	f.col=col
	f.tube(Vector3(0,0,0),Vector3(0,L*.62,0),r,r,16)
	f.tube(Vector3(0,L*.62,0),Vector3(0,L*.82,0),r,r*.78,16)
	f.tube(Vector3(0,L*.82,0),Vector3(0,L*.95,0),r*.78,r*.40,16)
	f.col=Color(.42,.29,.10,0)
	f.tube(Vector3(0,L*.95,0),Vector3(0,L*1.03,0),r*.40,r*.20,12)
	f.tube(Vector3(0,L*.09,0),Vector3(0,L*.13,0),r*1.03,r*1.03,16)
	if i==2:
		f.col=Color(.45,.06,.04,0)
		f.tube(Vector3(0,L*.55,0),Vector3(0,L*.58,0),r*1.01,r*1.01,16)
	if not how:
		f.col=Color(.45,.33,.13,0)
		f.tube(Vector3(0,-.30,0),Vector3(0,0,0),r*1.06,r*1.02,16)
	return f.done(Forge.mat(0,g.sc,-9.0))
var smm:=[]
func _shells(i:int)->void:
	var how:=i>0
	var q:Dictionary=gun.how if how else gun.field
	var T:=[]
	var n:int=[24,24,6][i]
	for j in n:
		var x:float=q.px.x+(1.9 if i==1 else -2.0)+(j%6)*(.19 if how else .12)*(1 if i==1 else -1)
		var z:float=q.px.z-2.6-(j/6)*(.19 if how else .12)-(1.0 if i==2 else 0.0)
		T.append(Transform3D(Basis(Vector3.UP,R.randf()*6),at(x,z,.06+(0.0 if how else .30))))
	_add(shell_mesh(i),null,T)
	smm.append([get_child(-1).multimesh,T.duplicate()])
	smesh.append(shell_mesh(i))
func _stock()->void:
	# i proietti a terra calano davvero con quelli sparati
	for i in 3:
		var full:int=[50,36,6][i] if b.tm==0 else [30,27,3][i]
		var n:int=smm[i][1].size()
		smm[i][0].visible_instance_count=clampi(ceili(float(b.shells[i])/full*n),0,n)
# --- serventi
# posto attorno al pezzo (destra, avanti), animazione a riposo, compito
const POSTI:=[[-1.05,-.55,"caim",2],[1.05,-.70,"crouch",1],[-2.7,-2.3,"idle",0],[.55,-1.9,"idle",3],[.25,-3.6,"crouch",4],[2.1,-2.7,"idle",5],[-1.9,-3.4,"idle",5],[2.8,-3.6,"crouch",5],[-2.6,-4.3,"idle",5]]
func _crew()->void:
	var kk:String=g.sc.att.kit if b.tm==0 else g.sc.def.kit
	for t in ["field","how"]:
		var n:int=b.P[t].crew-(1 if t=="how" else 1) # il puntatore, o il capopezzo, sei tu
		if t=="field": n=mini(n,4)
		for i in mini(n,POSTI.size()):
			var o=POSTI[i]
			var q:Dictionary=gun[t]
			var s:=SBody.new()
			add_child(s)
			s.setup(kk,R.randf())
			s.st.y=.35
			s.push()
			var p:=at(q.px.x+o[0],q.px.z+o[1]-.25)
			s.position=p
			var gp:Vector3=q.home
			s.rotation.y=atan2(gp.x-p.x,gp.z-p.z)
			s.play(o[2],0)
			s.ap.advance(R.randf())
			crew.append({"b":s,"t":t,"role":o[3],"p":p,"yaw":s.rotation.y,"an":o[2],"hp":1,"sh":null})
	# telefonista
	var s:=SBody.new()
	add_child(s)
	s.setup(kk,.4)
	s.push()
	s.position=at(-.1,-6.3)
	s.rotation.y=yaw0()
	s.play("crouch",0)
	crew.append({"b":s,"t":"tel","role":9,"p":s.position,"yaw":s.rotation.y,"an":"crouch","hp":1,"sh":null})
	for q in crew:
		if q.role==5 or q.role==3:
			var m:=MeshInstance3D.new()
			m.mesh=smesh[1 if q.t=="how" else 0]
			m.visible=false
			add_child(m)
			q.sh=m
func alive_crew(t:String)->int: return crew.filter(func(q):return q.t==t and q.hp>0).size()
func _act_crew(dt:float)->void:
	var t:String=Batt.SH[b.k].p
	var T:=g.t
	for q in crew:
		if q.hp<=0: continue
		var s:SBody=q.b
		var on:bool=q.t==t and ld<1.0
		var an:String=q.an
		var p:Vector3=q.p
		var yw:float=q.yaw
		var sp:=1.0
		var G:Dictionary=gun.get(q.t,gun.field)
		if q.sh!=null: q.sh.visible=false
		if kick>.55 and q.t==t: an="cower"
		elif on and q.role==5:
			# dal mucchio alla culatta e ritorno, col proietto fra le braccia
			var lp:=at(G.px.x+.15,G.px.z-1.75)
			var u:=ld*1.15
			var f:=smoothstep(.05,.42,u) if u<.55 else 1.0-smoothstep(.62,1.0,u)
			p=(q.p as Vector3).lerp(lp,f*.86)
			an="walk" if u<.42 or u>.62 and u<1.0 else "idle"
			yw=q.yaw if u<.55 else q.yaw+PI
			if q.sh!=null and u<.5 and q==_carrier(t): q.sh.visible=true
		elif on and q.role==3: an="stab" if ld>.45 and ld<.72 else "crouch"
		elif on and q.role==1: an="crouch"
		elif q.role==0 and b.ready<=0 and q.t==t: an="throw" if false else "idle"
		s.position=s.position.lerp(p,minf(1,dt*7))
		s.rotation.y=lerp_angle(s.rotation.y,yw,minf(1,dt*7))
		s.play(an,.2,sp)
		s.ap.advance(dt)
		if q.sh!=null and q.sh.visible:
			var sk:=s.sk
			sk.force_update_all_bone_transforms()
			var ch:Transform3D=sk.global_transform*sk.get_bone_global_pose(SBody.CHEST)
			q.sh.global_transform=Transform3D(Basis(ch.basis.z,ch.basis.x,ch.basis.y).orthonormalized(),ch*Vector3(-.26,-.02,.30))
			var I:=sk.global_transform.affine_inverse()
			for e in [[SBody.UPL,SBody.LOL,SBody.HAL,1.0],[SBody.UPR,SBody.LOR,SBody.HAR,-1.0]]: Game.Umano.limb(sk,e[0],e[1],e[2],I*(ch*Vector3(e[3]*.17,-.08,.34)),Vector3(e[3],-.8,0))
		elif q.role==9 and not b.queue.is_empty():
			# la cornetta all'orecchio
			var sk:=s.sk
			sk.force_update_all_bone_transforms()
			var hd:=sk.get_bone_global_pose(SBody.HEAD)
			Game.Umano.limb(sk,SBody.UPR,SBody.LOR,SBody.HAR,hd*Vector3(-.13,.02,.04),Vector3(-1,-.6,0))
		elif q.role==2 and q.t==t:
			# una mano sul volantino, che gira quando il pezzo si muove
			var sk:=s.sk
			sk.force_update_all_bone_transforms()
			var a:=b.az*420.0+b.el*260.0
			var hw:=s.to_local(G.n.global_transform*Vector3(.42,.86,-.28))
			Game.Umano.limb(sk,SBody.UPL,SBody.LOL,SBody.HAL,hw+Vector3(0,cos(a)*.07,sin(a)*.07),Vector3(1,-.8,0))
func _carrier(t:String):
	for q in crew:
		if q.t==t and q.role==5 and q.hp>0: return q
	return null
func hit(p:Vector3,pw:float)->void:
	for q in crew:
		if q.hp<=0: continue
		var d:Vector3=q.b.position-p
		var L:=d.length()
		if L<2.2+3.0*pw and randf()<1.25-L/(3.0+3.4*pw):
			q.hp=0
			if q.sh!=null: q.sh.visible=false
			var s:=Sol.new()
			s.team=b.tm
			s.b=q.b
			s.x=q.b.position.x
			s.z=q.b.position.z
			s.y=q.b.position.y
			s.nogun=true
			s.nade=0
			remove_child(q.b)
			g.add_child(q.b)
			g.kill(s,d.normalized()*3.0+Vector3(0,2.5,0),0.0,g._limb_mask(1) if randf()<.4 else 0,1,d*8)
			g.ui.sub("Un servente è caduto")
# --- comandi del giocatore
func input(e:String)->void:
	if seg!=null:
		if e in ["jump","use","aim","fire"]: _seg_end()
		return
	if not sit:
		if e=="use":
			var p:=Vector3(pl.x,pl.y,pl.z)
			for t in ["how","field"]:
				if p.distance_to(gun[t].home-fw*1.4)<2.8:
					sit=true
					if Batt.SH[b.k].p!=t: b.k=1 if t=="how" else 0
					return
		return
	match e:
		"use":
			sit=false
			zoom=false
			var q:Dictionary=gun[Batt.SH[b.k].p]
			var p:=at(q.px.x-1.9,q.px.z-1.9)
			pl.x=p.x
			pl.z=p.z
			pl.y=p.y
			pl.yaw=yaw0()
		"aim": zoom=not zoom
		"knife","reload":
			var o0:String=Batt.SH[b.k].p
			b.k=(b.k+1)%3
			b.auto=false
			if Batt.SH[b.k].p!=o0: b.el=b.lay(0,g.w.tc(0,g.tgt),b.k)[1]
			ld=0.0
			b.ready=maxf(b.ready,1.6)
			g.snd.play("bolt",null,.6,.6)
		"melee":
			b.single=not b.single
			g.ui.sub("Pezzo singolo: per aggiustare il tiro" if b.single else "Tutta la batteria: quattro pezzi con i tuoi stessi dati")
		"jump":
			b.auto=not b.auto and not b.queue.is_empty()
			g.ui.sub("La squadra punta sui dati dell’ordine" if b.auto else "Punti tu")
		"map": pl._map(true)
		"fire": shoot()
func shoot()->void:
	if b.shells[b.k]<=0:
		g.ui.sub("%s: colpi finiti"%Batt.SH[b.k].n)
		return
	if b.ready>0:
		g.snd.play("click",null,.4,.7)
		return
	var n:int=b.shells[b.k]
	if not b.fire(): return
	_boato()
	for e in g.art.coda: if e.get("ob")==b and not e.has("visto"): _segui(gun[Batt.SH[b.k].p].arm.global_transform*Vector3(0,0,gun[Batt.SH[b.k].p].L),e);break
	for e in g.art.coda: if e.get("ob")==b: e.visto=true
	# gli altri tre pezzi della batteria, sparsi nella campagna attorno
	if not b.single:
		for i in mini(3,n-1): _altro(i,rnd(.35,2.2))
func _altro(i:int,dl:float)->void:
	var a:=at([-34.0,31.0,58.0][i],rnd(-6,8),1.6)
	g.get_tree().create_timer(maxf(.02,dl),false).timeout.connect(func():
		if is_instance_valid(self):
			g.fx.sparo(a,(fw+Vector3(0,.5,0)).normalized(),1.7,false)
			g.snd.play("gunf",a,1.3,1.0,45))
# lo sparo del pezzo in primo piano: vampa, rinculo, bossolo
func _boato()->void:
	var t:String=Batt.SH[b.k].p
	var q:Dictionary=gun[t]
	var how:=t=="how"
	kick=1.0
	hop=1.0
	ld=0.0
	_stock()
	var o:Vector3=q.arm.global_transform*Vector3(0,0,q.L)
	var d:Vector3=q.arm.global_basis.z.normalized()
	g.fx.sparo(o,d,2.3 if how else 1.35,true)
	g.snd.play("c77",null,1.25,.62 if how else 1.0)
	if how: g.snd.play("bmc",o,1.2,1.15,40)
	pl.shake=maxf(pl.shake,1.7 if how else 1.0)
	pl.shock=maxf(pl.shock,.16 if how else .07)
	# il proietto pesante, lento, da dietro il pezzo si vede partire
	var m:=MeshInstance3D.new()
	m.mesh=smesh[b.k]
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(m)
	fly.append({"m":m,"p":o,"v":d*float(b.pz().V)*.55,"t":0.0})
	if not how:
		g.get_tree().create_timer(.8,false).timeout.connect(func():
			if is_instance_valid(self):
				g.fx.casing(q.arm.global_transform*Vector3(0,0,-.7),-d*2.0+Vector3(0,1.0,0),5.5,true)
				g.snd.play("metal",null,.4,.8))
# --- la telecamera parte con il proietto e lo segue lungo tutta la parabola, fino allo scoppio
var seg=null
func _segui(o:Vector3,e:Dictionary)->void:
	var m:=MeshInstance3D.new()
	m.mesh=smesh[b.k]
	m.scale=Vector3.ONE*(1.5 if b.k>0 else 2.2)
	add_child(m)
	var P:=Vector3(e.x,g.w.h(e.x,e.z),e.z)
	var D:=Vector2(P.x-o.x,P.z-o.z).length()
	seg={"e":e,"m":m,"o":o,"P":P,"T":float(e.t),"t":0.0,"H":D*tan(b.el)*.25,"fine":-1.0,"yaw":pl.yaw,"cp":o,"r":0.0}
	if panel: panel.visible=false
	g.ui.hint("%s per tornare al pezzo"%Keys.key("jump"),3.5)
func _sp(u:float)->Vector3:
	var a:Vector3=seg.o
	var P:Vector3=seg.P
	return Vector3(lerpf(a.x,P.x,u),lerpf(a.y,P.y,u)+4.0*seg.H*u*(1.0-u),lerpf(a.z,P.z,u))
func _seg_end()->void:
	if seg==null: return
	if is_instance_valid(seg.m): seg.m.queue_free()
	pl.yaw=seg.yaw
	seg=null
	if panel: panel.visible=true
func _seg_step(dt:float)->void:
	if seg==null: return
	seg.t+=dt
	var e:Dictionary=seg.e
	# il punto d'arrivo vero lo da' l'artiglieria quando il colpo entra nella fase finale
	if e.has("sh"): seg.P=(seg.P as Vector3).lerp(e.sh.p,minf(1,dt*9))
	if seg.fine>=0:
		seg.fine+=dt
		# il comandante resta a vedere cadere anche gli altri colpi della salva
		if seg.fine>(2.1 if not osp else 3.2) and (not osp or seg.fine>11.0 or not g.art.coda.any(func(q):return q.has("m") and q.m==e.m) and g.art.sh.all(func(q):return q.b.side!=0 or Vector2(q.p.x-seg.P.x,q.p.z-seg.P.z).length()>45)): _seg_end()
		return
	if seg.t>=seg.T-dt*.5 or e.has("sh") and e.sh.t<=0:
		seg.fine=0.0
		if is_instance_valid(seg.m): seg.m.visible=false
func _seg_cam(dt:float,T:float,sk:float)->void:
	var C:=g.cam
	pl.vm.visible=false
	var u:=clampf(seg.t/seg.T,0,1)
	var p:=_sp(u)
	var v:=(_sp(minf(1,u+.004))-_sp(maxf(0,u-.004))).normalized()
	seg.r+=dt*26.0
	if is_instance_valid(seg.m):
		seg.m.global_position=p
		seg.m.global_basis=Basis(Quaternion(Vector3.UP,v))*Basis(Vector3.UP,seg.r)*Basis().scaled(seg.m.scale)
	var rest:Vector3=seg.P-p
	if rest.length()>30.0 and seg.fine<0:
		var q:=p-v*2.7+Vector3(0,.62,0)
		q.y=maxf(q.y,g.w.h(q.x,q.z)+1.2)
		seg.cp=q
		C.position=q
		var to:=p+v*24.0
		C.look_at(to,Vector3.UP)
		C.rotation+=Vector3(sin(T*31.0)*.0025,sin(T*27.0)*.0025,sin(T*3.0)*.02)
	else:
		# ultimi metri: si resta indietro, a guardare dove cade
		var a:Vector3=seg.cp
		var s:Vector3=seg.P-(seg.P-a).normalized()*Vector3(1,0,1)*24.0
		s.y=maxf(g.w.h(s.x,s.z)+5.0,seg.P.y+7.0)
		C.position=a.lerp(s,minf(1,dt*3.0))
		seg.cp=C.position
		var ck:Vector3=p if seg.fine<0 else seg.P+Vector3(0,1.5,0)
		if C.position.distance_to(ck)>.5: C.quaternion=C.quaternion.slerp(Basis.looking_at(ck-C.position,Vector3.UP).get_rotation_quaternion(),minf(1,dt*12))
		C.rotation+=Vector3(sin(T*47)*.03*sk,sin(T*39)*.02*sk,0)
	C.fov=lerpf(C.fov,62.0,minf(1,dt*8))
# --- telecamera del comandante sulla batteria
var did:Didascalia=null
var mis=null # missione che la squadra sta eseguendo
var fase:=""
var visto:=-1 # tipo di pezzo su cui e' orientata la telecamera
var lt:=1.0 # secondi per ricaricare
func sparato(e:Dictionary,i:int)->void:
	var k:int=e.n
	if b.k!=k: b.k=k
	if i%4==0:
		var q:Dictionary=gun[Batt.SH[k].p]
		var L:=b.lay(e.x,e.z,k)
		b.az=L[0]
		b.el=clampf(L[1],.02,b.pz().mx)
		_punta(q)
		lt=maxf(1.6,Cmd.T[k].gap*3.6)
		if pl.guarda:
			_boato()
			if seg==null: _segui(q.arm.global_transform*Vector3(0,0,q.L),e)
		else: ld=0.0
	elif pl.guarda: _altro(i%4-1,.02)
func _punta(q:Dictionary)->void: q.arm.rotation=Vector3(-b.el,-b.az*3.0,0)
func osserva(dt:float)->void:
	var m=null
	for q in g.art.mis: if q.k=="cmd" and q.side==0 and not q.done: m=q;break
	if m!=null:
		if mis!=m:
			mis=m
			b.k=m.ty
			ld=0.0
			lt=maxf(1.2,(m.dl-Cmd.VOLO[m.ty]-m.t)*.92)
		var L:=b.lay(m.x,m.z,m.ty)
		var T:=maxf(.4,m.dl-Cmd.VOLO[m.ty]-m.t)
		b.az=lerpf(b.az,L[0],minf(1,dt*2.2/T))
		b.el=lerpf(b.el,clampf(L[1],.02,b.pz().mx),minf(1,dt*2.2/T))
		fase="La squadra carica" if ld<.7 else ("Il puntatore regola alzo e direzione" if ld<1 else "Pronti al fuoco")
	else:
		fase="Colpi in volo" if g.art.coda.any(func(q):return q.has("m") and q.m.side==0) else "In attesa del tuo ordine"
	if ld<1.0: ld=minf(1.0,ld+dt/lt)
	b.ready=(1.0-ld)*2.0
	if not pl.guarda: return
	_seg_step(dt)
	_moto(dt,Batt.SH[b.k].p)
# un colpo nemico che cade vicino alla batteria: rumore e terra, ma pezzi e serventi non vengono presi
func vicino(p:Vector3,pw:float)->void:
	g.fx.explode(p,pw,g.sc.ground.wet,false)
	g.snd.play("bma" if pw<.9 else "bmb",p,1.0+pw*.2,rnd(.92,1.07),30)
	pl.shake=maxf(pl.shake,clampf(14*pw/(p.distance_to(g.cam.global_position)+4),0,1.0))
# --- ogni passo di fisica
func step(dt:float)->void:
	_seg_step(dt)
	var t:String=Batt.SH[b.k].p
	var q:Dictionary=gun[t]
	var p:Dictionary=b.pz()
	kick=maxf(0,kick-dt*(.75 if t=="how" else 1.1))
	hop=maxf(0,hop-dt*2.6)
	if b.ready<=0: ld=1.0
	else: ld=clampf(1.0-b.ready/p.rl,0,1)
	# con meno uomini si carica piu' piano
	var full:=mini(int(p.crew)-1,4 if t=="field" else 9)
	if ld<1 and alive_crew(t)<full: b.ready+=dt*(1.0-clampf(float(alive_crew(t))/full,.35,1.0))*.8
	pl.clickq=false
	pl.prompt=null
	pl.vel=Vector2.ZERO
	pl.hitT+=dt
	if pl.hitT>7: pl.hp=minf(maxf(pl.hp,70),pl.hp+dt*2.2)
	if sit and pl.sheet==null and seg==null:
		var fa:=6.0 if pl.key.get("run",false) else 1.0
		var ax:=float(pl.key.get("right",false))-float(pl.key.get("left",false))
		var ay:=float(pl.key.get("fwd",false))-float(pl.key.get("back",false))
		if ax!=0 or ay!=0: b.auto=false
		b.az=clampf(b.az+ax*dt*.0020*fa,-.070,.070)
		b.el=clampf(b.el+ay*dt*.0034*fa*(1.0 if t=="how" else .45),.02,p.mx)
		if (ax!=0 or ay!=0) and randf()<dt*7: g.snd.play("click",null,.12,1.5)
		if b.auto and not b.queue.is_empty():
			var o:Dictionary=b.queue[0]
			var L:=b.lay(o.x,o.z,b.k)
			b.az=move_toward(b.az,L[0],dt*.006)
			b.el=move_toward(b.el,clampf(L[1],.02,p.mx),dt*.016)
	if sit:
		var s:=at(q.px.x-1.15,q.px.z-1.35)
		pl.x=s.x
		pl.z=s.z
		pl.y=s.y
	_moto(dt,t)
	_fine_passo(dt)
# canna, rinculo sulla culla, affusto che sobbalza e si pianta, serventi, proietti in partenza
func _moto(dt:float,t:String)->void:
	if osp:
		kick=maxf(0,kick-dt*(.75 if t=="how" else 1.1))
		hop=maxf(0,hop-dt*2.6)
	for e in ["field","how"]:
		var G:Dictionary=gun[e]
		var me:bool=e==t
		var kk:=(kick if me else 0.0)
		var rc:=(1.0-pow(1.0-kk,3.0) if kk<.80 else (1.0-kk)*5.0)*(1.05 if e=="how" else .95)
		var ev:float=b.el if me else (.30 if e=="how" else .10)
		G.arm.rotation=Vector3(-ev,-b.az*3.0 if me else 0.0,0)
		G.arm.position=Vector3(0,G.H,0)-G.arm.basis.z*rc
		var h2:=hop if me else 0.0
		G.n.position=G.home-fw*(.10*sin(minf(1,h2)*PI))+Vector3(0,.045*absf(sin(h2*9.0))*h2,0)
		G.n.rotation.x=-.022*h2*sin(h2*7.0)
	_act_crew(dt)
	_stock()
	for f in fly.duplicate():
		f.t+=dt
		f.v.y-=9.81*dt
		f.p+=f.v*dt
		f.m.global_position=f.p
		f.m.global_basis=Basis(Quaternion(Vector3.UP,f.v.normalized()))
		if f.t>2.4:
			f.m.queue_free()
			fly.erase(f)
func _fine_passo(dt:float)->void:
	# fuoco di controbatteria nemico: cerca i pezzi ma non li trova, cade sempre a distanza
	cbT-=dt
	if cbT<0 and g.t>g.zero-10 and g.over==0:
		cbT=rnd(38,85)
		var a0:=rnd(-1,1)*26.0
		for i in randi_range(2,4):
			var a:=at(a0+signf(a0+.01)*rnd(26,60),rnd(20,90) if randf()<.6 else -rnd(34,70))
			var gb:Dictionary=Art.GUN["field" if randf()<.6 else "how"].duplicate()
			gb.side=1-b.tm
			gb.k="field" if gb.p<.8 else "how"
			gb.brg=0.0
			g.art.coda.append({"t":1.5+i*rnd(1.2,3.5),"b":gb,"x":a.x,"z":a.z,"shr":0,"ob":null,"n":0,"cb":self})
	# ferito: qui nessun portaferiti, lo soccorre la squadra
	if pl.dy!=null and pl.dy.call>0 and pl.dy.t-pl.dy.call>5.5 and crew.any(func(r):return r.hp>0):
		pl.saved()
func walk(dt:float)->void:
	# in piedi si gira soltanto attorno ai pezzi
	var d:=Vector2(pl.x-c.x,pl.z-c.z)
	if d.length()>15.0:
		d=d.normalized()*15.0
		pl.x=c.x+d.x
		pl.z=c.z+d.y
	pl.prompt=null
	for t in ["how","field"]:
		if Vector3(pl.x,pl.y,pl.z).distance_to(gun[t].home-fw*1.4)<2.8: pl.prompt="% per prendere posto al pezzo"
func cam(dt:float,T:float,sk:float)->void:
	# il comandante vede prima la vampa e il rinculo, poi la telecamera parte dietro al proietto
	if seg!=null and (not osp or seg.t>.8 or seg.fine>=0):
		_seg_cam(dt,T,sk)
		return
	var q:Dictionary=gun[Batt.SH[b.k].p]
	var C:=g.cam
	pl.vm.visible=false
	pl.pitch=clampf(pl.pitch,-.75,.9)
	var e:=at(q.px.x-1.75,q.px.z-2.75,1.62)
	if osp:
		# di fianco alla coda dell'affusto, libero da pali e casse
		var how:bool=Batt.SH[b.k].p=="how"
		e=at(q.px.x+(4.0 if how else -.7),q.px.z-(5.6 if how else 5.0),2.75 if how else 2.15)
		if visto!=b.k:
			visto=b.k
			var u:Vector3=q.home-e
			pl.yaw=atan2(u.x,u.z)
			pl.pitch=-.13
	C.position=C.position.lerp(e,minf(1,dt*6)) if C.position.distance_to(e)<30 else e
	C.rotation=Vector3(pl.pitch+sin(T*47)*.03*sk,pl.yaw+PI+sin(T*39)*.024*sk,sin(T*31)*.03*sk)
	C.fov=lerpf(C.fov,24.0 if zoom else 68.0,minf(1,dt*8))
# --- pannello: ordine, tavola di tiro, cannocchiale panoramico, livella
class Pannello extends Control:
	var z
	var ft:Font
	var T:=0.0
	const CR:=Color("#e9e1cd")
	const DM:=Color("#c9bfa6")
	func _process(dt:float)->void:
		T+=dt
		visible=is_instance_valid(z) and z.sit and z.seg==null and z.pl.alive and z.pl.sheet==null
		if visible: queue_redraw()
	func tx(p:Vector2,s:String,n:int,c:=CR,w:=-1.0)->void:
		draw_string_outline(ft,p,s,HORIZONTAL_ALIGNMENT_LEFT,w,n,3,Color(0,0,0,.40))
		draw_string(ft,p,s,HORIZONTAL_ALIGNMENT_LEFT,w,n,c)
	func _draw()->void:
		var b=z.b
		var s:=size
		var P:Dictionary=b.pz()
		var o=null if b.queue.is_empty() else b.queue[0]
		var L=b.lay(o.x,o.z,b.k) if o!=null else null
		# fascia scura dietro gli strumenti
		draw_rect(Rect2(s.x*.5-280,s.y-288,1010,254),Color(.03,.028,.022,.60))
		draw_rect(Rect2(0,s.y-34,s.x,34),Color(.03,.028,.022,.72))
		# foglio d'ordine e voci al telefono, in alto a sinistra
		var x:=32.0
		var y:=150.0
		draw_rect(Rect2(x-12,y-26,430,150),Color(.03,.028,.022,.55))
		if o!=null:
			tx(Vector2(x,y),"%s — %d colpi su %d"%[o.who,mini(o.fired,o.n),o.n],19)
			tx(Vector2(x,y+26),"%s, quadrato %s"%[b.SH[o.k].n,Cmd._grid(o.x,o.z)],17,CR if o.k==b.k else Color("#d8663a"))
			tx(Vector2(x,y+56),"Direzione  %s"%b.t_az(L[0]),18)
			tx(Vector2(x,y+80),"Distanza   %s"%b.t_d(L[2]),18)
			tx(Vector2(x,y+106),"l’alzo si legge sulla tavola di tiro",14,DM)
		else:
			tx(Vector2(x,y),"In attesa di ordini",19)
			tx(Vector2(x,y+26),"%s apre la carta: puoi scegliere tu il bersaglio"%Keys.key("map"),15,DM)
		var yy:=y+160
		for i in b.log.size():
			var e=b.log[b.log.size()-1-i]
			var a:=clampf(1.0-(z.g.t-e[1])/26.0,0,1)
			if a>0: tx(Vector2(x,yy+i*23),e[0],16,Color(CR.r,CR.g,CR.b,a))
		# tavola di tiro
		var X:=s.x-292
		var Y0:=150.0
		draw_rect(Rect2(X-14,Y0-28,276,292),Color(.68,.63,.50,.90))
		var ink:=Color(.08,.06,.04)
		draw_string(ft,Vector2(X,Y0-6),"Tavola di tiro",HORIZONTAL_ALIGNMENT_LEFT,-1,18,ink)
		draw_string(ft,Vector2(X,Y0+12),P.n,HORIZONTAL_ALIGNMENT_LEFT,246,13,Color(.25,.20,.14))
		draw_string(ft,Vector2(X,Y0+34),"distanza",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(.3,.24,.16))
		draw_string(ft,Vector2(X+98,Y0+34),"alzo",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(.3,.24,.16))
		draw_string(ft,Vector2(X+190,Y0+34),"durata",HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color(.3,.24,.16))
		var mid:float=L[2] if L!=null else b.DIST
		var st:=50.0*(.9144 if b.P.dist=="iarde" else 1.0)
		var i0:=roundi(mid/st)
		for i in 9:
			var d:float=(i0-4+i)*st
			var e:float=.5*asin(clampf(d*b.G9/(P.V*P.V),0,1))
			var yl:=Y0+58+i*22
			if absf(d-mid)<=st*.5 and L!=null: draw_rect(Rect2(X-6,yl-16,258,21),Color(.62,.12,.06,.22))
			draw_string(ft,Vector2(X,yl),b.t_d(d),HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
			draw_string(ft,Vector2(X+98,yl),b.t_el(e),HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
			draw_string(ft,Vector2(X+190,yl),"%.1f s"%b.tof(e,P.V),HORIZONTAL_ALIGNMENT_LEFT,-1,16,ink)
		# cannocchiale panoramico: il paletto torna sul filo verticale quando la direzione e' quella giusta
		var c:=Vector2(s.x*.5-150,s.y-160)
		var R:=88.0
		draw_circle(c,R+7,Color(.02,.02,.018,.92))
		draw_circle(c,R,Color(.55,.57,.52,.95))
		draw_rect(Rect2(c.x-R*.94,c.y+R*.28,R*1.88,R*.06),Color(.30,.29,.22))
		var off:=0.0
		if L!=null: off=clampf((L[0]-b.az)*5200.0,-R*1.4,R*1.4)
		if absf(off)<R*.9:
			for q in 5: draw_rect(Rect2(c.x+off-3,c.y+R*.30-(q+1)*13,6,13),Color(.62,.10,.06) if q%2 else Color(.93,.91,.85))
		draw_line(c-Vector2(0,R*.95),c+Vector2(0,R*.95),Color(0,0,0,.85),1.5,true)
		draw_line(c-Vector2(R*.95,0),c+Vector2(R*.95,0),Color(0,0,0,.5),1.0,true)
		draw_arc(c,R+3,0,TAU,72,Color(.30,.24,.12),7,true)
		for i in 36: draw_line(c+Vector2.from_angle(i*TAU/36+b.az*40)*(R+1),c+Vector2.from_angle(i*TAU/36+b.az*40)*(R+6),Color(.9,.85,.7),1.2,true)
		tx(c+Vector2(-R,R+30),"Direzione  %s"%b.t_az(b.az),18)
		tx(c+Vector2(-R,-R-16),b.P.sight,14,DM)
		# livella dell'alzo: la bolla e' in centro quando la canna ha l'alzo della tavola
		var v:=Vector2(s.x*.5+60,s.y-160)
		draw_rect(Rect2(v.x,v.y-16,220,32),Color(.12,.10,.05,.95))
		draw_rect(Rect2(v.x+8,v.y-9,204,18),Color(.60,.72,.36,.9))
		var bo:=0.0
		if L!=null: bo=clampf((L[1]-b.el)*2600.0,-96,96)
		draw_set_transform(Vector2(v.x+110+bo+sin(T*3)*.6,v.y),0,Vector2(2.3,1))
		draw_circle(Vector2.ZERO,7.5,Color(.90,.96,.72))
		draw_set_transform(Vector2.ZERO)
		for q in [-20,20]: draw_line(Vector2(v.x+110+q,v.y-9),Vector2(v.x+110+q,v.y+9),Color(.05,.05,.02),2)
		tx(v+Vector2(0,R+30),"Alzo  %s"%b.t_el(b.el),18)
		tx(v+Vector2(0,-26),"Livella dell’alzo",14,DM)
		var rd:String="PRONTO" if b.ready<=0 else "si carica… %d s"%ceili(b.ready)
		tx(v+Vector2(0,44),rd,22,CR if b.ready<=0 else Color("#d8663a"))
		# proietti
		var bx:=s.x*.5+320
		for i in 3:
			var on:bool=i==b.k
			tx(Vector2(bx,s.y-196+i*42),"%s  %d"%[b.SH[i].n,b.shells[i]],18 if on else 16,CR if on else Color("#a89d84"))
			if on: tx(Vector2(bx,s.y-178+i*42),b.SH[i].d,13,DM,430)
		tx(Vector2(bx,s.y-66),"Pezzo singolo" if b.single else "Tutta la batteria, quattro pezzi",16)
		var kk:=Callable(Keys,"key")
		tx(Vector2(maxf(20,s.x*.5-560),s.y-12),"%s %s direzione   %s %s alzo   %s veloce   %s fuoco   %s proietto   %s pezzo o batteria   %s punta la squadra   %s carta   %s alzati"%[kk.call("left"),kk.call("right"),kk.call("fwd"),kk.call("back"),kk.call("run"),kk.call("fire"),kk.call("knife"),kk.call("melee"),kk.call("jump"),kk.call("map"),kk.call("use")],14,DM)

# didascalia per il comandante che guarda la batteria
class Didascalia extends Control:
	var z
	var ft:Font
	func _process(_dt:float)->void:
		visible=is_instance_valid(z) and z.pl.alive and z.pl.guarda and z.g.ui.hudon
		if visible: queue_redraw()
	func tx(p:Vector2,s:String,n:int,c:Color)->void:
		draw_string_outline(ft,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,4,Color(0,0,0,.6))
		draw_string(ft,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,n,c)
	func _draw()->void:
		var b=z.b
		var y:=size.y-116.0
		draw_rect(Rect2(20,y-30,560,116),Color(.03,.028,.022,.55))
		tx(Vector2(34,y),b.P[b.SH[b.k].p].n,23,Color("#e9e1cd"))
		var m=z.mis
		if m!=null and (not m.done or z.fase=="Colpi in volo"):
			tx(Vector2(34,y+26),"%s sul quadrato %s, colpi partiti %d su %d"%[Cmd.T[m.ty].n,Cmd._grid(m.x,m.z),m.q.c-m.n,m.q.c],17,Color("#c9bfa6"))
		tx(Vector2(34,y+51),z.fase if z.seg==null else ("In volo: arrivo fra %d s"%ceili(maxf(0,z.seg.T-z.seg.t)) if z.seg.fine<0 else "A segno"),18,Color("#e0a050"))
		tx(Vector2(34,y+74),"%s torna al tuo posto   mouse per guardare attorno"%Keys.key("pezzo"),14,Color("#a89d84"))
