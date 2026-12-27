class_name FX extends Node3D
# Polvere, fumo, sangue, schegge: poche particelle vere sulla scheda grafica, macchie proiettate, luci brevi
var g:Game
var w:World
var P:={}
var lights:Array=[]
var decs:Array[Decal]=[]
var di:=0
var dirt:Color
var dust:Color
var glow:Texture2D
var wetm:ImageTexture # rugosita' bassa: il sangue fresco riflette
var pools:Array=[]
static func rnd(a:float,b:float)->float:
	return a+randf()*(b-a)
static func rv(s:float)->Vector3:
	return Vector3(randf()-.5,randf()-.5,randf()-.5)*2.0*s
func _sys(n:String,sh:String,tex:String,amount:int,pr:Dictionary,mt:Dictionary)->void:
	var p:=GPUParticles3D.new()
	p.amount=int(amount*g.Q.part)
	p.lifetime=16.0
	p.emitting=false
	p.one_shot=false
	p.fixed_fps=0
	p.interpolate=false
	p.local_coords=false
	p.visibility_aabb=AABB(Vector3(-1300,-150,-1300),Vector3(2600,600,2600))
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n in ["smoke","flame","terra"]:
		p.draw_order=GPUParticles3D.DRAW_ORDER_VIEW_DEPTH
	var m:=ShaderMaterial.new()
	m.shader=load("res://shaders/part.gdshader")
	for k in pr:
		m.set_shader_parameter(k,pr[k])
	p.process_material=m
	var q:=QuadMesh.new()
	q.size=Vector2(2,2)
	var s:=ShaderMaterial.new()
	s.shader=load("res://shaders/%s.gdshader"%sh)
	if tex.contains("+"):
		# due sequenze simulate, scelte a caso da ogni particella
		var L:=tex.split("+")
		for i in 2:
			s.set_shader_parameter("a%d"%(i+1),load("res://tex/fx_%s_a.png"%L[i]))
			s.set_shader_parameter("b%d"%(i+1),load("res://tex/fx_%s_b.png"%L[i]))
	else:
		s.set_shader_parameter("tex",load("res://tex/%s.png"%tex))
	for k in mt:
		s.set_shader_parameter(k,mt[k])
	if n=="clod":
		# zolle vere, sfaccettate, che rotolano in aria
		var sm:=SphereMesh.new()
		sm.radius=1.0;sm.height=2.0;sm.radial_segments=6;sm.rings=3
		var a:=sm.get_mesh_arrays()
		var P:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
		for i in P.size(): P[i]*=1.0+.7*g.w.noise.get_noise_3dv(P[i]*2.1)
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		for i in a[Mesh.ARRAY_INDEX]: st.add_vertex(P[i])
		st.generate_normals()
		var am:=st.commit()
		am.surface_set_material(0,s)
		s.set_shader_parameter("tex",load("res://tex/brown_mud_rocks_01_d.webp"))
		p.draw_pass_1=am
	else:
		q.material=s
		p.draw_pass_1=q
	add_child(p)
	P[n]=p
func setup(game:Game)->void:
	g=game
	w=g.w
	var gr:Dictionary=w.sc.ground
	var c:=Color(gr.mud).srgb_to_linear()
	dirt=c.lerp(Color(.5,.47,.38),gr.chalk*.5)*.55
	dirt.a=1
	dust=c.lerp(Color(.62,.60,.52),gr.chalk*.75)*.9
	dust.a=1
	_sys("terra","p_terra","terra1+terra2",70,{"grav":0.0,"drag":0.0,"grow":1.0},{"soft":1.2})
	_sys("smoke","p_smoke","fumo1+fumo2",1500,{"grav":-.12,"drag":1.15,"grow":.45},{"soft":.9})
	_sys("flame","p_flame","fuoco1+fuoco2",1100,{"grav":-2.6,"drag":1.5,"grow":.6},{"emis":4.2,"soft":.25})
	_sys("vampa","p_flame","vampa+fuoco2",160,{"grav":-1.0,"drag":3.0,"grow":.5},{"emis":7.0,"soft":.12})
	_sys("drop","p_drop","drop",4200,{"grav":9.8,"drag":.12,"grow":1.0,"stretch":true},{"stretch":true,"fr":1.0})
	_sys("clod","p_clod","clod",1300,{"grav":9.8,"drag":.10,"grow":1.0},{"fr":2.0})
	_sys("spark","p_spark","glow",500,{"grav":5.0,"drag":.9,"grow":1.0,"stretch":true},{"emis":14.0,"stretch":true,"fr":1.0})
	_sys("flash","p_spark","muzzle",70,{"drag":2.0,"grow":.4},{"emis":9.0,"fr":1.0})
	for i in 9:
		var l:=OmniLight3D.new()
		l.visible=false
		l.shadow_enabled=i<2 and g.qi>1
		l.omni_attenuation=1.4
		l.light_volumetric_fog_energy=2.0
		add_child(l)
		lights.append([l,0.0,1.0,0.0])
	var im:=Image.create(4,4,false,Image.FORMAT_RGB8)
	im.fill(Color(1,.40,0))
	wetm=ImageTexture.create_from_image(im)
	# macchie di sangue sempre presenti in memoria: se una texture entra o esce, il motore ricompone tutto il foglio delle decalcomanie
	for i in 8:
		var d:=Decal.new()
		d.visible=false
		d.texture_albedo=World.tx("blood%d.png"%i)
		d.texture_normal=World.tx("blood%d_n.png"%i)
		d.texture_orm=wetm
		add_child(d)
	for i in int(170*g.Q.part):
		var d:=Decal.new()
		d.visible=false
		d.distance_fade_enabled=true
		d.distance_fade_begin=26
		d.distance_fade_length=8
		d.upper_fade=.3
		d.lower_fade=.3
		d.normal_fade=.15
		add_child(d)
		decs.append(d)
