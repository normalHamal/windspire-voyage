extends SceneTree
func _initialize():
 for id in ["assets/CD","residents/ling","residents/lu"]:
  var fig=load("res://"+id+".glb").instantiate()
  for obj in fig.find_children("*","MeshInstance3D",true,false):
   var skin=obj.skin
   if not skin:continue
   var mesh=obj.mesh
   print(obj.name," parent ",obj.get_parent().name," transform ",obj.transform," mesh ",mesh.resource_name)
   var used={}
   for j in mesh.get_surface_count():
    var a=mesh.surface_get_arrays(j)
    var source=a[Mesh.ARRAY_BONES]
    var w=a[Mesh.ARRAY_WEIGHTS]
    var sample={}
    for k in source.size():
     if w[k]>0.00001:sample[source[k]]=true
    used.merge(sample)
    var tag=mesh.surface_get_material(j).resource_name
    print(tag," ",sample.size()," bones  ",skin.get_bind_name(sample.keys()[0]) if sample.size()==1 else "")
   print("Group ",obj.name," ",used.keys() if used.size()<4 else used.size())
  fig.free()
 quit()

