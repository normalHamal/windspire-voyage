## Independent close-up test. The game supplies the actual paper, lights and animation.
extends SceneTree
const Case:=preload("res://sealcase/case.gd")
const PLATE := [
 ["front",Vector3(.025,.77,.681),Vector3(.025,.067,-.043),22.,1.],
 ["left",Vector3(-.28,.674,.59),Vector3(.009,.062,-.05),25.,1.],
 ["high",Vector3(.027,.851,.38),Vector3(.025,.051,-.051),23.7,1.],
 ["lid",Vector3(-.207,.49,.653),Vector3(.015,.037,.0),22.8,.0],
 ["course",Vector3(-.043,.31,.275),Vector3(.0,.109,-.147),25.,1.],
 ["silk",Vector3(.133,.248,.173),Vector3(.048,.023,.004),27.,1.],
 ["ink",Vector3(.287,.243,.137),Vector3(.19,.01,-.002),29.,1.],
 ["eye",Vector3(.051,.11,.311),Vector3(.0,.038,.079),22.,.0],
 ["hinges",Vector3(-.153,.19,-.49),Vector3(-.032,.037,-.032),29.,.0],
 ["crest",Vector3(.0,.34,.087),Vector3(.0,.077,.0),24.1,.0],
 ["jewel",Vector3(-.097,.157,.124),Vector3(-.069,.041,.019),28.,1.],
 ["margin",Vector3(.212,.123,.242),Vector3(.111,.034,.051),26.3,.0],
 ["latch",Vector3(-.081,.143,.298),Vector3(.0,.047,.079),24.6,.144],
 ["lift",Vector3(-.129,.488,.604),Vector3(.029,.068,.0),27.,.451],
 ["peak",Vector3(.159,.531,.491),Vector3(.025,.081,-.027),30.2,.77],
 ["lip",Vector3(.213,.119,.123),Vector3(.19,.019,.037),25.4,1.],
]
var target:=SubViewport.new()
var setpiece:=Node3D.new()
var camera:=Camera3D.new()
var box:=Case.new()
var env:=Environment.new()
var shadows:=false
var seals:=false
var dark:=false
var desk_room:=false
var original:=false
var hero:=false
var destination:=""
var label:=""
var settings:=[]
var stats:={}
var good:=0
var bad:=0
var tracked:=[]
func test(q:bool,what:String)->void:
 if q:good+=1
 else:
  push_error(what)
  bad+=1

func _initialize()->void:
 call_deferred("start")

func lamp(direction:Vector3,tint:String,energy:float,shadow:bool=false)->DirectionalLight3D:
 var l:=DirectionalLight3D.new()
 l.light_color=Color(tint)
 l.light_energy=energy
 setpiece.add_child(l)
 l.look_at(-direction)
 if shadow:
  l.shadow_enabled=true
  l.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  l.directional_shadow_max_distance=1.62
  l.directional_shadow_fade_start=.917
  l.shadow_normal_bias=1.43
  l.shadow_blur=1.78
  l.shadow_bias=.066
 return l