func add(n:String,p:Vector3,v:Vector3,s0:float,s1:float,life:float,c:Color,a:=1.0)->void:
	(P[n] as GPUParticles3D).emit_particle(Transform3D(Basis(),p),v,c,Color(s0,s1,life,a),GPUParticles3D.EMIT_FLAG_POSITION|GPUParticles3D.EMIT_FLAG_VELOCITY|GPUParticles3D.EMIT_FLAG_COLOR|GPUParticles3D.EMIT_FLAG_CUSTOM)
# bossoli d'ottone: volano, rimbalzano e restano a terra
var cas:Array=[]
var casm:MultiMesh
var ci:=0
# fissa = di mitragliatrice o cannone: resta a terra per tutta la battaglia. Quelli delle altre armi spariscono dopo un minuto
func casing(p:Vector3,v:Vector3,k:=1.0,fissa:=false)->void:
	if not near(p,22):
		return
	if casm==null:
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var pr:=[[0.0,0.0],[.0060,0.0],[.0060,.0015],[.0052,.0022],[.0058,.0032],[.0055,.042],[.0040,.048],[.0040,.056],[.0034,.056]]
		for i in 10:
			var a0:=i*TAU/10
			var a1:=(i+1)*TAU/10
			for j in pr.size()-1:
				var Q:=[Vector3(cos(a0)*pr[j][0],pr[j][1]-.028,sin(a0)*pr[j][0]),Vector3(cos(a1)*pr[j][0],pr[j][1]-.028,sin(a1)*pr[j][0]),Vector3(cos(a0)*pr[j+1][0],pr[j+1][1]-.028,sin(a0)*pr[j+1][0]),Vector3(cos(a1)*pr[j+1][0],pr[j+1][1]-.028,sin(a1)*pr[j+1][0])]
				for q in [0,2,1,1,2,3]:
					st.add_vertex(Q[q])
		st.generate_normals()
		var m:=StandardMaterial3D.new()
		m.albedo_color=Color(.72,.50,.19)
		m.metallic=.92
		m.roughness=.34
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		var me:=st.commit()
		me.surface_set_material(0,m)
		casm=MultiMesh.new()
		casm.transform_format=MultiMesh.TRANSFORM_3D
		casm.mesh=me
		casm.instance_count=160
		for i in 160:
			casm.set_instance_transform(i,Transform3D(Basis(),Vector3(0,-500,0)))
			cas.append(null)
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=casm
		mi.custom_aabb=AABB(Vector3(-200,-100,-300),Vector3(400,300,600))
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	cas[ci%160]={"p":p,"v":v,"b":Basis.from_euler(rv(3)),"w":rv(22),"k":k,"n":0,"fx":fissa,"t":0.0}
	ci+=1
func _cases(dt:float)->void:
	for i in cas.size():
		var c=cas[i]
		if c==null: continue
		c.t+=dt
		if c.n>3:
			if c.t>60.0: _via(i)
			continue
		# fuori dal campo, o nel vuoto: non c'e' terreno su cui posarsi
		if c.t>6.0:
			_via(i)
			continue
		c.v.y-=9.8*dt
		c.p+=c.v*dt
		c.b=(Basis.from_euler(c.w*dt)*c.b).orthonormalized()
		var h:float=w.hs(c.p.x,c.p.z,c.p.y+.12)+.006*c.k
		if c.p.y<h:
			c.p.y=h
			c.n+=1
			if c.n==1 and randf()<.6:
				g.snd.play("case",c.p,.30,rnd(.9,1.2),2.2)
			c.v=Vector3(c.v.x*.45,absf(c.v.y)*.32,c.v.z*.45)
			c.w*=.5
			if c.n>3 or absf(c.v.y)<.25:
				c.n=9
				c.b=Basis(Vector3.UP,randf()*6.28)*Basis(Vector3.RIGHT,PI/2)
				if c.fx:
					_deposita(c)
					_via(i)
					continue
		casm.set_instance_transform(i,Transform3D(c.b.scaled(Vector3.ONE*c.k),c.p))
func _via(i:int)->void:
	cas[i]=null
	casm.set_instance_transform(i,Transform3D(Basis(),Vector3(0,-500,0)))
