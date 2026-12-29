extends SceneTree
## Preview and mechanical checks for articulated and regional props. Designed for an isolated
## copy under .work/props and the Godot 4.8 compatibility renderer.
const Wares=preload("res://artifacts/wares.gd")
const Air=preload("res://nature/air.gd")
const Stone=preload("res://nature/masonry.gd")
var root3=Node3D.new()
var camera=Camera3D.new()
var air=Air.new()
var deck=MeshInstance3D.new()
var frame=-1
var counter=0
var jobs=[]
var objects={}
var label="forge"
var errors=0
func _init():call_deferred("setup")
func check(ok,item):
 if not ok:
  print("FAIL ",item)
  errors+=1
func setup():
 var args=OS.get_cmdline_user_args()
 if args.size()>0:label=args[0]
 root.add_child(root3)
 root3.add_child(camera)
 root3.add_child(air);air.morning()
 camera.environment=air.view
 camera.current=true
 camera.near=.018;camera.far=87.
 air.view.fog_depth_begin=6.;air.view.fog_depth_end=23.
 root3.add_child(deck)
 var plane=PlaneMesh.new();plane.size=Vector2(68.,68.)
 deck.mesh=plane;deck.material_override=Stone.ashlar(2.37,Color(.543,.617,.681),.084)
 for pos in [Vector3(0.,3.,-3.7),Vector3(0.,.278,-2.78),Vector3(0.,.108,-2.21)]:
  var block=MeshInstance3D.new();block.mesh=BoxMesh.new()
  block.mesh.size=Vector3(26.,6.11 if pos.y>1. else .561 if pos.y>.2 else .218,1.)
  block.material_override=Stone.wall(3.821,Color(.483,.576,.641),.187) if pos.y>1. else Stone.ashlar(3.12,Color(.584,.669,.691),.109)
  block.position=pos;root3.add_child(block)
 for j in range(-5,6):
  var shaft=MeshInstance3D.new();shaft.mesh=BoxMesh.new()
  shaft.mesh.size=Vector3(.44,6.8,.61)
  shaft.material_override=Stone.timber(2.686,Color(.733,.544,.421),.018)
  shaft.position=Vector3(j*3.-1.5,3.4,-3.083);root3.add_child(shaft)
 deck.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 for key in Wares.TYPES:
  var model=Wares.craft(key)
  check(model!=null,key)
  if model==null:continue
  check(model.get_parent()==null,key+" unparented")
  check(model.has_node("body"),key+" body")
  root3.add_child(model)
  objects[key]=model
  if key in ["axe","hammer"]:
   model.position.y=5.13
   var part=model.get_node("body")
   print("Trap ",key," box ",part.get_aabb())
   check(part.get_aabb().position.y> -5.152,key+" clearance")
  if key=="camp":
   check(model.has_node("sky"),"camp crystal")
   check(absf(model.get_node("sky").position.y-2.121)<.003,"sky pivot")
  if key=="chest":
   check(model.has_node("lid"),"lid")
   check(model.has_node("spark"),"spark")
   check(model.get_node("lid").position.distance_to(Vector3(0,.67,-.431))<.002,"hinge")
 check(Wares.craft("unknown")==null,"unknown item")
 if args.size()>1 and args[1]=="check":
  print("Test errors ",errors)
  quit(errors);return
 jobs=[
  ["chest","chest",Vector3(1.39,1.39,1.957),Vector3(0,.501,.0),39.6],
  ["open","chest",Vector3(-1.438,1.883,2.213),Vector3(0,.69,-.056),46.],
  ["post","letterbox",Vector3(1.171,1.486,2.528),Vector3(0,.92,.0),44.6],
  ["lamp","lantern",Vector3(1.536,2.114,3.236),Vector3(0,1.385,0),49.1],
  ["camp","camp",Vector3(2.111,1.891,3.772),Vector3(0,1.489,0),43.62],
  ["axe","axe",Vector3(1.241,1.58,3.146),Vector3(0,1.256,0),46.18],
  ["hammer","hammer",Vector3(2.691,1.834,2.991),Vector3(0,1.29,0),37.41],
  ["traps","pair",Vector3(1.291,2.881,9.56),Vector3(0,2.779,.0),38.84],
  ["shrine","shrine",Vector3(.24,1.596,5.2),Vector3(0,1.464,.0),43.7],
  ["dusk","shrine",Vector3(-.72,1.591,5.32),Vector3(0,1.454,.0),44.5]]
 if args.size()>1 and args[1]=="guild":
  jobs=[
   ["sign","scrivener",Vector3(2.419,1.914,5.146),Vector3(0,1.531,.0),38.9],
   ["oath","scrivener",Vector3(1.196,1.785,2.842),Vector3(.0,1.251,.08),33.9],
   ["herbs","apothecary",Vector3(-2.237,1.836,4.977),Vector3(0,1.475,.0),39.72],
   ["tea","apothecary",Vector3(-1.132,1.576,2.51),Vector3(.0,1.201,.16),36.58],
   ["iron","anvil",Vector3(1.936,1.796,2.688),Vector3(.07,.818,.0),32.49],
   ["forged","anvil",Vector3(-1.051,1.812,1.841),Vector3(.038,.994,.0),35.1],
   ["gear","wheelshop",Vector3(-1.496,1.694,4.262),Vector3(.0,1.159,.0),34.98],
   ["gong","wheelshop",Vector3(.965,1.744,2.304),Vector3(.01,1.546,-.108),36.1],
   ["helm","font",Vector3(1.042,2.073,3.231),Vector3(.0,.884,.0),34.87],
   ["names","font",Vector3(-1.016,2.617,1.385),Vector3(.0,1.154,-.152),37.29],
   ["blank","folio",Vector3(-.686,1.363,2.473),Vector3(.0,.841,.0),42.3],
   ["seal","folio",Vector3(.244,2.152,.768),Vector3(.0,1.324,.099),38.6],
   ["stars","orrery",Vector3(1.396,2.117,4.58),Vector3(.0,1.734,.0),43.97],
   ["orbit","orrery",Vector3(-1.724,1.996,2.547),Vector3(.0,2.147,.0),43.18]]
 if args.size()>1 and args[1]=="detail":
  jobs=[
   ["ledger","scrivener",Vector3(-1.839,2.772,2.843),Vector3(.0,1.221,.0),34.1],
   ["signback","scrivener",Vector3(1.648,1.286,-2.369),Vector3(.0,1.568,.0),67.1],
   ["table","apothecary",Vector3(.891,1.936,1.857),Vector3(.0,1.268,.146),39.31],
   ["iron_back","anvil",Vector3(-1.676,1.214,-2.228),Vector3(.0,.747,.0),34.71],
   ["iron_side","anvil",Vector3(-1.614,.489,.549),Vector3(-.158,.561,.076),35.75],
   ["iron_low","anvil",Vector3(.824,.613,1.677),Vector3(.0,.564,.0),32.7],
   ["iron_top","anvil",Vector3(-.79,2.807,1.476),Vector3(.0,1.113,.0),33.5],
   ["harness","font",Vector3(-.374,.999,1.824),Vector3(.0,.983,.986),44.01],
   ["ledger_dusk","scrivener",Vector3(-1.834,1.781,3.727),Vector3(.0,1.483,.0),44.1],
   ["gear_dusk","wheelshop",Vector3(.536,1.773,3.812),Vector3(.0,1.217,.0),40.31],
   ["stars_dusk","orrery",Vector3(.421,2.688,4.387),Vector3(.0,1.685,.0),45.61]]
 frame=0
