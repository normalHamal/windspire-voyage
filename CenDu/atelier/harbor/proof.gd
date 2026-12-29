## Plate cameras for the architecture department. The finale owns its actual
## sea, sky, weather, post light, motion, focus, actors and optical effects.
extends SceneTree
const Wharf=preload("res://harbor/wharf.gd")
const SkyPaint=preload("res://shaders/summit.gdshader")
const SHOTS=[
 ["moor",Vector3(.35,2.11,33.8),Vector3(-.48,2.65,28.5),43.,.0,.0],
 ["voices",Vector3(1.45,15.2,34.),Vector3(.0,12.8,20.),48.,1.,1.],
 ["all",Vector3(.0,33.63,79.14),Vector3(.0,12.63,-21.36),44.8,.0,.0],
 ["night",Vector3(.0,32.38,77.411),Vector3(.0,12.63,-21.36),44.8,1.,1.],
 ["near",Vector3(.244,2.811,11.882),Vector3(.0,3.42,-3.68),39.5,.0,.0],
 ["copper",Vector3(.64,2.897,13.273),Vector3(-.554,3.16,-2.7),37.,1.,.24],
 ["slip",Vector3(-4.285,1.471,4.583),Vector3(-2.042,1.478,-.347),42.,.0,.0],
 ["stew",Vector3(4.774,2.542,3.684),Vector3(.364,1.46,-2.414),44.,.0,.0],
 ["mark",Vector3(-3.167,3.041,2.838),Vector3(-2.694,3.407,-.361),44.,.0,.0],
 ["beacon",Vector3(4.379,23.794,11.025),Vector3(16.8,22.123,-23.461),49.,.0,.0],
 ["lantern",Vector3(27.683,27.54,-9.241),Vector3(16.66,26.86,-23.337),54.3,1.,1.],
 ["clock",Vector3(-22.134,20.943,6.843),Vector3(-33.247,17.621,-24.4),57.,.0,.0],
 ["light",Vector3(-26.341,25.341,-10.072),Vector3(-32.836,24.763,-23.726),39.,1.,.303],
 ["sampan",Vector3(35.894,3.93,10.284),Vector3(30.68,2.68,-.463),34.,.0,.0],
 ["blue",Vector3(26.217,2.648,11.488),Vector3(30.176,2.538,-.428),41.,1.,.499],
 ["forge",Vector3(-53.371,11.424,11.332),Vector3(-53.907,12.271,-28.599),43.,.0,.0],
 ["hoist",Vector3(60.167,17.662,-12.8),Vector3(52.771,19.938,-37.986),47.,.0,.0],
 ["court",Vector3(-36.022,2.164,14.273),Vector3(-32.763,6.341,-11.824),41.,.0,.0],
 ["shore",Vector3(-13.671,6.921,-4.612),Vector3(-15.928,5.083,-21.831),48.,.0,.0],
 ["stair",Vector3(18.083,3.516,9.382),Vector3(16.472,4.117,-9.918),37.2,.0,.0],
 ["side",Vector3(-38.343,18.692,21.746),Vector3(8.497,12.021,-18.718),48.,.0,.0],
 ["look",Vector3(-9.383,41.744,-9.118),Vector3(9.937,5.683,-25.468),58.,.0,.0],
 ["avenue",Vector3(3.811,3.131,-1.19),Vector3(2.114,3.47,-7.71),53.,.0,.0],
 ["vane",Vector3(-3.981,7.362,3.315),Vector3(-2.264,4.406,-.619),43.,.0,.0],
 ["tilt",Vector3(.0,1.417,-2.311),Vector3(1.638,6.47,-7.682),62.,.0,.0],
 ["sand",Vector3(4.809,2.03,3.457),Vector3(.0,.786,-.104),42.,.0,.0],
]
const TEMP_SEA="""
shader_type spatial;
render_mode cull_disabled,unshaded;
uniform float night=.0;
varying vec3 site;
void vertex(){
 site=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec3 eye=normalize(CAMERA_POSITION_WORLD-site);
 float f=pow(1.-clamp(eye.y,.0,1.),3.821);
 vec2 p=site.xz;
 float w=.6*sin(p.y*9.526+p.x*.56+.67*sin(p.x*.863+p.y*.571))+.4*sin(p.y*12.378-p.x*.674);
 float d=1./(1.+.516*fwidth(p.y*8.));
 vec3 surface=mix(vec3(.091,.239,.28),vec3(.032,.085,.163),night);
 vec3 glimmer=mix(vec3(.756,.686,.556),vec3(.117,.201,.331),night);
 ALBEDO=mix(surface,glimmer,clamp(f*(.661+.222*w*d)+.112*w*d,.0,1.));
}
"""
var target=SubViewport.new()
var studio=Node3D.new()
var camera=Camera3D.new()
var sky=ShaderMaterial.new()
var water=ShaderMaterial.new()
var sun=DirectionalLight3D.new()
var harbor=Wharf.new()
var env=Environment.new()
var dest=""
var prefix=""
var filters=[]
var errors=0
var total=0
var grade=2
var shadow=false
var meters={}
var log_assets=false
func _initialize():start.call_deferred()
func check(ok:bool,label:String):
 total+=1
 if not ok:errors+=1;printerr("FAIL ",label)