# mucchi di bossoli accanto alle mitragliatrici: un gruppo ogni sei metri, disegnato solo da vicino
const NMUC:=1500
var muc:={}
var mucm:ArrayMesh
func _deposita(c:Dictionary)->void:
	var k:=Vector2i(floori(c.p.x/6.0),floori(c.p.z/6.0))
	if not muc.has(k):
		if mucm==null:
			var st:=SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pr:=[[.0060,-.028],[.0055,.014],[.0038,.020],[.0036,.028]]
			for i in 6:
				var a0:=i*TAU/6
				var a1:=(i+1)*TAU/6
				for j in 3:
					var Q:=[Vector3(cos(a0)*pr[j][0],pr[j][1],sin(a0)*pr[j][0]),Vector3(cos(a1)*pr[j][0],pr[j][1],sin(a1)*pr[j][0]),Vector3(cos(a0)*pr[j+1][0],pr[j+1][1],sin(a0)*pr[j+1][0]),Vector3(cos(a1)*pr[j+1][0],pr[j+1][1],sin(a1)*pr[j+1][0])]
					for q in [0,2,1,1,2,3]: st.add_vertex(Q[q])
				for q in [Vector3(cos(a0)*.006,-.028,sin(a0)*.006),Vector3(cos(a1)*.006,-.028,sin(a1)*.006),Vector3(0,-.028,0)]: st.add_vertex(q)
			st.generate_normals()
			mucm=st.commit()
			mucm.surface_set_material(0,casm.mesh.surface_get_material(0))
		var m:=MultiMesh.new()
		m.transform_format=MultiMesh.TRANSFORM_3D
		m.mesh=mucm
		m.instance_count=NMUC
		m.visible_instance_count=0
		var mi:=MultiMeshInstance3D.new()
		mi.multimesh=m
		mi.position=Vector3(k.x*6.0+3.0,c.p.y,k.y*6.0+3.0)
		mi.custom_aabb=AABB(Vector3(-4,-4,-4),Vector3(8,8,8))
		mi.visibility_range_end=30.0
		mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		muc[k]={"m":m,"o":mi.position,"p":PackedVector3Array(),"i":0}
	var e:Dictionary=muc[k]
	var n:int=e.i%NMUC
	e.i+=1
	if e.p.size()<=n: e.p.append(c.p)
	else: e.p[n]=c.p
	e.m.set_instance_transform(n,Transform3D(c.b.scaled(Vector3.ONE*c.k),c.p-e.o))
	e.m.visible_instance_count=e.p.size()
# il suolo e' cambiato: i bossoli rimasti senza terreno sotto spariscono
func smosso(q:Vector3)->void:
	for i in cas.size():
		var c=cas[i]
		if c!=null and c.n>3 and absf(c.p.x-q.x)<q.z and absf(c.p.z-q.y)<q.z and absf(c.p.y-w.hs(c.p.x,c.p.z,c.p.y+.12))>.05: _via(i)
	for k in muc:
		if absf(k.x*6.0+3.0-q.x)>q.z+3.0 or absf(k.y*6.0+3.0-q.y)>q.z+3.0: continue
		var e:Dictionary=muc[k]
		for i in e.p.size():
			var p:Vector3=e.p[i]
			if p.y>-90 and absf(p.x-q.x)<q.z and absf(p.z-q.y)<q.z and absf(p.y-w.hs(p.x,p.z,p.y+.12))>.05:
				e.p[i]=Vector3(p.x,-99,p.z)
				e.m.set_instance_transform(i,Transform3D(Basis(),Vector3(0,-500,0)))
func light(p:Vector3,e:float,r:float,life:float,c:=Color(1,.62,.28))->void:
	var b:=0
	for i in lights.size():
		if lights[i][1]<=0:
			b=i
			break
		elif lights[i][3]*lights[i][1]<lights[b][3]*lights[b][1]:
			b=i
	var l:OmniLight3D=lights[b][0]
	l.position=p
	l.omni_range=r
	l.light_color=c
	l.light_energy=e
	l.visible=true
	lights[b][1]=1.0
	lights[b][2]=life
	lights[b][3]=e
func near(p:Vector3,d:float)->bool:
	return p.distance_squared_to(g.cam.global_position)<d*d
# pozza sotto un corpo: parte piccola e si allarga per mezzo minuto
func pool(p:Vector3,mx:float)->void:
	if decs.is_empty() or not near(p,40):
		return
	decal(p,w.normal(p.x,p.z),.25)
	var d:=decs[(di-1)%decs.size()]
	d.texture_albedo=World.tx("blood%d.png"%(6+randi()%2))
	d.texture_normal=World.tx("blood%d_n.png"%(6+randi()%2))
	d.modulate=Color(.80,.42,.30)
	pools.append([d,0.0,mx,d.position])
func update(dt:float)->void:
	_aria(dt)
	_onde(dt)
	_cases(dt)
	if not frag.is_empty():
		_frags(dt)
	for q in pools:
		q[1]+=dt/26.0
		var s:float=lerpf(.25,q[2],1.0-pow(1.0-minf(1,q[1]),2.2))
		q[0].size=Vector3(s,.6,s*.9)
	pools=pools.filter(func(q):return q[1]<1.0 and q[0].position.is_equal_approx(q[3]))
	for l in lights:
		if l[1]>0:
			l[1]-=dt/l[2]
			var o:OmniLight3D=l[0]
			if l[1]<=0:
				o.visible=false
			else:
				o.light_energy=l[3]*l[1]*l[1]
