extends RefCounted
# Taglia un modello con uno o piu' piani e chiude la sezione: serve per i pezzi di cervello e di cranio,
# che cosi' non volano mai fuori interi
static var fatti:={}
# piani in frazioni dell'ingombro: [normale, distanza dal centro in mezze misure]
static func pezzo(nome:String,me:Mesh,piani:Array,dentro:Material=null)->ArrayMesh:
	if fatti.has(nome): return fatti[nome]
	var a:=me.surface_get_arrays(0)
	var P:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
	var N:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
	var U=a[Mesh.ARRAY_TEX_UV]
	var I=a[Mesh.ARRAY_INDEX]
	var bb:=me.get_aabb()
	var T:=[] # vertici: [posizione, normale, uv]
	for i in (I.size() if I!=null and I.size()>0 else P.size()):
		var k:int=I[i] if I!=null and I.size()>0 else i
		T.append([P[k],N[k],U[k] if U!=null and U.size()>0 else Vector2(P[k].x,P[k].y)*6.0])
	var C:=[] # facce della sezione
	for q in piani:
		var n:Vector3=(q[0] as Vector3).normalized()
		var o:Vector3=bb.get_center()+n*(bb.size*.5).dot(n.abs())*float(q[1])
		var f:=func(v)->float: return (v[0]-o).dot(n)
		T=_clip(T,f,n,C)
		C=_clip(C,f,n,[])
	var out:=ArrayMesh.new()
	for e in [[T,me.surface_get_material(0)],[C,dentro]]:
		if e[0].is_empty() or e[1]==null: continue
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in e[0]:
			st.set_normal(v[1])
			st.set_uv(v[2])
			st.add_vertex(v[0])
		st.index()
		st.generate_tangents()
		st.commit(out)
		out.surface_set_material(out.get_surface_count()-1,e[1])
	fatti[nome]=out
	return out
static func _mix(a,b,t:float)->Array: return [a[0].lerp(b[0],t),a[1].lerp(b[1],t).normalized(),a[2].lerp(b[2],t)]
static func _clip(T:Array,f:Callable,n:Vector3,C:Array)->Array:
	var o:=[]
	var seg:=[]
	for i in range(0,T.size(),3):
		var v:=[T[i],T[i+1],T[i+2]]
		var d:=[f.call(v[0]),f.call(v[1]),f.call(v[2])]
		var G:=[]
		var X:=[]
		for k in 3:
			var j:=(k+1)%3
			if d[k]>=0: G.append(v[k])
			if (d[k]>=0)!=(d[j]>=0):
				var m:=_mix(v[k],v[j],d[k]/(d[k]-d[j]))
				G.append(m)
				X.append(m[0])
		for k in range(1,G.size()-1): o.append_array([G[0],G[k],G[k+1]])
		if X.size()==2: seg.append(X)
	if not seg.is_empty():
		var c:=Vector3.ZERO
		for s in seg: c+=(s[0]+s[1])*.5
		c/=seg.size()
		for s in seg:
			var a:Vector3=s[0]
			var b:Vector3=s[1]
			# in Godot la faccia si vede con i vertici in senso orario: la sezione guarda dalla parte tolta
			if (a-c).cross(b-c).dot(n)<0:
				var z:=a
				a=b
				b=z
			for p in [c,a,b]: C.append([p,-n,Vector2(p.y,p.z)*9.0 if absf(n.x)>.5 else Vector2(p.x,p.z)*9.0])
	return o
