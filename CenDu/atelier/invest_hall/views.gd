## Local previews. No light, stamp or camera is bundled into the hall script.
extends SceneTree
const Hall := preload("res://invest_hall/atrium.gd")
const FRAMES:=[
 ["intro",Vector3(2.316,1.644,.253),Vector3(0.,1.412,.018),29.72,0,.5],
 ["give",Vector3(.236,1.34,-.046),Vector3(-.083,1.17,0.),27.3,0,3.12],
 ["read",Vector3(.782,1.552,.236),Vector3(-.042,1.513,-.318),31.8,0,4.91],
 ["look",Vector3(.193,1.654,.103),Vector3(-.025,1.686,-.433),23.8,0,7.3],
 ["reply",Vector3(.391,1.68,-.256),Vector3(0.,1.61,.448),32.74,0,8.92],
 ["end",Vector3(2.11,1.512,-.296),Vector3(0.,1.444,0.),30.85,0,10.45],
 ["master",Vector3(2.32,1.64,.32),Vector3(0.,1.42,0.),31.,0,.913],
 ["bearer",Vector3(.43,1.68,.226),Vector3(0.,1.68,-.39),16.,0,5.731],
 ["resident",Vector3(.68,1.67,-.35),Vector3(0.,1.58,.429),21.,1,1.372],
 ["floor",Vector3(2.22,2.317,-1.21),Vector3(-.6,.37,.14),56.,0,1.32],
 ["side",Vector3(1.627,1.645,.313),Vector3(-.231,1.149,-.101),36.,0,3.094],
 ["close",Vector3(.209,1.239,.201),Vector3(-.081,1.156,-.004),18.,0,3.141],
 ["pour",Vector3(.587,1.369,-.137),Vector3(.479,1.121,.021),29.,1,4.321],
 ["bowl",Vector3(.887,1.158,.279),Vector3(.501,1.137,.027),23.,3,4.321],
 ["quill",Vector3(-.164,1.456,.253),Vector3(-.453,1.098,.031),27.,2,1.73],
 ["portrait",Vector3(.882,1.512,-.341),Vector3(.02,1.48,.651),31.,4,2.113],
 ["hero",Vector3(.739,1.598,.424),Vector3(.048,1.547,-.646),32.,5,7.879],
 ["door",Vector3(-1.026,1.696,.784),Vector3(3.4,1.537,0.),61.,6,8.613],
 ["window",Vector3(.881,1.537,.0),Vector3(-3.46,1.74,.217),47.,2,5.3],
 ["lattice",Vector3(-1.635,1.516,-1.321),Vector3(-3.61,1.673,-2.124),46.,4,.18],
 ["lamp",Vector3(-.723,1.887,1.743),Vector3(-1.777,1.864,2.749),52.,3,.771],
 ["bell",Vector3(-1.631,2.224,-.741),Vector3(-2.807,2.21,-1.336),32.,6,4.713],
 ["stacks",Vector3(-1.746,1.398,-1.476),Vector3(-2.681,1.651,-2.939),57.,0,5.651],
 ["north",Vector3(0.,1.63,.148),Vector3(.0,1.609,-3.18),51.,1,4.181],
 ["south",Vector3(-.407,1.653,-.426),Vector3(.021,1.596,3.156),42.,2,1.818],
 ["vault",Vector3(1.757,1.141,.638),Vector3(-1.46,3.091,-.382),72.,6,8.411],
 ["upper",Vector3(.071,1.712,.091),Vector3(-2.861,2.697,-1.894),33.,5,4.571],
 ["inside",Vector3(3.241,1.932,-.136),Vector3(-.464,1.346,.164),63.,0,2.934],
 ["open",Vector3(2.187,1.997,.918),Vector3(-.458,1.11,-.712),67.,0,7.00],
 ["outside",Vector3(8.729,5.846,9.621),Vector3(0.,2.388,.0),39.,0,2.374,true],
 ["outside2",Vector3(-7.8,3.861,10.22),Vector3(.0,2.49,.0),39.,6,1.053,true],
 ["facade",Vector3(10.235,2.318,.0),Vector3(.0,2.396,.0),43.,4,2.783,true],
 ["tiles",Vector3(-3.176,4.214,-5.991),Vector3(-2.413,4.104,-3.485),48.,0,6.54,true],
 ["sky",Vector3(-2.112,1.826,.231),Vector3(-14.361,2.162,-.316),24.,0,7.702],
 ["cut",Vector3(5.871,10.45,6.321),Vector3(.0,.361,.0),43.,2,5.06,true],
 ["top",Vector3(.087,13.68,-.17),Vector3(.0,.0,.0),39.,6,5.106,true],
 ["bypass",Vector3(7.013,3.43,-.1),Vector3(.0,.597,.0),47.,1,4.01,true],
 ["full",Vector3(6.101,2.32,-.161),Vector3(.0,1.314,.0),55.,1,4.42,true],
 ["night",Vector3(2.01,1.571,.361),Vector3(-.129,1.52,.363),41.,3,10.041,true],
]
var window:=SubViewport.new()
var scene:=Node3D.new()
var lens:=Camera3D.new()
var hall:=Hall.new()
var env:=Environment.new()
var light:DirectionalLight3D
var rim:DirectionalLight3D
var signets:=[]
var folder:=""
var label:=""
var options:=[]
var snapshots:={}
var passed:=0
var failed:=0