func decal(p:Vector3,n:Vector3,s:float)->void:
	if decs.is_empty():
		return
	var d:=decs[di%decs.size()]
	di+=1
	var i:=randi()%8
	d.texture_albedo=World.tx("blood%d.png"%i)
	d.texture_normal=World.tx("blood%d_n.png"%i)
	d.texture_orm=wetm
	d.size=Vector3(s,.5,s)
	d.modulate=Color(rnd(.55,.95),.45,.34)
	d.albedo_mix=.96
	var y:=n.normalized()
	var x:=y.cross(Vector3(rnd(-1,1),rnd(-.3,.3),rnd(-1,1))).normalized()
	d.transform=Transform3D(Basis(x,y,x.cross(y)),p)
	d.visible=true
# schizzo di sangue: gocce, nebbia rossa e macchie dove cadono davvero
func blood(p:Vector3,d:Vector3,k:=1.0)->void:
	if not near(p,95):
		return
	var n:=int(9*k)+4
	for i in n:
		var v:=d*rnd(.6,4.6)*minf(k,2.2)+rv(1.5)*sqrt(k)+Vector3(0,rnd(.2,2.0),0)
		add("drop",p,v,rnd(.005,.016),.004,rnd(.5,1.1),Color(rnd(.16,.30),.008,.006))
	for i in int(2+2*k):
		add("smoke",p+rv(.05),d*rnd(.3,1.9)+rv(.4),.05,rnd(.16,.36)*sqrt(k),rnd(.18,.42),Color(.17,.008,.007),.42)
	if near(p,30):
		for i in 1+int(k):
			var v:=d*rnd(1,4.5)+rv(1.2)+Vector3(0,.8,0)
			var t:=.0
			var q:=p
			while t<1.1:
				t+=.09
				q=p+v*t+Vector3(0,-4.9*t*t,0)
				if q.y<w.h(q.x,q.z):
					break
			decal(Vector3(q.x,w.h(q.x,q.z),q.z),w.normal(q.x,q.z),rnd(.3,.75)*sqrt(k))
func spurt(p:Vector3,d:Vector3,k:float)->void:
	# getto arterioso: gocce fitte con la stessa spinta, cosi' formano un filo continuo che ricade
	var v:=d*(1.5+3.9*k)
	var n:=int(6+10*k)
	for i in n:
		var u:=float(i)/n
		add("drop",p+rv(.006)+v*u*.028,v*rnd(.94,1.05)+rv(.10+.10*k),rnd(.005,.015)*(.6+.6*k),.004,rnd(.7,1.1),Color(rnd(.20,.30),.009,.006))
	for i in 3:
		add("drop",p,v*rnd(.5,1.2)+rv(.7),rnd(.004,.009),.003,rnd(.5,.9),Color(.24,.008,.006))
	if randf()<.25:
		add("smoke",p+d*.05,v*.35,.03,.16,.28,Color(.18,.008,.006),.35)
	if randf()<.30:
		# dove ricade davvero
		var t:=0.0
		var q:=p
		while t<1.2:
			t+=.06
			q=p+v*t+Vector3(0,-4.9*t*t,0)
			if q.y<w.h(q.x,q.z):
				break
		w.stain(q.x,q.z,rnd(.14,.34),0,.7)
		if randf()<.35 and near(q,22):
			decal(Vector3(q.x,w.h(q.x,q.z),q.z),w.normal(q.x,q.z),rnd(.25,.6))
# --- acqua mossa: cerchi sulla superficie, corona di schizzi. Si spegne dalle impostazioni della grafica
var onde:Array=[]
var ondet:=0.0
func onda(x:float,z:float,a:float)->void:
	# oltre i trenta metri i cerchi non si vedono: far lavorare lo shader per loro sarebbe fatica buttata
	if not g.ui.acqua or w.acque.is_empty() or not near(Vector3(x,g.cam.global_position.y,z),30): return
	if onde.size()>=24: onde.pop_front()
	onde.append(Vector4(x,z,ondet,a))
func _onde(dt:float)->void:
	if onde.is_empty(): return
	ondet+=dt
	if not g.ui.acqua: onde.clear()
	while not onde.is_empty() and ondet-onde[0].z>3.6: onde.pop_front()
	var a:=onde.duplicate()
	var n:=a.size()
	a.resize(24)
	for i in range(n,24): a[i]=Vector4(0,0,-99,0)
	for m in w.acque:
		m.set_shader_parameter("onde",a)
		m.set_shader_parameter("nonde",n)
		m.set_shader_parameter("ora",ondet)
	if n==0: ondet=0.0
