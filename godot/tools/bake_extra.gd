extends SceneTree
func _init():
	var f=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.READ);var hl=f.get_32();var bl=f.get_32();var H=JSON.parse_string(f.get_buffer(hl).get_string_from_utf8());var b=f.get_buffer(bl)
	var sm=ShaderMaterial.new();sm.shader=load("res://shaders/paint.gdshader")
	for k in H:
		var m=H[k];var a=[];a.resize(Mesh.ARRAY_MAX);a[Mesh.ARRAY_VERTEX]=b.slice(m.p[0],m.p[0]+m.p[1]).to_vector3_array();a[Mesh.ARRAY_NORMAL]=b.slice(m.n[0],m.n[0]+m.n[1]).to_vector3_array();a[Mesh.ARRAY_COLOR]=b.slice(m.c[0],m.c[0]+m.c[1]).to_color_array();a[Mesh.ARRAY_INDEX]=b.slice(m.i[0],m.i[0]+m.i[1]).to_int32_array()
		var M=ArrayMesh.new();M.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a);M.surface_set_material(0,sm);ResourceSaver.save(M,"res://res/%s.res"%k)
	quit()
