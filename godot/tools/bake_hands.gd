extends SceneTree
# build/godot/hands.dat -> res://res/gripR.res e gripL.res
func _init():
	var f:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ)
	var hl:=f.get_32()
	var bl:=f.get_32()
	var H=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8())
	var b:=f.get_buffer(bl)
	for n in H:
		var m=H[n]
		var s:=func(r):return b.slice(int(r[0]),int(r[0]+r[1]))
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		var P:PackedVector3Array=s.call(m.p).to_vector3_array()
		var K:PackedFloat32Array=s.call(m.k).to_float32_array()
		a[Mesh.ARRAY_VERTEX]=P
		a[Mesh.ARRAY_NORMAL]=s.call(m.n).to_vector3_array()
		a[Mesh.ARRAY_TEX_UV]=s.call(m.u).to_vector2_array()
		a[Mesh.ARRAY_INDEX]=s.call(m.i).to_int32_array()
		var c0:=PackedByteArray()
		var c1:=PackedFloat32Array()
		var C:=PackedColorArray()
		for i in P.size():
			var skin:bool=K[i]==4
			c0.append_array([15,int(K[i]),153 if skin else 242,0])
			c1.append_array([P[i].x,P[i].y+1.2,P[i].z,0.0 if skin else 3.0])
			C.append(Color(.95,.9,.87,0) if skin else Color(1,1,1,0))
		a[Mesh.ARRAY_CUSTOM0]=c0
		a[Mesh.ARRAY_CUSTOM1]=c1
		a[Mesh.ARRAY_COLOR]=C
		var M:=ArrayMesh.new()
		M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT))
		print(n," ",ResourceSaver.save(M,"res://res/%s.res"%n)," ",M.get_aabb())
	quit()
