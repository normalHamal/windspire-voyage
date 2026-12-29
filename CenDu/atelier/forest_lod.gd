extends SceneTree
## Regenerate compact static meshes from the imported, authored originals.
## Run with the Godot editor binary using --headless --path Lab --script.
## Index reduction uses the same ImporterMesh simplifier as the Voyage LOD tool.
const Grove=preload("res://nature/grove.gd")
const DEST="res://nature/lod/"
const SOURCES=[Grove.STUMPS,Grove.STONES,Grove.FERNS,Grove.STEMS]
const CHANNELS=[Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_COLOR]
func ratio(label):
 if "rock" in label:return .081
 if "stump" in label:return .047
 if "fern" in label:return .373
 if "_wood" in label:return .322
 return 1.
func compact(src,order:PackedInt32Array):
 var count=src[Mesh.ARRAY_VERTEX].size()
 var used=PackedInt32Array()
 used.resize(count);used.fill(-1)
 var original=PackedInt32Array()
 var ids=order.duplicate()
 for i in ids.size():
  var id=ids[i]
  if used[id]<0:
   used[id]=original.size()
   original.append(id)
  ids[i]=used[id]
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 for kind in CHANNELS:
  if src[kind]==null:continue
  var array=src[kind]
  var span=int(array.size()/count)
  assert(span==1 or span==4)
  var packed=array.slice(0,original.size()*span)
  for i in original.size():
   var before=original[i]*span
   var after=i*span
   for j in span:packed[after+j]=array[before+j]
  data[kind]=packed
 data[Mesh.ARRAY_INDEX]=ids
 return data
func reduce(mesh,label,desired):
 var baker=ImporterMesh.new()
 for i in mesh.get_surface_count():
  baker.add_surface(Mesh.PRIMITIVE_TRIANGLES,mesh.surface_get_arrays(i))
 baker.generate_lods(69.,78.,[])
 var result=ArrayMesh.new()
 var source_faces=0
 var final_faces=0
 for i in baker.get_surface_count():
  var src=baker.get_surface_arrays(i)
  var chosen=src[Mesh.ARRAY_INDEX]
  var size0=chosen.size()
  source_faces+=size0/3
  for j in baker.get_surface_lod_count(i):
   var ids=baker.get_surface_lod_indices(i,j)
   if ids.size()<132:break
   if absf(log(float(ids.size())/size0/desired))<absf(log(float(chosen.size())/size0/desired)):chosen=ids
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,compact(src,chosen))
  final_faces+=chosen.size()/3
 print("Forest LOD ",label," ",source_faces," => ",final_faces)
 var err=ResourceSaver.save(result,DEST+label+".res",ResourceSaver.FLAG_COMPRESS)
 assert(err==OK)
func _initialize():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
 for path in SOURCES:
  var scene=load(path).instantiate()
  var nodes=scene.find_children("*","MeshInstance3D",true,false)
  if scene is MeshInstance3D:nodes.append(scene)
  for node in nodes:
   var label=String(node.name)
   var r=ratio(label)
   if r<1.:reduce(node.mesh,label,r)
  scene.free()
 quit()

