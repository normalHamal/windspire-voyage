## Compile skinned levels for the reduced pixel budget of split-screen seats.
## Only index subsets generated with the original bind poses are retained.
## Run with a Godot editor binary after importing a new assets/CD.glb.
extends SceneTree
const ACTOR=preload("res://assets/CD.glb")
const DEST="res://assets/lod/"
func pack(source:Array,indices:PackedInt32Array)->Array:
 var count=source[Mesh.ARRAY_VERTEX].size()
 var used=PackedInt32Array()
 used.resize(count)
 used.fill(-1)
 var old=PackedInt32Array()
 var next=indices.duplicate()
 for j in indices.size():
  var id=indices[j]
  if used[id]<0:
   used[id]=old.size()
   old.append(id)
  next[j]=used[id]
 var out=[]
 out.resize(Mesh.ARRAY_MAX)
 for k in Mesh.ARRAY_INDEX:
  if source[k]==null:continue
  var original=source[k]
  var stride=int(original.size()/count)
  assert(stride>0 and count*stride==original.size())
  var result=original.slice(0,old.size()*stride)
  if stride==1:
   for j in old.size():result[j]=original[old[j]]
  else:
   for j in old.size():
    var origin=old[j]*stride
    var row=j*stride
    for q in stride:result[row+q]=original[origin+q]
  out[k]=result
 out[Mesh.ARRAY_INDEX]=next
 return out
func target(surface:String,part:String,level:int)->float:
 if "Skin" in part or "Face" in part:
  if surface.begins_with("Skin"):return .508 if level==1 else .252
  return .269 if level==1 else .135
 if "Hair" in part:
  if surface.begins_with("Hair"):return .505 if level==1 else .211
  return .258 if level==1 else .119
 if surface in ["CD | Leather","CD | Weave","CD | Steel"]:return .531 if level==1 else .361
 return .251 if level==1 else .116
func _initialize():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
 var figure=ACTOR.instantiate()
 var n=0
 var sum=[0,0,0]
 for node in figure.find_children("*","MeshInstance3D",true,false):
  var mesh:ArrayMesh=node.mesh
  if "Sleet" in node.name:continue
  var baked=ImporterMesh.new()
  var key=String(node.name).split("|")[-1].strip_edges().split(" ")[0].to_lower()
  var info=[]
  for i in mesh.get_surface_count():
   var a=mesh.surface_get_arrays(i)
   baked.add_surface(Mesh.PRIMITIVE_TRIANGLES,a,[],{},null,"part_"+str(i))
   info.append(mesh.surface_get_array_index_len(i))
   sum[0]+=mesh.surface_get_array_index_len(i)/3
  var transforms=[]
  if node.skin:for i in node.skin.get_bind_count():transforms.append(Transform3D.IDENTITY)
  baked.generate_lods(68.,75.,transforms)
  for level in [1,2]:
   var small=ArrayMesh.new()
   small.resource_name=mesh.resource_name
   var verts=0
   var tris=0
   for i in baked.get_surface_count():
    var a=baked.get_surface_arrays(i)
    var chosen=a[Mesh.ARRAY_INDEX]
    var orig=chosen.size()
    var desired=target(mesh.surface_get_material(i).resource_name,String(node.name),level)
    for j in baked.get_surface_lod_count(i):
     var candidate=baked.get_surface_lod_indices(i,j)
     if candidate.size()<108:break
     if absf(log(candidate.size()/float(orig)/desired))<absf(log(chosen.size()/float(orig)/desired)):chosen=candidate
    var data=pack(a,chosen)
    small.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
    verts+=data[Mesh.ARRAY_VERTEX].size()
    tris+=data[Mesh.ARRAY_INDEX].size()/3
   small.set_meta("source_counts",info)
   small.set_meta("signature",String(node.name))
   var path=DEST+key+"_"+str(level)+".res"
   var code=ResourceSaver.save(small,path,ResourceSaver.FLAG_COMPRESS)
   assert(code==OK,"Could not save "+path)
   sum[level]+=tris
   print(path," ",verts," vertices, ",tris," triangles.")
  n+=1
 figure.free()
 print("Voyage levels ",n," groups, triangles ",sum,". Blade, sheath and attachments are unchanged.")
 quit(0 if n>=3 else 1)

