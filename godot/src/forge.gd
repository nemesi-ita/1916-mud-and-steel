class_name Forge
# Costruttore di solidi in lamiera: lastre con chiodi, tubi, ruote. Misure in metri, avanti = +z, destra = -x
var st:=SurfaceTool.new()
var col:=Color(.10,.10,.08,1)
func _init()->void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3)->void:
	var s:=Vector2(a.distance_to(b),b.distance_to(c))
	var P:=[a,b,c,d]
	var U:=[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]
	var f:=(b-a).cross(c-a).dot(n)>0
	for i in ([0,2,1,0,3,2] if f else [0,1,2,0,2,3]):
		st.set_color(col)
		st.set_normal(n)
		st.set_uv(U[i])
		st.set_uv2(s)
		st.add_vertex(P[i])
func box(c:Vector3,s:Vector3,b:=Basis())->void:
	for ax in 3:
		for sg in [-1.0,1.0]:
			var n:=Vector3()
			n[ax]=sg
			var u:=Vector3()
			u[(ax+1)%3]=s[(ax+1)%3]*.5
			var v:=Vector3()
			v[(ax+2)%3]=s[(ax+2)%3]*.5
			var o:=n*s*.5
			quad(c+b*(o-u-v),c+b*(o+u-v),c+b*(o+u+v),c+b*(o-u+v),b*n)
# profilo laterale (z,y) estruso in larghezza fra x0 e x1
func prism(poly:PackedVector2Array,x0:float,x1:float,caps:=true)->void:
	var n:=poly.size()
	var c:=Vector2()
	for q in poly:
		c+=q/n
	for i in n:
		var a:=poly[i]
		var b:=poly[(i+1)%n]
		var d:=(b-a).normalized()
		var m:=Vector2(d.y,-d.x)
		if m.dot((a+b)*.5-c)<0:
			m=-m
		quad(Vector3(x0,a.y,a.x),Vector3(x1,a.y,a.x),Vector3(x1,b.y,b.x),Vector3(x0,b.y,b.x),Vector3(0,m.y,m.x))
	if caps:
		var T:=Geometry2D.triangulate_polygon(poly)
		for x in [x0,x1]:
			var nn:=Vector3(signf(x-(x0+x1)*.5),0,0)
			for i in range(0,T.size(),3):
				var P:=[Vector3(x,poly[T[i]].y,poly[T[i]].x),Vector3(x,poly[T[i+1]].y,poly[T[i+1]].x),Vector3(x,poly[T[i+2]].y,poly[T[i+2]].x)]
				var f:bool=(P[1]-P[0]).cross(P[2]-P[0]).dot(nn)>0
				for k in ([0,2,1] if f else [0,1,2]):
					st.set_color(col)
					st.set_normal(nn)
					st.set_uv(Vector2(.5,.5))
					st.set_uv2(Vector2(9,9))
					st.add_vertex(P[k])
func tube(a:Vector3,b:Vector3,r0:float,r1:float,n:=12,cap:=true)->void:
	var d:=(b-a).normalized()
	var u:=d.cross(Vector3.UP if absf(d.y)<.9 else Vector3.RIGHT).normalized()
	var v:=d.cross(u)
	var L:=a.distance_to(b)
	for i in n:
		var t0:=i*TAU/n
		var t1:=(i+1)*TAU/n
		var e0:=u*cos(t0)+v*sin(t0)
		var e1:=u*cos(t1)+v*sin(t1)
		for q in [[a+e0*r0,e0,0],[b+e0*r1,e0,1],[a+e1*r0,e1,0],[a+e1*r0,e1,0],[b+e0*r1,e0,1],[b+e1*r1,e1,1]]:
			st.set_color(col)
			st.set_normal(q[1])
			st.set_uv(Vector2(.5,q[2]))
			st.set_uv2(Vector2(9,L))
			st.add_vertex(q[0])
		if cap:
			for e in [[a,r0,-d],[b,r1,d]]:
				for q in [e[0],e[0]+e0*e[1],e[0]+e1*e[1]]:
					st.set_color(col)
					st.set_normal(e[2])
					st.set_uv(Vector2(.5,.5))
					st.set_uv2(Vector2(9,9))
					st.add_vertex(q)
# fila di chiodi: teste piramidali smussate
func rivets(a:Vector3,b:Vector3,step:float,n:Vector3,r:=.017)->void:
	var k:=maxi(1,int(a.distance_to(b)/step))
	n=n.normalized()
	var u:=n.cross(Vector3.UP if absf(n.y)<.9 else Vector3.RIGHT).normalized()
	var v:=n.cross(u)
	for i in k+1:
		var c:=a.lerp(b,float(i)/k)
		var P:=[]
		var Q:=[]
		for j in 6:
			var e:=u*cos(j*TAU/6)+v*sin(j*TAU/6)
			P.append([c+e*r,(e+n*.4).normalized()])
			Q.append([c+e*r*.62+n*r*.62,(e*.5+n).normalized()])
		var t:=[c+n*r*.85,n]
		for j in 6:
			var h:=(j+1)%6
			for q in [P[j],Q[j],P[h],P[h],Q[j],Q[h],Q[j],t,Q[h]]:
				st.set_color(col)
				st.set_normal(q[1])
				st.set_uv(Vector2(.5,.5))
				st.set_uv2(Vector2(9,9))
				st.add_vertex(q[0])
# chiodi lungo il bordo di una lastra piana
func frame(P:Array,n:Vector3,step:=.17,inset:=.05)->void:
	var c:=Vector3()
	for q in P:
		c+=q/P.size()
	for i in P.size():
		var a:Vector3=P[i]
		var b:Vector3=P[(i+1)%P.size()]
		rivets(a+(c-a).normalized()*inset*1.4,b+(c-b).normalized()*inset*1.4,step,n)
