extends SceneTree
const Post=preload("res://postbag/postbag.gd")
var viewport:SubViewport
var world:Node3D
var camera:Camera3D
var floor_mesh:MeshInstance3D
var sink:String
var item
var lamp:OmniLight3D
var main
var bird
var shots={
 "Group":[-3.,0.,.0,.0,.586,Vector3(.0,.0,.0)],
 "Seals":[-3.,.0,.0,.0,.586,Vector3(.0,.0,.0)],
 "OpenFold":[1.,0.,14.,51.,.313,Vector3(.0,.103,.0)],
 "Tabs":[1.,.618,-4.,26.,.187,Vector3(.0,.132,.023)],
 "Closed":[0.,0.,14.,23.,.292,Vector3(0,.08,0)],
 "Clasp":[0.,0.,-8.,5.,.15,Vector3(.0,.081,.056)],
 "Rise":[.52,0.,28.,14.,.393,Vector3(0.,.134,.0)],
 "Open":[1.,0.,-13.,24.,.453,Vector3(.0,.18,.0)],
 "Reach":[1.,.887,12.,23.,.443,Vector3(.0,.18,.0)],
 "Side":[.56,.0,78.,9.,.348,Vector3(.0,.12,.016)],
 "Haven":[-1.,.0,-13.,8.,.173,Vector3(.0,.0,.0)],
 "Wax":[-1.,.0,155.,15.,.154,Vector3(.0,.0,.0)],
 "WaxDetail":[-1.,.0,192.,5.,.071,Vector3(.0,-.008,-.004)],
 "Bird":[-2.,1.,-25.,42.,.184,Vector3(.0,.047,.0)],
 "Swan":[-2.,1.,44.,49.,.208,Vector3(.0,.048,.0)],
 "Sleeve":[-2.,.0,53.,17.,.16,Vector3(.0,.054,.0)],
 "Feather":[-2.,1.,22.,62.,.092,Vector3(.038,.038,-.014)],
 "Bill":[-2.,.78,54.,19.,.083,Vector3(.0,.054,.037)],
 "Flight":[-2.,1.,3.,66.,.21,Vector3(.0,.042,.0)],
 "Rear":[.0,.0,198.,28.,.273,Vector3(.0,.088,.0)],
 "Rings":[.0,.0,65.,11.,.234,Vector3(.087,.089,.027)],
 "Overhead":[.0,.0,-13.,70.,.323,Vector3(.0,.091,.0)]}
func _initialize():call_deferred("_studio")
func light(angle:Vector3,tint:Color,power:float,shadow:bool):
 var node:=DirectionalLight3D.new()
 world.add_child(node)
 node.light_color=tint
 node.light_energy=power
 node.position=angle
 node.look_at(Vector3.ZERO,Vector3.UP)
 node.shadow_enabled=shadow and not OS.has_environment('NO_CAST')
 node.shadow_bias=.081
 node.shadow_normal_bias=1.29
 node.directional_shadow_max_distance=1.6
 node.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
func _studio():
 var args=OS.get_cmdline_user_args()
 sink=ProjectSettings.globalize_path("res://").path_join("../"+args[0]).simplify_path()
 DirAccess.make_dir_recursive_absolute(sink)
 var wid=OS.get_environment("P_WIDTH").to_int()
 if wid<300:wid=728
 var hei=roundi(wid*.72)
 viewport=SubViewport.new()
 viewport.size=Vector2i(wid,hei)
 viewport.msaa_3d=Viewport.MSAA_4X
 viewport.own_world_3d=true
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 world=Node3D.new()
 viewport.add_child(world)
 camera=Camera3D.new()
 world.add_child(camera)
 camera.current=true
 camera.fov=25.
 camera.near=.005
 camera.far=5.
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("1e272f")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c7d3d9")
 env.ambient_light_energy=.435
 env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 env.tonemap_exposure=.918
 var output=WorldEnvironment.new()
 output.environment=env
 world.add_child(output)
 floor_mesh=MeshInstance3D.new()
 var ground:=PlaneMesh.new()
 ground.size=Vector2(16.,16.)
 floor_mesh.mesh=ground
 var mat=StandardMaterial3D.new()
 mat.albedo_color=Color("2d3438")
 mat.roughness=.71
 floor_mesh.material_override=mat
 world.add_child(floor_mesh)
 light(Vector3(-.367,.637,.471),Color("f5e5d6"),.611,true)
 light(Vector3(.421,.393,-.385),Color("b0d3fb"),.27,false)
 light(Vector3(.34,.11,.818),Color("fff7ed"),.126,false)
 lamp=OmniLight3D.new()
 lamp.position=Vector3(-.236,.216,.239)
 lamp.light_color=Color("ffa467")
 lamp.light_energy=.0
 lamp.omni_range=.573
 world.add_child(lamp)
 item=Post.new()
 world.add_child(item)
 item.setup(args.has("small"))
 bird=item.add_bird()
 if args.has("dove"):
  for mesh in bird.find_children("*","MeshInstance3D",true,false):
   var mat2=mesh.mesh.surface_get_material(0).duplicate()
   mat2.albedo_color=Color(.729,.729,.729)
   mesh.material_override=mat2
 main=load("res://postbag/Main"+("_small" if item.field else "")+".glb").instantiate()
 world.add_child(main)
 var archive:=Node3D.new()
 world.add_child(archive)
 var serial:int=0
 for district in Post.IDS:
  var l:=MeshInstance3D.new()
  l.mesh=item.piece(district).mesh
  archive.add_child(l)
  l.position=Vector3((serial-1.5)*.19,.065,0.) if serial<4 else Vector3((serial-5)*.19,-.065,0.)
  serial+=1
 var list=shots.keys().filter(func(key):return args.has(key))
 if not list:list=shots.keys()
 var cols=mini(list.size(),clampi(OS.get_environment("P_COLUMNS").to_int(),2,5))
 var rows=ceili(float(list.size())/cols)
 var panel=Image.create(wid*cols,hei*rows,false,Image.FORMAT_RGB8)
 var n=0
 for key in list:
  var row=shots[key]
  item.satchel.visible=row[0]>=0.
  bird.visible=row[0]==-2.
  main.visible=row[0]==-1.
  archive.visible=row[0]==-3.
  archive.rotation.y=PI if key=="Seals" else 0.
  floor_mesh.visible=not (main.visible or archive.visible)
  if item.satchel.visible:item.pose(row[0],row[1])
  if bird.visible:item.fly(row[1],.324)
  var a=deg_to_rad(row[2])
  var t=deg_to_rad(row[3])
  var c=row[5]
  camera.position=c+Vector3(sin(a)*cos(t),sin(t),cos(a)*cos(t))*(row[4]*.5/tan(deg_to_rad(camera.fov*.5)))
  camera.look_at(c,Vector3.UP)
  await process_frame
  await RenderingServer.frame_post_draw
  await RenderingServer.frame_post_draw
  var image=viewport.get_texture().get_image()
  image.convert(Image.FORMAT_RGB8)
  image.save_png(sink.path_join(key+".png"))
  panel.blit_rect(image,Rect2i(0,0,wid,hei),Vector2i(wid*(n%cols),hei*floori(float(n)/cols)))
  n+=1
 panel.save_png(sink.path_join("Plate.png"))
 print("POST_VIEWS ",n)
 quit()

