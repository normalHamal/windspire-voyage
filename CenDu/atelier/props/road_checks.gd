## Non-rendering market and street regression. Instantiate the actual Godot
## sector batches, then compare every placement to the simulation's fixtures.
extends SceneTree
const Field=preload("res://world/garden.gd")
const Goods=preload("res://artifacts/wares.gd")
const Art=preload("res://world/brush.gd")
const J=preload("res://core/journey.gd")
var checks:=0
var failures:=0
func _initialize():test.call_deferred()
func verify(ok:bool,note:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<18:print("FAIL ",note)
func test():
 var sim=J.new(4)
 var stage=Field.new()
 var brush=Art.new()
 root.add_child(stage)
 stage.build(brush,sim,0)
 var expected={}
 var meshes={}
 var names={}
 var sectors={}
 var instances=0
 var batches=0
 for key in Goods.STREET+["apothecary","scrivener"]:
  var item=Goods.craft(key)
  var part:MeshInstance3D=item.get_node("body")
  verify(part.transform==Transform3D.IDENTITY and item.transform==Transform3D.IDENTITY,key+" pivot")
  verify(part.mesh.get_surface_count()==1,key+" single opaque surface")
  verify(item.get_child_count()==1,key+" one mesh")
  verify(part.material_override==(Goods.postroad() if key in Goods.STREET else Goods.cloth()),key+" shared material")
  verify(part.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()>1000,key+" imported geometry")
  expected[key]=[]
  sectors[key]=[]
  names[part.mesh]=key
  meshes[key]=part.mesh
  item.free()
 for obj in sim.land.props:
  if not obj.k in expected:continue
  expected[obj.k].append(Art.transform(obj.pos,obj.angle,obj.size))
  if obj.k in Goods.STREET:
   var section=Vector2i(floor(obj.pos.x/20.),floor(obj.pos.z/20.))
   if not section in sectors[obj.k]:sectors[obj.k].append(section)
 print("Survey ",sectors)
 for obj in stage.group.get_children():
  if obj is MultiMeshInstance3D and names.has(obj.multimesh.mesh):
   var key=names[obj.multimesh.mesh]
   batches+=1
   verify(obj.material_override==Goods.postroad(),key+" sector material")
   verify(obj.multimesh.instance_count>0,key+" nonempty sector")
   for i in obj.multimesh.instance_count:
    var pose=obj.multimesh.get_instance_transform(i)
    var match_at=expected[key].find_custom(func(entry):return pose.is_equal_approx(entry))
    verify(match_at>=0,key+" placed at "+str(pose))
    if match_at>=0:expected[key].remove_at(match_at)
    instances+=1
  elif obj is Node3D and expected.has(String(obj.name)):
   var key=String(obj.name)
   if key in Goods.STREET:continue
   var face:MeshInstance3D=obj.get_node("body")
   verify(face.mesh==meshes[key],key+" imported mesh")
   verify(face.material_override==Goods.cloth(),key+" booth material")
   verify(face.visibility_range_end==33.,key+" retained visibility")
   var match_at=expected[key].find_custom(func(entry):return obj.transform.is_equal_approx(entry))
   verify(match_at>=0,key+" shop transformation")
   if match_at>=0:expected[key].remove_at(match_at)
 var required=0
 for k in Goods.STREET:required+=sectors[k].size()
 # Sibling names are auto-renamed for the repeat scrivener.
 for obj in stage.group.get_children():
  if obj is Node3D and not expected.has(String(obj.name)) and obj.has_node("body"):
   var face=obj.get_node("body")
   if face is MeshInstance3D and face.mesh==meshes["scrivener"]:
    var idx=expected["scrivener"].find_custom(func(entry):return obj.transform.is_equal_approx(entry))
    verify(idx>=0,"second registry")
    if idx>=0:expected["scrivener"].remove_at(idx)
 for k in expected:verify(expected[k].size()==0,k+" present "+str(expected[k].size()))
 verify(required==batches,"unchanged sector count")
 # The same transforms and materials must work as individual authorable items.
 for key in Goods.STREET:
  for j in 4:
   var at=Vector3(.81*j,.53,3.7+j)
   var angle=j*PI*.5
   var scene=stage._prop(stage.mods,key,at,angle,.937,false)
   var face:MeshInstance3D=scene.get_node("body")
   verify(scene.transform.is_equal_approx(Art.transform(at,angle,.937)),key+" authored pivot")
   verify(face.mesh==meshes[key] and face.material_override==Goods.postroad(),key+" authored appearance")
   scene.free()
 # Absolute time must be stable on redraw, even with four active seats.
 for t in [.0,13.74,13.74,13.74,12.01,.0,2.71]:
  stage.tick(t,1./60.)
  verify(is_equal_approx(Goods.postroad().get_shader_parameter("clock"),t),"pennant absolute time")
  verify(is_equal_approx(Goods.cloth().get_shader_parameter("clock"),t),"awning absolute time")
 for k in ["wood_diff","wood_nor_gl","wood_arm","salt_diff","salt_nor_gl","salt_arm"]:
  var tex=Goods.fleet().get_shader_parameter(k)
  verify(tex!=null and tex==Goods.postroad().get_shader_parameter(k) and tex==Goods.cloth().get_shader_parameter(k),k+" shared texture")
 print("Road tests ",checks," checks, ",failures," failures. ",instances," standard placements, ",batches," batches.")
 stage.free()
 quit(1 if failures else 0)
