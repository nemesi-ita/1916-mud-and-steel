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
	p.visibility_aabb=AABB(Vector3(-300,-100,-300),Vector3(600,300,600))
	p.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if n in ["smoke","flame"]:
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
	s.set_shader_parameter("tex",load("res://tex/%s.png"%tex))
	for k in mt:
		s.set_shader_parameter(k,mt[k])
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
	_sys("smoke","p_smoke","smoke",1500,{"grav":-.12,"drag":1.15,"grow":.45},{"soft":.9})
	_sys("flame","p_flame","flame",1100,{"grav":-2.6,"drag":1.5,"grow":.6},{"emis":4.2,"soft":.25})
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
func casing(p:Vector3,v:Vector3,k:=1.0)->void:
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
	cas[ci%160]={"p":p,"v":v,"b":Basis.from_euler(rv(3)),"w":rv(22),"k":k,"n":0}
	ci+=1
func _cases(dt:float)->void:
	for i in cas.size():
		var c=cas[i]
		if c==null or c.n>3:
			continue
		c.v.y-=9.8*dt
		c.p+=c.v*dt
		c.b=(Basis.from_euler(c.w*dt)*c.b).orthonormalized()
		var h:float=w.hs(c.p.x,c.p.z)+.006*c.k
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
		casm.set_instance_transform(i,Transform3D(c.b.scaled(Vector3.ONE*c.k),c.p))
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
	d.texture_albedo=load("res://tex/blood%d.png"%(6+randi()%2))
	d.texture_normal=load("res://tex/blood%d_n.png"%(6+randi()%2))
	d.modulate=Color(.80,.42,.30)
	pools.append([d,0.0,mx,d.position])
func update(dt:float)->void:
	_cases(dt)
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
	d.texture_albedo=load("res://tex/blood%d.png"%i)
	d.texture_normal=load("res://tex/blood%d_n.png"%i)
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
func impact(p:Vector3,n:Vector3,k:=1.0)->void:
	if not near(p,110):
		return
	for i in int(7*k):
		add("clod",p,n*rnd(1.2,4.8)*k+rv(1.3),rnd(.008,.03),.01,rnd(.5,1.1),dirt)
	for i in 3:
		add("smoke",p,n*rnd(.6,2.4)*k+rv(.35),.06,rnd(.3,.75)*k,rnd(.5,1.3),dust,.55)
func muzzle(p:Vector3,d:Vector3,k:=1.0,own:=false)->void:
	add("flash",p+d*.05*k,d*1.5,.05*k,.10*k,.035,Color(1.5,1.25,.9))
	add("flash",p+d*.12*k,d*2.5,.06*k,.21*k,.050,Color(1,.66,.32))
	if randf()<.6:
		add("flash",p+d*.26*k,d*4.0,.04*k,.13*k,.042,Color(1,.5,.2))
	if own or near(p,30):
		for i in 2:
			add("flame",p+d*rnd(.04,.2)*k,d*rnd(3,9)+rv(1.2),.02,.09*k,.05,Color(1.4,1.0,.6),.8)
	for i in 3:
		add("spark",p,d*rnd(5,16)+rv(1.6),.004,.003,rnd(.05,.16),Color(1,.6,.25))
	for i in 2 if not own else 4:
		add("smoke",p+d*.1,d*rnd(.8,3.2)+rv(.25),.04,rnd(.25,.6)*k,rnd(.5,1.4),Color(.62,.60,.57),.24)
	if own or near(p,45):
		light(p+d*.3,2.6*k,7,.07)
func explode(p:Vector3,k:float,wet:float,small:=false)->void:
	var c:=dirt
	var far:=not near(p,120)
	var m:float=(.45 if far else 1.0)*(.45 if small else 1.0)
	light(p+Vector3(0,1.2,0),(26.0 if not small else 11.0)*k,26*sqrt(k),.20)
	for i in int(11*m*k)+3:
		add("flame",p+rv(.3)+Vector3(0,.3,0),Vector3(rnd(-1,1),rnd(.4,1.6),rnd(-1,1))*rnd(2,7)*k,.25*k,rnd(.8,1.7)*k,rnd(.10,.26),Color(1.6,1.2,.8))
	add("flash",p+Vector3(0,.5*k,0),Vector3.ZERO,.7*k,2.3*k,.07,Color(1,.8,.5))
	for i in int(26*m):
		add("spark",p+Vector3(0,.2,0),Vector3(rnd(-1,1),rnd(.2,1.5),rnd(-1,1))*rnd(6,22)*sqrt(k),rnd(.006,.014),.004,rnd(.25,.9),Color(1,.55,.2))
	# colonna di terra, poi il fungo scuro che resta
	for i in int(170*m*minf(k,1.5)):
		var a:=randf()*6.28
		var r:=rnd(0,1)*rnd(0,1)
		var v:=Vector3(cos(a)*r*9,rnd(5,21)*(1.1-r*.6),sin(a)*r*9)*sqrt(k)
		add("clod",p+Vector3(cos(a)*r,.1,sin(a)*r),v,rnd(.02,.15)*(1 if randf()<.8 else 2.1),.02,rnd(1.3,3.6),c*rnd(.6,1.25))
	for i in int(34*m*k)+3:
		var a:=randf()*6.28
		var r:=randf()
		add("smoke",p+Vector3(cos(a)*r*.8,.3,sin(a)*r*.8)*k,Vector3(cos(a)*r*4.2,rnd(3,17),sin(a)*r*4.2)*sqrt(k),.6*k,rnd(2.0,4.4)*k,rnd(1.8,4.2),dirt.lerp(dust,randf()*.7)*rnd(.6,1.1),.95)
	if not small:
		for i in int(11*m*k)+2:
			add("smoke",p+rv(.5)+Vector3(0,rnd(.4,1.6),0),Vector3(rnd(-.8,.8)+.5,rnd(1.2,4.2),rnd(-.8,.8)),.8*k,rnd(3,6)*k,rnd(5,12),Color(.12,.11,.10)*rnd(.7,1.4),.55)
	for i in int(16*m):
		var a:=i*.39+randf()*.3
		add("smoke",p+Vector3(cos(a),.12,sin(a))*.6*k,Vector3(cos(a),rnd(.02,.14),sin(a))*rnd(5,10)*k,.4,rnd(1.4,2.6)*k,rnd(1.0,2.4),dust,.42)
	if wet>.4:
		for i in int(28*m):
			add("drop",p,Vector3(rnd(-4,4),rnd(4,13),rnd(-4,4)),rnd(.012,.035),.01,rnd(.8,1.8),Color(.20,.17,.13))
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