func spruzzo(p:Vector3,k:float)->void:
	onda(p.x,p.z,clampf(k,.25,2.2))
	if not near(p,80): return
	var c:=Color(.36,.34,.29)
	for i in int(18*k)+8:
		var a:=randf()*TAU
		var r:=rnd(.1,.55)
		add("drop",p,Vector3(cos(a)*r*2.2,rnd(1.3,3.8),sin(a)*r*2.2)*sqrt(k),rnd(.007,.022)*sqrt(k),.005,rnd(.45,.95),c*rnd(1.0,1.7))
	# la colonna sottile che sale dal buco
	for i in int(9*k)+4: add("drop",p+rv(.015),Vector3(rnd(-.18,.18),rnd(2.4,5.2)*sqrt(k),rnd(-.18,.18)),rnd(.012,.030)*sqrt(k),.008,rnd(.6,1.1),c*1.35)
	add("smoke",p+Vector3(0,.04,0),Vector3(rnd(-.2,.2),rnd(.4,.9),rnd(-.2,.2))*sqrt(k),.03,rnd(.10,.20)*sqrt(k),rnd(.25,.45),Color(.42,.41,.38),.16)
# il fango non schizza come l'acqua: grumi opachi e pesanti, bassi, che ricadono subito
func fango(p:Vector3,n:Vector3,k:float)->void:
	var q:=sqrt(k)
	for i in int(13*k)+3:
		add("clod",p+rv(.02),(n*rnd(.7,3.4)+rv(1.0)+Vector3(0,rnd(0,.9),0))*q,rnd(.005,.019)*q,.004,rnd(.45,.95),dirt*rnd(.42,.80))
	for i in 3:
		add("clod",p,(n*rnd(.5,1.8)+rv(.6))*q,rnd(.022,.040)*q,.012,rnd(.4,.8),dirt*rnd(.45,.70))
	if n.y>.35:
		add("terra",p,Vector3.ZERO,rnd(.30,.50)*k,rnd(.45,.70)*k,rnd(.28,.45),dirt*.7,.85)
	add("smoke",p,n*rnd(.3,.9)*k,.05,rnd(.16,.32)*k,rnd(.35,.7),dust*.8,.22)
func impact(p:Vector3,n:Vector3,k:=1.0)->void:
	if not near(p,110):
		return
	if g.ui.acqua:
		var wl:=w.acqua(p.x,p.z)
		if wl>p.y-.04:
			spruzzo(Vector3(p.x,wl,p.z),.75*k)
			if near(p,45): g.snd.play("acqua",p,.55,rnd(.9,1.15),5)
			return
	if w.sc.ground.wet>.4 and w.sc.ground.snow<.3 and p.y<w.h(p.x,p.z)+.5:
		fango(p,n,k)
		return
	for i in int(7*k):
		add("clod",p,n*rnd(1.2,4.8)*k+rv(1.3),rnd(.008,.03),.01,rnd(.5,1.1),dirt)
	for i in 3:
		add("smoke",p,n*rnd(.6,2.4)*k+rv(.35),.06,rnd(.3,.75)*k,rnd(.5,1.3),dust,.50)
	if n.y>.35:
		add("terra",p,Vector3.ZERO,rnd(.55,.95)*k,rnd(.8,1.2)*k,rnd(.45,.75),dirt.lerp(dust,.5),.9)