func verify(value:bool,message:String)->void:
 if value: passed+=1
 else:
  failed+=1
  push_error(message)

func _initialize()->void:
 call_deferred("run")

func emit(direction:Vector3,tint:String,strength:float,cast:bool=false)->DirectionalLight3D:
 var l:=DirectionalLight3D.new()
 l.light_color=Color(tint)
 l.light_energy=strength
 scene.add_child(l)
 l.look_at(-direction)
 if cast:
  l.shadow_enabled=true
  l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  l.directional_shadow_max_distance=4.9
  l.directional_shadow_fade_start=.92
  l.shadow_normal_bias=.67
  l.shadow_bias=.037
  l.shadow_blur=1.41
  l.light_angular_distance=.71
 return l

func illumination()->void:
 var backdrop:=WorldEnvironment.new()
 backdrop.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("90afc5")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d2e0ec")
 env.ambient_light_energy=.425
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_white=3.03
 env.tonemap_exposure=1.046
 if ResourceLoader.exists("res://desk/room.gdshader"):
  var sky:=Sky.new()
  var mat:=ShaderMaterial.new()
  mat.shader=load("res://desk/room.gdshader")
  sky.sky_material=mat
  sky.process_mode=Sky.PROCESS_MODE_QUALITY
  sky.radiance_size=Sky.RADIANCE_SIZE_128
  env.sky=sky
  env.background_mode=Environment.BG_SKY
  env.ambient_light_color=Color("c4d6e2")
  env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 scene.add_child(backdrop)
 light=emit(Vector3(-.867,.736,-1.049),"ffe9d9",.657,true)
 rim=emit(Vector3(.26,.43,-.51),"c1d7f8",.431)
 emit(Vector3(-.252,.534,.871),"ffe2c3",.913)

func setup()->void:
 var argv:=OS.get_cmdline_user_args()
 folder=argv[0].path_join("boards")
 DirAccess.make_dir_recursive_absolute(folder)
 label=argv[1]
 var width:=int(argv[2])
 options=Array(argv.slice(3))
 window.size=Vector2i(width,roundi(width*.5625))
 window.own_world_3d=true
 window.msaa_3d=Viewport.MSAA_4X if options.has("hq") else Viewport.MSAA_2X
 window.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(window)
 window.add_child(scene)
 scene.add_child(lens)
 lens.current=true
 lens.near=.014
 lens.far=52.
 scene.add_child(hall)
 hall.setup()
 illumination()
 if ResourceLoader.exists("res://signets/seals.gd") and not options.has("plain"):
  var source=load("res://signets/seals.gd")
  for key in Hall.ORDER:
   var seal=source.create(key)
   verify(is_instance_valid(seal),"seal "+key)
   if not seal: continue
   seal.position=Hall.SEAT
   seal.rotation.y=PI
   scene.add_child(seal)
   signets.append(seal)
 for k in ["plain","hq"]:options.erase(k)
 verify(hall._wood.shader.get_shader_uniform_list().size()>=6,"finish compiled")
 verify(hall._nodes.size()==25,"all carpentry")

func run()->void:
 setup()
 await process_frame
 if failed:
  quit(1)
  return
 for a in FRAMES:
  if not options.is_empty() and a[0] not in options:continue
  var key:String=a[0]
  var district:int=a[4]
  var sec:float=a[5]
  lens.position=a[1]
  lens.look_at(a[2])
  lens.fov=a[3]
  hall.setup(Hall.ORDER[district])
  hall.builder(a.size()>6 and a[6])
  env.background_mode=Environment.BG_COLOR if a.size()>6 else Environment.BG_SKY
  hall.cutaway(key in ["cut","top","bypass"])
  hall.seek(sec)
  for i in signets.size():signets[i].visible=(i==district)
  if key=="night":
   light.light_energy=.14
   rim.light_energy=.151
   env.ambient_light_energy=.35
   env.background_color=Color("334957")
  for i in 3:
   await process_frame
   RenderingServer.force_draw(false,1./60.)
  var picture:=window.get_texture().get_image()
  verify(picture.get_size()==window.size,"rendered size")
  var file:=folder.path_join(label+"_"+key+".png")
  verify(picture.save_png(file)==OK,"save")
  var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
  var count:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
  snapshots[key]=[calls,count]
  print(key,"   ",calls," calls  ",count," triangles")
  await process_frame
 var f:=FileAccess.open(folder.path_join(label+".json"),FileAccess.WRITE)
 f.store_string(JSON.stringify(snapshots))
 f.close()
 print("Hall review ",passed," passed ",failed," failed")
 quit(int(failed>0))
