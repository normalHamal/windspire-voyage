extends SceneTree
func _initialize():
 for key in ["assets/CD","residents/ling","residents/lu"]:
  var fig=load("res://"+key+".glb").instantiate()
  var rig=fig.find_children("*","Skeleton3D",true,false)[0]
  var prev
  for obj in fig.find_children("*","MeshInstance3D",true,false):
   var mesh=obj.mesh
   var skin=obj.skin
   print(key," ",obj.name," ",mesh.get_surface_count()," surfaces  binds ",skin.get_bind_count() if skin else 0," same skin ",prev==skin," transform ",obj.transform.origin)
   for j in mesh.get_surface_count():
    var data=mesh.surface_get_arrays(j)
    var m=mesh.surface_get_material(j)
    var tokens=[]
    for k in Mesh.ARRAY_MAX:
     if data[k]!=null:tokens.append(str(k)+"="+str(data[k].size()))
    print(" - ",m.resource_name," ",tokens," mtl ",[m.metallic,m.roughness,m.metallic_specular,m.cull_mode,m.transparency,m.albedo_texture!=null,m.normal_texture!=null,m.roughness_texture!=null,m.metallic_texture!=null,m.emission_enabled,m.vertex_color_use_as_albedo])
   if skin and prev!=skin:
    for j in [0,1,2,skin.get_bind_count()-1]:
     print(j," ",skin.get_bind_bone(j)," ",skin.get_bind_name(j)," ",skin.get_bind_pose(j).origin)
   prev=skin
  fig.free()
 quit()

