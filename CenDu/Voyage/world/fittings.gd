## A skinned prop with one unvarying joint is a rigid body. Its transform is
## exactly pose * inverse_bind. Publishing that transform once for all the
## materials avoids a separate deformation pass per surface on GLES.
extends RefCounted
static var cache:Dictionary={}
var rig:Skeleton3D
var tracks:Dictionary={}
var jewellery:MeshInstance3D

static func single_joint(data:Array)->int:
 var ids=data[Mesh.ARRAY_BONES]
 var weights=data[Mesh.ARRAY_WEIGHTS]
 if ids==null or weights==null:return -1
 var joint:=-1
 for k in ids.size():
  if weights[k]<=.000001:continue
  if joint<0:joint=ids[k]
  elif ids[k]!=joint:return -1
 return joint

static func partition(source:ArrayMesh,target:int)->Dictionary:
 if cache.has(source):return cache[source]
 var solid:=ArrayMesh.new()
 var moving:=ArrayMesh.new()
 moving.resource_name=source.resource_name
 solid.resource_name=source.resource_name
 for j in source.get_surface_count():
  var data=source.surface_get_arrays(j)
  var rigid:=single_joint(data)==target
  var mesh:=solid if rigid else moving
  if rigid:
   data[Mesh.ARRAY_BONES]=null
   data[Mesh.ARRAY_WEIGHTS]=null
  mesh.add_surface_from_arrays(source.surface_get_primitive_type(j),data)
  mesh.surface_set_material(mesh.get_surface_count()-1,source.surface_get_material(j))
 cache[source]={"solid":solid,"moving":moving}
 return cache[source]

func bind(model:Node3D):
 for node in model.find_children("*","MeshInstance3D",true,false):
  var obj:=node as MeshInstance3D
  if not obj.skin or not obj.get_parent() is Skeleton3D:continue
  if obj.transform!=Transform3D.IDENTITY or not obj.mesh is ArrayMesh:continue
  var label:=String(obj.name)
  var style:=""
  if "Hair and" in label:style="head"
  elif "Sleet" in label:style="scabbard" if "Scabbard" in label else "sword_r"
  else:continue
  rig=obj.get_parent()
  var slot:=rig.find_bone(style)
  if slot<0:continue
  var map:=obj.skin
  var idx:=-1
  for j in map.get_bind_count():
   if String(map.get_bind_name(j))==style or map.get_bind_bone(j)==slot:
    idx=j
    break
  if idx<0:continue
  var data:=partition(obj.mesh,idx)
  if data.solid.get_surface_count()==0:continue
  var target:=obj
  if style=="head":
   if not jewellery:
    jewellery=MeshInstance3D.new()
    jewellery.name="Crest fittings"
    jewellery.layers=obj.layers
    jewellery.cast_shadow=obj.cast_shadow
    jewellery.set_meta("prepared",true)
    rig.add_child(jewellery)
   target=jewellery
   obj.mesh=data.moving
  elif data.moving.get_surface_count()>0:
   # Future meshes may acquire flexible ornaments. Keep native weights then.
   continue
  target.skeleton=NodePath()
  target.skin=null
  target.mesh=data.solid
  tracks[target]=[slot,map.get_bind_pose(idx)]
 apply()
func apply():
 for obj in tracks:
  var q:Array=tracks[obj]
  obj.transform=rig.get_bone_global_pose(q[0])*q[1]

