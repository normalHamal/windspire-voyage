## Isolated stage views for the two trading booths and the post road.
extends SceneTree
const Goods=preload("res://artifacts/wares.gd")
const Light=preload("res://nature/air.gd")
const Paving=preload("res://nature/masonry.gd")
var scene:=Node3D.new()
var air:=Light.new()
var eye:=Camera3D.new()
var samples=[]
var goods={}
var label=""
var out=""
var index=-1
var step=0
var failures=0
var checks=0
var camera_frame=SubViewport.new()
const S="scrivener"
const H="apothecary"
const VIEWS=[
 ["street",S,Vector3(2.386,1.456,-5.141),Vector3(0.,1.614,.0),45.4],
 ["court",S,Vector3(2.297,2.282,5.693),Vector3(0.,1.586,.0),37.47],
 ["medicine",H,Vector3(-2.291,1.783,5.138),Vector3(0.,1.594,.0),39.86],
 ["aerial",S,Vector3(2.323,5.477,-4.428),Vector3(.0,2.128,.0),37.58],
 ["embroidery",S,Vector3(-1.736,2.321,-2.42),Vector3(-.923,2.342,-.606),46.36],
 ["contract",S,Vector3(.437,1.491,2.879),Vector3(-.147,1.25,-.011),28.84],
 ["sign",S,Vector3(.833,2.096,-2.682),Vector3(.0,1.962,-.563),31.14],
 ["side",H,Vector3(-5.321,1.596,-1.817),Vector3(0.,1.494,-.01),39.58],
 ["jars",H,Vector3(-1.296,1.773,2.616),Vector3(.0,1.277,.012),34.97],
 ["back",H,Vector3(-.37,1.784,-5.788),Vector3(0.,1.591,.0),36.64],
 ["silhouette",S,Vector3(5.312,1.552,-13.311),Vector3(.0,1.612,.0),30.]]
const ROAD=[
 ["flag","flag",Vector3(2.878,2.043,6.512),Vector3(.39,2.327,.0),42.1],
 ["logo","flag",Vector3(-.872,2.424,2.487),Vector3(.519,2.831,.16),47.1],
 ["tip","flag",Vector3(.99,3.942,2.422),Vector3(.353,4.043,.026),31.4],
 ["flagback","flag",Vector3(.741,1.148,-6.899),Vector3(.41,2.33,.0),42.1],
 ["pillar","pillar",Vector3(4.826,1.661,7.268),Vector3(.0,2.714,.0),39.3],
 ["seal","pillar",Vector3(1.352,2.449,2.61),Vector3(.0,2.739,.583),33.78],
 ["capital","pillar",Vector3(1.648,5.232,3.149),Vector3(.0,4.634,.31),37.11],
 ["water","pillar",Vector3(-.726,.639,2.257),Vector3(.0,.771,.48),49.64],
 ["broken","broken",Vector3(2.431,1.787,3.644),Vector3(.0,.889,.0),31.72],
 ["socket","broken",Vector3(.817,3.142,1.143),Vector3(.01,1.578,.0),36.14],
 ["cut","broken",Vector3(-2.732,1.311,-3.316),Vector3(.0,.926,.0),31.72]]
const CARGO=[
 ["parcel","crate",Vector3(1.197,1.224,1.911),Vector3(.0,.554,.0),36.21],
 ["label","crate",Vector3(.692,.735,1.146),Vector3(.12,.596,.447),41.86],
 ["handle","crate",Vector3(-1.697,.804,.637),Vector3(-.18,.573,.06),42.86],
 ["bird","crate",Vector3(-1.102,1.194,-1.719),Vector3(.0,.521,.0),39.44],
 ["lid","crate",Vector3(.016,2.118,.608),Vector3(.0,1.002,.0),52.48],
 ["beside","crate",Vector3(.851,1.241,3.877),Vector3(.067,.536,.0),38.42]]
func check(test:bool,problem:String):
 checks+=1
 if not test:failures+=1;print("FAIL ",problem)
func _initialize():start.call_deferred()
func block(p:Vector3,extent:Vector3,m:Material):
 var node:=MeshInstance3D.new()
 var box:=BoxMesh.new()
 box.size=extent
 node.mesh=box
 node.material_override=m
 node.position=p
 scene.add_child(node)
