## Collect only the playable side-fort. This script starts an isolated Journey
## in memory. It never opens the game's vault and never saves player progress.
extends SceneTree

const J = preload("res://core/journey.gd")
const A = preload("res://core/atlas.gd")
const Art = preload("res://world/brush.gd")
const Garden = preload("res://world/garden.gd")
const Fort = preload("res://world/citadel.gd")
const G = preload("res://core/clockwork.gd")
const Glass = preload("res://artifacts/clerestory.gd")
const DT = 1.0/60.
const LAST = 720
const ROOMS = ["bell","drain","pendulum","forge","climb","choir","lift"]

var out: String
var game := J.new()
var art := Art.new()
var stream: FileAccess
var terrain := Garden.new()
var cache := {}
var links := {}
var archive := {
 "fps":30, "sample_rate":60, "ticks":LAST, "rooms":ROOMS, "nodes":[], "banks":[], "tracks":{},
 "land":{}, "anchors":{}, "frames":[], "lanterns":[], "triggers":{}, "guide":{},
 "benchmarks":{}, "sources":["core/fort_plan.gd","core/clockwork.gd","core/atlas.gd",
  "world/garden.gd","world/citadel.gd","world/shore.gd","world/flywheel.gd","artifacts/clerestory.gd"]
}

# Retain per-room chunks before the renderer combines them into sectors.
# Calling the original build from the beginning also preserves its RNG order.
class Archive extends Fort:
 var blocks:=[]
 var instances:=[]
 var area:=""
 var kind:=""
 var item:=""
 var slot_owner:=-1
 func batch(p:Vector3)->Art.Batch:
  var b=Art.Batch.new()
  if p.x>20.:
   blocks.append([kind,p,b,item,area])
   slot_owner=blocks.size()-1
  return b
 func wall(d:Dictionary):
  slot_owner=-1
  kind=d.k
  super(d)
  slot_owner=-1
 func precast(k:String,p:Vector3,s:float,yaw:float):
  if p.x>20.:instances.append([k,p,s,yaw,slot_owner])
 func brazier(p:Vector3):
  kind="brazier"
  super(p)
 func fixture(d:Dictionary):
  kind=d.k
  item=d.id
  super(d)
  item=""
 func plate(d:Dictionary):
  kind="launcher"
  item=d.id
  super(d)
  item=""
 func bridge():
  kind="supports"; area="pendulum"
  super()
 func vaults():
  kind="vault"; area=""
  super()
 func furnace():
  kind="foundry"; area="forge"
  super()
 func lift():
  kind="shaft"; area="lift"
  super()
 func parapet():
  kind="inlay"; area="choir"
  super()
var fort:=Archive.new()
var levers:={}
var pressure:={}
var crystals:={}
var pendulums:={}
var pendulum_records:={}
var lids:={}
var wheels:=[]
var bells:=[]
var rock_id:=-1
var lift_id:=-1

func _initialize():
 out=OS.get_cmdline_user_args()[0]
 call_deferred("run")

static func v(q:Vector3)->Array:
 return [q.x,q.y,q.z]
static func yaw(a:float,s:=1.)->Basis:
 return Basis(Vector3.UP,a).scaled(Vector3.ONE*s)
static func matrix(t:Transform3D)->Array:
 return v(t.basis.x)+v(t.basis.y)+v(t.basis.z)+v(t.origin)
static func plain(x:Variant)->Variant:
 match typeof(x):
  TYPE_VECTOR2:return [x.x,x.y]
  TYPE_VECTOR3:return v(x)
  TYPE_TRANSFORM3D:return matrix(x)
  TYPE_DICTIONARY:
   var d:={}
   for k in x:d[k]=plain(x[k])
   return d
  TYPE_ARRAY:
   var a:=[]
   for z in x:a.append(plain(z))
   return a
 return x

func zone(p:Vector3)->String:
 if p.z< -4.94:return "lift" if p.x<49.284 else "choir"
 if p.z<15.41 and p.x>59.38 and p.x<70.655:return "climb"
 if p.x<36.12:return "bell"
 if p.x<55.934:return "drain" if p.y<1. and (p.z<24. or p.z>31.) else "pendulum"
 return "forge"
