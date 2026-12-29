## Private rehearsal camera. Uses the same Node3D API as the scene's host.
## Capture slots are explicit frame numbers. The caller owns the one die.
extends SceneTree

const Grantor=preload("res://invest_resident/grantor.gd")
const Seals=preload("res://signets/seals.gd")
const Hall=preload("res://invest_hall/atrium.gd")
var film:=SubViewport.new()
var camera:=Camera3D.new()
var award:=Grantor.new()
var room:=Hall.new()
var stamp:Node3D
var target:String
var where:String
var count:=0

func _initialize():
 call_deferred("run")

func light(source:Vector3,tint:String,strength:float,shade:=false):
 var key:=DirectionalLight3D.new()
 film.add_child(key)
 key.light_color=Color(tint)
 key.light_energy=strength
 key.look_at(-source.normalized(),Vector3.UP)
 key.shadow_enabled=shade
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 key.directional_shadow_max_distance=4.6
 key.shadow_bias=.043
 key.shadow_normal_bias=1.19
 key.shadow_opacity=.82
 key.light_angular_distance=.9

func stage(w:int):
 film.size=Vector2i(w,roundi(float(w)*.5625))
 film.own_world_3d=true
 film.msaa_3d=Viewport.MSAA_4X
 film.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(film)
 var world:=WorldEnvironment.new()
 var env:=Environment.new()
 world.environment=env
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("73818c")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("bebfcb")
 env.ambient_light_energy=.46
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_white=1.99
 env.tonemap_exposure=.95
 film.add_child(world)
 light(Vector3(-.404,.703,-.828),"ffebd5",.85,true)
 light(Vector3( .801,.319,-.607),"d8f0ff",.234)
 light(Vector3(-.625,.487, .661),"fff0cf",.836)
 camera.near=.004
 camera.far=24.
 film.add_child(camera)
 camera.make_current()
 film.add_child(room)
 room.setup(target)
 film.add_child(award)
 if not award.setup(target):
  push_error("No resident "+target)
  quit(90)
  return false
 stamp=Seals.create(target)
 if stamp==null:
  push_error("No seal "+target)
  quit(91)
  return false
 film.add_child(stamp)
 return true

func sight(from:Vector3,to:Vector3,lens:float):
 camera.position=from
 camera.fov=lens
 camera.look_at(to,Vector3.UP)
 camera.force_update_transform()
 camera.reset_physics_interpolation()

func expose(take:String,frame:float):
 var seconds:=(frame-1.)/30.
 room.seek(seconds)
 award.seek(seconds)
 stamp.global_transform=award.die()
 stamp.visible=frame<117.
 var die:=stamp.global_position
 var eye:=award.eye()
 var middle:=Vector3(.0,1.459,.367)
 var hand:Vector3=award.sk.global_transform*award.sk.get_bone_global_pose(award.sk.find_bone("hand_l")).origin
 match take:
  "attest":sight(Vector3(.441,1.512,-.889),Vector3(-.014,1.55,.391),37.2)
  "sign":sight(die+Vector3(.12,.069,-.246),die+Vector3(.0,.031,.0),34.7)
  "vow":sight(Vector3(.399,1.551,-.729),Vector3(-.017,1.536,.398),35.9)
  "book":sight(Vector3(.57,1.541,-1.152),Vector3(-.015,1.482,.31),34.5)
  "bust":sight(eye+Vector3(.159,-.014,-.776),eye+Vector3(.021,-.079,.0),36.5)
  "main":sight(Vector3(.71,1.583,-1.036),middle,34.5)
  "front":sight(Vector3(-.013,1.439,-.934),middle,37.2)
  "reverse":sight(Vector3(-.62,1.531,-.773),middle,36.)
  "head":sight(eye+Vector3(.183,.009,-.544),eye+Vector3(0.,-.046,.0),41.)
  "eye":sight(eye+Vector3(.041,-.036,-.269),eye,19.5)
  "nose":sight(eye+Vector3(.124,-.149,-.327),eye+Vector3(.0,-.049,-.021),40.2)
  "seal":sight(die+Vector3(.149,.114,-.223),die+Vector3(.0,.054,.0),37.)
  "landing":sight(die+Vector3(.127,.106,-.262),die+Vector3(.0,.061,.0),38.)
  "die":sight(die+Vector3(.094,.021,-.212),die+Vector3(.0,.008,.0),21.)
  "cross":sight(die+Vector3(-.179,.046,-.123),die+Vector3(.0,.032,.0),38.)
  "hold":sight(die+Vector3(.154,.035,.129),die+Vector3(.0,.032,.0),38.)
  "hand":sight(hand+Vector3(.37,.191,-.374),hand+Vector3(.0,-.031,.0),40.)
  "side":sight(Vector3(1.31,1.52,.21),middle,47.)
  "low":sight(Vector3(.388,1.184,-.474),Vector3(.0,1.281,.29),43.)
  "wide":sight(Vector3(.626,1.607,-1.66),Vector3(.0,1.002,.234),53.7)
  "hero":sight(Vector3(.0,1.708,-.477),eye+Vector3(.0,-.093,.0),30.6)
  _:push_error("Unknown view "+take);quit(3);return
 RenderingServer.force_draw(false)
 await process_frame
 await RenderingServer.frame_post_draw
 var img:=film.get_texture().get_image()
 var label:="%s_%s_%04d.png"%[target,take,roundi(frame)]
 var code:=img.save_png(where.path_join(label))
 if where.ends_with("edition"):img.save_jpg(where.path_join(label.trim_suffix(".png")+".jpg"),.961)
 if code!=OK:
  push_error("Cannot write "+label)
  quit(4)
 count+=1

func run():
 var args:=OS.get_cmdline_user_args()
 target=args[0]
 where=args[1]
 DirAccess.make_dir_recursive_absolute(where)
 if not stage(int(args[2])):return
 var start:=Time.get_ticks_msec()
 for pos in range(3,args.size()):
  var column:=args[pos].split(":")
  for frame in column[1].split(","):
   await expose(column[0],float(frame))
 print("Screened ",target,"  ",count," in ",(Time.get_ticks_msec()-start)," ms")
 award.clear()
 film.free()
 quit(0)

