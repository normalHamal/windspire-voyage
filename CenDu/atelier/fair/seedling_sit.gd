## Render the game meshes, active material, actual UV motion and build icons.
extends SceneTree
const Grove=preload("res://nature/grove.gd")
const Verge=preload("res://fair/verge.gd")
var grove=Grove.new()
var target=SubViewport.new()
var camera=Camera3D.new()
var shop=Node3D.new()
var bench=Node3D.new()
var frames=[]
var prefix=""
var index=0
var tick=0
var todo=false
var mode=""
var out=""
var keys=[]
var tests=0
var errors=0

func _initialize():start.call_deferred()
func test(ok,msg):
 tests+=1
 if not ok:errors+=1;print("FAIL ",msg)
func sun(position:Vector3,energy:float,color:Color,shadow:=false):
 var lamp=DirectionalLight3D.new()
 bench.add_child(lamp)
 lamp.light_energy=energy
 lamp.light_color=color
 lamp.shadow_enabled=shadow
 lamp.directional_shadow_max_distance=28.
 lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 lamp.shadow_bias=.043
 lamp.shadow_normal_bias=.537
 lamp.position=position
 lamp.look_at(Vector3.ZERO)
func start():
 var args=OS.get_cmdline_user_args()
 if args.size()<4:
  quit(2)
  return
 prefix=args[0]
 mode=args[1]
 out=args[2]
 keys=Array(args.slice(3))
 DirAccess.make_dir_recursive_absolute(out)
 target.size=Vector2i(1280,896)
 if mode=="icons":
  target.size=Vector2i(256,256)
  target.transparent_bg=true
 target.msaa_3d=Viewport.MSAA_4X
 target.own_world_3d=true
 target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(target)
 target.add_child(bench)
 bench.add_child(shop)
 bench.add_child(grove)
 grove.initialize()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("1a292e")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ece7e2")
 env.ambient_light_energy=.589 if mode!="icons" else .733
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.sky=Sky.new()
 var sky=ProceduralSkyMaterial.new()
 sky.sky_top_color=Color("4c667e")
 sky.sky_horizon_color=Color("d6d4b7")
 sky.ground_bottom_color=Color("4b443a")
 sky.ground_horizon_color=Color("abb2a9")
 env.sky.sky_material=sky
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=.833
 camera.environment=env
 camera.current=true
 bench.add_child(camera)
 sun(Vector3(4.,6.2,3.8),1.339,Color("ffdfbb"),mode!="icons")
 sun(Vector3(-2.51,2.72,-4.54),1.131,Color("aad7f6"))
 sun(Vector3(-4.,1.07,4.52),.564,Color("efe8d6"))
 if mode!="icons":
  var floor0=MeshInstance3D.new()
  floor0.mesh=PlaneMesh.new()
  floor0.mesh.size=Vector2(180.,180.)
  var mat=StandardMaterial3D.new()
  mat.albedo_color=Color("17242b")
  mat.roughness=.771
  floor0.material_override=mat
  bench.add_child(floor0)
 if mode=="icons":
  for k in keys:frames.append([k,[k],.469,.419,3.783,0.,true,false])
 else:
  frames.append(["pair",keys,.37,.221,3.32,.23,true,false])
  frames.append(["rear",keys,-2.815,.311,3.32,.23,true,false])
  frames.append(["distant",keys,.37,.221,3.32,.23,true,true])
  for k in keys:
   frames.append([k,[k],.431,.256,1.788 if k.ends_with("shrub") else 2.311,.548,false,false])
   frames.append([k+"_top",[k],-.241,1.003,2.186,.132,false,false])
   frames.append([k+"_side",[k],1.572,.117,1.746 if k.ends_with("shrub") else 2.13,.117,false,false])
 todo=true
func prepare(row):
 for o in shop.get_children():o.free()
 var n=row[1].size()
 var maximum=.0
 for i in n:
  var key=row[1][i]
  var label=key.trim_prefix("garden_")
  var obj=Verge.preview(grove,label)
  obj.mesh=Verge.source(grove,label,row[7])
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON
  obj.position=Vector3((i-(n-1)*.5)*2.,0.,0.)
  shop.add_child(obj)
  maximum=maxf(maximum,obj.get_aabb().end.y)
  test(obj.mesh.get_surface_count()==1,"single surface "+key)
  test(obj.get_aabb().position.x>-.998 and obj.get_aabb().end.x<.998,"grid footprint")
 var reach=row[4] if mode!="icons" else 2.013 if row[0].ends_with("shrub") else 2.258
 var pivot=Vector3(0.,maximum*.491,0.)
 if "_working" in row[0]:pivot=Vector3(0.,1.244,.269)
 var ray=Vector3(sin(row[2])*cos(row[3]),sin(row[3]),cos(row[2])*cos(row[3]))
 if row[6]:
  camera.projection=Camera3D.PROJECTION_ORTHOGONAL
  camera.size=reach
  camera.position=pivot+ray*7.7
 else:
  camera.projection=Camera3D.PROJECTION_PERSPECTIVE
  camera.fov=31.6
  camera.position=pivot+ray*(reach*.5/tan(deg_to_rad(camera.fov*.5)))
 camera.look_at(pivot)

func _process(_dt):
 if not todo:return false
 var row=frames[index]
 if tick==0:prepare(row)
 RenderingServer.force_draw(false,1./60.)
 if tick==3:
  var view=target.get_texture().get_image()
  test(view.get_size()==target.size,"size")
  var file=out.path_join(("" if prefix=="-" else prefix+"_")+row[0]+".png")
  test(view.save_png(file)==OK,"save")
  print("Photograph ",file.get_file())
  index+=1
  tick=-1
  if index==frames.size():
   todo=false
   print("BAY ",tests," checks ",errors," errors")
   quit(1 if errors else 0)
 tick+=1
 return false

