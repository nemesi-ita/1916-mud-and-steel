extends SceneTree
# Converte build/godot/soldiers.dat in risorse native: mesh per livello di dettaglio, scheletro e libreria di animazioni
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
		for n in ["visoA","visoB","urlo","occhi"]: M.add_blend_shape(n)
		for k in 4:
			var s=[];s.resize(Mesh.ARRAY_MAX);s[Mesh.ARRAY_VERTEX]=v3(m.m[k]);var z=PackedVector3Array();z.resize(P.size());s[Mesh.ARRAY_NORMAL]=z;bs.append(s)
	M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,bs,{},fl);return M
func _init():
	var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ);var hl=f.get_32();var bl=f.get_32();var H=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8());b=f.get_buffer(bl)
	for k in H.kits:
		var K=H.kits[k]
		for i in K.body.size(): ResourceSaver.save(mesh(K.body[i]),"res://res/%s_body%d.res"%[k,i],ResourceSaver.FLAG_COMPRESS)
		for i in K.head.size(): ResourceSaver.save(mesh(K.head[i]),"res://res/%s_head%d.res"%[k,i],ResourceSaver.FLAG_COMPRESS)
		ResourceSaver.save(mesh(K.gore),"res://res/%s_gore.res"%k,ResourceSaver.FLAG_COMPRESS)
		if k=="deP": ResourceSaver.save(mesh(K.helm),"res://res/pickel.res",ResourceSaver.FLAG_COMPRESS)
	for k in H.fp: ResourceSaver.save(mesh(H.fp[k]),"res://res/%s.res"%k.replace("-","m"),ResourceSaver.FLAG_COMPRESS)
	var lib=AnimationLibrary.new()
	for c in H.clips:
		var C=H.clips[c];var A=Animation.new();A.length=C.dur;A.loop_mode=Animation.LOOP_LINEAR if C.loop else Animation.LOOP_NONE;var Q=f32(C.q);var P=v3(C.h);var G=v3(C.g);var n=int(C.n);var nb=H.bones.size()
		for i in nb:
			var t=A.add_track(Animation.TYPE_ROTATION_3D);A.track_set_path(t,"S:"+H.bones[i])
			for j in n:
				var o=(j*nb+i)*4;A.rotation_track_insert_key(t,j*C.dur/(n-1),Quaternion(Q[o],Q[o+1],Q[o+2],Q[o+3]).normalized())
		for e in [["hips",P],["gun",G]]:
			var t=A.add_track(Animation.TYPE_POSITION_3D);A.track_set_path(t,"S:"+e[0])
			for j in n: A.position_track_insert_key(t,j*C.dur/(n-1),e[1][j])
		A.optimize(.0008,.0008);lib.add_animation(c,A)
	ResourceSaver.save(lib,"res://res/anim.res",ResourceSaver.FLAG_COMPRESS)
	var o={"bones":H.bones,"par":H.par,"rest":H.rest,"top":H.top,"fp":{},"spd":{},"dur":{}}
	for c in H.clips: o.spd[c]=H.clips[c].spd;o.dur[c]=H.clips[c].dur
	for k in H.fp: o.fp[k.replace("-","m")]={"dir":H.fp[k].dir,"pn":H.fp[k].pn,"elbow":H.fp[k].elbow}
	var w=FileAccess.open("res://res/soldier.json",FileAccess.WRITE);w.store_string(JSON.stringify(o));w.close();print("ok ",lib.get_animation_list().size());quit()
