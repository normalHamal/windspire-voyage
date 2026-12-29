## Two isolated rooms and one fixed-rate 1920x1080 compositing viewport.
## This renders the re-imported, animated glTF scenes. No gameplay patches.
extends SceneTree
const C=preload("coach.gd")
const Local=preload("res://world/locals.gd")
const Iris=preload("res://world/iris.gd")
const Box=preload("res://folio/lightbox.gd")
const Mark=preload("cue.gd")
const W=1920
const H=1080
const FRAME=240
const FPS=30
const GREENS=[
 ["091923","39605e","b89762"],
 ["16121b","755347","d49256"],
 ["08191d","46645a","a3bd73"],
 ["130f1d","4b5267","df8045"],
 ["160f16","644538","cf9861"],
 ["091322","3d5772","9eabb9"],
 ["0b1020","554869","dfb977"]]
# opening frame height, closest height, yaw, rise, focal point, lighting
const GUIDE={
 "ling":[.981,.891,-23.,-2.,-.044,1.465,.217,1],
 "mu":[1.135,1.064,11.,1.,-.024,1.367,.197,0],
 "lu":[1.494,1.435,-9.,1.,.042,1.247,.123,0],
 "yan":[1.329,1.287,13.,1.,-.009,1.322,.143,1],
 "su":[1.122,1.067,-8.,1.,.039,1.443,.17,0],
 "po":[1.793,1.752,11.,3.,-.066,1.159,.143,1],
 "chi":[1.514,1.464,-9.,1.,.101,1.221,.148,0],
 "bai":[1.177,1.093,19.,2.,-.042,1.413,.147,0],
 "ke":[1.185,1.126,-12.,3.,-.001,1.426,.175,0],
 "jin":[1.194,1.112,-9.,2.,-.062,1.376,.137,1],
 "nia":[1.245,1.229,-14.,2.,-.013,1.344,.234,0],
 "lou":[1.391,1.348,-13.,2.,-.17,1.293,.124,0],
 "yuan":[1.173,1.082,-7.,2.,.017,1.468,.159,0],
 "li":[1.213,1.145,11.,2.,-.026,1.445,.141,0]}
const RAISE={
 "ling":[.26,.061], "mu":[.29,.075], "lu":[.331,.106], "su":[.31,.043],
 "po":[.47,.211], "nia":[.345,.093], "lou":[.58,.048], "li":[.313,.043]}

var plate:SubViewport
var decor:=Mark.new()
var shader:=ShaderMaterial.new()
var rooms:=[]
var cast:Array
var folder:String
var id:int
var task:String
var stream:Dictionary
var exporting:=false
var times:=[]
var frames:=0
var begun:=0
var failed:=0
var checks:=0
var last:=-18
var waiting:=false
var step:=-1
var eye_bounds=[Vector4(1.,1.,0.,0.),Vector4(1.,1.,0.,0.)]
var cue_bounds=[Vector4(1.,1.,0.,0.),Vector4(1.,1.,0.,0.)]
var landmarks:=[]

func expect(ok:bool,hint:String):
 checks+=1
 if not ok:
  if failed<15:push_error(hint)
  failed+=1

func _initialize():
 call_deferred("begin")

func begin():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 id=int(args[1])
 task=args[2]
 exporting=task=="segment" or task=="probe"
 if task=="segment":
  times=range(FRAME)
 elif task=="probe":
  times=range(48)
 else:
  for k in args[3].split(","):times.append(int(k))
 root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
 var info=C.Chronicle.AREAS[C.Chronicle.ORDER[id]]
 cast=info.folk.duplicate()
 if id==5:cast.reverse()
 plate=SubViewport.new()
 root.add_child(plate)
 plate.size=Vector2i(W,H)
 plate.disable_3d=true
 plate.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 var wall=ColorRect.new()
 wall.size=Vector2(W,H)
 plate.add_child(wall)
 wall.material=shader
 var script=Shader.new()
 script.code=FileAccess.get_file_as_string(get_script().resource_path.get_base_dir().path_join("curtain.gdshader"))
 shader.shader=script
 expect(script.code.length()>200,"Curtain")
 for i in 3:
  shader.set_shader_parameter(["edge","wash","glow"][i],Color(GREENS[id][i]))
 for a in 2:
  var role=cast[a]
  var options=GUIDE[role]
  # Slight overlap allows raised hands to pass the midpoint without clipping.
  var room=SubViewport.new()
  plate.add_child(room)
  room.size=Vector2i(1120,1080)
  room.own_world_3d=true
  room.msaa_3d=Viewport.MSAA_4X
  room.transparent_bg=true
  room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  var lens=Camera3D.new()
  lens.near=.027
  lens.fov=21.8
  room.add_child(lens)
  lens.current=true
  var box=Box.new()
  room.add_child(box)
  box.setup(lens)
  box.set_mood(int(options[7]))
  box.key.directional_shadow_max_distance=5.48
  box.backdrop.hide()
  box.floor_plate.hide()
  box.shadow.hide()
  var sys=box.get_child(0)
  box.env.background_mode=Environment.BG_COLOR
  box.env.background_color=Color.TRANSPARENT
  var model=load("res://company/"+role+".glb").instantiate()
  room.add_child(model)
  Local.Surface.prepare(model)
  Iris.coat(model)
  var sk=model.find_children("*","Skeleton3D",true,false)[0]
  var player=model.find_children("*","AnimationPlayer",true,false)[0]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  player.play("Loop_Story")
  expect(player.current_animation_length==8.,role+" duration")
  var view=TextureRect.new()
  view.size=Vector2(room.size)
  view.position=Vector2(a*960.-80.,0.)
  view.texture=room.get_texture()
  plate.add_child(view)
  var m=CanvasItemMaterial.new()
  m.blend_mode=CanvasItemMaterial.BLEND_MODE_MIX
  view.material=m
  rooms.append([room,lens,player,sk,view])
 plate.add_child(decor)
 decor.size=Vector2(W,H)
 expect(decor.setup(id,cast,folder),"Fonts")
 if exporting:
  var stem="act" if task=="segment" else "probe"
  var dest=folder.path_join(stem+str(id)+".mp4")
  var flags=PackedStringArray(["-nostdin","-loglevel","error","-threads","1","-f","rawvideo","-pix_fmt","rgba",
       "-s:v","1920x1080","-framerate","30","-i","pipe:0","-an","-c:v","libx264","-pix_fmt","yuv420p",
       "-crf","15","-preset","fast","-threads","1","-movflags","+faststart","-y",dest])
  stream=OS.execute_with_pipe(args[4],flags,true)
  expect(not stream.is_empty(),"encoder")
 begun=Time.get_ticks_msec()
 step=0