func lights():
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 sky.shader=SkyPaint
 env.sky.sky_material=sky
 env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
 env.sky.radiance_size=Sky.RADIANCE_SIZE_32
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_white=5.5
 env.tonemap_exposure=1.08
 env.fog_enabled=true
 env.fog_mode=Environment.FOG_MODE_DEPTH
 env.fog_depth_begin=5.63
 env.fog_depth_curve=1.252
 env.fog_light_energy=1.
 env.fog_sky_affect=.081
 env.fog_sun_scatter=.023
 var backdrop=WorldEnvironment.new()
 backdrop.environment=env
 studio.add_child(backdrop)
 studio.add_child(sun)
 sun.shadow_enabled=shadow
 sun.shadow_normal_bias=1.081
 sun.shadow_bias=.07
 sun.directional_shadow_blend_splits=true
 sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 sun.directional_shadow_max_distance=87.
 sun.directional_shadow_split_1=.447
 var ocean=MeshInstance3D.new()
 water.shader=Shader.new()
 water.shader.code=TEMP_SEA
 ocean.mesh=PlaneMesh.new()
 ocean.mesh.size=Vector2(776.,776.)
 ocean.material_override=water
 ocean.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 studio.add_child(ocean)
func stage(night:float,wave:float,seconds:float,tide:float):
 var dark=night>.5
 env.ambient_light_color=Color("7995c7") if dark else Color("bfd8eb")
 env.ambient_light_energy=.337 if dark else .545
 env.fog_light_color=Color("50658d") if dark else Color("eabf91")
 env.fog_depth_end=192. if dark else 185.
 env.fog_density=.604 if dark else .711
 env.fog_light_energy=.658 if dark else .893
 var ray=Vector3(.326,.298,-1.) if dark else Vector3(-.164,.138,-1.)
 sun.look_at(-Vector3(ray.x,.543 if dark else .247,ray.z))
 sun.light_color=Color("9cb9e3") if dark else Color("ffd39a")
 sun.light_energy=.56 if dark else 1.15
 sky.set_shader_parameter("zenith",Color("132944") if dark else Color("6186a1"))
 sky.set_shader_parameter("air",Color("46658b") if dark else Color("afc6cb"))
 sky.set_shader_parameter("mist",Color("6787aa") if dark else Color("fcd39a"))
 sky.set_shader_parameter("sun_dir",ray.normalized())
 sky.set_shader_parameter("starlight",night)
 sky.set_shader_parameter("clock",seconds)
 water.set_shader_parameter("night",night)
 harbor.pose(seconds,night,wave,tide)
func read_settings():
 var argv=OS.get_cmdline_user_args()
 dest=argv[0].path_join("screens")
 prefix=argv[1]
 var width=int(argv[2])
 filters=Array(argv.slice(3))
 if "low" in filters:grade=0;filters.erase("low")
 if "mid" in filters:grade=1;filters.erase("mid")
 if "shadow" in filters:shadow=true;filters.erase("shadow")
 if "log" in filters:log_assets=true;filters.erase("log")
 DirAccess.make_dir_recursive_absolute(dest)
 target.size=Vector2i(width,roundi(width*9./16.))
 target.msaa_3d=Viewport.MSAA_2X if grade>0 else Viewport.MSAA_DISABLED
 target.own_world_3d=true
 target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(target)
 target.add_child(studio)
 studio.add_child(camera)
 camera.current=true
 camera.near=.046
 camera.far=384.
 studio.add_child(harbor)
 harbor.setup(grade)
 lights()
func draw_view(k:String,night:float,wave:float,seconds:float=4.157,tide:float=.0):
 stage(night,wave,seconds,tide)
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false,1./60.)
 var picture=target.get_texture().get_image()
 check(picture.get_size()==target.size,"Camera pixel size "+k)
 var file=dest.path_join(prefix+"_"+k+".png")
 check(picture.save_png(file)==OK,"Saved "+k)
 var calls=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
 var count=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
 meters[k]=[calls,count]
 print("CAMERA ",file.get_file()," ",calls," calls ",count," prims / ",Wharf.lit(wave)," started")
 await process_frame
func start():
 read_settings()
 await process_frame
 for m in [harbor.masonry,harbor.cloth,harbor.windows,harbor.aura,harbor.farshore,water]:
  check(m.shader.get_shader_uniform_list().size()>0,"Shader "+m.shader.resource_path)
 if errors>0:quit(1);return
 for shot in SHOTS:
  if not filters.is_empty() and shot[0] not in filters:continue
  camera.position=shot[1]
  camera.look_at(shot[2])
  camera.fov=shot[3]
  await draw_view(shot[0],shot[4],shot[5])
 if "cuts" in filters:
  var clock:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(dest.get_base_dir().path_join("ledger/curves.json")))
  for name in ["moor","voices"]:
   for t in ([.7,3.8,4.56,5.9,6.9,8.1,9.4,11.8] if name=="moor" else [1.4,3.8,4.38,5.1,6.9,7.8,9.11,12.3]):
    var current:Dictionary=clock[name][roundi(t*30.)]
    camera.position=Vector3(current.eye[0],current.eye[1],current.eye[2])
    camera.look_at(Vector3(current.target[0],current.target[1],current.target[2]))
    camera.fov=current.fov
    await draw_view(name+"_"+str(roundi(t*100)),1. if name=="voices" else .0,current.wave,current.clock,current.tide)
 if "wave" in filters:
  camera.position=Vector3(-6.68,23.827,72.75)
  camera.look_at(Vector3(-.56,11.486,-13.634))
  camera.fov=45.46
  var states=[0.]+Wharf.LAST
  for k in range(8):
   var value=clampf(Wharf.ignition(int(states[k]))+.00035,.0,1.) if k>0 else .0
   if k==7:value=1.
   await draw_view("overture_"+str(k),1.,value)
 var pin=FileAccess.open(dest.path_join(prefix+".json"),FileAccess.WRITE)
 pin.store_string(JSON.stringify(meters))
 pin.close()
 check(not meters.is_empty(),"At least one plate")
 print("GUITING PREVIEW ",total," checks ",errors," errors")
 quit(int(errors>0))
