extends Node3D
# Cio' che sta oltre il campo e nell'aria: boschi, villaggi distrutti, colonne di fumo, palloni frenati,
# lampi dell'artiglieria, pioggia e neve. Solo da guardare: nessuna collisione, nessun effetto sulla vista dei soldati.
# Tutto sta fuori dai 200 x 400 metri di gioco e usa un generatore di casualita' proprio
const C:={
	"somme_uk":{"wood":9,"leaf":Vector3(.050,.075,.022),"ruin":3,"smoke":6,"ball":4,"flash":.35},
	"somme_de":{"wood":7,"leaf":Vector3(.050,.062,.024),"ruin":3,"smoke":7,"ball":3,"flash":1.0},
	"verdun_de":{"wood":10,"leaf":Vector3.ZERO,"ruin":1,"smoke":5,"ball":2,"flash":.45},
	"verdun_fr":{"wood":0,"leaf":Vector3.ZERO,"ruin":0,"smoke":4,"ball":0,"flash":.6}}
var w:World
var r:=RandomNumberGenerator.new()
var F:PackedFloat32Array
var fl:Array=[]
var ft:=2.0
var prec:MultiMeshInstance3D
var fk:=0.0
func fh(x:float,z:float)->float:
	var a:=clampf((x+1280)/16,0,159.99)
	var b:=clampf((z+1280)/16,0,159.99)
	var i:=int(a)
	var j:=int(b)
	var u:=a-i
	var v:=b-j
	return lerpf(lerpf(F[j*161+i],F[j*161+i+1],u),lerpf(F[(j+1)*161+i],F[(j+1)*161+i+1],u),v)-1.1
func setup(world:World,look:Dictionary,id:String,q:int)->void:
	w=world
	F=w.farh
	r.seed=1916+hash(id)
	var c:Dictionary=C.get(id,C.somme_uk)
	fk=c.flash
	if q<1: return
	if c.wood>0: _woods(c,q,look)
	if c.ruin>0: _village(c.ruin)
	_smoke(c.smoke,look)
	if c.ball>0: _balloons(c.ball)
	_flash()
	if q>1:
		if w.sc.ground.snow<.3 or w.sc.get("weather","")=="drizzle": pio=_prec("rain",q,look)
		if w.sc.ground.snow>.3: prec=_prec("snow",q,look)
		if prec==null: prec=pio
# punto fuori dal campo, a distanza d e direzione a
func _at(a:float,d:float)->Vector3:
	var p:=Vector3(sin(a)*d,0,cos(a)*d)
	p.y=fh(p.x,p.z)
	return p
func _mm(me:Mesh,mt:Material,T:Array)->void:
	if T.is_empty(): return
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=me
	m.instance_count=T.size()
	for i in T.size(): m.set_instance_transform(i,T[i])
	var o:=MultiMeshInstance3D.new()
	o.multimesh=m
	o.material_override=mt
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
# --- boschi: fronda viva lontano dal fronte in luglio, rami nudi in febbraio
func _tree(leafy:bool)->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h:=r.randf_range(9,15)
	var limb:=func(a:Vector3,b:Vector3,r0:float,r1:float)->void:
		var d:=(b-a).normalized()
		var x:=d.cross(Vector3(.3,.2,.9)).normalized()
		var z:=d.cross(x)
		for i in 3:
			var u:=i*TAU/3
			var v:=(i+1)*TAU/3
			var p:=x*cos(u)+z*sin(u)
			var s:=x*cos(v)+z*sin(v)
			for e in [[a+p*r0,p],[a+s*r0,s],[b+p*r1,p],[a+s*r0,s],[b+s*r1,s],[b+p*r1,p]]:
				st.set_normal(e[1])
				st.set_uv(Vector2(0,0))
				st.set_uv2(Vector2(0,0))
				st.add_vertex(e[0])
	var top:=Vector3(r.randf_range(-.6,.6),h*.92,r.randf_range(-.6,.6))
	limb.call(Vector3(0,-.6,0),top,.26,.05)
	var cr:=Vector3(0,h*.62,0)
	var nb:=5 if leafy else 13
	for i in nb:
		var t:=r.randf_range(.28,.92)
		var a:=r.randf()*TAU
		var p:=top*t
		var l:=h*r.randf_range(.16,.34)*(1.25-t*.7)
		var e:=p+Vector3(cos(a)*l,l*r.randf_range(.5,1.2),sin(a)*l)
		limb.call(p,e,.09,.02)
		if not leafy:
			for k in 3:
				var s:=p.lerp(e,r.randf_range(.35,.9))
				limb.call(s,s+Vector3(r.randf_range(-1,1),r.randf_range(.3,1.3),r.randf_range(-1,1))*l*.38,.03,.008)
	if leafy:
		for i in 32:
			var d:=Vector3(r.randfn(),r.randfn()*.9,r.randfn()).normalized()
			var k:=pow(r.randf(),.45)
			var p:=cr+d*Vector3(h*.27,h*.36,h*.27)*k
			var s:=h*r.randf_range(.085,.14)
			var b:=Basis.from_euler(Vector3(r.randf()*TAU,r.randf()*TAU,r.randf()*TAU))
			var id:=r.randf()
			for e in [[-1,-1],[1,-1],[-1,1],[1,-1],[1,1],[-1,1]]:
				st.set_normal((d+Vector3(0,.35,0)).normalized())
				st.set_uv(Vector2(e[0],e[1]))
				st.set_uv2(Vector2(1.0+id,k))
				st.add_vertex(p+b*Vector3(e[0]*s,e[1]*s,0))
	return st.commit()
