class_name Carpet
extends Node3D
# Erba e zolle attorno alla camera, divise in riquadri: quelli fuori vista non vengono elaborati.
# Ogni riquadro resta fermo sul campo e salta dall'altra parte quando la camera si allontana.
var w:World
var S:float
var cell:float
var lodd:Array # distanze oltre cui si passa alla forma successiva
var mms:Array=[]
var tiles:Array=[]
var last:=Vector2(1e9,1e9)
var mat:Array[ShaderMaterial]=[] # per il livello piu' vicino e per gli altri
func setup(w_:World,m0:ShaderMaterial,m1:ShaderMaterial,ms:Array,count:int,S_:float,n:int,lodd_:Array)->void:
	w=w_
	S=S_
	mat=[m0,m1]
	cell=S/n
	lodd=lodd_
	var per:=maxi(1,int(float(count)/(n*n)))
	for v in 4:
		var T:Array[Transform3D]=[]
		var C:Array[Color]=[]
		for i in per:
			T.append(Transform3D(Basis(),Vector3((randf()-.5)*cell,0,(randf()-.5)*cell)))
			C.append(Color(randf(),randf(),randf(),randf()))
		var pair:=[]
		for m in ms:
			var mm:=MultiMesh.new()
			mm.transform_format=MultiMesh.TRANSFORM_3D
			mm.use_custom_data=true
			mm.mesh=m
			mm.instance_count=per
			for i in per:
				mm.set_instance_transform(i,T[i])
				mm.set_instance_custom_data(i,C[i])
			pair.append(mm)
		mms.append(pair)
	for a in n:
		for b in n:
			var i:=MultiMeshInstance3D.new()
			var v:=(a*7+b*3+a*b)%4
			i.multimesh=mms[v][-1]
			i.material_override=m0
			i.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			i.rotation.y=((a*5+b*11)%4)*PI*.5
			i.visible=false
			add_child(i)
			tiles.append([i,Vector2((a+.5)*cell,(b+.5)*cell),Vector2(1e9,1e9),v,-1])
func update(cam:Vector2)->void:
	if cam.distance_squared_to(last)<.16: return
	last=cam
	var far:=S*.5+cell*.72
	for t in tiles:
		var b:Vector2=t[1]
		var p:=Vector2(b.x+floorf((cam.x-b.x)/S+.5)*S,b.y+floorf((cam.y-b.y)/S+.5)*S)
		var d:=p.distance_to(cam)
		var i:MultiMeshInstance3D=t[0]
		var on:=d<far and absf(p.x)<100+cell*.5 and absf(p.y)<200+cell*.5
		i.visible=on
		if not on: continue
		if p!=t[2]:
			t[2]=p
			i.position=Vector3(p.x,0,p.y)
			var lo:=1e9
			var hi:=-1e9
			for q in 9:
				var y:=w.h(clampf(p.x+(q%3-1)*cell*.5,-99,99),clampf(p.y+(int(q/3.0)-1)*cell*.5,-199,199))
				lo=minf(lo,y)
				hi=maxf(hi,y)
			i.custom_aabb=AABB(Vector3(-cell*.5-.4,lo-5,-cell*.5-.4),Vector3(cell+.8,hi-lo+8,cell+.8))
		var l:=0
		while l<lodd.size() and d>lodd[l]: l+=1
		if l!=t[4]:
			t[4]=l
			i.multimesh=mms[t[3]][mini(l,mms[t[3]].size()-1)]
			i.material_override=mat[mini(l,1)]
