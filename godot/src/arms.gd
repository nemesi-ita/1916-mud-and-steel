class_name Arms
# Aspetto delle armi: un solo materiale per tutte, cinghia di cuoio, finitura propria di ogni modello
static var mats:={}
static var sl:={}
# finitura: noce scuro, noce chiaro, brunitura, acciaio lasciato lucido, luminosita' media della texture
const F:={"smle":{"wa":[.045,.018,.008],"wb":[0.146,0.059,0.022],"st":[.050,.054,.060],"mean":.16},"g98":{"wa":[.052,.024,.010],"wb":[0.167,0.084,0.034],"st":[.060,.066,.080],"mean":.22},"lebel":{"wa":[.040,.016,.008],"wb":[0.124,0.053,0.023],"st":[.056,.060,.068],"mean":.34},"lewis":{"wa":[.042,.018,.008],"wb":[0.133,0.057,0.023],"st":[.040,.044,.048],"mean":.10},"chauchat":{"wa":[.045,.021,.010],"wb":[0.143,0.069,0.029],"st":[.052,.056,.060],"mean":.22},"mp18":{"wa":[.044,.020,.009],"wb":[0.146,0.066,0.027],"st":[.056,.064,.080],"mean":.16},"m1897":{"wa":[.042,.018,.008],"wb":[0.140,0.060,0.023],"st":[.050,.056,.068],"mean":.14},"webley":{"wa":[.020,.014,.010],"wb":[0.053,0.033,0.021],"st":[.048,.052,.060],"mean":.12},"luger":{"wa":[.050,.022,.010],"wb":[0.152,0.069,0.028],"st":[.044,.052,.070],"mean":.14},"ruby":{"wa":[.030,.018,.012],"wb":[0.074,0.042,0.023],"st":[.050,.056,.070],"mean":.08}}
static func skin(n:String,s:Node3D,sc:Dictionary)->void:
	if not F.has(n):
		return
	var f:Dictionary=F[n]
	var L:=s.find_children("*","MeshInstance3D",true,false)
	for mi:MeshInstance3D in L:
		if mi.mesh==null:
			continue
		var bay:bool="Bayoneta" in mi.name or "Soporte_Bayoneta" in mi.name
		for i in mi.mesh.get_surface_count():
			var o:=mi.mesh.surface_get_material(i) as BaseMaterial3D
			if o==null:
				continue
			var k:="%s/%s/%d"%[n,mi.name,i]
			if not mats.has(k):
				var a:=ShaderMaterial.new()
				a.shader=load("res://shaders/gun.gdshader")
				var tx:=o.albedo_texture
				a.set_shader_parameter("has_t",tx!=null)
				if tx: a.set_shader_parameter("ta",tx)
				a.set_shader_parameter("has_n",o.normal_enabled and o.normal_texture!=null)
				if o.normal_texture: a.set_shader_parameter("tn",o.normal_texture)
				a.set_shader_parameter("has_r",o.roughness_texture!=null)
				if o.roughness_texture: a.set_shader_parameter("tr",o.roughness_texture);a.set_shader_parameter("chr",_ch(o.roughness_texture_channel))
				a.set_shader_parameter("has_m",o.metallic_texture!=null)
				if o.metallic_texture: a.set_shader_parameter("tm",o.metallic_texture);a.set_shader_parameter("chm",_ch(o.metallic_texture_channel))
				var wf:=-1.0
				if n=="lewis": wf=1.0 if "Surface68" in mi.name else 0.0
				elif n=="m1897" and not bay: wf=1.0 if ("Culata_low" in mi.name or "Guarda_low" in mi.name) else 0.0
				elif n=="ruby": wf=1.0 if o.resource_name=="Material" else 0.0
				elif n in ["webley","luger","mp18"]: wf=-2.0
				a.set_shader_parameter("wood_f",wf)
				a.set_shader_parameter("wa",Vector3(f.wa[0],f.wa[1],f.wa[2]))
				a.set_shader_parameter("wb",Vector3(f.wb[0],f.wb[1],f.wb[2]))
				a.set_shader_parameter("steel",Vector3(f.st[0],f.st[1],f.st[2]))
				a.set_shader_parameter("flatc",Vector3(.10,.10,.10))
				a.set_shader_parameter("mean",.10 if bay else f.mean)
				a.set_shader_parameter("white",.42 if bay else (.0 if n!="lebel" else .10))
				a.set_shader_parameter("wz",-.09 if n=="chauchat" else -9.0)
				# Lewis: camicia d'alluminio verniciata e opaca, non uno specchio
				a.set_shader_parameter("rmin",.80 if n=="lewis" else .27)
				a.set_shader_parameter("mk",.10 if n=="lewis" else 1.0)
				if n=="lewis": a.set_shader_parameter("wear",.06)
				mats[k]=a
			var a2:ShaderMaterial=mats[k]
			var mc:=Color(sc.ground.mud).srgb_to_linear()
			a2.set_shader_parameter("mudc",Vector3(mc.r,mc.g,mc.b)*.7)
			a2.set_shader_parameter("mud",.05+.12*sc.ground.wet)
			a2.set_shader_parameter("wet",clampf(sc.ground.wet,0,1))
			mi.material_override=null
			mi.set_surface_override_material(i,a2)
