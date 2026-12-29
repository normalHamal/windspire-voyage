## A silent native-engine study. The camera path is solved in orbit.py.
## Studio swatches, shoulder light and the reflected sky live in world space.
extends SceneTree
const F=preload("res://raptor/specimen.gd")
const BACKDROP="""
shader_type canvas_item;
render_mode unshaded;
void fragment(){
 vec2 ray=UV-vec2(.497,.487);
 vec3 dark=vec3(.053,.087,.123);
 vec3 light=vec3(.265,.399,.481);
 vec3 sun=vec3(.421,.43,.441);
 float soft=exp(-dot(ray*vec2(1.46,1.28),ray*vec2(1.46,1.28))*2.51);
 float glow=exp(-dot((ray+vec2(.336,.427))*vec2(2.57,1.43),(ray+vec2(.336,.427))*vec2(2.57,1.43))*2.56);
 vec3 h=mix(dark,light,.708*soft+.127*(1.-UV.y));
 h=mix(h,sun,.31*glow);
 // Static dithering on the studio fabric keeps the graded surface smooth.
 float k=fract(52.9821*fract(dot(FRAGCOORD.xy,vec2(.06711056,.00583715))))-.5;
 COLOR=vec4(h+k*.0041,1.);
}
"""
var studio:=Node3D.new()
var plate:Viewport
var camera:=Camera3D.new()
var bird:Node3D
var player:AnimationPlayer
var rig:Skeleton3D
var lens:Dictionary
var shots=[]
var times=[]
var label=""
var mode=""
var destination=""
var frame=-1
var step=0
var checks=0
var failures=0
var began=0
var stream:Dictionary={}
var exporting:=false
var waiting:=false
var last=-2
var macro_min=Vector2.INF
var macro_max=-Vector2.INF

func expect(ok,note:String):
 checks+=1
 if not ok:
  if failures<6:print("FAIL ",note)
  failures+=1
func light(pos:Vector3,intensity:float,color:Color):
 var key=DirectionalLight3D.new()
 key.light_color=color
 key.light_energy=intensity
 studio.add_child(key)
 key.position=pos
 key.look_at(Vector3.ZERO)
func _initialize():
 start.call_deferred()
func start():
 var args=OS.get_cmdline_user_args()
 label=args[0]
 mode=args[1]
 if mode=="audit":root.size=Vector2i(1600,900)
 exporting=mode in ["stream","bench"]
 var base=ProjectSettings.globalize_path("res://../")
 destination=base+("turn" if mode=="movie" else "shots")
 DirAccess.make_dir_recursive_absolute(destination)
 lens=JSON.parse_string(FileAccess.get_file_as_string(base+"camera.json"))
 shots=lens.track
 if mode=="bench":times=range(728,776)
 elif mode=="proof":
  for e in lens.edits:
   for f in [.0,.16,.35,.5,.67,.83,.995]:times.append(int(e.start)+int((e.frames-1.)*f))
 elif mode in ["cuts","drift"]:
  for token in args[2].split(","):times.append(int(token))
 else:times=range(shots.size())
 plate=root
 if exporting or mode=="movie":
  var buffer=SubViewport.new()
  buffer.size=Vector2i(1920,1080)
  buffer.own_world_3d=true
  buffer.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(buffer)
  plate=buffer
 plate.add_child(studio)
 studio.add_child(camera)
 camera.current=true
 camera.near=.051
 camera.far=12.
 plate.msaa_3d=Viewport.MSAA_4X
 var layer=CanvasLayer.new()
 layer.layer=-12
 plate.add_child(layer)
 var backdrop=ColorRect.new()
 layer.add_child(backdrop)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var shader=Shader.new()
 shader.code=BACKDROP
 var matte=ShaderMaterial.new()
 matte.shader=shader
 backdrop.material=matte
 var env=Environment.new()
 env.background_mode=Environment.BG_CANVAS
 env.background_canvas_max_layer=-12
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("e4edff")
 env.ambient_light_energy=.512
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=1.09
 env.tonemap_white=2.461
 var world=WorldEnvironment.new()
 world.environment=env
 studio.add_child(world)
 light(Vector3(-.911,1.19,1.37),1.369,Color("ffe1c1"))
 light(Vector3(1.17,.354,.63),.49,Color("baddfa"))
 light(Vector3(-.416,1.437,-1.476),1.657,Color("ffddbc"))
 light(Vector3(.1,-.79,.446),.349,Color("c7e0fa"))
 bird=F.create()
 studio.add_child(bird)
 player=bird.find_children("*","AnimationPlayer",true,false)[0]
 rig=bird.find_children("*","Skeleton3D",true,false)[0]
 expect(rig.get_bone_count()==53,"skeleton")
 expect(player.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,"manual clock")
 if mode=="movie" or exporting:expect(plate.size==Vector2i(1920,1080),"need full HD window")
 if exporting:
  var flags=PackedStringArray(["-nostdin","-loglevel","error","-threads","1","-f","rawvideo","-pix_fmt","rgba","-s:v","1920x1080","-framerate",str(int(lens.fps)),"-i","pipe:0","-an","-c:v","libx264","-pix_fmt","yuv420p","-crf","15","-preset","fast","-threads","1","-movflags","+faststart","-metadata","title=云海风隼 · Windfalcon","-y",base+label+".mp4"])
  stream=OS.execute_with_pipe(args[2],flags,true)
  expect(not stream.is_empty(),"ffmpeg")
 print("Shot plan ",times.size()," frames ",plate.size," resolution at ",int(lens.fps)," fps")
 frame=0
 began=Time.get_ticks_msec()
 if mode=="audit":
  for token in times:pose(token)
  finish()