func _process(_dt):
 if frame<0:return false
 if counter>=jobs.size():
  print("Test errors ",errors)
  quit(errors);return false
 var row=jobs[counter]
 if frame==0:
  camera.position=row[2];camera.fov=row[4];camera.look_at(row[3])
  for key in objects:objects[key].visible=key==row[1]
  var opened=row[0]=="open"
  objects.chest.get_node("lid").rotation.x=-1.994 if opened else .0
  objects.chest.get_node("spark").visible=not opened
  if row[0]=="ledger_dusk":
   air.key.light_energy=.491;air.fill.light_energy=.278
   air.key.light_color=Color("ffd1aa");air.view.ambient_light_energy=.436
   air.view.ambient_light_color=Color("93bbdd")
  if row[1]=="pair":
   objects.axe.show();objects.hammer.show()
   objects.axe.position.x=-2.86;objects.hammer.position.x=2.46
   objects.axe.rotation.z=.303;objects.hammer.rotation.z=-.179
  if row[1]=="shrine":
   for k in ["chest","letterbox","lantern","camp"]:objects[k].show()
   objects.camp.position.x=.749
   objects.lantern.position.x=-1.214
   objects.chest.position=Vector3(-.48,0.,1.142)
   objects.chest.rotation.y=-.328
   objects.letterbox.position.x=1.915
   if row[0]=="dusk":
    air.key.light_energy=.414
    air.key.light_color=Color("ffc272")
    air.view.ambient_light_energy=.377
    air.view.ambient_light_color=Color("a2b8cc")
    air.fill.light_energy=.279
    var fire=OmniLight3D.new();root3.add_child(fire)
    fire.light_color=Color("ffad55");fire.light_energy=1.572;fire.position=Vector3(-1.211,1.78,.54)
    fire.omni_range=2.713
 objects.camp.get_node("sky").rotation.y+=.0899
 RenderingServer.force_draw(false,1./60.)
 if frame==3:
  var out=ProjectSettings.globalize_path("res://../shots/"+label+"_"+row[0]+".png")
  var result=root.get_texture().get_image().save_png(out)
  print("Test ",row[0]," ",result)
  frame=-1;counter+=1
 frame+=1
 return false