static func _ch(c:int)->Vector4:
	return [Vector4(1,0,0,0),Vector4(0,1,0,0),Vector4(0,0,1,0),Vector4(0,0,0,1),Vector4(.33,.33,.33,0)][clampi(c,0,4)]
# cinghia: dal fascettone alla calciatura, con il suo peso
const SL:={"smle":[-.53,.29,.085],"g98":[-.55,.27,.080],"lebel":[-.50,.30,.085],"chauchat":[-.28,.27,.10],"mp18":[-.33,.25,.08],"m1897":[-.40,.30,.075]}
# punto piu' basso del modello a una certa quota lungo l'arma: li' si aggancia la cinghia
static func _under(s:Node3D,z:float)->Vector3:
	var b:=Vector3(0,0,z)
	var y:=9.0
	for mi:MeshInstance3D in s.find_children("*","MeshInstance3D",true,false):
		if mi.mesh==null or "Bayoneta" in mi.name:
			continue
		var t:=Transform3D()
		var q:Node=mi
		while q!=s and q is Node3D:
			t=q.transform*t
			q=q.get_parent()
		for i in mi.mesh.get_surface_count():
			for v:Vector3 in mi.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var w:=t*v
				if absf(w.z-z)<.035 and w.y<y and absf(w.x)<.05:
					y=w.y
					b=Vector3(w.x*.5,w.y+.004,z)
	return b
static func sling(n:String,s:Node3D)->MeshInstance3D:
	if not SL.has(n):
		return null
	if not sl.has(n):
		var a:=_under(s,SL[n][0])
		var b:=_under(s,SL[n][1])
		var sag:float=SL[n][2]
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var N:=18
		var P:=[]
		for i in N+1:
			var t:=float(i)/N
			var q:=a.lerp(b,t)
			q.y-=sag*4*t*(1-t)
			q.x+=.006*sin(t*9.0)
			P.append(q)
		for i in N+1:
			var d:Vector3=(P[mini(N,i+1)]-P[maxi(0,i-1)]).normalized()
			var up:=Vector3(1,0,0).cross(d).normalized()
			var tw:=.35*sin(float(i)/N*PI)
			var u:=Vector3(cos(tw),sin(tw),0)*.0150
			for e in 4:
				var o:Vector3=[-u-up*.0016,u-up*.0016,u+up*.0016,-u+up*.0016][e]
				st.set_uv(Vector2(e*.33,float(i)*.4))
				st.set_normal((o*Vector3(.3,1,1)).normalized())
				st.set_color(Color(1,1,1) if i%3 else Color(.8,.8,.8))
				st.add_vertex(P[i]+o)
		for i in N:
			for e in 4:
				var q:=i*4+e
				var r:=i*4+(e+1)%4
				for k in [q,q+4,r,r,q+4,r+4]:
					st.add_index(k)
		var me:=st.commit()
		var m:=StandardMaterial3D.new()
		m.albedo_texture=load("res://tex/fabric_leather_01_d.webp")
		m.normal_enabled=false
		m.albedo_color=Color(.40,.25,.15)
		m.uv1_scale=Vector3(.4,.6,1)
		m.roughness=.62
		m.metallic_specular=.35
		m.cull_mode=BaseMaterial3D.CULL_DISABLED
		me.surface_set_material(0,m)
		sl[n]=me
	var i:=MeshInstance3D.new()
	i.mesh=sl[n]
	i.name="Cinghia"
	return i
# mire della Lewis: diottra ribaltabile dietro il caricatore e mirino a lama sul manicotto, sopra il piatto
static var lew:ArrayMesh
const LSY:=.098
static func sights(n:String)->MeshInstance3D:
	if n!="lewis": return null
	if lew==null:
		var f:=Forge.new()
		f.col=Color(.030,.031,.034,1)
		var N:=14
		for i in N:
			var a:=i*TAU/N
			var b:=(i+1)*TAU/N
			f.tube(Vector3(cos(a)*.0085,LSY+sin(a)*.0085,-.015),Vector3(cos(b)*.0085,LSY+sin(b)*.0085,-.015),.0016,.0016,6)
		for e in [-1.0,1.0]: f.tube(Vector3(e*.0085,.045,-.015),Vector3(e*.0085,LSY-.002,-.015),.0014,.0014,6)
		f.box(Vector3(0,.060,-.015),Vector3(.018,.006,.004))
		# lama e orecchie di protezione
		f.box(Vector3(0,(.030+LSY)*.5,-.80),Vector3(.0030,LSY-.030,.007))
		for e in [-1.0,1.0]:
			f.tube(Vector3(e*.010,.030,-.80),Vector3(e*.017,LSY-.010,-.80),.0018,.0014,6)
			f.tube(Vector3(e*.017,LSY-.010,-.80),Vector3(e*.013,LSY+.010,-.80),.0014,.0010,6)
		f.box(Vector3(0,.030,-.80),Vector3(.028,.010,.020))
		lew=f.done(Forge.mat(0,{"ground":{"mud":"#4a3a28","wet":0.0,"snow":0.0,"chalk":0.0}},-9.0))
	var i:=MeshInstance3D.new()
	i.mesh=lew
	i.name="Mire"
	return i