func start():
 var args=OS.get_cmdline_user_args()
 label=args[0]
 var mode=args[1]
 out=ProjectSettings.globalize_path("res://../shots")+"/"+label
 camera_frame.size=Vector2i(1152,768) if args.size()<3 else Vector2i(int(args[2]),int(args[2])*2/3)
 camera_frame.msaa_3d=Viewport.MSAA_4X
 camera_frame.own_world_3d=true
 camera_frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(camera_frame)
 camera_frame.add_child(scene)
 scene.add_child(eye)
 scene.add_child(air)
 air.morning()
 eye.environment=air.view
 air.view.fog_depth_begin=7.56
 air.view.fog_depth_end=33.
 eye.current=true
 eye.near=.018
 eye.far=62.
 block(Vector3(0.,-.077,0.),Vector3(52.,.154,52.),Paving.ashlar(2.16,Color(.591,.586,.62),.119))
 var road=mode in ["way","districts","flagwave","trim","rail"]
 var keys=["crate"] if mode=="cargo" else (["flag","pillar","broken"] if road else [S,H])
 for key in keys:
  var model=Goods.craft(key)
  check(model!=null,key)
  if not model:
   quit(1)
   return
  goods[key]=model
  var obj:MeshInstance3D=model.get_node("body")
  check(obj.mesh.get_surface_count()==1,key+" single draw")
  check(obj.transform==Transform3D.IDENTITY,key+" actor pivot")
  check(obj.material_override!=null,key+" material")
  scene.add_child(model)
  print(key," ",obj.mesh.get_aabb()," ",obj.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3," tris")
 if mode=="cargo":
  var chest=Goods.craft("chest")
  chest.visible=false
  scene.add_child(chest)
  goods["chest"]=chest
  samples=CARGO
 elif not road or mode=="way":
  check(goods[keys[0]].get_node("body").material_override==goods[keys[1]].get_node("body").material_override,"shared weather")
 if mode=="cargo":pass
 elif mode=="way":samples=ROAD
 elif mode=="rail":
  for i in [0,1,4,5,8,9]:samples.append(ROAD[i])
 elif mode=="trim":
  for i in [1,2,5,6,7]:samples.append(ROAD[i])
 elif mode=="districts":
  for district in range(7):
   for i in [1,5,8]:
    var q=ROAD[i].duplicate()
    q[0]+=str(district)
    q.append(district)
    samples.append(q)
 elif mode=="flagwave":
  for j in range(12):
   var q=ROAD[1].duplicate()
   q[0]="wind%02d"%j
   samples.append(q)
 elif mode=="proof":samples=VIEWS.slice(0,4)
 elif mode=="detail":samples=VIEWS.slice(4,10)
 elif mode=="wind":
  for j in 8:
   var q=VIEWS[4].duplicate()
   q[0]="wind"+str(j)
   samples.append(q)
 elif mode=="front":
  for i in [0,2,6,7]:samples.append(VIEWS[i])
 else:samples=VIEWS
 index=0
func _process(_dt):
 if index<0:return false
 if index>=samples.size():
  print("Complete ",checks," checks ",failures," failures")
  index=-1
  quit(1 if failures else 0)
  return false
 var q=samples[index]
 if step==0:
  for key in goods:goods[key].visible=key==q[1]
  var model=goods[q[1]]
  if q[0]=="beside":
   model.position.x=-.95
   goods["chest"].position.x=.763
   goods["chest"].visible=true
  if q[1]!="crate":model.get_node("body").material_override.set_shader_parameter("clock",.0 if not q[0].begins_with("wind") else index*.422)
  if q[1] in ["flag","pillar","broken"]:model.get_node("body").material_override.set_shader_parameter("district",q[5] if q.size()>5 else 0)
  var turn=PI if q[2].z<0. else .0
  model.rotation.y=turn
  eye.position=q[2].rotated(Vector3.UP,turn)
  eye.look_at(q[3].rotated(Vector3.UP,turn))
  eye.fov=q[4]
 RenderingServer.force_draw(false,1./60.)
 if step==2:
  var image=camera_frame.get_texture().get_image()
  check(image.save_png(out+"_"+q[0]+".png")==OK,q[0])
  print("Shot ",q[0])
  step=-1
  index+=1
 step+=1
 return false