# ruota a raggi di legno con cerchione di ferro, asse x
func wheel(c:Vector3,R:float,w:float,sp:=12)->void:
	var wood:=Color(.085,.082,.052,.5)
	var iron:=Color(.05,.05,.05,0)
	var N:=28
	for i in N:
		var a0:=i*TAU/N
		var a1:=(i+1)*TAU/N
		var e0:=Vector3(0,cos(a0),sin(a0))
		var e1:=Vector3(0,cos(a1),sin(a1))
		var h:=Vector3(w*.5,0,0)
		col=iron
		quad(c+e0*R-h,c+e0*R+h,c+e1*R+h,c+e1*R-h,(e0+e1).normalized())
		col=wood
		quad(c+e0*(R-.09)-h*.9,c+e0*(R-.09)+h*.9,c+e1*(R-.09)+h*.9,c+e1*(R-.09)-h*.9,-(e0+e1).normalized())
		for s in [-1.0,1.0]:
			quad(c+e0*(R-.012)+h*s,c+e1*(R-.012)+h*s,c+e1*(R-.09)+h*s*.9,c+e0*(R-.09)+h*s*.9,Vector3(s,0,0))
	for i in sp:
		var e:=Vector3(0,cos(i*TAU/sp),sin(i*TAU/sp))
		tube(c+e*.08,c+e*(R-.08),.026,.021,6,false)
	col=iron
	tube(c-Vector3(w*1.3,0,0),c+Vector3(w*1.3,0,0),.095,.075,14)
	tube(c-Vector3(w*1.9,0,0),c+Vector3(w*1.9,0,0),.045,.045,10)
func done(mat:Material)->ArrayMesh:
	var m:=st.commit()
	m.surface_set_material(0,mat)
	return m
static var mt:={}
static func mat(camo:int,sc:Dictionary,mh:=1.1)->ShaderMaterial:
	var k:="%d/%.1f/%s"%[camo,mh,sc.get("id","")]
	if not mt.has(k):
		var m:=ShaderMaterial.new()
		m.shader=load("res://shaders/armor.gdshader")
		m.set_shader_parameter("tr",load("res://tex/rust_coarse_01_d.webp"))
		m.set_shader_parameter("tn",load("res://tex/rust_coarse_01_n.webp"))
		m.set_shader_parameter("tw",load("res://tex/weathered_planks_d.webp"))
		m.set_shader_parameter("camo",camo)
		m.set_shader_parameter("mudh",mh)
		var c:=Color(sc.ground.mud).srgb_to_linear()
		m.set_shader_parameter("mud",Vector3(c.r,c.g,c.b)*.75)
		m.set_shader_parameter("wet",clampf(sc.ground.wet,0,1))
		mt[k]=m
	return mt[k]
# --- CARRI. Restituisce {"root":Node3D,"guns":[{n,c,a,k,...}],"tracks":[[profilo,x]],"box":[AABB],...}
const V2:=preload("res://src/forge.gd")
static func mi(p:Node3D,f:Forge,m:Material,pos:=Vector3.ZERO)->MeshInstance3D:
	var i:=MeshInstance3D.new()
	i.mesh=f.done(m)
	i.position=pos
	p.add_child(i)
	return i
static func pivot(p:Node3D,pos:Vector3)->Node3D:
	var n:=Node3D.new()
	n.position=pos
	p.add_child(n)
	return n
static func barrel(f:Forge,L:float,r:float,jack:=.0)->void:
	f.col=Color(.07,.07,.065,0)
	if jack>0:
		f.tube(Vector3(0,0,-.05),Vector3(0,0,jack),r*1.75,r*1.55,14)
	f.tube(Vector3(0,0,-.1),Vector3(0,0,L-.09),r*1.2,r,14,false)
	f.tube(Vector3(0,0,L-.09),Vector3(0,0,L),r*1.25,r*1.25,14,false)
	f.col=Color(.008,.008,.008,0)
	f.tube(Vector3(0,0,L-.004),Vector3(0,0,L-.002),r*.72,r*.72,12)
static func mgun(p:Node3D,pos:Vector3,m:Material,fat:=false)->Node3D:
	var n:=pivot(p,pos)
	var f:=Forge.new()
	f.col=Color(.06,.062,.06,0)
	if fat:
		f.tube(Vector3(0,0,.02),Vector3(0,0,.60),.055,.055,12)
		f.tube(Vector3(0,0,.60),Vector3(0,0,.70),.018,.026,10)
	else:
		f.tube(Vector3(0,0,.0),Vector3(0,0,.70),.018,.014,10)
		f.tube(Vector3(0,0,.05),Vector3(0,0,.34),.034,.034,10)
	f.tube(Vector3(0,0,-.06),Vector3(0,0,.06),.10,.085,14)
	mi(n,f,m)
	return n
# profilo dei cingoli, in senso orario visto da sinistra: (z,y)
const MK1:=[[-1.6,.0],[1.0,.0],[2.6,.40],[3.75,1.22],[4.02,1.70],[3.82,2.10],[3.2,2.28],[1.2,2.30],[-2.6,1.94],[-3.75,1.44],[-4.02,1.02],[-3.72,.55],[-2.8,.18]]
const CA1:=[[-1.55,.0],[1.35,.0],[1.85,.22],[1.98,.52],[1.78,.80],[1.4,.90],[-1.6,.90],[-2.0,.78],[-2.18,.50],[-2.05,.20]]
const A7:=[[-2.45,.0],[2.45,.0],[2.95,.22],[3.10,.52],[2.92,.82],[2.5,.94],[-2.5,.94],[-2.92,.82],[-3.10,.52],[-2.95,.22]]
static func prof(a:Array)->PackedVector2Array:
	var o:=PackedVector2Array()
	for q in a:
		o.append(Vector2(q[0],q[1]))
	return o
static func tank(kind:String,sc:Dictionary)->Dictionary:
	return {"mk1":_mark1,"ca1":_schneider,"a7v":_a7v}[kind].call(sc)
