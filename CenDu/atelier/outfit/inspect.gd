extends SceneTree
func _initialize():
 var pref=load("res://outfit/Livery.glb")
 var model=pref.instantiate()
 root.add_child(model)
 for node in model.find_children("*","MeshInstance3D",true,false):
  var arr=node.mesh.surface_get_arrays(0)
  var m=node.mesh.surface_get_material(0)
  print("LQA Part ",node.name," ",node.mesh.resource_name," ",node.mesh.get_surface_count()," ",node.skin," ",m.resource_name," ",arr[Mesh.ARRAY_VERTEX].size())
  if node.skin:
   var joints=[]
   for j in node.skin.get_bind_count():joints.append(str(node.skin.get_bind_name(j))+" "+str(node.skin.get_bind_bone(j)))
   print("LQA Bind ",joints)
  var tags=[]
  for j in arr.size():
   if arr[j]!=null:tags.append([j,arr[j].size()])
  print("LQA Arrays ",tags)
  print("LQA Surface ",m.albedo_texture," ",m.roughness_texture," ",m.metallic_texture," ",m.normal_texture," ",m.emission_texture)
 quit()

