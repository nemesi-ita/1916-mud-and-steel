extends SceneTree
# Converte build/godot/teste.dat: riscrive solo le teste dei fanti
var b:PackedByteArray
func f32(r)->PackedFloat32Array: return b.slice(r[0],r[0]+r[1]).to_float32_array()
func i32(r)->PackedInt32Array: return b.slice(r[0],r[0]+r[1]).to_int32_array()
func v3(r)->PackedVector3Array: return b.slice(r[0],r[0]+r[1]).to_vector3_array()
func v2(r)->PackedVector2Array: return b.slice(r[0],r[0]+r[1]).to_vector2_array()
func mesh(m:Dictionary)->ArrayMesh:
	var a=[];a.resize(Mesh.ARRAY_MAX);var P=v3(m.p);a[Mesh.ARRAY_VERTEX]=P;a[Mesh.ARRAY_NORMAL]=v3(m.n);a[Mesh.ARRAY_TEX_UV]=v2(m.u);a[Mesh.ARRAY_INDEX]=i32(m.i)
	var cb=b.slice(m.c[0],m.c[0]+m.c[1]);var C=PackedColorArray();C.resize(P.size())
	for i in P.size(): C[i]=Color(Color8(cb[i*4],cb[i*4+1],cb[i*4+2]).srgb_to_linear(),cb[i*4+3]/255.0)
	a[Mesh.ARRAY_COLOR]=C;a[Mesh.ARRAY_CUSTOM0]=b.slice(m.q[0],m.q[0]+m.q[1]);var L=f32(m.l);var c1=PackedFloat32Array();c1.resize(P.size()*4)
	for i in P.size(): c1[i*4]=P[i].x;c1[i*4+1]=P[i].y;c1[i*4+2]=P[i].z;c1[i*4+3]=L[i]
	a[Mesh.ARRAY_CUSTOM1]=c1
	if m.b!=null: a[Mesh.ARRAY_BONES]=i32(m.b);a[Mesh.ARRAY_WEIGHTS]=f32(m.w)
	var fl=(Mesh.ARRAY_CUSTOM_RGBA8_UNORM<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
	var M=ArrayMesh.new();var bs=[]
	if m.m!=null:
		M.blend_shape_mode=Mesh.BLEND_SHAPE_MODE_RELATIVE
		for n in ["visoA","visoB","urlo","occhi","visoC","visoD","visoE"]: M.add_blend_shape(n)
		for k in 7:
			var s=[];s.resize(Mesh.ARRAY_MAX);s[Mesh.ARRAY_VERTEX]=v3(m.m[k]);var z=PackedVector3Array();z.resize(P.size());s[Mesh.ARRAY_NORMAL]=z;bs.append(s)
	M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,bs,{},fl);return M
func _init():
	var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ);var hl=f.get_32();var bl=f.get_32();var H=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8());b=f.get_buffer(bl)
	for k in H.kits:
		for i in H.kits[k].head.size(): ResourceSaver.save(mesh(H.kits[k].head[i]),"res://res/%s_head%d.res"%[k,i],ResourceSaver.FLAG_COMPRESS)
	print("teste pronte ",H.kits.keys());quit()