# Mark I "maschio": 8,05 m di scafo (9,94 con la coda), 4,19 di larghezza, 2,49 di altezza, due pezzi da 6 libbre
static func _mark1(sc:Dictionary)->Dictionary:
	var r:=Node3D.new()
	var m:=mat(1,sc,1.25)
	var f:=Forge.new()
	var P:=prof(MK1)
	var C:=Color(.10,.10,.08,1)
	f.col=C
	for s in [-1.0,1.0]:
		var i0:float=s*.86
		var i1:float=s*1.36
		# le due fiancate del telaio dei cingoli, un poco piu' piccole del nastro
		var q:=PackedVector2Array()
		for e in P:
			q.append(Vector2(e.x*.975,.045+e.y*.955))
		f.prism(q,minf(i0,i1),maxf(i0,i1))
		# file di chiodi e giunti delle lastre
		for e in q.size():
			var a:=q[e]
			var b:=q[(e+1)%q.size()]
			f.rivets(Vector3(i1,a.y*.93+.09,a.x*.97),Vector3(i1,b.y*.93+.09,b.x*.97),.15,Vector3(s,0,0))
		for z in [-2.7,-1.4,2.15,3.0]:
			var y1:=2.12 if z>0 else 1.72
			f.box(Vector3(i1+s*.006,(.35+y1)*.5,z),Vector3(.014,y1-.35,.09))
			f.rivets(Vector3(i1+s*.013,.45,z),Vector3(i1+s*.013,y1-.1,z),.13,Vector3(s,0,0))
	# scafo fra i telai
	f.prism(PackedVector2Array([Vector2(-3.0,.62),Vector2(-2.7,.42),Vector2(2.1,.42),Vector2(3.05,.95),Vector2(2.78,1.62),Vector2(1.6,2.02),Vector2(-2.3,1.92),Vector2(-3.2,1.35)]),-.87,.87)
	f.rivets(Vector3(-.80,1.05,3.03),Vector3(.80,1.05,3.03),.14,Vector3(0,.35,1))
	f.rivets(Vector3(-.80,1.58,2.83),Vector3(.80,1.58,2.83),.14,Vector3(0,.35,1))
	# cabina
	f.prism(PackedVector2Array([Vector2(1.45,1.95),Vector2(2.72,1.6),Vector2(2.62,2.40),Vector2(2.45,2.49),Vector2(1.6,2.49),Vector2(1.45,2.40)]),-.70,.70)
	for s in [-1.0,1.0]:
		f.box(Vector3(s*.34,2.18,2.695),Vector3(.46,.26,.035),Basis(Vector3.RIGHT,-.12))
		f.frame([Vector3(s*.34-.23,2.05,2.72),Vector3(s*.34+.23,2.05,2.72),Vector3(s*.34+.23,2.31,2.69),Vector3(s*.34-.23,2.31,2.69)],Vector3(0,.12,1),.15,.02)
	f.col=Color(.006,.006,.006,0)
	for s in [-1.0,1.0]:
		f.box(Vector3(s*.34,2.12,2.722),Vector3(.24,.022,.02))
		f.box(Vector3(s*.705,2.2,2.1),Vector3(.02,.022,.22))
	f.col=C
	f.box(Vector3(0,2.52,2.0),Vector3(.62,.05,.55))
	# casematte laterali
	for s in [-1.0,1.0]:
		var pl:=PackedVector2Array([Vector2(1.36,1.95),Vector2(1.95,1.60),Vector2(2.09,1.05),Vector2(2.09,-.25),Vector2(1.36,-.75)])
		var y0:=.72
		var y1:=1.78
		for i in pl.size():
			var a:=pl[i]
			var b:=pl[(i+1)%pl.size()]
			var d:=(b-a).normalized()
			var nn:=Vector3(-d.y,0,d.x)
			if nn.dot(Vector3((a.x+b.x)*.5-1.5,0,(a.y+b.y)*.5-.6))<0:
				nn=-nn
			nn.x*=s
			var A0:=Vector3(a.x*s,y0,a.y)
			var B0:=Vector3(b.x*s,y0,b.y)
			var A1:=Vector3(a.x*s,y1,a.y)
			var B1:=Vector3(b.x*s,y1,b.y)
			if i<4:
				f.quad(A0,B0,B1,A1,nn)
				f.frame([A0,B0,B1,A1],nn,.15,.06)
		var tp:=[]
		for e in pl:
			tp.append(Vector3(e.x*s,y1,e.y))
		for i in range(1,tp.size()-1):
			f.quad(tp[0],tp[i],tp[i+1],tp[i+1],Vector3.UP)
			f.quad(tp[0]-Vector3(0,y1-y0,0),tp[i]-Vector3(0,y1-y0,0),tp[i+1]-Vector3(0,y1-y0,0),tp[i+1]-Vector3(0,y1-y0,0),Vector3.DOWN)
	# scarichi sul tetto e telaio contro le bombe a mano
	f.col=Color(.05,.045,.04,0)
	for z in [-1.4,-.5,.4]:
		f.box(Vector3(0,2.03,z),Vector3(.5,.10,.16))
	f.col=Color(.11,.09,.055,.5)
	for z in [-2.0,-.9,.2,1.3]:
		for s in [-1.0,1.0]:
			f.tube(Vector3(s*1.32,2.18,z),Vector3(0,3.02,z),.030,.030,6)
	f.tube(Vector3(0,3.03,-2.05),Vector3(0,3.03,1.35),.030,.030,6)
	for s in [-1.0,1.0]:
		f.tube(Vector3(s*1.32,2.18,-2.05),Vector3(s*1.32,2.18,1.35),.026,.026,6)
	f.col=Color(.09,.088,.08,0)
	for s in [-1.0,1.0]:
		for i in 13:
			f.tube(Vector3(s*1.32,2.18,-2.0+i*.275),Vector3(0,3.02,-2.0+i*.275),.004,.004,3,false)
		for i in 7:
			f.tube(Vector3(s*(1.32-i*.19),2.18+i*.121,-2.0),Vector3(s*(1.32-i*.19),2.18+i*.121,1.3),.004,.004,3,false)
	# coda sterzante
	f.col=C
	f.box(Vector3(0,.82,-4.35),Vector3(.95,.14,1.3))
	f.box(Vector3(.38,.80,-4.95),Vector3(.10,.12,1.2))
	f.box(Vector3(-.38,.80,-4.95),Vector3(.10,.12,1.2))
	f.wheel(Vector3(.58,.66,-5.25),.66,.12,10)
	f.wheel(Vector3(-.58,.66,-5.25),.66,.12,10)
	f.col=Color(.05,.05,.05,0)
	f.tube(Vector3(-.75,.66,-5.25),Vector3(.75,.66,-5.25),.05,.05,8)
	mi(r,f,m)
	var G:=[]
	for s in [1.0,-1.0]:
		var n:=pivot(r,Vector3(s*1.80,1.26,1.45))
		var g2:=Forge.new()
		barrel(g2,2.05,.046,.62)
		g2.col=C
		g2.tube(Vector3(0,-.42,.12),Vector3(0,.42,.12),.34,.34,16)
		mi(n,g2,m)
		G.append({"n":n,"c":s*.55,"a":.62,"k":"can","snd":"c57","L":2.05,"rl":6.0,"name":"6 libbre"})
	for s in [1.0,-1.0]:
		var n:=mgun(r,Vector3(s*2.03,1.36,.1),m)
		G.append({"n":n,"c":s*1.75,"a":.75,"k":"mg","snd":"hot","L":.72,"rl":0.0,"name":"mitragliatrice"})
	var n3_:=mgun(r,Vector3(0,1.78,2.72),m)
	G.append({"n":n3_,"c":0.0,"a":.5,"k":"mg","snd":"hot","L":.72,"rl":0.0,"name":"mitragliatrice"})
	return {"root":r,"guns":G,"tracks":[[P,1.11,.50],[P,-1.11,.50]],"box":[AABB(Vector3(-1.36,.1,-4.0),Vector3(2.72,2.2,8.0)),AABB(Vector3(-2.09,.72,-.6),Vector3(4.18,1.06,2.4)),AABB(Vector3(-.7,2.2,1.45),Vector3(1.4,.3,1.3)),AABB(Vector3(-.65,.0,-5.9),Vector3(1.3,1.3,1.9))],"hw":1.36,"zf":4.0,"zr":-4.0,"hp":3.4,"v":1.30,"turn":.20,"eye":Vector3(0,3.15,1.7),"door":Vector3(1.7,0,-1.3),"mat":m,"exh":Vector3(0,2.15,-.6),"name":"Mark I","crew":8,"when":"arrivò al fronte il 15 settembre 1916","can":"6 libbre"}