func write_bank(bank,style:String,p:=Vector3.ZERO,reuse:="")->int:
 if reuse!="" and cache.has(reuse):return cache[reuse]
 var verts:PackedVector3Array
 var norms:PackedVector3Array
 var tint:PackedColorArray
 var uv:PackedVector2Array
 var ids:PackedInt32Array
 var quads:=bank is Art.Batch
 if quads:
  verts=bank.verts;norms=bank.normals;tint=bank.colors;uv=bank.uvs;ids=bank.indices
 else:
  assert(bank is Mesh and bank.get_surface_count()==1)
  var a=bank.surface_get_arrays(0)
  verts=a[Mesh.ARRAY_VERTEX]
  norms=a[Mesh.ARRAY_NORMAL]
  if a[Mesh.ARRAY_COLOR]!=null:tint=a[Mesh.ARRAY_COLOR]
  if a[Mesh.ARRAY_TEX_UV]!=null:uv=a[Mesh.ARRAY_TEX_UV]
  if a[Mesh.ARRAY_INDEX]!=null:ids=a[Mesh.ARRAY_INDEX]
  else:
   for i in verts.size():ids.append(i)
 if tint.is_empty():
  tint.resize(verts.size());tint.fill(Color.WHITE)
 if uv.is_empty():uv.resize(verts.size())
 assert(verts.size()==norms.size() and verts.size()==uv.size() and verts.size()==tint.size())
 assert(ids.size()>0 and ids.size()%3==0)
 var k:int=archive.banks.size()
 var start:=stream.get_position()
 for a in [verts,norms,tint,uv,ids]:stream.store_buffer(a.to_byte_array())
 assert(stream.get_position()-start==(verts.size()*12+ids.size())*4)
 archive.banks.append({"style":style,"start":start,"vertices":verts.size(),"index_count":ids.size(),
  "quads":quads,"offset":v(p),"key":reuse})
 if reuse!="":cache[reuse]=k
 return k

func place(room:String,kind:String,t:Transform3D,bank:=-1,parent:=-1,name0:="")->int:
 var id:int=archive.nodes.size()
 archive.nodes.append({"id":id,"room":room,"kind":kind,"local":matrix(t),"bank":bank,"parent":parent,"item":name0})
 if name0!="":links[name0]=id
 return id

func mark(node:int,t:Transform3D,index:int):
 var tracks:Dictionary=archive.tracks
 var key:=str(node)
 if not tracks.has(key):tracks[key]=[]
 tracks[key].append([index,matrix(t)])

func meshpart(part:MeshInstance3D,style:String,key:String,parent:int,room:String,kind:String,sub:="")->int:
 var bank:=write_bank(part.mesh,style,Vector3.ZERO,key)
 return place(room,kind,part.transform,bank,parent,sub)

func garden():
 terrain.add_child(terrain.woods)
 terrain.woods.add_child(terrain.woods.grove)
 terrain.brush=art
 terrain.sim=game
 terrain.land=game.land
 terrain.rng.seed=2347169
 terrain.group=Art.group(terrain,"Preview")
 for island in game.land.islands:
  if island.id=="lift":continue
  terrain.shapes=Art.Batch.new()
  terrain.rough={}
  terrain._island(island)
  if not island.id in ROOMS:continue
  var p:=Vector3(island.p.x,island.h,island.p.y)
  var h:=Transform3D(Basis.IDENTITY,p)
  var parent:=place(island.id,"island",h)
  place(island.id,"crag",Transform3D.IDENTITY,write_bank(terrain.shapes,"crag",p),parent)
  place(island.id,"paving",Transform3D.IDENTITY,write_bank(terrain.rough[island.k],"paving",p),parent)
  archive.land["island_"+str(parent)]=plain(island)
 for span in game.land.spans:
  terrain.planks=Art.Batch.new()
  terrain.slabs=Art.Batch.new()
  terrain._crossing(span)
  if not span.id in ROOMS and not (span.id=="kiln" and span.a.x>42.):continue
  var p:Vector3=(span.a+span.b)*.5
  var tag:String="lift" if span.id in ["choir","kiln"] else span.id
  var root_id:=place(tag,"crossing",Transform3D(Basis.IDENTITY,p),-1,-1,span.id+"_crossing")
  if not terrain.planks.indices.is_empty():
   place(tag,"deck" if span.k=="wood" else "rail",Transform3D.IDENTITY,write_bank(terrain.planks,"timber" if span.k=="wood" else "rail",p),root_id)
  if not terrain.slabs.indices.is_empty():
   place(tag,"ramp",Transform3D.IDENTITY,write_bank(terrain.slabs,"steps",p),root_id)
  archive.land["span_"+str(root_id)]=plain(span)
 for i in game.land.zones.size():
  var q=game.land.zones[i]
  terrain.rough={}
  terrain.shore.g=Art.Batch.new()
  terrain.spike_cells={}
  terrain._zone(q,i)
  if not ((q.p.x>21. and q.p.y>16.) or (q.p.x>=50. and q.p.y< -5.)):continue
  var p:=Vector3(q.p.x,q.h,q.p.y)
  var tag:=zone(p)
  var parent:=place(tag,"patch",Transform3D(Basis.IDENTITY,p),-1,-1,str(q.k)+"_"+str(i))
  archive.land["patch_"+str(parent)]=plain(q)
  place(tag,q.k,Transform3D.IDENTITY,write_bank(terrain.rough[q.k],"ground_"+q.k,p),parent)
  if not terrain.shore.g.indices.is_empty():
   place(tag,"verge",Transform3D.IDENTITY,write_bank(terrain.shore.g,"verge",p),parent)
  if not terrain.spike_cells.is_empty():
   var blades:=Art.Batch.new()
   for cell in terrain.spike_cells:
    for xform in terrain.spike_cells[cell]:terrain._tooth(blades,xform.origin,.56*xform.basis.y.y)
   place(tag,"pikes",Transform3D.IDENTITY,write_bank(blades,"pikes",p),parent)


