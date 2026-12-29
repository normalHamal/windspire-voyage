## Passive scenery regression. Keeps gameplay, old saves and authored cells intact.
extends SceneTree
const Atlas=preload("res://core/atlas.gd")
const B=preload("res://core/book.gd")
const J=preload("res://core/journey.gd")
const Garden=preload("res://world/garden.gd")
const Border=preload("res://herbal/border.gd")
const Lanes=preload("res://fair/lanes.gd")
var count:=0
var faults:=0
func check(value:bool,caption:String):
 count+=1
 if not value:
  faults+=1
  printerr("FAIL ",caption)
func state(s):
 var d=s.serialize()
 d.erase("when")
 return d
func signature(land):
 return hash([land.islands,land.props,land.zones,land.walls,land.barrier,land.markers,land.hazards,land.boxes,land.enemies,land.townsfolk,land.plans])
func _initialize():run.call_deferred()
func tally(b):
 var n=0
 for row in b.rows:
  n+=row.layers[0].multimesh.visible_instance_count
 return n
func phases(b):
 var m=231.861
 b.pose(m)
 var value=b.leaf.get_shader_parameter("cycle")
 for _i in 4:b.pose(m)
 check(is_equal_approx(value,b.leaf.get_shader_parameter("cycle")),"phase per world, not per view")
 b.pose(m+8.)
 check(is_equal_approx(value,b.leaf.get_shader_parameter("cycle")),"closed 8-second wind")
func shield(b,key:String,ty:String,z:int,turn:int=0,x:int=-2):
 var d={"type":ty,"k":key,"x":x,"z":z,"rot":turn}
 var parts=[d]
 b.reserve(parts)
 var visible=tally(b)
 check(visible<b.capacity,ty+" masked")
 b.reserve(parts)
 check(visible==tally(b),ty+" stable")
 b.reserve([])
 check(tally(b)==b.capacity,ty+" recovered")
func proof(level:int,seats:int):
 var game=J.new(seats)
 var shape=signature(game.land)
 var save=state(game)
 var b=Border.new()
 root.add_child(b)
 b.setup(game.land,level,seats)
 b.reserve(game.land.plans.parts)
 var seats_low=seats>2 or level==0
 check(b.get_child_count()==b.rows.size()*2,"two distance levels")
 check(b.find_children("*","CollisionObject3D",true,false).is_empty(),"collision free")
 check(b.get_child_count()<=30,"batch cap")
 check(not b.is_processing(),"no per-view clock")
 check(b.rows.size()==15 and b.capacity in range(32,88),"route")
 check(tally(b)==b.capacity,"initial draw")
 phases(b)
 var labels={}
 var total=0
 var remote=0
 for row in b.rows:
  labels[row.kind]=true
  for layer in row.layers:
   var mm=layer.multimesh
   check(mm.mesh.get_surface_count()==1,"surface")
   check(layer.material_override==b.leaf,"one material")
   check(layer.custom_aabb==row.bounds,"shared culling")
   check(layer.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no extra atlas")
   check(mm.instance_count==row.stems.size(),"bed count")
   var n=mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
   if layer.visibility_range_begin==.0:total+=n*mm.instance_count
   else:remote+=n*mm.instance_count
   for j in mm.instance_count:
    var tr=row.stems[j].pose
    check(row.bounds.encloses(tr*mm.mesh.get_aabb()),"cull bounds")
    var p=Vector2(tr.origin.x,tr.origin.z)
    var h=game.land.base_height(p)
    check(h>=0. and tr.origin.y>=h-.003 and tr.origin.y<=h+.041,"foot")
    check(not game.land.blocked(p,h,.16),"supported")
    check(tr.basis.determinant()>.05,"positive frame")
  if row.layers.size()>1:
   check(is_equal_approx(row.layers[0].visibility_range_end,row.layers[1].visibility_range_begin),"uninterrupted switch")
 check(labels.size()==7,"all regions")
 if seats_low:
  var budget=load(get_script().resource_path.get_base_dir()+"/budget.gd")
  var estimate=budget.outline(b)
  check(remote<=23500,"simplified assembly budget")
  check(estimate.peak<=23500,"worst visible geometry per viewport")
  check(estimate.draws<=8,"worst draws per viewport")
  check(b.capacity==48,"limited population")
 else:
  check(b.capacity==76,"full population")
 for v in [["wood","floor"],["chest","object"],["belfry","object"],["gatehouse","object"],["lancet","object"],["axe","object"],["arch","object"],["ling","guest"]]:
  shield(b,v[0],v[1],26,1)
 var stress=[]
 for i in range(320):stress.append({"k":"wood","x":2*(i%20-10),"z":2*(floori(i/20.)+5),"type":"floor","rot":0})
 var now=Time.get_ticks_usec()
 for j in range(4):b.reserve(stress)
 var elapsed=float(Time.get_ticks_usec()-now)*.00025
 check(tally(b)<b.capacity,"large plan")
 b.reserve([])
 check(tally(b)==b.capacity,"erase all")
 check(signature(game.land)==shape,"atlas read-only")
 check(state(game)==save,"save bytes")
 var restored=J.new(seats,{},game.serialize())
 var base=signature(restored.land)
 var next=Border.new()
 root.add_child(next)
 next.setup(restored.land,level,seats)
 next.reserve(restored.land.plans.parts)
 check(next.leaf!=b.leaf,"separate worlds")
 check(next.capacity==b.capacity,"after load")
 check(signature(restored.land)==base,"restored footprint")
 check(next.rows[0].stems==b.rows[0].stems,"saved transforms")
 check(next.rows[0].layers[0].multimesh.mesh==b.rows[0].layers[0].multimesh.mesh,"shared data")
 next.free()
 print("quality ",level," seats ",seats," stems ",b.capacity," draw nodes ",b.get_child_count()," sum of all near models ",total," distant ",remote," max cells ",snappedf(elapsed,.01)," ms")
 b.free()
func run():
 for seats in range(1,5):
  for grade in range(3):proof(grade,seats)
 for d in [Atlas.blank(true),Lanes.make()]:
  var game=J.new(4,d)
  var sig=state(game)
  var no=Border.new()
  root.add_child(no)
  no.setup(game.land,2,4)
  no.reserve(d.parts)
  no.pose(2.)
  check(no.leaf==null and no.get_child_count()==0,"skip blueprint")
  check(sig==state(game),"custom save")
  no.free()
 print("Herbarium route ",count," checks and ",faults," faults")
 quit(faults)


