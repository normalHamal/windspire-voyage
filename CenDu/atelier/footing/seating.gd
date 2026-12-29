## Compare the same set of in-memory Journeys before and after mounting the
## lower fortress. Does not initialize the user's profiles, audio or controls.
extends SceneTree
const Journey=preload("res://core/journey.gd")
const Art=preload("res://world/brush.gd")
const Garden=preload("res://world/garden.gd")
const A=Journey.Atlas
const B=Journey.B
const STEP=1./60.

class Stage extends Garden:
 var sequence=[]
 var floors:Dictionary={}
 func _tile(key:String,p:Vector3,half:Vector2,rad:float,y:float):
  super(key,p,half,rad,y)
  if y!=.0:return
  var sample:Art.Batch=rough[key]
  sequence.append([key,p,rng.state])
  floors[key]=[sample.verts,sample.normals,sample.uvs,sample.colors,sample.indices]

var capture=false
var failures=0
var checks=0
var catalog={}
var header=""
var path=""
var peak=.0

func _initialize():start.call_deferred()
func verify(ok:bool,note:String):
 checks+=1
 if not ok:
  failures+=1
  if failures<11:print("FAIL ",header,note)
func save_sample(key:String,value):
 key=header+key
 if capture:catalog[key]=value
 else:
  verify(catalog.has(key) and catalog[key]==value,"difference "+key)
func load_state(tag:String):
 path=tag
 if not capture:
  var file=FileAccess.open(path,FileAccess.READ)
  catalog=file.get_var()
  file.close()
func close():
 if capture:
  var file=FileAccess.open(path,FileAccess.WRITE)
  file.store_var(catalog)
  file.close()
 print("NATIVE ",catalog.size()," entries, ",checks," checks, ",failures," failures, arm head max ",peak)
 quit(1 if failures else 0)
func start():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or args[0] not in ["capture","compare"]:
  quit(2)
  return
 capture=(args[0]=="capture")
 load_state(args[1])
 traversals()
 for pair in [[2,1],[1,4],[0,3],[2,4]]:
  run_case(pair[0],pair[1])
 run_case(1,2,true)
 close()

func traversals():
 var game=Journey.new(1)
 var map=game.land
 for key in ["islands","spans","ground_index","props","boxes","markers","walls","barrier","landmarks","wall_index",
  "fixtures","hazards","machines","zones","castles","cover_index","overheads","enemies","townsfolk"]:
  save_sample(key,map.get(key))
 var count=0
 for i in range(73):
  var row=[]
  for j in range(87):
   var pos=Vector2(21.+i*.75,-24.+j*.75)
   var y=map.height(pos)
   var node=B.v3(pos,y+1.447)
   var values=[y,map.region(pos),map.material(pos),map.passable(pos,y,.33,true),map.passable(pos,y,.33),map.blocked(pos,y,.33)]
   for k in 4:
    var arm=Vector3(2.898,(k-1)*1.317,1.137).rotated(Vector3.UP,1.571*k)
    values.append(map.camera_fraction(node,node+arm))
   row.append(values)
   count+=1
  save_sample("traversal_"+str(i),row)
 print("SURVEY ",count," floor sites ",count*4," camera vectors")

func run_case(q:int,seats:int,custom:=false):
 header="S%d-Q%d-%s/"%[seats,q,"studio" if custom else "map"]
 var art=Art.new()
 var sim=Journey.new(seats,A.blank(custom))
 var scene=Stage.new()
 root.add_child(scene)
 var before=Time.get_ticks_usec()
 scene.build(art,sim,q)
 var elapsed=(Time.get_ticks_usec()-before)*.001
 var mounted=scene.group.get_node_or_null("Undercroft")
 verify((mounted!=null)==(not capture and not custom),"custom and adventure allocation")
 save_sample("island streams",scene.sequence)
 save_sample("all floor buffers",scene.floors)
 save_sample("rng",[scene.rng.state,art.rng.state,scene.woods.rng.state,scene.woods.grove.random.state])
 if not custom:
  save_sample("fortress rng",scene.fortress.rng.state)
  save_sample("borough rng",scene.boroughs.lang.state)
  save_sample("lift mesh",scene.fortress.cage.mesh.surface_get_arrays(0))
  var esc=scene.group.get_node("Escarpments")
  var shells=esc.find_children("*","MeshInstance3D",true,false)
  verify(esc.get_child_count()==6,"original six main islands")
  save_sample("esc mesh count",shells.size())
  for n in shells:
   save_sample("main island "+String(esc.get_path_to(n)),n.mesh.surface_get_arrays(0))
  var original=sim.serialize()
  original.erase("when")
  save_sample("save fields",original)
  traverse_lift(sim,scene)
 else:
  verify(not scene.fortress and not scene.boroughs,"blank scene")
 print(header," built ",snappedf(elapsed,.1)," ms, islands ",scene.sequence.size())
 scene.free()

func traverse_lift(game,scene):
 var map=game.land
 var gears=game.gears
 var rider=game.players[0]
 var place=map.landmarks
 var car=scene.fortress.cage
 rider.pos=place.cage.pos
 rider.grounded=true
 gears.use(game,rider,place.counter)
 verify(gears.solved.has("counter"),"counter unlocked")
 gears.use(game,rider,place.cage)
 for j in range(360):
  if j==180:gears.use(game,rider,place.cage)
  if j==212:gears.use(game,rider,place.clutch)
  if j==277:
   game.fallen.marshal=true
   gears.use(game,rider,place.diverter)
  gears.tick(game,STEP)
  scene.tick(gears.time,STEP)
  var state=[rider.pos,car.global_transform,place.cage.pos,gears.lift_goal,gears.brake,
   scene.fortress.rock.transform,scene.fortress.rock.visible,scene.fortress.crest.visible]
  verify(absf(car.global_position.y-map.lift.h)<.00001,"platform height")
  verify(absf(car.global_position.y-rider.pos.y)<.00004,"rider elevation")
  for pair in scene.fortress.wheels:state.append(pair[0].global_transform)
  for d in map.hazards:
   if not d.has("room"):continue
   var trap=scene.traps[d.id]
   var head=trap.obj.to_global(Vector3.DOWN*4.15)
   var delta=head.distance_to(gears.head(d))
   peak=maxf(peak,delta)
   verify(delta<.000021,"arm trajectory")
   state.append([head,trap.obj.global_transform,trap.shade.position,trap.warn.scale])
  save_sample("hoist"+str(j),state)
  if j in [84,179,226,359]:
   var save=game.serialize()
   save.erase("when")
   save_sample("restore"+str(j),save)
   var retry=Journey.new(game.limit,{},save)
   verify(retry.land.lift.h==map.lift.h,"recover in-flight height")
   verify(retry.gears.lift_goal==gears.lift_goal,"recover destination")
   verify(retry.gears.solved==gears.solved,"recover mechanism state")
  if j==179:verify(absf(map.lift.h-1.4)<.0001,"arrive quarry")
 verify(absf(map.lift.h-10.2)<.0001,"arrive upper chapel")
 for key in ["rope","sewer_gate"]:
  gears.use(game,rider,place[key])
  verify(map.height(rider.xy())>1.,"two corridor escapes")
  save_sample("chain"+key,[rider.pos,rider.last_safe])