func _woods(c:Dictionary,q:int,look:Dictionary)->void:
	var leafy:bool=c.leaf!=Vector3.ZERO
	var ms:=[]
	var T:=[[],[],[],[]]
	for i in 4: ms.append(_tree(leafy))
	for i in c.wood:
		var a:float=(i+r.randf_range(.1,.9))*TAU/c.wood
		# si sceglie il punto piu' alto fra sei: un bosco nascosto dietro un dosso non serve
		var d:=r.randf_range(300,620) if leafy else r.randf_range(270,480)
		var o:=_at(a,d)
		for e in 5:
			var o2:=_at(a+r.randf_range(-.22,.22),r.randf_range(.85,1.25)*d)
			if o2.y/o2.length()>o.y/o.length(): o=o2
		var ax:=Vector2(cos(a+r.randf_range(-.5,.5)),sin(a+r.randf_range(-.5,.5)))
		var lx:=r.randf_range(60,130)
		var ly:=r.randf_range(14,30)
		for k in (58 if q>1 else 36):
			var u:=r.randf_range(-1,1)
			var v:=r.randf_range(-1,1)*sqrt(maxf(0,1-u*u))
			var x:=o.x+ax.x*u*lx-ax.y*v*ly
			var z:=o.z+ax.y*u*lx+ax.x*v*ly
			if absf(x)<150 and absf(z)<250: continue
			var s:=r.randf_range(.65,1.15)
			T[r.randi()%4].append(Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(s,s*r.randf_range(.85,1.15),s)),Vector3(x,fh(x,z),z)))
	var m:=ShaderMaterial.new()
	m.shader=load("res://shaders/bosco.gdshader")
	m.set_shader_parameter("leaf",c.leaf)
	var hc:=Color(look.fog).srgb_to_linear()
	m.set_shader_parameter("haze",Vector3(hc.r,hc.g,hc.b)*float(look.bg)*(.72 if leafy else .80))
	m.set_shader_parameter("hz",clampf(float(look.fogD)*150.0,.48,.88))
	for i in 4: _mm(ms[i],m,T[i])
# --- case sventrate: muri a scacchiera di blocchi mancanti, finestre vuote, macerie attorno
func _house()->ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx:=r.randi_range(9,15)
	var nz:=r.randi_range(7,10)
	var s:=.62
	var ns:=FastNoiseLite.new()
	ns.seed=r.randi()
	ns.frequency=.16
	for wl in 4:
		var n:=nx if wl<2 else nz
		var on:=func(i:int,j:int)->bool:
			if i<0 or i>=n or j<0: return false
			var gab:=(2.0*(1.0-absf(i-n*.5+.5)/(n*.5))) if wl>1 else 0.0
			var top:=5.2+gab*1.6+ns.get_noise_2d(i*1.7+wl*40,3)*11.0-1.6
			if j>=top: return false
			return not (i%4==2 and (j==2 or j==3 or j==6))
		var ux:=Vector3(1,0,0) if wl<2 else Vector3(0,0,1)
		var nn:=Vector3(0,0,1) if wl<2 else Vector3(1,0,0)
		var sg:=1.0 if wl%2 else -1.0
		var o:=Vector3(-nx*.5*s,-.8,-nz*.5*s)+nn*(0.0 if wl%2==0 else (nz if wl<2 else nx)*s)
		nn*=sg
		for j in 10:
			for i in n:
				if not on.call(i,j): continue
				var p:=o+ux*i*s+Vector3(0,j*s,0)
				var Y:=Vector3(0,s,0)
				var X:=ux*s
				var th:=nn*.45
				var qd:=[[p,p+X,p+Y,p+X+Y,nn],[p-th,p+X-th,p+Y-th,p+X+Y-th,-nn]]
				if not on.call(i,j+1): qd.append([p+Y,p+X+Y,p+Y-th,p+X+Y-th,Vector3.UP])
				if not on.call(i-1,j): qd.append([p,p-th,p+Y,p+Y-th,-ux])
				if not on.call(i+1,j): qd.append([p+X,p+X-th,p+X+Y,p+X+Y-th,ux])
				for e in qd:
					for k in [0,1,2,1,3,2]:
						st.set_normal(e[4])
						st.add_vertex(e[k])
	return st.commit()