func v(arr:Array)->Vector3:return Vector3(arr[0],arr[1],arr[2])
func pose(token:int):
 var row=shots[token]
 if player.current_animation!=row[0]:player.play(row[0])
 player.seek(row[1],true)
 camera.position=v(row[2])
 camera.look_at(v(row[4]),v(row[3]))
 camera.fov=row[5]
 expect(camera.transform.is_finite(),"camera")
 expect(camera.fov>12. and camera.fov<21.,"vertical angle")
 expect(absf(player.current_animation_position-row[1])<.004,"animation")
 var seeked=rig.get_bone_global_pose(rig.find_bone("Head"))
 var eye:Vector3=seeked*(F.PUPIL_L-Vector3(0.,.027,.174))
 expect(eye.is_finite() and not camera.is_position_behind(eye),"eye in front")
 if int(row[6])==1:
  var xy=camera.unproject_position(eye)/plate.get_visible_rect().size
  macro_min=macro_min.min(xy)
  macro_max=macro_max.max(xy)
  expect(xy.x>.13 and xy.x<.87 and xy.y>.13 and xy.y<.87,"eye centred "+str(xy))
func finish():
 if exporting and not stream.is_empty():
  if not waiting:
   waiting=true
   stream.stdio.close()
  if OS.is_process_running(stream.pid):return
  expect(OS.get_process_exit_code(stream.pid)==0,"video encoder status")
  if failures:print(stream.stderr.get_as_text())
 print("Eye range ",macro_min," to ",macro_max)
 print("Complete ",checks," checks ",failures," problems ",(Time.get_ticks_msec()-began)/1e3,"s")
 frame=-1
 quit(1 if failures else 0)
func _process(_dt):
 if frame<0:return false
 if frame>=times.size():
  finish()
  return false
 var token:int=times[frame]
 if step==0:
  pose(token)
  step=1
  return false
 if (mode=="movie" or exporting) and failures>0:
  finish();return false
 RenderingServer.force_draw(false,1./float(lens.fps))
 # Flush the new skin once after a discontinuous seek, including every cut.
 var preroll=3 if token!=last+1 or (token>0 and shots[token][6]!=shots[token-1][6]) else 1
 if step>=preroll:
  var image=plate.get_texture().get_image()
  if frame==0:print("Storage ",image.get_format()," ",image.get_data().size())
  var name=("f%04d" % token) if mode=="movie" else (label+"_%04d" % token)
  if mode=="drift":name+="_%02d" % frame
  var file=destination+"/"+name+".png"
  if exporting:
   expect(image.get_format()==Image.FORMAT_RGBA8,"RGBA8 framebuffer")
   stream.stdio.store_buffer(image.get_data())
   expect(stream.stdio.get_error()==OK,"write frame "+str(token))
  else:expect(image.save_png(file)==OK,"capture frame "+str(token))
  if (mode!="movie" and mode!="stream") or token%48==0:print("Frame ",token," ",(Time.get_ticks_msec()-began)/1e3)
  step=-1
  last=token
  frame+=1
 step+=1
 return false