func room()->void:
 var backdrop:=WorldEnvironment.new()
 backdrop.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("40556a")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d2e0ec")
 env.ambient_light_energy=.31 if dark else .55
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_white=5.5
 env.tonemap_exposure=1.03
 setpiece.add_child(backdrop)
 if desk_room:
  var sky:=Sky.new()
  var mat:=ShaderMaterial.new()
  mat.shader=load("res://desk/room.gdshader")
  sky.sky_material=mat
  sky.radiance_size=Sky.RADIANCE_SIZE_256
  sky.process_mode=Sky.PROCESS_MODE_QUALITY
  env.background_mode=Environment.BG_SKY
  env.sky=sky
  env.ambient_light_color=Color("dddbe3")
  env.ambient_light_energy=.32
  env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
  env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
  env.tonemap_white=3.82
  env.tonemap_exposure=1.055
  var main:=lamp(Vector3(-.887,.97,.36),"ffdfb0",1.06,shadows)
  main.light_angular_distance=1.55
  lamp(Vector3(.67,.62,-.82),"cce8ff",.53)
  lamp(Vector3(-.295,.37,-.928),"ffba71",.21)
 else:
  lamp(Vector3(-.77,.896,.267),"ffe3bb",1.18 if not dark else .87,shadows)
  lamp(Vector3(.273,.38,-.536),"add8f1",.297)
 var desk:=MeshInstance3D.new()
 desk.mesh=PlaneMesh.new()
 desk.mesh.size=Vector2(5.,5.)
 var cloth:=StandardMaterial3D.new()
 cloth.albedo_color=Color("283943")
 cloth.roughness=.861
 desk.material_override=cloth
 desk.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 setpiece.add_child(desk)

func prepare()->void:
 var args:=OS.get_cmdline_user_args()
 destination=args[0].path_join("boards")
 DirAccess.make_dir_recursive_absolute(destination)
 label=args[1]
 var width:=int(args[2])
 settings=Array(args.slice(3))
 shadows=settings.has("shadow")
 seals=settings.has("signets")
 dark=settings.has("dark")
 hero=settings.has("hero")
 desk_room=settings.has("room")
 original=settings.has("original")
 for key in ["shadow","signets","dark","hero","room","original"]:settings.erase(key)
 target.size=Vector2i(width,roundi(width*.75))
 target.msaa_3d=Viewport.MSAA_4X if hero else Viewport.MSAA_2X
 target.own_world_3d=true
 target.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(target)
 target.add_child(setpiece)
 setpiece.add_child(camera)
 camera.current=true
 camera.near=.015
 camera.far=3.4
 room()
 setpiece.add_child(box)
 box.setup()
 var ink:=Case.ink()
 var lid:=Case.cap()
 setpiece.add_child(ink)
 setpiece.add_child(lid)
 ink.position=Vector3(.19,.0,.037)
 lid.position=Vector3(.19,.0,-.042)
 if seals:
  var unit=load("res://signets/seals.gd")
  for j in 7:
   var seal=unit.create(Case.PLACES[j])
   test(is_instance_valid(seal),"seal "+Case.PLACES[j])
   if is_instance_valid(seal):box.slot(j).add_child(seal)
 for ob:MeshInstance3D in setpiece.find_children("*","MeshInstance3D",true,false):
  if ob.material_override is ShaderMaterial:
   test(ob.material_override.shader.get_shader_uniform_list().size()>0,"shader "+ob.name)
   if original and ob.material_override.shader.resource_path.ends_with("inlay.gdshader"):
    ob.material_override.set_shader_parameter("adaptation",.0)
   tracked.append(ob)
 test(tracked.size()==(12 if seals else 5),"asset batches")

func start()->void:
 prepare()
 await process_frame
 if bad:
  quit(1)
  return
 for k in PLATE:
  if not settings.is_empty() and k[0] not in settings:continue
  camera.position=k[1]
  camera.look_at(k[2])
  camera.fov=k[3]
  box.pose(k[4])
  for i in 3:
   await process_frame
   RenderingServer.force_draw(false,1./60.)
  var pic:=target.get_texture().get_image()
  test(pic.get_size()==target.size,"viewport")
  var file:=destination.path_join(label+"_"+k[0]+".png")
  test(pic.save_png(file)==OK,"wrote image")
  var calls:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
  var count:=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
  stats[k[0]]=[calls,count]
  print(file.get_file(),"   ",calls," calls  ",count," triangles")
  await process_frame
 var receipt:=FileAccess.open(destination.path_join(label+".json"),FileAccess.WRITE)
 receipt.store_string(JSON.stringify(stats))
 receipt.close()
 print("Sealcase optics ",good," passed, ",bad," failed")
 quit(int(bad>0))
