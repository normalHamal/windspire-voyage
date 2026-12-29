extends SceneTree
const SRC=preload("res://assets/CD.glb")
func _initialize():
 var figure=SRC.instantiate()
 for node in figure.find_children("*","MeshInstance3D",true,false):
  var mesh:ArrayMesh=node.mesh
  var baked=ImporterMesh.new()
  var totals={}
  for i in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(i)
   baked.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"surface_"+str(i))
   totals[i]=a[Mesh.ARRAY_INDEX].size()/3
  var transforms=[]
  if node.skin:for i in node.skin.get_bind_count():transforms.append(Transform3D.IDENTITY)
  baked.generate_lods(68.,75.,transforms)
  print(node.name)
  for i in baked.get_surface_count():
   var levels=[totals[i]]
   for j in baked.get_surface_lod_count(i):levels.append(baked.get_surface_lod_indices(i,j).size()/3)
   print(" ",mesh.surface_get_material(i).resource_name,": ",levels)
 figure.free()
 quit()

