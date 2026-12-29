extends SceneTree
func _init():
 var args:=OS.get_cmdline_user_args()
 var f:=FileAccess.open(args[0],FileAccess.READ)
 var n:=f.get_32()
 var m:=f.get_32()
 var a:=[]
 a.resize(Mesh.ARRAY_MAX)
 a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
 a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
 a[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
 a[Mesh.ARRAY_INDEX]=f.get_buffer(m*4).to_int32_array()
 var mesh:=ArrayMesh.new()
 mesh.resource_name="CenDu | Temple silk"
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var paint:=StandardMaterial3D.new()
 paint.resource_name="CenDu | Temple silk"
 paint.cull_mode=BaseMaterial3D.CULL_DISABLED
 paint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 paint.vertex_color_use_as_albedo=true
 paint.vertex_color_is_srgb=false
 paint.metallic_specular=.129
 paint.roughness=.756
 paint.render_priority=2
 mesh.surface_set_material(0,paint)
 assert(ResourceSaver.save(mesh,args[1],ResourceSaver.FLAG_COMPRESS)==OK)
 print("FILIGREE_BAKED ",n," ",m/3)
 quit()
