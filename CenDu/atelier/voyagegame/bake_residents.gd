## Rebuild this lightweight level when the new resident exports land. Original
## materials, bones, UVs, colours and animations remain the source of truth.
extends "bake_lod.gd"
const Locals=preload("res://world/locals.gd")

func quota(key:String)->float:
 if key.begins_with("Complexion"):return .163
 if key.begins_with("Iris"):return .062
 if key.begins_with("Hair"):return .264
 if key.ends_with("Cloth"):return .379
 if key.ends_with("Metal"):return .307
 if key.ends_with("Leather"):return .293
 return .213

func _initialize():
 var count=0
 var totals=[0,0]
 var residents=Locals.TRAITS.keys()
 var tags=OS.get_cmdline_user_args()
 for k in residents:
  if not tags.is_empty() and k not in tags:continue
  var path="res://residents/"+k+".glb"
  if not ResourceLoader.exists(path):continue
  var actor=load(path).instantiate()
  var bodies=actor.find_children("*","MeshInstance3D",true,false)
  if bodies.size()!=1:
   actor.free()
   push_warning("Unexpected mesh count at "+k)
   continue
  var node=bodies[0]
  var mesh:ArrayMesh=node.mesh
  var info=[]
  var baked:=ImporterMesh.new()
  var original=0
  var amount=0
  var transforms=[]
  for i in mesh.get_surface_count():
   var data=mesh.surface_get_arrays(i)
   baked.add_surface(Mesh.PRIMITIVE_TRIANGLES,data,[],{},null,"part_"+str(i))
   info.append(mesh.surface_get_array_index_len(i))
   original+=mesh.surface_get_array_index_len(i)/3
  for i in node.skin.get_bind_count():transforms.append(Transform3D.IDENTITY)
  baked.generate_lods(67.,74.,transforms)
  var small:=ArrayMesh.new()
  small.resource_name=mesh.resource_name
  for i in baked.get_surface_count():
   var a=baked.get_surface_arrays(i)
   var chosen=a[Mesh.ARRAY_INDEX]
   var target_count=chosen.size()*quota(mesh.surface_get_material(i).resource_name)
   for j in baked.get_surface_lod_count(i):
    var candidate=baked.get_surface_lod_indices(i,j)
    if candidate.size()<69:break
    if absf(log(candidate.size()/target_count))<absf(log(chosen.size()/target_count)):chosen=candidate
   var data=pack(a,chosen)
   small.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
   amount+=data[Mesh.ARRAY_INDEX].size()/3
  small.set_meta("source_counts",info)
  small.set_meta("signature",String(node.name))
  var out=DEST+"local_"+k+".res"
  var code=ResourceSaver.save(small,out,ResourceSaver.FLAG_COMPRESS)
  assert(code==OK,"Could not save "+out)
  print("LOD ",k,"  ",original," -> ",amount)
  totals[0]+=original
  totals[1]+=amount
  count+=1
  actor.free()
 print("RESIDENTS ",count," levels, ",totals)
 quit(0 if count==(residents.size() if tags.is_empty() else tags.size()) else 1)