# Schneider CA1: 6,32 per 2,05 m, 2,30 di altezza, 75 corto a destra, due Hotchkiss ai fianchi
static func _schneider(sc:Dictionary)->Dictionary:
	var r:=Node3D.new()
	var m:=mat(2,sc,1.0)
	var f:=Forge.new()
	var C:=Color(.10,.10,.08,1)
	var P:=prof(CA1)
	f.col=Color(.06,.06,.055,0)
	for s in [-1.0,1.0]:
		var q:=PackedVector2Array()
		for e in P:
			q.append(Vector2(e.x*.96,.05+e.y*.93))
		f.prism(q,s*.80-.13,s*.80+.13)
		for i in 7:
			f.tube(Vector3(s*.66,.17,-1.45+i*.45),Vector3(s*.94,.17,-1.45+i*.45),.11,.11,12)
	f.col=C
	var B:=PackedVector2Array([Vector2(-2.95,.72),Vector2(-2.95,1.62),Vector2(-2.45,2.02),Vector2(1.15,2.05),Vector2(2.05,1.78),Vector2(2.98,1.12),Vector2(3.10,.74),Vector2(2.35,.60),Vector2(-2.4,.60)])
	f.prism(B,-1.02,1.02)
	for s in [-1.0,1.0]:
		for i in B.size():
			var a:=B[i]
			var b:=B[(i+1)%B.size()]
			var c:=Vector2(0,1.3)
			f.rivets(Vector3(s*1.02,lerpf(a.y,c.y,.06),lerpf(a.x,c.x,.03)),Vector3(s*1.02,lerpf(b.y,c.y,.06),lerpf(b.x,c.x,.03)),.14,Vector3(s,0,0))
		for z in [-1.5,-.45,1.05]:
			f.box(Vector3(s*1.027,1.33,z),Vector3(.014,1.28,.08))
			f.rivets(Vector3(s*1.034,.80,z),Vector3(s*1.034,1.88,z),.12,Vector3(s,0,0))
		# corazza aggiunta e parafango
		f.box(Vector3(s*1.05,1.62,-.9),Vector3(.05,.62,1.5))
	for y in [1.0,1.45]:
		var z:=lerpf(2.98,2.05,(y-1.12)/.66)
		f.rivets(Vector3(-.95,y,z+.02),Vector3(.95,y,z+.02),.15,Vector3(0,.75,.65))
	# tetto rialzato con prese d'aria
	f.prism(PackedVector2Array([Vector2(-1.75,2.0),Vector2(-1.62,2.24),Vector2(.55,2.30),Vector2(.85,2.0)]),-.52,.52)
	f.rivets(Vector3(-.46,2.28,-1.5),Vector3(-.46,2.30,.5),.14,Vector3.UP)
	f.rivets(Vector3(.46,2.28,-1.5),Vector3(.46,2.30,.5),.14,Vector3.UP)
	f.col=Color(.008,.008,.008,0)
	for i in 6:
		f.box(Vector3(0,2.285,-1.3+i*.22),Vector3(.7,.012,.05))
	f.box(Vector3(.45,1.55,2.40),Vector3(.30,.030,.03),Basis(Vector3.RIGHT,.6))
	f.col=C
	f.box(Vector3(.45,1.63,2.32),Vector3(.44,.22,.03),Basis(Vector3.RIGHT,.62))
	# rostro tagliafilo
	f.col=Color(.07,.068,.06,0)
	f.box(Vector3(0,.92,3.32),Vector3(.10,.16,1.15),Basis(Vector3.RIGHT,-.42))
	f.box(Vector3(0,.70,3.05),Vector3(1.6,.12,.12))
	# pattini di coda
	f.col=C
	for s in [-1.0,1.0]:
		f.prism(PackedVector2Array([Vector2(-2.9,.55),Vector2(-2.9,.80),Vector2(-3.45,.62),Vector2(-3.40,.44)]),s*.62-.07,s*.62+.07)
	# porte
	f.box(Vector3(0,1.25,-2.965),Vector3(1.15,.95,.03))
	f.frame([Vector3(-.57,.78,-2.985),Vector3(.57,.78,-2.985),Vector3(.57,1.72,-2.985),Vector3(-.57,1.72,-2.985)],Vector3(0,0,-1),.13,.03)
	# casamatta del 75, a destra
	f.prism(PackedVector2Array([Vector2(1.0,.95),Vector2(1.0,1.62),Vector2(1.95,1.62),Vector2(2.15,1.45),Vector2(2.15,.95)]),-1.30,-1.0)
	mi(r,f,m)
	var G:=[]
	var n:=pivot(r,Vector3(-1.05,1.30,1.90))
	var g2:=Forge.new()
	barrel(g2,1.05,.052,.42)
	g2.col=C
	g2.tube(Vector3(0,-.27,.05),Vector3(0,.27,.05),.27,.27,14)
	mi(n,g2,m)
	G.append({"n":n,"c":-.42,"a":.55,"k":"can","snd":"c77","L":1.05,"rl":6.5,"name":"75 corto"})
	for s in [1.0,-1.0]:
		var h:=Forge.new()
		h.col=C
		for i in 5:
			var a0:=i*PI/10
			var a1:=(i+1)*PI/10
			h.tube(Vector3(s*(.0+sin(a0)*.20),0,0),Vector3(s*(.0+sin(a1)*.20),0,0),cos(a0)*.27,cos(a1)*.27,16,false)
		mi(r,h,m,Vector3(s*1.02,1.42,.30))
		var k:=mgun(r,Vector3(s*1.18,1.42,.30),m)
		G.append({"n":k,"c":s*PI/2,"a":.85,"k":"mg","snd":"hot","L":.72,"rl":0.0,"name":"Hotchkiss"})
	return {"root":r,"guns":G,"tracks":[[P,.80,.36],[P,-.80,.36]],"box":[AABB(Vector3(-1.05,.45,-3.0),Vector3(2.1,1.6,5.4)),AABB(Vector3(-.95,.6,2.4),Vector3(1.9,.7,.7)),AABB(Vector3(-.55,2.0,-1.7),Vector3(1.1,.3,2.4))],"hw":.98,"zf":2.0,"zr":-2.18,"hp":2.7,"v":1.75,"turn":.32,"eye":Vector3(.15,2.75,.4),"door":Vector3(0,0,-3.7),"mat":m,"exh":Vector3(.7,2.05,-1.9),"name":"Schneider CA1","crew":6,"when":"combatté per la prima volta il 16 aprile 1917","can":"75 corto"}