# sparo di un pezzo d'artiglieria. o = bocca, d = direzione, k = calibro (1 = campagna).
# I gas escono a mille metri al secondo: vampa, anello di fumo, onda che schiaccia l'erba, alza terra e polvere, apre un buco nella nebbia
func sparo(o:Vector3,d:Vector3,k:float,own:bool)->void:
	var gy:=w.gy(o.x,o.z,o.y)
	var q:=sqrt(k)
	var nr:=near(o,130)
	add("flash",o+d*.3,d*4,.35*k,1.1*k,.07,Color(1.5,1.15,.75))
	for i in int(9+5*k): add("vampa",o+d*rnd(.1,.9)*q,d*rnd(6,20)*q+rv(2.6),.22*q,rnd(.6,1.25)*q,rnd(.08,.19),Color(1.6,1.2,.78),.95)
	light(o+d*.8,16*k,26*q,.11)
	# fumo: getto in avanti e anello che si allarga attorno alla volata
	for i in int(10+7*k): add("smoke",o+d*rnd(0,1.2),d*rnd(3,13)*q+rv(1.4),.25,rnd(1.2,2.6)*q,rnd(1.6,4.6),Color(.64,.62,.58),.46)
	var u:=d.cross(Vector3.UP).normalized()
	var v:=d.cross(u)
	if nr: for i in 18:
		var a:=i*TAU/18
		add("smoke",o+d*.5+(u*cos(a)+v*sin(a))*.18,(u*cos(a)+v*sin(a))*rnd(3.4,4.6)*q+d*2.4,.12,rnd(.45,.85)*q,rnd(.7,1.4),Color(.70,.68,.64),.34)
	# la terra sotto la volata: anello di polvere che corre via, zolle che saltano, schizzi se e' bagnata
	var hh:=clampf(1.9-(o.y-gy)*.34,.35,1.5)
	var wet:float=w.sc.ground.wet
	var c:=Vector3(o.x+d.x*1.2,gy+.08,o.z+d.z*1.2)
	for i in int(30*q*hh):
		var a:=randf()*TAU
		var e:=Vector3(cos(a),0,sin(a))
		var s:=rnd(3.5,10.5)*q
		var p:=c+e*rnd(.3,1.8)*q
		p.y=w.gy(p.x,p.z,o.y)+.08
		add("smoke",p,e*s+Vector3(d.x,0,d.z)*2.5+Vector3(0,rnd(.15,1.1),0),.22,rnd(1.0,2.4)*q,rnd(1.3,3.6),dust,lerpf(.62,.22,wet)*hh)
	if nr:
		for i in int(46*q*hh):
			var a:=randf()*TAU
			var r:=rnd(.4,4.2)*q
			var p:=c+Vector3(cos(a),0,sin(a))*r
			p.y=w.gy(p.x,p.z,o.y)+.03
			add("clod",p,Vector3(cos(a)*rnd(.6,3.2),rnd(1.0,4.2)*(1.3-r*.16),sin(a)*rnd(.6,3.2))*q*.8,rnd(.008,.035),.01,rnd(.6,1.4),dirt*rnd(.7,1.2))
		if wet>.35: for i in int(40*q): add("drop",c+Vector3(rnd(-2.5,2.5),0,rnd(-2.5,2.5)),Vector3(rnd(-2,2),rnd(1.5,5),rnd(-2,2)),rnd(.006,.016),.006,rnd(.5,1.1),Color(.30,.28,.24))
		# coda e vomere che si piantano
		var b:=Vector3(o.x-d.x*4.6,0,o.z-d.z*4.6)
		b.y=w.gy(b.x,b.z,o.y)+.08
		for i in int(8*q): add("smoke",b+rv(.4)*Vector3(1,0,1),Vector3(-d.x*rnd(.5,2.4),rnd(.3,1.2),-d.z*rnd(.5,2.4)),.18,rnd(.7,1.5),rnd(1.0,2.4),dust,lerpf(.5,.2,wet))
	_buco(o+d*2.0*q,4.2*q)
	# l'onda sposta cio' che e' leggero e assorda chi e' davanti
	for r in g.deb:
		if is_instance_valid(r):
			var e:Vector3=r.global_position-o
			var L:=e.length()
			if L<7.0*q and L>.2:
				r.freeze=false
				r.sleeping=false
				r.apply_central_impulse(e/L*r.mass*3.2*q/(1.0+L*.5)+Vector3(0,r.mass*.8,0))
	if not own and g.pl.alive:
		var L:float=g.pl.eye().distance_to(o)
		g.pl.shake=maxf(g.pl.shake,clampf(5.5*k/(L+3),0,1.3))
		if L<7*q: g.pl.shock=maxf(g.pl.shock,.20*(1-L/(7*q)))
	w.gust(o.x+d.x*2,o.z+d.z*2,9.0*q)
# buco nella nebbia: i gas la spingono via, poi si richiude piano
var buchi:Array=[]
func _buco(p:Vector3,r:float)->void:
	if g.qi<1 or buchi.size()>3 or not near(p,90): return
	var f:=FogVolume.new()
	f.shape=RenderingServer.FOG_VOLUME_SHAPE_ELLIPSOID
	var m:=FogMaterial.new()
	m.density=-.25
	m.edge_fade=.75
	f.material=m
	f.size=Vector3.ONE*.5
	add_child(f)
	f.global_position=p
	buchi.append([f,m,0.0,r])
func _aria(dt:float)->void:
	for e in buchi.duplicate():
		e[2]+=dt
		var t:float=e[2]
		var k:=1.0-exp(-t*5.0)
		e[0].size=Vector3(2.0,1.35,2.0)*e[3]*k
		e[1].density=-.25*clampf(1.0-(t-1.2)/3.8,0,1)
		if t>5.0:
			e[0].queue_free()
			buchi.erase(e)
func muzzle(p:Vector3,d:Vector3,k:=1.0,own:=false)->void:
	add("flash",p+d*.05*k,d*1.5,.05*k,.10*k,.035,Color(1.5,1.25,.9))
	add("flash",p+d*.12*k,d*2.5,.06*k,.21*k,.050,Color(1,.66,.32))
	if randf()<.6:
		add("flash",p+d*.26*k,d*4.0,.04*k,.13*k,.042,Color(1,.5,.2))
	if own or near(p,30):
		for i in 2:
			add("vampa",p+d*rnd(.06,.24)*k,d*rnd(3,9)+rv(.8),.05*k,rnd(.14,.24)*k,rnd(.05,.09),Color(1.4,1.05,.7),.95)
	for i in 3:
		add("spark",p,d*rnd(5,16)+rv(1.6),.004,.003,rnd(.05,.16),Color(1,.6,.25))
	for i in 2 if not own else 4:
		add("smoke",p+d*.1,d*rnd(.8,3.2)+rv(.25),.04,rnd(.25,.6)*k,rnd(.5,1.4),Color(.62,.60,.57),.24)
	if own or near(p,45):
		light(p+d*.3,2.6*k,7,.07)
