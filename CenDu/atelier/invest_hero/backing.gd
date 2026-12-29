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
 a[Mesh.ARRAY_TANGENT]=f.get_buffer(n*16).to_float32_array()
 a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
 a[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
 a[Mesh.ARRAY_BONES]=f.get_buffer(n*16).to_int32_array()
 a[Mesh.ARRAY_WEIGHTS]=f.get_buffer(n*16).to_float32_array()
 var tri:=f.get_buffer(m*4).to_int32_array()
 for j in range(0,m,3):
  var store:=tri[j+1]
  tri[j+1]=tri[j+2]
  tri[j+2]=store
 a[Mesh.ARRAY_INDEX]=tri
 var mesh:=ArrayMesh.new()
 mesh.resource_name="CenDu | Backing"
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 assert(ResourceSaver.save(mesh,args[1],ResourceSaver.FLAG_COMPRESS)==OK)
 print("PADS_BAKED ",n," ",m/3)
 quit()