func include(rows:Array,i:int,p:Vector2):
 var rect:Vector4=rows[i]
 rows[i]=Vector4(minf(p.x,rect.x),minf(p.y,rect.y),maxf(p.x,rect.z),maxf(p.y,rect.w))

func set_time(n:int):
 var clock=n/float(FRAME)
 var ease=smoothstep(.0,1.,clock)
 var selected=[]
 for i in 2:
  var actor=cast[i]
  var rack=GUIDE[actor]
  var lens:Camera3D=rooms[i][1]
  var driver:AnimationPlayer=rooms[i][2]
  var sk:Skeleton3D=rooms[i][3]
  driver.seek(n/float(FPS),true,true)
  sk.force_update_all_bone_transforms()
  expect(absf(driver.current_animation_position-n/float(FPS))<.001,"Take and clock")
  var signum=-1. if i==0 else 1.
  var az=deg_to_rad(rack[2]+signum*(2.2-5.4*ease))
  var pitch=deg_to_rad(rack[3]+.841*sin(clock*PI))
  var direction=Vector3(sin(az)*cos(pitch),sin(pitch),cos(az)*cos(pitch))
  var height=lerpf(rack[0],rack[1],ease)
  if actor in RAISE:
   var dolly=RAISE[actor]
   height-=dolly[1]*exp(-pow(absf(clock-dolly[0])/.196,2.))
  var anchor:=Vector3(rack[4],rack[5],rack[6])
  anchor.y+=.431*(rack[0]-height)
  lens.position=anchor+direction*(height*.5)/tan(deg_to_rad(lens.fov)*.5)
  lens.look_at(anchor,Vector3.UP)
  lens.force_update_transform()
  lens.reset_physics_interpolation()
  var arr=[]
  for joint in ["eye_l","eye_r",C.MARKS[actor][0]]:
   var pose=sk.get_bone_global_pose(sk.find_bone(joint))
   var world_point=pose.origin if joint.begins_with("eye_") else pose*C.MARKS[actor][1]
   var xy:Vector2=lens.unproject_position(world_point)-Vector2(80.,0.)
   xy/=Vector2(960.,1080.)
   if joint.begins_with("eye_"):
    include(eye_bounds,i,xy)
    expect(xy.x>.13 and xy.x<.87 and xy.y>.051 and xy.y<.49,actor+" eye "+str(xy))
   else:
    include(cue_bounds,i,xy)
   arr.append(xy)
  selected.append(arr)
 landmarks.append([n,selected])
 shader.set_shader_parameter("phase",clock)
 decor.move(n)

func done():
 if exporting and not stream.is_empty():
  if not waiting:
   waiting=true
   stream.stdio.close()
  if OS.is_process_running(stream.pid):return
  expect(OS.get_process_exit_code(stream.pid)==0,"video encoder status")
  if failed:print(stream.stderr.get_as_text())
 var file=FileAccess.open(folder.path_join(task+str(id)+".json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"cast":cast,"frames":frames,"checks":checks,"failed":failed,"eyes":eye_bounds,"marks":cue_bounds,"centres":landmarks},"  "))
 file.close()
 print(cast,"  eyes ",eye_bounds,"  prop ",cue_bounds)
 print("Rendered ",frames," frames, ",checks," checks, ",failed," failures in ",(Time.get_ticks_msec()-begun)/1e3,"s")
 step=-1
 quit(1 if failed else 0)

func _process(_dt):
 if step<0:return false
 if frames>=times.size():
  done()
  return false
 var n:int=times[frames]
 if step==0:
  set_time(n)
  step=1
  return false
 RenderingServer.force_draw(false,1./FPS)
 if step>=(1 if n==last+1 else 3):
  var image=plate.get_texture().get_image()
  expect(image.get_size()==Vector2i(W,H),"Full HD canvas")
  if exporting:
   expect(image.get_format()==Image.FORMAT_RGBA8,"RGBA8 framebuffer")
   if stream.is_empty():
    step=-1
    quit(1)
    return false
   stream.stdio.store_buffer(image.get_data())
   expect(stream.stdio.get_error()==OK,"write frame "+str(n))
  else:
   var stem="take%d_%03d.png"%[id,n]
   expect(image.save_png(folder.path_join(stem))==OK,stem)
  if n%48==0:print("Frame ",n," of ",times.size())
  step=-1
  last=n
  frames+=1
 step+=1
 return false