# suolo sotto un punto: gesso, fango, neve oppure acqua
func soil(p:Vector3)->String:
	# acqua solo dove si vede acqua: prima bastava essere nei pressi di una pozza, anche sul fango o a pozza svuotata
	if w.acqua(p.x,p.z)>-1e8: return "acqua"
	var g2:Dictionary=w.sc.ground
	return "neve" if g2.snow>.3 else ("gesso" if g2.chalk>.5 else "fango")
var frag:Array=[] # schegge roventi che lasciano una scia
# strati: lampo, palla di fuoco, terra scagliata, zolle, anello di polvere, fumo che sale e si disfa
func explode(p:Vector3,k:float,wet:float,small:=false)->void:
	var q:=sqrt(k)
	var far:=not near(p,120)
	var m:float=(.55 if far else 1.0)*(.45 if small else 1.0)
	var su:=soil(p)
	var c:=dirt
	var pl:=dirt.lerp(dust,.45)
	var fm:=Color(.115,.105,.095)
	match su:
		"gesso":
			pl=Color(.29,.26,.205)
			fm=Color(.125,.115,.10)
		"neve":
			pl=Color(.46,.47,.50) if small else Color(.24,.225,.21)
			fm=Color(.17,.165,.165)
		"acqua":
			pl=Color(.24,.235,.215)
			c=Color(.20,.17,.13)
	if k>1.3:
		fm*=.55 # i pesanti fanno fumo nero
	if su=="acqua":
		for i in 4: onda(p.x+rnd(-.3,.3)*i,p.z+rnd(-.3,.3)*i,1.4+k)
	light(p+Vector3(0,1.2,0),(34.0 if not small else 13.0)*k,30*q,.24)
	# lampo
	add("flash",p+Vector3(0,.5*k,0),Vector3.ZERO,.9*k,3.0*k,.075,Color(1,.86,.62))
	add("flash",p+Vector3(0,.8*k,0),Vector3.ZERO,1.6*k,4.6*k,.05,Color(1,.6,.3),.5)
	# fuoco: breve, denso, gia' sporco di fumo
	for i in int((5 if not small else 3)*maxf(.6,m)+k*2.0):
		add("flame",p+rv(.35*k)+Vector3(0,.45*k,0),Vector3(rnd(-1,1),rnd(.5,1.7),rnd(-1,1))*rnd(2,6)*q,.55*k,rnd(1.3,2.5)*k,rnd(.32,.62),Color(1.5,1.2,.95))
	for i in int(34*m):
		add("spark",p+Vector3(0,.2,0),Vector3(rnd(-1,1),rnd(.2,1.5),rnd(-1,1))*rnd(6,25)*q,rnd(.006,.016),.004,rnd(.25,1.0),Color(1,.55,.2))
	# terra: due o tre getti in piedi sul cratere
	if su!="acqua":
		var hh:=(7.6 if not small else 2.6)*(.55+.55*k)
		add("terra",p,Vector3.ZERO,hh*1.15,hh*1.25,rnd(1.7,2.1)*sqrt(maxf(.5,k)),pl*rnd(.75,.95))
		add("terra",p+Vector3(rnd(-.4,.4),0,rnd(-.4,.4)),Vector3.ZERO,hh*.8,hh*.9,rnd(1.4,1.8)*sqrt(maxf(.5,k)),c*rnd(.8,1.1))
		if not small and not far:
			add("terra",p,Vector3.ZERO,hh*rnd(1.5,1.9),hh*1.8,rnd(2.0,2.5)*sqrt(maxf(.6,k)),pl.lerp(c,.6)*.8,.85)
	else:
		var hh:=7.5*(.5+.6*k)*(1.0 if not small else .4)
		for i in 3:
			add("terra",p+Vector3(rnd(-.5,.5),0,rnd(-.5,.5)),Vector3.ZERO,hh*rnd(.8,1.3),hh*1.2,rnd(1.3,1.9),pl*rnd(.8,1.15),.9)
	for i in int((130 if su!="acqua" else 40)*m*minf(k,1.5)):
		var a:=randf()*6.28
		var r:=rnd(0,1)*rnd(0,1)
		var v:=Vector3(cos(a)*r*10,rnd(5,22)*(1.1-r*.6),sin(a)*r*10)*q
		add("clod",p+Vector3(cos(a)*r,.1,sin(a)*r),v,rnd(.02,.13)*(1 if randf()<.8 else 2.3),.02,rnd(1.3,3.6),c*rnd(.6,1.25))
	# corpo di fumo che rotola verso l'alto
	for i in int(9*m*q)+2:
		var a:=randf()*6.28
		var r:=randf()
		add("smoke",p+Vector3(cos(a)*r*.7,.5,sin(a)*r*.7)*k,Vector3(cos(a)*r*4.6,rnd(3,15),sin(a)*r*4.6)*q,.8*k,rnd(2.6,4.6)*k,rnd(1.8,4.2),(pl*.75).lerp(fm,randf()*.8)*rnd(.75,1.1),1.75)
	if not small:
		for i in int(8*m*q)+2:
			add("smoke",p+rv(.5)+Vector3(0,rnd(.6,2.2),0),Vector3(rnd(-.8,.8)+.6,rnd(1.4,4.4),rnd(-.8,.8)),1.1*k,rnd(3.2,6)*k,rnd(5,11),fm*rnd(.7,1.35),1.05)
	# anello di polvere raso terra, meno se il suolo e' zuppo
	for i in int(15*m*(1.0-.45*wet)):
		var a:=i*.42+randf()*.3
		add("smoke",p+Vector3(cos(a),.10,sin(a))*.6*k,Vector3(cos(a),rnd(.01,.10),sin(a))*rnd(7,13)*k,.5,rnd(1.5,2.8)*k,rnd(1.0,2.3),dust,.70)
	if su=="acqua":
		for i in int(110*m):
			add("drop",p,Vector3(rnd(-4,4),rnd(4,13),rnd(-4,4))*1.25,rnd(.012,.035),.01,rnd(.8,1.8),Color(.45,.44,.40))
	elif wet>.4 and su!="neve":
		# grumi di fango, non gocce
		for i in int(46*m):
			add("clod",p+rv(.3),Vector3(rnd(-4,4),rnd(3,11),rnd(-4,4))*q,rnd(.018,.060),.02,rnd(.9,1.9),c*rnd(.45,.75))
	if su=="neve":
		for i in int(60*m):
			add("smoke",p+rv(.8),Vector3(rnd(-6,6),rnd(2,10),rnd(-6,6))*q,.02,rnd(.03,.07),rnd(1.2,2.8),Color(.85,.87,.92),1.0)
	# schegge roventi con la scia
	if not small and near(p,95):
		for i in int(3+3*k):
			var a:=randf()*6.28
			frag.append([p+Vector3(0,.4,0),Vector3(cos(a)*rnd(4,13),rnd(7,17),sin(a)*rnd(4,13))*q,rnd(.55,1.15),0.0,.13*q])
