## Compare the pristine Sanctuary to a planted one, including its simulation
## plan, RNG stream, actor equipment and static draw signatures. No disk saves.
extends SceneTree
const Garden=preload("res://world/garden.gd")
const Atlas=preload("res://core/atlas.gd")
const J=preload("res://core/journey.gd")
const A=preload("res://world/brush.gd")
const Lanes=preload("res://fair/lanes.gd")
var faults:=0
var checks:=0
func check(value:bool,label):
 checks+=1
 if not value:
  faults+=1
  printerr("FAIL ",label)
func original():
 var old:=GDScript.new()
 var clean=FileAccess.get_file_as_string("res://world/garden.gd").split("\n")
 var text=PackedStringArray()
 var skip=0
 for row in clean:
  if row.begins_with("const Wild=") or row=="var wild:Wild" or row.contains("if wild!=null:"):continue
  if row=="\twoods.build()":skip=5
  elif skip>1:
   skip-=1
   continue
  text.append(row)
 old.source_code="\n".join(text)
 check(old.reload()==OK,"legacy compile")
 return old
func manifest(g,game):
 var meshes=[]
 var mms=[]
 var light=[]
 for ob in g.find_children("*","Node3D",true,false):
  if ob is Node3D and ob.get_parent().name=="WildHerbs":continue
  if ob is MeshInstance3D and ob.mesh!=null:
   var m=ob.mesh
   meshes.append([ob.global_transform,m.get_surface_count(),ob.get_aabb(),ob.layers,ob.cast_shadow])
  elif ob is MultiMeshInstance3D and ob.multimesh!=null:
   var group=ob.multimesh
   mms.append([ob.global_transform,group.instance_count,group.visible_instance_count,group.mesh.get_aabb(),ob.layers,ob.cast_shadow])
  elif ob is Light3D:
   light.append([ob.global_transform,ob.light_color,ob.light_energy])
 var rep=game.serialize()
 rep.erase("when")
 return {
  "rng":g.rng.state,"small":g.woods.rng.state,"grove":g.woods.grove.random.state,
  "meshes":[meshes.size(),hash(meshes)],"batches":[mms.size(),hash(mms)],
  "lamps":[light.size(),hash(light)],"world":hash([game.land.props,game.land.spans,game.land.zones,game.land.barrier,game.land.walls,game.land.islands]),
  "save":hash(rep)}
func bake(factory,level,seats,plan):
 var art=A.new()
 var sim=J.new(seats,plan)
 var stage=factory.new()
 root.add_child(stage)
 stage.build(art,sim,level)
 for q in [1.34,2.684,8.]:stage.tick(q,.018)
 var snapshot=manifest(stage,sim)
 if factory==Garden:
  if not sim.land.custom:
   check(stage.wild!=null,"story roots")
   var trial=plan.duplicate(true)
   trial.parts.append({"id":"b:61","k":"wood","type":"floor","rot":0,"x":-2,"z":26,"h":.0})
   stage.sync_mods(trial)
   check(stage.wild.rows[0].mask!=0,"old campaign tile clears growth")
   stage.sync_mods(plan)
   check(stage.wild.rows[0].mask==0,"old campaign tile removed")
  else:check(stage.wild==null,"no studio beds")
 stage.free()
 return snapshot
func _initialize():run.call_deferred()
func run():
 var legacy=original()
 for config in [[0,4,Atlas.blank()],[2,1,Atlas.blank()],[1,2,Lanes.make()]]:
  var old=bake(legacy,config[0],config[1],config[2])
  var live=bake(Garden,config[0],config[1],config[2])
  for k in old:check(old[k]==live[k],str(k," ",old[k]," vs ",live[k]))
  print(config[0]," quality, ",config[1]," seats, ",config[2].mode," ",live)
 print("Layout parity ",checks," checks and ",faults," faults")
 quit(faults)