# A7V: 7,34 per 3,10 m, 3,30 di altezza, 57 Maxim-Nordenfelt e sei MG 08
static func _a7v(sc:Dictionary)->Dictionary:
	var r:=Node3D.new()
	var m:=mat(3,sc,1.0)
	var f:=Forge.new()
	var C:=Color(.10,.10,.08,1)
	var P:=prof(A7)
	f.col=Color(.06,.06,.055,0)
	for s in [-1.0,1.0]:
		var q:=PackedVector2Array()
		for e in P:
			q.append(Vector2(e.x*.97,.05+e.y*.93))
		f.prism(q,s*1.06-.15,s*1.06+.15)
		for i in 10:
			f.tube(Vector3(s*.86,.16,-2.35+i*.52),Vector3(s*1.26,.16,-2.35+i*.52),.11,.11,12)
	f.col=C
	# fiancate leggermente inclinate, prua e poppa a cuneo
	var W0:=1.50
	var W1:=1.40
	for s in [-1.0,1.0]:
		var L:=[Vector3(s*W0,.42,-2.95),Vector3(s*W0,.42,2.95),Vector3(s*W1,2.36,2.95),Vector3(s*W1,2.36,-2.95)]
		var nn:=Vector3(s,.05,0).normalized()
		f.quad(L[0],L[1],L[2],L[3],nn)
		f.frame(L,nn,.16,.06)
		for z in [-1.95,-.65,.65,1.95]:
			f.box(Vector3(s*(W0+W1)*.5+s*.008,1.39,z),Vector3(.016,1.9,.10),Basis(Vector3(0,0,1),s*.05))
			f.rivets(Vector3(s*(W0-.0)+s*.012,.55,z),Vector3(s*(W1+.0)+s*.016,2.25,z),.13,nn)
	for e in [1.0,-1.0]:
		var a:=[Vector3(-W0,.55,2.95*e),Vector3(W0,.55,2.95*e),Vector3(.72,.50,3.62*e),Vector3(-.72,.50,3.62*e)]
		# tre lastre davanti: centrale verticale, due angolate
		var F:=[[Vector3(-.72,.50,3.55*e),Vector3(.72,.50,3.55*e),Vector3(.66,2.36,3.67*e),Vector3(-.66,2.36,3.67*e),Vector3(0,-.05,e)]]
		for s in [-1.0,1.0]:
			F.append([Vector3(s*.72,.50,3.55*e),Vector3(s*W0,.42,2.95*e),Vector3(s*W1,2.36,2.95*e),Vector3(s*.66,2.36,3.67*e),Vector3(s*.63,0,e*.77)])
		for q in F:
			f.quad(q[0],q[1],q[2],q[3],q[4])
			f.frame([q[0],q[1],q[2],q[3]],q[4],.16,.06)
		f.quad(a[0],a[1],Vector3(.72,.50,3.55*e),Vector3(-.72,.50,3.55*e),Vector3.DOWN)
	# tetto
	f.quad(Vector3(-W1,2.36,-2.95),Vector3(W1,2.36,-2.95),Vector3(W1,2.36,2.95),Vector3(-W1,2.36,2.95),Vector3.UP)
	for e in [1.0,-1.0]:
		f.quad(Vector3(-W1,2.36,2.95*e),Vector3(W1,2.36,2.95*e),Vector3(.66,2.36,3.67*e),Vector3(-.66,2.36,3.67*e),Vector3.UP)
	# torretta di guida
	f.prism(PackedVector2Array([Vector2(-1.05,2.34),Vector2(-.88,3.22),Vector2(.88,3.22),Vector2(1.05,2.34)]),-.92,.92)
	f.box(Vector3(0,3.25,0),Vector3(1.62,.09,1.55))
	for s in [-1.0,1.0]:
		f.frame([Vector3(s*.925,2.42,-.95),Vector3(s*.925,2.42,.95),Vector3(s*.925,3.16,.82),Vector3(s*.925,3.16,-.82)],Vector3(s,0,0),.15,.04)
		f.rivets(Vector3(-.85,2.46,s*1.03),Vector3(.85,2.46,s*1.03),.15,Vector3(0,.2,s))
	f.col=Color(.006,.006,.006,0)
	for s in [-1.0,1.0]:
		f.box(Vector3(0,2.88,s*.955),Vector3(1.35,.09,.03),Basis(Vector3.RIGHT,s*.19))
		f.box(Vector3(s*.922,2.88,0),Vector3(.02,.09,1.2))
		for i in 4:
			f.box(Vector3(s*1.446,1.86,-2.35+i*1.55),Vector3(.02,.03,.26))
	# griglie di raffreddamento
	for i in 9:
		f.box(Vector3(0,2.372,1.25+i*.15),Vector3(1.5,.012,.05))
		f.box(Vector3(0,2.372,-1.25-i*.15),Vector3(1.5,.012,.05))
	# porte
	f.col=C
	for s in [-1.0,1.0]:
		f.box(Vector3(s*1.485,1.28,s*1.30),Vector3(.03,1.35,.62),Basis(Vector3(0,0,1),s*.05))
	# croci di ferro
	for s in [-1.0,1.0]:
		for z in [-2.45,.0]:
			_cross(f,Vector3(s*1.474,1.45,z),Vector3(s,.05,0).normalized(),.40)
	_cross(f,Vector3(0,1.95,-3.66),Vector3(0,0,-1),.30)
	mi(r,f,m)
	var G:=[]
	var n:=pivot(r,Vector3(0,1.52,3.60))
	var g2:=Forge.new()
	barrel(g2,1.25,.048,.35)
	g2.col=C
	g2.box(Vector3(0,0,.02),Vector3(.62,.52,.07))
	g2.frame([Vector3(-.31,-.26,.06),Vector3(.31,-.26,.06),Vector3(.31,.26,.06),Vector3(-.31,.26,.06)],Vector3(0,0,1),.12,.02)
	mi(n,g2,m)
	G.append({"n":n,"c":0.0,"a":.44,"k":"can","snd":"c57","L":1.25,"rl":6.0,"name":"57 mm Maxim-Nordenfelt"})
	for e in [[1.48,1.42,.72,PI/2],[1.48,1.42,-.95,PI/2],[-1.48,1.42,.95,-PI/2],[-1.48,1.42,-.72,-PI/2],[.42,1.42,-3.60,PI],[-.42,1.42,-3.60,PI]]:
		var h:=Forge.new()
		h.col=C
		h.box(Vector3(0,0,.0),Vector3(.44,.44,.07))
		var hn:=pivot(r,Vector3(e[0],e[1],e[2]))
		hn.rotation.y=e[3]
		mi(hn,h,m)
		var k:=mgun(r,Vector3(e[0],e[1],e[2]),m,true)
		G.append({"n":k,"c":e[3],"a":.78,"k":"mg","snd":"max","L":.72,"rl":0.0,"name":"MG 08"})
	return {"root":r,"guns":G,"tracks":[[P,1.06,.50],[P,-1.06,.50]],"box":[AABB(Vector3(-1.48,.42,-3.0),Vector3(2.96,1.95,6.0)),AABB(Vector3(-.75,.5,-3.62),Vector3(1.5,1.86,7.24)),AABB(Vector3(-.92,2.3,-.95),Vector3(1.84,1.0,1.9))],"hw":1.30,"zf":3.10,"zr":-3.10,"hp":4.2,"v":1.55,"turn":.24,"eye":Vector3(0,3.72,.3),"door":Vector3(2.1,0,1.3),"mat":m,"exh":Vector3(1.3,.9,-2.6),"name":"A7V","crew":18,"when":"combatté per la prima volta il 21 marzo 1918","can":"57 mm"}
