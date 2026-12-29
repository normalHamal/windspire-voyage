## Authoring only. Imported geometry is never recomputed during play.
extends SceneTree

func _initialize():
 call_deferred("bake")

func bake():
 var output=ProjectSettings.globalize_path("res://../"+OS.get_environment("CANDIDATE")+"/deploy/hairpin/").simplify_path()
 DirAccess.make_dir_recursive_absolute(output)
 for cut in ["Guyan","Guyan_low"]:
  var packed:=load("res://"+cut+".glb") as PackedScene
  var actor:=packed.instantiate()
  var views:=actor.find_children("*","MeshInstance3D",true,false)
  if actor is MeshInstance3D:views.push_front(actor)
  assert(views.size()==1)
  var obj:=views[0] as MeshInstance3D
  var src:=obj.mesh as ArrayMesh
  assert("Hair and earstuds" in (obj.name+" "+src.resource_name))
  assert(obj.skin.get_bind_count()==91 and obj.skin.get_bind_name(46)==&"head")
  for i in range(4):assert(obj.skin.get_bind_name(65+i)==StringName("hair_0"+str(i+1)))
  var gear:=ArrayMesh.new()
  var keys:=PackedStringArray()
  var count=0
  for j in src.get_surface_count():
   var key:=src.surface_get_material(j).resource_name
   var a:=src.surface_get_arrays(j)
   for b in a[Mesh.ARRAY_BONES].size():
    if a[Mesh.ARRAY_WEIGHTS][b]>.0001:assert(a[Mesh.ARRAY_BONES][b] in [46,65,66,67,68])
   var c:=src.surface_get_array_index_len(j)
   count+=c
   # Preserve the source's own vertex layout. Do not keep any scene links.
   gear.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
   assert(gear.surface_get_array_index_len(j)==c)
   keys.append(key)
   print("MATERIAL ",key," ",c/3)
  assert(keys.has("Guyan | Fine silk")== (cut=="Guyan"))
  gear.resource_name=src.resource_name
  gear.set_meta("groom","Guyan")
  gear.set_meta("vellus",cut=="Guyan")
  gear.set_meta("materials",keys)
  gear.set_meta("triangles",int(count/3))
  gear.set_meta("bindings",PackedInt32Array([46,65,66,67,68]))
  var path:=String(output).path_join(cut+".res")
  assert(ResourceSaver.save(gear,path,ResourceSaver.FLAG_COMPRESS)==OK)
  assert(ResourceLoader.get_dependencies(path).is_empty())
  print("COMPILED ",cut," ",count/3," faces ",FileAccess.open(path,FileAccess.READ).get_length()," bytes")
  actor.free()
 quit(0)