func glazed(key:String,room:String,parent:int,p:Vector3,y:float,s:float):
 var seed:=fort._seal(p)
 var asset:String=Glass.GLASS[seed] if key=="glass" else key+"_crown"
 var n:=1 if key=="glass" else (4 if key=="belfry" else 2)
 var bank:=write_bank(Glass._asset(asset),"inlay_"+str(seed),Vector3.ZERO,asset+"_"+str(seed))
 for j in n:
  var t:=Transform3D(yaw(y+TAU*j/n,s),p)
  if key=="glass" and parent>=0:
   var t0:Array=archive.nodes[parent].local
   t.origin-=Vector3(t0[9],t0[10],t0[11])
  else:t=Transform3D(yaw(TAU*j/n),Vector3.ZERO)
  place(room,"window" if key=="glass" else "crown",t,bank,parent,asset)

func capture_castle():
 fort.fitted=false
 fort.build(art,game,2)
 var order:=[]
 for pair in fort.blocks:
  var key:String=pair[0]
  var p:Vector3=pair[1]
  var room:String=zone(p) if pair[4]=="" else pair[4]
  var mat:="hall"
  if key in ["brazier","chain","shaft","lever","call","launcher","supports","foundry","inlay"]:mat="gear"
  if key=="brazier":archive.lanterns.append(v(p))
  if key=="vault" and p.x>39. and p.x<54.:room="pendulum"
  if key=="gallery" and p.x>40. and p.x<54.:room="pendulum"
  if key=="brazier" and p.x>36. and p.x<56. and p.z>15.:room="pendulum"
  if key=="brazier" and p.z<16. and p.z> -5.:room="climb"
  var k:=place(room,key,Transform3D(Basis.IDENTITY,p),write_bank(pair[2],mat,p),-1,pair[3]+"_base" if pair[3]!="" else "")
  order.append(k)
 for rec in fort.instances:
  var key:String=rec[0]
  var p:Vector3=rec[1]
  var room:=zone(p)
  if key=="glass":
   var parent:int=order[rec[4]]
   glazed(key,archive.nodes[parent].room,parent,p,rec[3],rec[2])
   continue
  if key=="lancet" and p.x<55.97:room="pendulum"
  if key=="lancet" and p.z> -5. and p.z<16.:room="climb"
  var item:=Art.source(key).instantiate()
  var child:MeshInstance3D=item.get_child(0)
  var bank:=write_bank(child.mesh,"hall",Vector3.ZERO,key)
  var pivot:=place(room,key,Transform3D(yaw(rec[3],rec[2]),p),bank)
  item.free()
  if key in ["lancet","gatehouse"]:glazed(key,room,pivot,p,rec[3],rec[2])
 for bell in fort.bells:
  var prefab:Node3D=bell.get_parent()
  var p:=prefab.position
  if p.x<20.:continue
  var room:=zone(p)
  var root_id:=place(room,"belfry",prefab.transform)
  for part in prefab.get_children():
   if part is MeshInstance3D:
    var tag:String="bell" if part==bell else "belltower"
    var node:=meshpart(part,"gear" if part==bell else "hall","belfry_"+tag,root_id,room,tag)
    if part==bell:bells.append([node,part])
  glazed("belfry",room,root_id,p,prefab.rotation.y,prefab.scale.x)
 var j:=-1
 for wheel in fort.wheels:
  j+=1
  var ob:MeshInstance3D=wheel[0]
  var room:String="pendulum" if j<3 else ("forge" if j<6 else "lift")
  var node:=meshpart(ob,"gear","",-1,room,"wheel","wheel"+str(j+1))
  wheels.append([node,ob])
  archive.anchors["wheel"+str(j+1)]={"speed":wheel[2],"origin":v(ob.position),"yaw":wheel[1],"node":node}
 for code in fort.gears:
  var ob:MeshInstance3D=fort.gears[code][0]
  var node:=meshpart(ob,"gear","lever_arm",-1,zone(ob.position),"handle",code)
  levers[code]=node
 for code in fort.detectors:
  var ob:MeshInstance3D=fort.detectors[code][0]
  var node:=meshpart(ob,"gear","plate",-1,zone(ob.position),"plate",code)
  pressure[code]=node
 rock_id=place("climb","roller",fort.rock.transform,write_bank(fort.rock.get_child(0).mesh,"artifact",Vector3.ZERO,"flywheel"),-1,"roller")
 lift_id=meshpart(fort.cage,"gear","cage",-1,"lift","cage","cage")
 archive.anchors.cage={"id":lift_id,"origin":v(fort.cage.position),"speed":G.ROPE_SPEED,"top":G.UP,"bottom":G.DOWN}
 archive.anchors.roller={"id":rock_id,"cycle":G.DURATION,"stroke":G.STROKE}