var rov:=[] # muri lontani: fatti per l'occhio nudo, nell'oculare sembrerebbero scatole
func rovine(on:bool)->void:
	for q in rov: if is_instance_valid(q): q.visible=on
func _village(n:int)->void:
	var mt:=StandardMaterial3D.new()
	mt.cull_mode=BaseMaterial3D.CULL_DISABLED
	mt.uv1_triplanar=true
	mt.uv1_world_triplanar=true
	mt.uv1_scale=Vector3.ONE*.22
	mt.albedo_texture=load("res://tex/dirty_concrete_d.webp")
	mt.albedo_color=Color(.72,.62,.52) if w.sc.ground.chalk>.5 else Color(.50,.47,.44)
	mt.roughness=.95
	var hs:=[]
	var T:=[[],[],[],[],[]]
	for i in 5: hs.append(_house())
	var heap:=w._mound(9.0,7.0)
	var H:=[]
	for i in n:
		# il primo sta davanti, sul crinale oltre la linea nemica
		var o:=_at(PI+r.randf_range(-.35,.35) if i==0 else r.randf()*TAU,r.randf_range(300,380) if i==0 else r.randf_range(420,640))
		if absf(o.x)<120 and absf(o.z)<230: continue
		for k in 11:
			var x:=o.x+r.randf_range(-62,62)
			var z:=o.z+r.randf_range(-26,26)
			var y:=fh(x,z)
			T[r.randi()%5].append(Transform3D(Basis(Vector3.UP,r.randf_range(-.4,.4)+(PI*.5 if r.randf()<.4 else 0.0)).scaled(Vector3.ONE*r.randf_range(.8,1.15)),Vector3(x,y,z)))
			for e in 2:
				H.append(Transform3D(Basis(Vector3.UP,r.randf()*TAU).scaled(Vector3(r.randf_range(.5,1.1),r.randf_range(1.5,3.0),r.randf_range(.5,1.1))),Vector3(x+r.randf_range(-6,6),y-.2,z+r.randf_range(-5,5))))
	var n0:=get_child_count()
	for i in 5: _mm(hs[i],mt,T[i])
	_mm(heap,mt,H)
	for i in range(n0,get_child_count()): rov.append(get_child(i))
# --- colonne di fumo degli incendi, piegate dal vento
func _smoke(n:int,look:Dictionary)->void:
	var fc:=Color(look.fog).srgb_to_linear()
	var fn:=FastNoiseLite.new()
	fn.seed=16
	fn.frequency=8.0/256
	fn.fractal_octaves=4
	var im:=fn.get_seamless_image(256,256)
	im.generate_mipmaps()
	var nt:=ImageTexture.create_from_image(im)
	for i in n:
		var a:=(i+r.randf_range(.15,.85))*TAU/n
		var p:=_at(a,r.randf_range(420,900))
		var s:=r.randf_range(.7,1.5)
		var q:=QuadMesh.new()
		q.size=Vector2(210,190)*s
		q.center_offset=Vector3(62,88,0)*s
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/colonna.gdshader")
		var k:=r.randf_range(.16,.34)*float(look.bg)
		m.set_shader_parameter("col",Vector3(fc.r,fc.g,fc.b)*k)
		m.set_shader_parameter("ns",nt)
		m.set_shader_parameter("sd",r.randf()*50.0)
		m.set_shader_parameter("dens",r.randf_range(.40,.70))
		var o:=MeshInstance3D.new()
		o.mesh=q
		o.material_override=m
		o.position=p-Vector3(0,3,0)
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.extra_cull_margin=80
		add_child(o)