static func _cross(f:Forge,c:Vector3,n:Vector3,R:float)->void:
	var u:=Vector3.UP.cross(n).normalized()
	var v:=n.cross(u)
	var old:=f.col
	for e in [[1.14,Color(.55,.54,.50,.5),.004],[1.0,Color(.012,.012,.012,.5),.010]]:
		f.col=e[1]
		var k:float=R*e[0]
		var g:float=(e[0]-1.0)*R
		for i in 4:
			var a:=i*PI/2
			var d:=u*cos(a)+v*sin(a)
			var t:=-u*sin(a)+v*cos(a)
			var o:=c+n*float(e[2])
			f.quad(o-t*(R*.11+g),o+t*(R*.11+g),o+d*k+t*(R*.40+g*.6),o+d*k-t*(R*.40+g*.6),n)
	f.col=old
# --- CANNONI. {"n":affusto,"arm":parte che si punta,"H":altezza,"mz":volata,...}
# obici pesanti: 6 pollici 26 cwt (senza scudo, freno sopra la canna), 155 C Schneider e 15 cm sFH 13 (scudo, slitta sotto la canna)
static func howitzer(type:String,sc:Dictionary)->Dictionary:
	var D:Dictionary={"h6":{"R":.70,"L":1.62,"r":.108,"H":1.22,"c":Color(.100,.098,.045,1),"n":"Obice da 6 pollici 26 cwt","sp":12,"w":.82},"c155":{"R":.665,"L":1.58,"r":.106,"H":1.18,"c":Color(.115,.145,.165,1),"n":"155 C Mle 1915 Schneider","sp":12,"w":.76},"sfh13":{"R":.62,"L":1.66,"r":.104,"H":1.14,"c":Color(.095,.108,.084,1),"n":"15 cm sFH 13","sp":12,"w":.74}}[type]
	var n:=Node3D.new()
	var m:=mat(0,sc,.55)
	var f:=Forge.new()
	var g:=Forge.new()
	var arm:=Node3D.new()
	n.add_child(arm)
	var W2:float=D.w
	var R2:float=D.R
	var pc:Color=D.c
	for s in [-1.0,1.0]: f.wheel(Vector3(s*W2,R2,0),R2,.13,D.sp)
	f.col=pc
	f.tube(Vector3(-W2,R2,0),Vector3(W2,R2,0),.055,.055,12)
	# affusto a cassa: due fiancate chiodate che si stringono verso il vomere
	for s in [-1.0,1.0]:
		var a:=Vector3(s*.27,R2+.10,.35)
		var b:=Vector3(s*.17,.24,-3.55)
		var l:=a.distance_to(b)
		var bs:=Basis.looking_at((a-b).normalized(),Vector3.UP)
		f.box((a+b)*.5,Vector3(.045,.34,l),bs)
		f.box((a+b)*.5+Vector3(0,.17,0),Vector3(.10,.022,l),bs)
		f.box((a+b)*.5-Vector3(0,.17,0),Vector3(.10,.022,l),bs)
		f.rivets(a+Vector3(s*.028,.02,0),b+Vector3(s*.028,.02,0),.16,Vector3(s,0,0))
		# orecchioniere
		f.prism(PackedVector2Array([Vector2(-.42,R2),Vector2(.34,R2),Vector2(.16,D.H+.10),Vector2(-.14,D.H+.10)]),s*.235,s*.275)
	for i in 5: f.box(Vector3(0,lerpf(R2,.26,(i+1)/6.0),-.3-i*.62),Vector3(.42-.03*i,.05,.12))
	f.box(Vector3(0,.16,-3.62),Vector3(.95,.42,.045),Basis(Vector3.RIGHT,.30))
	f.tube(Vector3(0,.34,-3.65),Vector3(0,.42,-4.05),.035,.03,10)
	f.tube(Vector3(-.42,.46,-3.35),Vector3(.42,.46,-3.35),.022,.022,8)
	# volantini di alzo e direzione, cannocchiale panoramico sulla sua colonnetta
	for e in [[Vector3(-.40,.86,-.28),.17],[Vector3(.40,.80,-.42),.15]]:
		var c0:Vector3=e[0]
		for i in 14:
			var a:=i*TAU/14
			var b:=(i+1)*TAU/14
			f.tube(c0+Vector3(0,cos(a),sin(a))*e[1],c0+Vector3(0,cos(b),sin(b))*e[1],.010,.010,6,false)
		for i in 4: f.tube(c0,c0+Vector3(0,cos(i*PI*.5),sin(i*PI*.5))*e[1],.007,.007,5,false)
		f.tube(c0,Vector3(signf(c0.x)*.27,c0.y,c0.z),.013,.013,8)
	f.col=Color(.07,.07,.066,0)
	f.tube(Vector3(-.36,D.H+.02,-.10),Vector3(-.36,D.H+.34,-.10),.020,.018,10)
	f.tube(Vector3(-.36,D.H+.34,-.16),Vector3(-.36,D.H+.34,-.02),.026,.026,12)
	f.tube(Vector3(-.36,D.H+.28,-.12),Vector3(-.36,D.H+.24,-.27),.014,.018,10)
	f.col=pc
	if type!="h6":
		for s in [-1.0,1.0]:
			var S:=[Vector3(s*.17,.70,.30),Vector3(s*.70,.70,.26),Vector3(s*.70,1.50,.12),Vector3(s*.17,1.72,.08)]
			f.quad(S[0],S[1],S[2],S[3],Vector3(0,.12,1).normalized())
			f.frame(S,Vector3(0,.12,1),.14,.04)
			f.quad(Vector3(s*.17,.30,.36),Vector3(s*.66,.30,.36),Vector3(s*.66,.68,.30),Vector3(s*.17,.68,.30),Vector3(0,.15,1).normalized())
	mi(n,f,m)
	arm.position.y=D.H
	g.col=pc
	barrel(g,D.L,D.r,.55)
	g.tube(Vector3(0,0,-.62),Vector3(0,0,.12),D.r*1.42,D.r*1.30,18)
	if type=="h6":
		for e in [[-.085,.20,.046],[.085,.20,.046],[0.0,.245,.052]]: g.tube(Vector3(e[0],e[1],-.45),Vector3(e[0],e[1],1.10),e[2],e[2],12)
		g.box(Vector3(0,.18,.95),Vector3(.30,.13,.07))
		g.box(Vector3(0,.18,-.40),Vector3(.30,.13,.07))
	else:
		g.box(Vector3(0,-.20,.32),Vector3(.30,.20,1.75))
		g.box(Vector3(0,-.12,1.05),Vector3(.27,.07,.16))
		for s in [-1.0,1.0]: g.rivets(Vector3(s*.155,-.20,-.5),Vector3(s*.155,-.20,1.15),.13,Vector3(s,0,0))
	g.col=Color(.065,.065,.062,0)
	if type=="sfh13": g.box(Vector3(0,0,-.70),Vector3(.33,.34,.34))
	else:
		g.tube(Vector3(0,0,-.78),Vector3(0,0,-.60),D.r*1.30,D.r*1.42,18)
		g.tube(Vector3(.10,0,-.80),Vector3(.26,.12,-.84),.016,.020,8)
	mi(arm,g,m)
	return {"n":n,"arm":arm,"H":D.H,"L":D.L,"snd":"c77","rl":12.0,"at":false,"name":D.n,"sy":.60,"back":1.4}