func _frags(dt:float)->void:
	var i:=frag.size()
	while i>0:
		i-=1
		var f:Array=frag[i]
		f[2]-=dt
		f[3]-=dt
		f[1].y-=9.8*dt
		f[0]+=f[1]*dt
		if f[3]<0:
			f[3]=.022
			add("smoke",f[0],f[1]*.08+rv(.15),f[4]*.7,rnd(.28,.55)*(.6+f[4]*3),rnd(.7,1.5),Color(.17,.155,.14),.55*clampf(f[2]*3,.2,1))
			if f[2]>.35:
				add("vampa",f[0],f[1]*.3,f[4]*.8,f[4]*1.5,.10,Color(1.2,.9,.6))
		if f[2]<=0 or f[0].y<w.h(f[0].x,f[0].z):
			frag[i]=frag[-1]
			frag.pop_back()
# crollo: polvere densa che rotola bassa, zolle che scendono
func cave(p:Vector3,r:float)->void:
	for i in int(20*r):
		var a:=randf()*6.28
		add("smoke",p+Vector3(cos(a)*r*randf(),rnd(-.2,.9),sin(a)*r*randf()),Vector3(cos(a)*rnd(.6,2.6),rnd(.2,1.8),sin(a)*rnd(.6,2.6)),.5,rnd(1.4,3.0),rnd(2.5,6.5),dust*rnd(.7,1.1),.6)
	for i in int(34*r):
		add("clod",p+rv(r)+Vector3(0,.6,0),Vector3(rnd(-2,2),rnd(1,5),rnd(-2,2)),rnd(.02,.11),.02,rnd(1.0,2.2),dirt*rnd(.6,1.2))
func air(p:Vector3)->void:
	light(p,20,30,.14)
	add("flash",p,Vector3.ZERO,.5,2.0,.08,Color(1,.8,.5))
	for i in 14:
		add("smoke",p+rv(.4),rv(3.2),.6,rnd(1.8,3.6),rnd(3.5,8.0),Color(.70,.69,.66)*rnd(.8,1.1),.75)
	for i in 24:
		add("spark",p,rv(16),.012,.004,rnd(.2,.5),Color(1,.6,.25))
func gore(p:Vector3,n:int,v:float)->void:
	if not near(p,80):
		return
	for i in n*2:
		add("drop",p+rv(.15),Vector3(rnd(-1,1),rnd(.3,1.6),rnd(-1,1))*rnd(1,v),rnd(.01,.030),.006,rnd(.6,1.6),Color(rnd(.14,.28),.008,.006))
	for i in 5:
		add("smoke",p+rv(.2),rv(1.8)+Vector3(0,1,0),.15,rnd(.4,.9),rnd(.3,.7),Color(.17,.008,.007),.45)
	if near(p,28):
		for i in mini(6,1+n/4):
			var a:=randf()*6.28
			var r:=rnd(.3,2.4)
			var q:=Vector3(p.x+cos(a)*r,0,p.z+sin(a)*r)
			q.y=w.h(q.x,q.z)
			decal(q,w.normal(q.x,q.z),rnd(.5,1.5))
