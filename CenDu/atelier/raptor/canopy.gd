## Geometry survey in a separate project. Never runs in the shipping build.
extends SceneTree
const Art=preload("res://world/brush.gd")
const Journey=preload("res://core/journey.gd")
const Garden=preload("res://world/garden.gd")
class Surveyed extends "res://world/range.gd":
 var anchors=[]
 func _birds():
  for j in 13:
   anchors.append([r(0.,TAU),r(12.,28.),r(9.,16.),r(-34.,9.)])
var sky=Surveyed.new()
var game=Journey.new()
var art=Art.new()
var stage=Garden.new()
var pool={}
var blocks=[]
var stream:FileAccess
const BOX=AABB(Vector3(-49.,1.6,-72.),Vector3(91.,38.4,129.))

func _initialize():
 survey.call_deferred()
func prepare(mesh:Mesh)->Array:
 if pool.has(mesh.get_instance_id()):return pool[mesh.get_instance_id()]
 var group=[]
 for i in mesh.get_surface_count():
  if mesh is ArrayMesh and mesh.surface_get_primitive_type(i)!=Mesh.PRIMITIVE_TRIANGLES:continue
  var arr=mesh.surface_get_arrays(i)
  if arr.is_empty():continue
  var points:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
  if points.is_empty():continue
  var idx:PackedInt32Array=[]
  if arr[Mesh.ARRAY_INDEX]!=null:idx=arr[Mesh.ARRAY_INDEX]
  if idx.is_empty():idx=range(points.size())
  var base=stream.get_position()
  stream.store_buffer(points.to_byte_array())
  stream.store_buffer(idx.to_byte_array())
  group.append([base,points.size(),idx.size()])
 pool[mesh.get_instance_id()]=group
 return group
func shape(node:Node3D,mesh:Mesh,world:Transform3D,idx:int):
 if not mesh or mesh is QuadMesh:return
 var bounds=world*mesh.get_aabb()
 if not BOX.intersects(bounds):return
 if bounds.size.length_squared()<.027:return
 var name=str(node.get_path())
 if idx>=0:name+="#"+str(idx)
 var tag=str(mesh.resource_name)
 if tag=="":tag=mesh.resource_path.get_file()
 var pieces=prepare(mesh)
 if pieces.is_empty():return
 var basis=world.basis
 var transform=[basis.x.x,basis.x.y,basis.x.z,basis.y.x,basis.y.y,basis.y.z,basis.z.x,basis.z.y,basis.z.z,world.origin.x,world.origin.y,world.origin.z]
 blocks.append([name,tag,pieces,transform])
func survey():
 var tag=OS.get_cmdline_user_args()[0]
 var base=ProjectSettings.globalize_path("res://../")+tag
 stream=FileAccess.open(base+".bin",FileAccess.WRITE)
 root.add_child(sky)
 root.add_child(stage)
 sky.name="Horizon"
 stage.name="Garden"
 sky.build(art,2)
 sky.concord("")
 sky.tick(0.)
 stage.build(art,game,2)
 stage.tick(0.,.016)
 print("Bird seeds ",sky.anchors)
 print("RNG end ",sky.rng.state)
 for node in root.find_children("*","GeometryInstance3D",true,false):
  if not node.is_visible_in_tree():continue
  if node is MeshInstance3D:
   shape(node,node.mesh,node.global_transform,-1)
  elif node is MultiMeshInstance3D:
   var mm:MultiMesh=node.multimesh
   if not mm or not mm.mesh:continue
   var size=mm.visible_instance_count
   if size<0:size=mm.instance_count
   for i in size:shape(node,mm.mesh,node.global_transform*mm.get_instance_transform(i),i)
 print("Geometry ",pool.size()," meshes ",blocks.size()," instances ",stream.get_position()," bytes.")
 stream.close()
 var file=FileAccess.open(base+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"geometry":blocks,"anchors":sky.anchors,"state":str(sky.rng.state)}))
 file.close()
 quit()