static func cannon(type:String,sc:Dictionary)->Dictionary:
	if type in ["h6","c155","sfh13"]: return howitzer(type,sc)
	var r:=Node3D.new()
	var m:=mat(0,sc,.55)
	var f:=Forge.new()
	var arm:=Node3D.new()
	r.add_child(arm)
	var g:=Forge.new()
	match type:
		"trp","tak":
			# 37 mm: tubo corto su treppiede (francese) o su ruote basse (tedesco)
			var pc:=Color(.105,.125,.135,1) if type=="trp" else Color(.10,.108,.088,1)
			var H:=.52
			f.col=pc
			if type=="trp":
				f.tube(Vector3(0,H-.10,0),Vector3(0,H-.02,0),.09,.07,12)
				for a in [0.0,2.35,-2.35]:
					f.tube(Vector3(0,H-.08,0),Vector3(sin(a)*.62,.02,cos(a)*.62),.030,.022,8)
					f.box(Vector3(sin(a)*.64,.02,cos(a)*.64),Vector3(.14,.03,.14))
			else:
				f.wheel(Vector3(.46,.30,0),.30,.06,8)
				f.wheel(Vector3(-.46,.30,0),.30,.06,8)
				f.col=pc
				f.tube(Vector3(-.46,.30,0),Vector3(.46,.30,0),.03,.03,8)
				f.tube(Vector3(0,H-.08,0),Vector3(0,.30,0),.06,.07,10)
				for s in [-1.0,1.0]:
					f.tube(Vector3(s*.08,.30,-.05),Vector3(s*.30,.05,-1.15),.030,.026,8)
			# scudo
			g.col=pc
			for s in [-1.0,1.0]:
				g.box(Vector3(s*.19,.02,.16),Vector3(.30,.36,.010),Basis(Vector3.UP,s*.18))
				g.frame([Vector3(s*.05,-.14,.18),Vector3(s*.33,-.14,.13),Vector3(s*.33,.18,.13),Vector3(s*.05,.18,.18)],Vector3(s*.18,0,1),.12,.02)
			g.col=Color(.07,.07,.065,0)
			g.box(Vector3(0,0,-.14),Vector3(.11,.12,.26))
			# alzo con tacca e mirino
			g.box(Vector3(0,.115,-.12),Vector3(.006,.12,.012))
			g.box(Vector3(.012,.182,-.12),Vector3(.010,.022,.008))
			g.box(Vector3(-.012,.182,-.12),Vector3(.010,.022,.008))
			g.box(Vector3(0,.100,.50),Vector3(.004,.155,.006))
			g.tube(Vector3(0,-.065,-.1),Vector3(0,-.065,.55),.035,.035,10)
			barrel(g,.86 if type=="trp" else 1.02,.030,.20)
			g.col=Color(.06,.06,.058,0)
			g.tube(Vector3(.10,.10,-.22),Vector3(.10,.10,.05),.022,.022,10)
			mi(arm,g,m)
			arm.position.y=H
			mi(r,f,m)
			return {"n":r,"arm":arm,"H":H,"L":.86 if type=="trp" else 1.02,"snd":"c37","rl":3.4,"at":true,"name":"Cannone da 37 Mle 1916" if type=="trp" else "3,7 cm TAK 1918","sy":.185,"back":1.02}
	# pezzi da campagna: 18 libbre, 75 Mle 1897, 7,7 FK 96
	var D:Dictionary={"q18":{"R":.71,"L":2.10,"r":.048,"H":1.02,"c":Color(.105,.100,.045,1),"n":"18 libbre QF"},"m75":{"R":.665,"L":2.35,"r":.045,"H":1.00,"c":Color(.115,.145,.165,1),"n":"75 Mle 1897"},"fk":{"R":.68,"L":1.90,"r":.047,"H":.98,"c":Color(.098,.108,.086,1),"n":"7,7 cm FK 96"}}[type]
	var pc2:Color=D.c
	var H2:float=D.H
	for s in [-1.0,1.0]:
		f.wheel(Vector3(s*.76,D.R,0),D.R,.075,14 if type=="m75" else 12)
	f.col=pc2
	f.tube(Vector3(-.76,D.R,0),Vector3(.76,D.R,0),.042,.042,10)
	# coda dell'affusto e vomere
	if type=="fk":
		f.box(Vector3(0,.44,-1.25),Vector3(.30,.12,2.45),Basis(Vector3.RIGHT,-.20))
	else:
		f.tube(Vector3(0,D.R-.03,-.05),Vector3(0,.16,-2.45),.085,.065,12)
	f.box(Vector3(0,.10,-2.52),Vector3(.55,.34,.05),Basis(Vector3.RIGHT,.35))
	f.tube(Vector3(-.28,.36,-2.30),Vector3(.28,.36,-2.30),.018,.018,8)
	# sedili dei serventi
	for s in [-1.0,1.0]:
		f.tube(Vector3(s*.12,.55,-.55),Vector3(s*.40,.62,-.70),.018,.018,6)
		f.box(Vector3(s*.42,.66,-.72),Vector3(.26,.035,.24))
	# scudo: due ali e parte bassa
	f.col=pc2
	for s in [-1.0,1.0]:
		var S:=[Vector3(s*.10,.62,.16),Vector3(s*.66,.62,.16),Vector3(s*.66,1.36,.10),Vector3(s*.10,1.48,.09)]
		f.quad(S[0],S[1],S[2],S[3],Vector3(0,.06,1).normalized())
		f.frame(S,Vector3(0,.06,1),.13,.035)
	f.quad(Vector3(-.62,.24,.22),Vector3(.62,.24,.22),Vector3(.62,.60,.16),Vector3(-.62,.60,.16),Vector3(0,.15,1).normalized())
	f.quad(Vector3(-.10,1.12,.10),Vector3(.10,1.12,.10),Vector3(.10,1.48,.09),Vector3(-.10,1.48,.09),Vector3(0,.06,1).normalized())
	mi(r,f,m)
	arm.position.y=H2
	g.col=pc2
	# culla e freno di rinculo: sopra la canna per il 18 libbre, sotto per gli altri
	if type=="q18":
		g.tube(Vector3(0,.125,-.35),Vector3(0,.125,1.0),.052,.048,12)
		g.col=Color(.20,.17,.11,.5)
		for i in 9:
			g.tube(Vector3(0,.125,.55+i*.05),Vector3(0,.125,.585+i*.05),.058,.058,10)
	else:
		g.box(Vector3(0,-.095,.45),Vector3(.15,.12,1.75))
		if type=="m75":
			g.box(Vector3(0,-.095,1.30),Vector3(.17,.05,.12))
	barrel(g,D.L,D.r,.45)
	g.col=Color(.07,.07,.068,0)
	g.box(Vector3(0,0,-.34),Vector3(.20,.21,.40))
	g.tube(Vector3(.12,.0,-.40),Vector3(.20,.10,-.44),.014,.018,8)
	g.tube(Vector3(-.20,.16,-.18),Vector3(-.20,.16,.02),.026,.026,10)
	mi(arm,g,m)
	return {"n":r,"arm":arm,"H":H2,"L":D.L,"snd":"c77","rl":4.2 if type=="m75" else 5.4,"at":false,"name":D.n,"sy":.60,"back":1.05}