# --- palloni frenati d'osservazione: corpo a salsiccia, tre lobi in coda, cavo verso terra
func _balloons(n:int)->void:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var put:=func(c:Vector3,R:Vector3,B:Basis)->void:
		var sm:=SphereMesh.new()
		sm.radial_segments=14
		sm.rings=8
		sm.radius=1
		sm.height=2
		st.append_from(sm,0,Transform3D(B*Basis.from_scale(R),c))
	put.call(Vector3.ZERO,Vector3(10.5,3.3,3.3),Basis())
	put.call(Vector3(-9.0,-2.6,0),Vector3(4.2,1.5,1.4),Basis(Vector3.BACK,.35))
	put.call(Vector3(-8.6,.8,2.9),Vector3(3.2,1.0,1.5),Basis())
	put.call(Vector3(-8.6,.8,-2.9),Vector3(3.2,1.0,1.5),Basis())
	put.call(Vector3(.5,-11.0,0),Vector3(.6,.7,.6),Basis())
	var me:=st.commit()
	var mt:=StandardMaterial3D.new()
	mt.albedo_color=Color(.34,.32,.26)
	mt.roughness=.8
	var cv:=CylinderMesh.new()
	cv.top_radius=.10
	cv.bottom_radius=.10
	cv.height=1
	cv.radial_segments=3
	for i in n:
		# due dietro le proprie linee e gli altri oltre quelle nemiche
		var a:=(PI if i%2==0 else 0.0)+r.randf_range(-.75,.75)
		var p:=_at(a,r.randf_range(560,820))
		var o:=MeshInstance3D.new()
		o.mesh=me
		o.material_override=mt
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var h:=r.randf_range(95,170)
		o.position=p+Vector3(0,h,0)
		o.rotation=Vector3(0,r.randf_range(-.3,.3),.22)
		add_child(o)
		var k:=MeshInstance3D.new()
		k.mesh=cv
		k.material_override=mt
		k.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var b:=o.position-Vector3(0,11,0)
		var g:=p+Vector3(26,-4,8)
		k.position=(b+g)*.5
		k.basis=Basis(Quaternion(Vector3.UP,(b-g).normalized()))*Basis.from_scale(Vector3(1,b.distance_to(g),1))
		add_child(k)
# --- vampe dei cannoni oltre l'orizzonte: rischiarano l'aria per un istante
func _flash()->void:
	for i in 3:
		var q:=QuadMesh.new()
		q.size=Vector2(420,170)
		q.center_offset=Vector3(0,10,0)
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/lampo.gdshader")
		var o:=MeshInstance3D.new()
		o.mesh=q
		o.material_override=m
		o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		o.visible=false
		o.extra_cull_margin=250
		add_child(o)
		fl.append([o,m,0.0,1.0])
# --- pioggia e neve: un solo disegno, tutto il moto e' nello shader
func _prec(k:String,q:int,look:Dictionary)->MultiMeshInstance3D:
	var n:=(7000 if q>2 else 4600) if k=="snow" else (9000 if q>2 else 5600)
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	var qm:=QuadMesh.new()
	qm.size=Vector2(2,2)
	m.mesh=qm
	m.instance_count=n
	for i in n:
		m.set_instance_transform(i,Transform3D())
		m.set_instance_custom_data(i,Color(r.randf(),r.randf(),r.randf(),r.randf()))
	var mt:=ShaderMaterial.new()
	mt.shader=load("res://shaders/precip.gdshader")
	mt.set_shader_parameter("snow",k=="snow")
	var c:=Color(look.fog).srgb_to_linear()
	var e:float=look.bg*(2.1 if k=="snow" else 1.25)
	mt.set_shader_parameter("col",Vector3(c.r,c.g,c.b)*e)
	var o:=MultiMeshInstance3D.new()
	o.multimesh=m
	o.material_override=mt
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	o.custom_aabb=AABB(Vector3(-12,-12,-12),Vector3(24,24,24))
	o.visible=false
	add_child(o)
	return o
func update(dt:float,cam:Vector3,inside:bool)->void:
	for e in [[pio,piova],[prec if prec!=pio else null,neve]]:
		var o:MultiMeshInstance3D=e[0]
		if o==null: continue
		o.visible=not inside and e[1]>.02
		if o.visible:
			o.position=cam
			o.multimesh.visible_instance_count=int(o.multimesh.instance_count*clampf(e[1],0,1))
	if fl.is_empty(): return
	ft-=dt
	if ft<0:
		ft=r.randf_range(.5,3.6)
		for e in fl:
			if e[2]<=0:
				var a:=r.randf_range(-1.1,1.1)+(PI if r.randf()<.65 else 0.0)
				e[0].position=_at(a,1150)
				e[2]=r.randf_range(.16,.34)
				e[3]=r.randf_range(.5,1.0)*fk
				e[0].visible=true
				break
	for e in fl:
		if e[2]>0:
			e[2]-=dt
			var t:float=maxf(e[2],0)
			e[1].set_shader_parameter("k",e[3]*minf(1,t*8)*(.7+.3*sin(t*90)))
			if e[2]<=0: e[0].visible=false
var piova:=0.0 # pioggia in corso, da 0 a 1
var neve:=0.0
var pio:MultiMeshInstance3D=null
