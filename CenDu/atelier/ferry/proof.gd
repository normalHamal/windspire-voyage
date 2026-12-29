## Reproduce the title sky and shadows in a small external preview window.
## Any framing shot is a real live camera, no background still or light baked into the dock.
extends SceneTree
const Quay=preload("res://pier/quay.gd")
const SkyPaint=preload("res://shaders/summit.gdshader")
const SHOTS=[
 ["shore",Vector3(7.766,4.422,13.91),Vector3(.06,2.104,.254),42.7,1.2],
 ["house",Vector3(.22,2.51,11.331),Vector3(-.157,2.512,-.1),49.8,1.09],
 ["start",Vector3(.216,1.76,-1.2),Vector3(.061,1.386,5.023),56.,.0],
 ["retreat",Vector3(.347,1.981,2.574),Vector3(.37,1.921,8.),56.,1.12],
 ["exit",Vector3(.216,2.54,8.16),Vector3(.216,2.97,36.16),56.,2.54],
 ["return",Vector3(.216,2.54,8.16),Vector3(.0,1.586,-.68),54.,3.08],
 ["dock",Vector3(1.4,1.6,-3.87),Vector3(1.139,1.17,-12.57),54.,3.26],
 ["horizon",Vector3(.61,1.17,.82),Vector3(-.11,1.376,-10.87),48.,4.03],
 ["hero",Vector3(.14,1.468,2.962),Vector3(-.071,1.024,-.751),43.6,5.43],
 ["backs",Vector3(-.23,1.475,-3.227),Vector3(.0,1.146,.11),47.1,6.12],
 ["bridge",Vector3(3.55,1.561,6.917),Vector3(.0,1.411,-.687),54.4,7.2],
 ["sea",Vector3(-8.448,1.747,-12.953),Vector3(.0,2.318,.0),42.3,3.8],
 ["sign",Vector3(-1.04,2.041,5.166),Vector3(.0,3.831,2.4),33.7,2.37],
 ["mist",Vector3(-.144,1.451,.839),Vector3(-3.352,2.164,-2.44),48.6,.917],
 ["post",Vector3(1.16,1.588,.202),Vector3(3.571,1.257,1.872),52.3,4.09],
 ["luggage",Vector3(-1.147,1.311,-1.541),Vector3(-2.961,.531,-2.783),41.9,3.071],
 ["documents",Vector3(1.66,1.619,.546),Vector3(2.761,.514,-1.176),38.,.14],
 ["winch",Vector3(-2.057,1.127,.475),Vector3(-3.668,.639,-.049),46.4,1.86],
 ["floor",Vector3(.781,.48,1.189),Vector3(-.19,.04,-.213),47.3,1.439],
 ["chain",Vector3(2.23,1.761,-5.161),Vector3(3.67,2.041,-2.893),42.3,2.013],
 ["tail",Vector3(4.077,2.47,5.331),Vector3(3.544,2.668,2.812),46.5,2.28],
 ["tailwind",Vector3(4.077,2.47,5.331),Vector3(3.544,2.668,2.812),46.5,5.93],
 ["gable",Vector3(11.922,5.27,1.597),Vector3(3.365,4.71,.31),39.4,.48],
 ["roof",Vector3(2.458,10.78,9.283),Vector3(.153,4.37,.215),47.8,7.893],
 ["wood",Vector3(.764,1.31,.792),Vector3(-1.611,4.15,-1.533),67.9,2.913],
 ["cut",Vector3(-.967,8.154,1.818),Vector3(.0,.678,.097),55.3,.731],
]
var pass_count=0
var failures=0
var target=SubViewport.new()
var studio=Node3D.new()
var camera=Camera3D.new()
var sky=ShaderMaterial.new()
var sun=DirectionalLight3D.new()
var bounce=DirectionalLight3D.new()
var roof=Quay.new()
var env=Environment.new()
var dest=""
var prefix=""
var filters=[]
func _initialize():start.call_deferred()
func check(outcome:bool,message:String):
 pass_count+=1
 if not outcome:failures+=1;printerr("FAIL ",message)
func light():
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky.shader=SkyPaint
 env.sky.sky_material=sky
 env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
 env.sky.radiance_size=Sky.RADIANCE_SIZE_32
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d1dfef")
 env.ambient_light_energy=.504
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_depth_begin=4.7
 env.fog_depth_end=82.
 env.fog_depth_curve=.886
 env.fog_density=.928
 env.fog_light_color=Color("ccb99b")
 env.fog_light_energy=.938
 env.fog_sky_affect=.092
 env.fog_sun_scatter=.157
 env.fog_height=-3.7
 env.fog_height_density=.096
 sky.set_shader_parameter("zenith",Color("215070"))
 sky.set_shader_parameter("air",Color("779db8"))
 sky.set_shader_parameter("mist",Color("f6e3c2"))
 var ambience=WorldEnvironment.new()
 ambience.environment=env
 studio.add_child(ambience)
 studio.add_child(sun)
 sun.light_color=Color("ffdfb7")
 sun.light_energy=1.097
 sun.rotation_degrees=Vector3(-23.,-137.,.0)
 studio.add_child(bounce)
 bounce.light_color=Color("c2d9f3")
 bounce.light_energy=.486
 bounce.rotation_degrees=Vector3(-28.,-34.,.0)
 sky.set_shader_parameter("sun_dir",sun.transform.basis.z)
 sun.shadow_enabled=true
 sun.shadow_normal_bias=1.52
 sun.shadow_bias=.069
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_max_distance=36.
 sun.directional_shadow_split_1=.246
 sun.directional_shadow_split_2=.283
 sun.directional_shadow_split_3=.564
func start():
 var argv=OS.get_cmdline_user_args()
 prefix=argv[1]
 dest=argv[0]
 var width=int(argv[2])
 filters=Array(argv.slice(3))
 DirAccess.make_dir_recursive_absolute(dest)
 target.size=Vector2i(width,roundi(width*9./16.))
 target.msaa_3d=Viewport.MSAA_4X
 target.own_world_3d=true
 target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(target)
 target.add_child(studio)
 studio.add_child(camera)
 camera.current=true
 camera.near=.045
 camera.far=190.
 studio.add_child(roof)
 roof.setup()
 light()
 await process_frame
 for frame in SHOTS:
  if not filters.is_empty() and frame[0] not in filters:continue
  camera.position=frame[1]
  camera.look_at(frame[2])
  camera.fov=frame[3]
  roof.canopy(frame[0]!="cut")
  roof.pose(frame[4])
  sky.set_shader_parameter("clock",frame[4])
  for i in 3:
   await process_frame
   RenderingServer.force_draw(false,1./60.)
  var image=target.get_texture().get_image()
  check(image.get_size()==target.size,"dimensions")
  var file=dest.path_join(prefix+"_"+frame[0]+".png")
  check(image.save_png(file)==OK,"save "+file)
  print("QUAY ",file.get_file()," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)," batches incl sky + shadow passes / ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)," primitives")
  await process_frame
 print("PIER VIEW ",pass_count," checks ",failures," failures")
 quit(int(failures>0))