func capture_props():
 for d in game.land.props:
  if d.k!="wheelshop":continue
  var obj:=art.model(terrain.group,d.k,d.pos,d.size,d.angle)
  var tag:=zone(obj.position)
  var pivot:=place(tag,d.k,obj.transform)
  for sub in obj.get_children():
   if sub is MeshInstance3D:meshpart(sub,"artifact",d.k,pivot,tag,"toolbench")
 for d in game.land.markers:
  if d.id not in ["summit","bell_lamp","forge_lamp"]:continue
  terrain._camp(terrain.group,d)
  var item:Dictionary=terrain.lamps[d.id]
  var room:=zone(d.pos)
  var stand:=place(room,"camp",item.node.transform,-1,-1,d.id)
  for part in item.node.get_children():
   if part is MeshInstance3D and part.name in ["body","sky"]:
    var node:=meshpart(part,"artifact","camp_"+str(part.name),stand,room,"gem" if part.name=="sky" else "wick")
    if part.name=="sky":crystals[d.id]=node
 for d in game.land.boxes:
  if d.id not in ["brine","sewer","anvil","hour"]:continue
  terrain._chest(terrain.group,d)
  var item:Dictionary=terrain.chests[d.id]
  var room:="drain" if d.id in ["sewer","brine"] else zone(d.pos)
  var stand:=place(room,"chest",item.node.transform,-1,-1,d.id)
  for part in item.node.get_children():
   if part is MeshInstance3D and part.name in ["body","lid","spark"]:
    var node:=meshpart(part,"artifact","chest_"+str(part.name),stand,room,part.name)
    if part.name=="lid":lids[d.id]=node
 for d in game.land.hazards:
  if d.get("room","")!="pendulum":continue
  terrain._trap(terrain.group,d)
  var swing:Node3D=terrain.traps[d.id].obj
  var station:Node3D=swing.get_parent()
  var frame_id:=place("pendulum","gibbet",station.transform,-1,-1,d.id+"_base")
  var base:MeshInstance3D=station.get_child(0)
  meshpart(base,"timber","gibbet",frame_id,"pendulum","trestle")
  var arm:=place("pendulum",d.k,swing.transform,-1,frame_id,d.id)
  pendulums[d.id]=arm
  pendulum_records[d.id]=d
  archive.anchors[d.id]={"pivot":v(swing.global_position),"mount":frame_id,"joint":arm,"kind":d.k,
   "phase":d.shift,"yaw":d.angle,"socket":v(d.pos),"motion":1.88 if d.k=="hammer" else 2.19}
  for part in swing.get_children():
   if part is MeshInstance3D:meshpart(part,"artifact",d.k,arm,"pendulum",d.k+"_head")
 for e in game.land.enemies:
  if e.id.begins_with("fort_") or e.id=="marshal":archive.guide[e.id]=plain(e)
 for key in ["ke","jin"]:
  if game.land.landmarks.has(key):archive.guide[key]=plain(game.land.landmarks[key])
 for d in game.land.fixtures:archive.guide[d.id]=plain(d)
 for d in game.land.machines:archive.guide[d.id]=plain(d)

