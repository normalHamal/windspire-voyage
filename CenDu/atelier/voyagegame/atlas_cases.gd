## Lean visual probe for the menu layers. Never instantiates the full 3D
## landscape and never opens any save slot. See wayfinding.gd for input tests.
extends SceneTree
const Menu=preload("res://ui/menu.gd")
const J=preload("res://core/journey.gd")
const Chart=preload("res://ui/chart.gd")
const Port=preload("res://core/ports.gd")
const Vault=preload("res://core/vault.gd")
const Trial=preload("res://core/trial.gd")
const B=J.B
var opts:=Vault.DEFAULTS.duplicate()
var ports:=Port.new()
var menu:=Menu.new()
var sim:=J.new()
var field:Dictionary={}
var seat:=0
var lobby:=[-1,-2,5,8]
var coop_slot:=-2
var reassign:=false
var directory:=""
var mix
var found:=0

func _initialize():
 directory=OS.get_environment("ATLAS_REVIEW")
 if directory=="":directory=OS.get_cache_dir().path_join("Voyage_Atlas")
 DirAccess.make_dir_recursive_absolute(directory)
 run.call_deferred()
func ui(_id:String):pass
func run():
 mix=self
 root.add_child(menu)
 menu.setup(self)
 var requested=OS.get_cmdline_user_args()
 if requested.is_empty():requested=["early","lamps","team","travel","court","spire"]
 for tag in requested:
  if tag=="stress":
   await sweep()
   continue
  set_case(tag)
  for i in 3:
   menu.tick(.064)
   await process_frame
  if DisplayServer.get_name()!="headless":
   RenderingServer.force_draw(false)
   var picture=root.get_texture().get_image()
   var result:=picture.save_png(directory.path_join(tag+".png"))
   if result!=OK:push_error("Cannot write "+tag)
  if tag=="many" and DisplayServer.get_name()!="headless":
   await custom_list()
  if menu.mode=="map" and found==0:print("Places: ",menu.items)
  print("ATLAS ",tag," mode=",menu.mode," owner=",seat," keys=",menu.targets.keys())
  found+=1
 menu.queue_free()
 mix=null
 await process_frame
 print("ATLAS_CASES ",found)
 quit()

func custom_list():
 # Moving a pointer to a visible lamp should not shift the list beneath it.
 var indices=[1,4,7,8,12,13,7,1]
 var checked:=0
 for index in indices:
  menu.select_id(menu.items[index][0])
  menu.tick(.07)
  await process_frame
  if not menu.targets.has(menu.items[index][0]):
   push_error("Selected lamp not visible "+str(index))
   continue
  var anchors={}
  for item in menu.targets:
   if item.begins_with("port:"):anchors[item]=menu.origin+menu.targets[item].get_center()*menu.factor
  if anchors.size()!=7:push_error("Expected seven visible lamps")
  for item in anchors:
   var point=anchors[item]
   menu.hover(point)
   menu.tick(.067)
   await process_frame
   if menu.selected()!=item or menu.pick(point)!=item:push_error("Row moved at "+item)
   checked+=1
 print("ATLAS_CUSTOM ",checked," stable lamp buttons")

func sweep():
 set_case("travel_zoom")
 var walked:=0
 var positions=[]
 for l in [sim.land.markers,sim.land.townsfolk,sim.land.fixtures,sim.land.boxes]:
  for entry in l:positions.append(B.flat(entry.pos))
 for i in 8:
  for j in 9:positions.append(Vector2(-50.+132.*float(i)/7.,-87.+132.*float(j)/8.))
 for pivot in positions:
  menu.pan_at=pivot
  menu.tick(.05)
  await process_frame
  walked+=1
 print("ATLAS_SWEEP ",walked," camera placements")

func set_case(label:String):
 var tag:=label.trim_suffix("_zoom")
 seat=2 if tag in ["team","travel","branch","rescue","companions"] else 0
 var custom=tag in ["trial","custom","many"]
 sim=J.new(4 if seat==2 else 1,Trial.courtyard() if custom else {})
 ports.setup(lobby.slice(0,sim.limit),opts)
 if tag=="many":
  for j in 12:
   sim.land.camp("b:"+str(j),-18.+(j%6)*7.,-12.+floori(j/6.)*9.)
 field.chart=Chart.new(sim)
 var phase:="map"
 var pick:=""
 var page=0
 ports.last=5 if seat!=0 else -1
 if tag=="lobby":phase="lobby"
 if tag=="many":pick="port:b:8"
 if tag=="travel":
  var stops=[Vector2(-34.,6.),Vector2(.0,-64.),Vector2(50.55,24.95),Vector2(61.1,-16.09)]
  for i in 4:
   sim.players[i].pos=sim.land.position(stops[i].x,stops[i].y)
   sim.players[i].yaw=i*1.14+.17
  sim.story.tracked="ke"
  sim.refresh_targets()
  pick="port:summit"
 if tag=="rescue":
  sim.players[3].hp=.0
  sim.players[3].cue("dead")
 if tag in ["lamps","travel","branch","rescue","custom"]:
  for d in sim.land.markers:sim.lamps[d.id]=true
 if tag in ["lamps","branch"]:
  pick="port:altar"
  sim.story.tracked="s0"
  sim.refresh_targets()
 if tag in ["court","spire","mail","companions","ready","quest","after","north"]:
  phase="book"
  for k in J.Chronicle.ORDER:
   sim.story.met[J.Chronicle.AREAS[k].folk[0]]=true
   sim.story.regions[k]=true
   if tag not in ["court","quest","after","north"]:sim.story.seals[k]=true
  if tag=="court":sim.story.tracked="lu"
  pick="region/"+("court" if tag in ["court","mail"] else "spire")
  if tag=="mail":page=1
  if tag=="quest":sim.story.pin(sim,"w2","spire")
  if tag=="after":sim.victory=true
  if tag=="north":sim.land.unlocked=2
 if tag in ["letters","voices","moor"]:
  phase="letter" if tag=="letters" else "ending"
  if tag!="letters":sim.story.ending=tag
 if tag=="entry":
  sim.players[0].pos=sim.land.position(35.9,25.25)
  sim.players[0].region="bell"
  sim.story.tracked="marshal"
  sim.refresh_targets()
 menu.map_zoom=false
 menu.prepare(phase,pick)
 menu.page=page
 if label.ends_with("_zoom"):menu.navigate("extra")
 if tag in ["west","east","arena","castle","lift","slope","harbor"]:
  menu.map_zoom=true
  menu.pan_at={"west":Vector2(-36.,0.),"east":Vector2(36.,.0),"arena":Vector2(0.,-71.),"castle":Vector2(46.,26.),"lift":Vector2(46.,-8.),"slope":Vector2(66.,6.),"harbor":Vector2(0.,25.)}[tag]