func fire_plates(tick:int,dummy):
 # Actual pressure rules and collision. Leave a temporary tester on each switch
 # for one physics step, then park it outside the bolt corridor.
 dummy.pos=Vector3(26.,1.2,37.)
 for d in game.land.machines:
  if d.k!="plate" or tick!=int(archive.triggers[d.id]):continue
  dummy.pos=d.pos
  dummy.grounded=true

var bolts:={}
func bolt_frame(frame:int):
 var live:=game.gears.darts
 for dart in live:
  var body:Node3D=fort.dart_nodes[dart.id]
  if not bolts.has(dart.id):
   var room:="bell" if body.position.x<40. else ("choir" if body.position.z<0. else "forge")
   var dart_node:=place(room,"bolt",body.transform,-1,-1,"bolt_"+str(dart.id))
   for part in body.get_children():
    if part is MeshInstance3D and not (part.mesh is QuadMesh):meshpart(part,"gear","arrow_"+str(part.name),dart_node,room,"arrow")
   bolts[dart.id]=dart_node
  mark(bolts[dart.id],body.transform,frame)

func clock():
 var gears:=game.gears
 var dummy=game.players[0]
 archive.triggers={"west_darts":32,"east_darts":129,"last_darts":259,"clutch":416,
  "diverter":547,"counter":71,"descend":84,"ascend":351,"brine":168,"sewer":297,"anvil":372,"hour":561}
 # Park the non-rendered foes away from the three pressure plates.
 for f in game.foes:f.hp=0
 for step in LAST+1:
  var t:=step*DT
  if step:
   fire_plates(step,dummy)
   for key in levers:
    if step==archive.triggers[key]:gears.solved[key]=true
   for key in lids:
    if step==archive.triggers[key]:game.opened[key]=true
   if step==archive.triggers.descend:gears.lift_goal=G.DOWN
   if step==archive.triggers.ascend:gears.lift_goal=G.UP
   gears.tick(game,DT)
  fort.tick(t)
  terrain.tick(t,DT if step else 0.)
  if step%2==1:continue
  var frame:=int(step/2)
  var meta:={"time":t,"lift":game.land.lift.h,"roller":v(gears.boulder()),"show":fort.rock.visible,"brake":gears.brake,"heads":{}}
  for key in pendulums:
   mark(pendulums[key],terrain.traps[key].obj.transform,frame)
   meta.heads[key]=v(gears.head(pendulum_records[key]))
  for key in levers:mark(levers[key],fort.gears[key][0].transform,frame)
  for key in pressure:mark(pressure[key],fort.detectors[key][0].transform,frame)
  for key in lids:mark(lids[key],terrain.chests[key].lid.transform,frame)
  for key in crystals:mark(crystals[key],terrain.lamps[key].gem.transform,frame)
  for group in [wheels,bells]:
   for pair in group:mark(pair[0],pair[1].transform,frame)
  mark(rock_id,fort.rock.transform,frame)
  mark(lift_id,fort.cage.transform,frame)
  bolt_frame(frame)
  archive.frames.append(meta)

func run():
 DirAccess.make_dir_recursive_absolute(out)
 root.add_child(terrain)
 root.add_child(fort)
 stream=FileAccess.open(out+"/geometry.bin",FileAccess.WRITE)
 garden()
 capture_castle()
 capture_props()
 clock()
 archive.benchmarks={"bridges":6,"towers":2,"blades":3,"lamps":3,"chests":4,"wheels":8,"plates":3,
  "bolts":bolts.size(),"ticks":LAST,"swings":pendulums,"gears":levers}
 stream.close()
 var doc:=FileAccess.open(out+"/layout.json",FileAccess.WRITE)
 doc.store_string(JSON.stringify(archive,"",false,true))
 doc.close()
 print("CITADEL ",archive.nodes.size()," objects, ",archive.banks.size()," prototypes, ",archive.tracks.size()," animated.")
 print("Clock ",archive.benchmarks)
 print("Assemblies ",links)
 terrain.free()
 fort.free()
 quit(0)

