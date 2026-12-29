extends Node3D
const Cat=preload("res://src/catalog.gd")
const Hud=preload("res://src/hud.gd")
const Ribbon=preload("res://src/trail.gd")
const Bank=preload("res://src/sound.gd")
var hud:=Hud.new()
var sound:=Bank.new()
var ribbon:=Ribbon.new()
var mood=0
var pupil:=preload("res://visage/pupil.gd").new()
var booklet=false
var exposing=false
var paused=false
var looping=true
var turn=false
var minimal=false
var practice=false
var trails=true
var bones=false
const Hairpin=preload("res://hairpin/mount.gd")
const COIFFURES=["拂云","归雁"]
const GROOM_FILE="user://groom.cfg"
var coiffure:=0
var hair_node:MeshInstance3D
var hair_source:ArrayMesh
var interactive_style:=true
var lens_gaze:=false
var expression_enabled:=false
var acting:=preload("res://visage/expression.gd").new()
const Blink=preload("res://visage/blink.gd")
var _lids:Dictionary={}
var _free_gaze:Dictionary={}
var _attention:=0.
var rate=2
var lens=0
var actor_zoom=1.
var release=0.
var notice=""
var notice_left=0.
var drag=""
var combo=0
var hits=0
var pan=Vector3.ZERO
var trial=preload("res://src/trial.gd").new()
const CD=preload("res://assets/CD.glb")
const Box=preload("res://src/lightbox.gd")
var model: Node3D
var skeleton: Skeleton3D
var player: AnimationPlayer
var grip:=preload("res://visage/grip.gd").new()
var camera:=Camera3D.new()
var studio:=Box.new()
var metadata:Dictionary
var plates:PackedStringArray
var prefix:="test"
var smoke=false
var frame=0
var clip="Idle"
var tick=0.
var azimuth=13.
var elevation=2.
var height=2.311
var center=Vector3(-.109,.968,.076)
func _ready():
 metadata=JSON.parse_string(FileAccess.get_file_as_string("res://assets/actions.json"))["clips"]
 add_child(camera)
 camera.near=.025
 camera.far=120.
 camera.fov=22.
 add_child(studio)
 studio.setup(camera)
 model=CD.instantiate()
 add_child(model)
 skeleton=model.find_children("*","Skeleton3D")[0]
 acting.start(skeleton)
 grip.setup(skeleton)
 _begin_groom()
 player=model.find_children("*","AnimationPlayer")[0]
 preload("res://src/performer.gd").prepare(model,1 if "--second" in OS.get_cmdline_user_args() else 0)
 preload("res://src/iris.gd").coat(model)
 pupil.install(model,mood)
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for key in metadata:
  assert(player.has_animation(key))
  var a=player.get_animation(key)
  a.loop_mode=Animation.LOOP_LINEAR if metadata[key].loop else Animation.LOOP_NONE
 for word in OS.get_cmdline_user_args():
  if word=="--self-check":smoke=true
  if not OS.has_feature("editor"):continue
  if word.begins_with("--plates="):plates=word.trim_prefix("--plates=").split(",")
  if word.begins_with("--base="):prefix=word.trim_prefix("--base=")
 add_child(sound)
 add_child(trial)
 trial.setup(self)
 model.add_child(ribbon)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.setup(self)
 if plates.size():sound.mute(true)
 choose("Idle")
 update_camera()

func _begin_groom():
 for mi in model.find_children("*","MeshInstance3D",true,false):
  if "Hair and" in mi.name and mi.mesh is ArrayMesh:
   hair_node=mi
   hair_source=mi.mesh
   break
 if not hair_source:
  coiffure=0
  return
 for key in OS.get_cmdline_user_args():
  if key.begins_with("--plates=") or key in ["--self-check","--guyan","--cinder","--fuyun"]:interactive_style=false
 if DisplayServer.get_name()=="headless":interactive_style=false
 var ini:=ConfigFile.new()
 if not interactive_style:coiffure=1 if "--guyan" in OS.get_cmdline_user_args() else 0
 elif ini.load(GROOM_FILE)==OK:coiffure=clampi(int(ini.get_value("look","hair",0)),0,1)
 if coiffure==1:hair_node.mesh=Hairpin.mount(hair_source)
func restyle():
 if not hair_node or not hair_source:return
 coiffure=1-coiffure
 var next:=Hairpin.mount(hair_source) if coiffure==1 else hair_source
 hair_node.mesh=preload("res://src/performer.gd").mesh_for(next,0)
 notify_user("发式   ·   "+COIFFURES[coiffure])
 if interactive_style:
  var ini:=ConfigFile.new()
  ini.set_value("look","hair",coiffure)
  if ini.save(GROOM_FILE)!=OK:notify_user("发式已切换，偏好保存失败")
func update_camera():
 var az=deg_to_rad(azimuth)
 var el=deg_to_rad(elevation)
 var radius=height*.5/tan(deg_to_rad(camera.fov)*.5)
 camera.position=center+radius*Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el))
 camera.look_at(center,Vector3.UP)
# Return to the untouched clip before every seek. This also avoids any feedback
# when the camera moves while the timeline is paused.
func release_gaze():
 for i in _free_gaze:skeleton.set_bone_pose_rotation(i,_free_gaze[i])
 _free_gaze.clear()
 Blink.reset(skeleton,_lids)
 acting.restore(skeleton)
func fixate(dt:float):
 release_gaze()
 if practice:return
 var perform:=expression_enabled and clip=="Idle"
 if not perform:Blink.seal(skeleton,_lids)
 if not perform and not lens_gaze and _attention<.001:
  _attention=0.
  return
 var head:=skeleton.find_bone("head")
 var bind:=skeleton.get_bone_global_rest(head).basis.orthonormalized()
 var posed:=skeleton.get_bone_global_pose(head).basis.orthonormalized()
 var inverse:=bind*posed.inverse()
 var local:=skeleton.to_local(camera.global_position)
 var front:=inverse*(local-skeleton.get_bone_global_pose(head).origin).normalized()
 var scan:=Vector2.ZERO
 if perform:
  acting.settle(skeleton,dt,front,lens_gaze,true,paused)
  posed=skeleton.get_bone_global_pose(head).basis.orthonormalized()
  inverse=bind*posed.inverse()
  front=inverse*(local-skeleton.get_bone_global_pose(head).origin).normalized()
  scan=acting.offset
 # As the viewer circles the back of the character the native gaze takes over.
 var engage:=smoothstep(.51,.817,front.z) if lens_gaze else 0.
 _attention=lerpf(_attention,engage,1.-exp(-17.*dt)) if dt>0. else engage
 if _attention<.001:return
 var target_point:=pupil.fixation(skeleton,local)
 for key in ["eye_l","eye_r"]:
  var i:=skeleton.find_bone(key)
  _free_gaze[i]=skeleton.get_bone_pose_rotation(i)
  var direction:=inverse*(target_point-skeleton.get_bone_global_pose(i).origin).normalized()
  var shift0:=pupil.steer(direction,scan,key=="eye_l")
  var yaw:=shift0.x
  var pitch:=shift0.y
  var twist:=Basis.from_euler(Vector3(clampf(pitch,-.131,.171),clampf(yaw,-.307,.307),0.))
  var target:=(bind.inverse()*twist*skeleton.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion()
  var original:Quaternion=_free_gaze[i]
  skeleton.set_bone_pose_rotation(i,original.slerp(target,_attention*.993))
 skeleton.force_update_all_bone_transforms()
func cycle_expression(step=1):
 if practice:return
 if clip!="Idle":choose("Idle")
 if not expression_enabled:
  expression_enabled=true
  acting.start(skeleton)
  if step<0:acting.next(-1,true)
  reset_lens(2)
 elif (acting.state==0 and step<0) or (acting.state==acting.options()-1 and step>0):
  release_gaze()
  expression_enabled=false
  notify_user("已恢复动作原始表情")
  return
 else:
  acting.next(step,paused)
  if lens!=2:reset_lens(2)
 fixate(0. if paused else .0166)
 notify_user("神情    "+acting.caption(),1.19)
func toggle_gaze():
 lens_gaze=not lens_gaze
 notify_user("已开启镜头注视" if lens_gaze else "恢复动作原始视线")
func play_clip(key:String,at=0.):
 release_gaze()
 grip.restore()
 clip=key;tick=at
 player.play(key)
 player.seek(at/30.,true)
 player.advance(0.)
 grip.steel()
 skeleton.force_update_all_bone_transforms()

func _process(dt):
 pupil.evolve(dt)
 if smoke:
  if frame==0:
   sound.mute(true)
   var valid=metadata.size()==17 and skeleton.get_bone_count()==91
   for k in metadata:
    valid=valid and player.has_animation(k)
    play_clip(k,metadata[k].ticks*.6)
    ribbon.trace(metadata[k],tick,true)
   if not valid:
    push_error("Animation or skeleton data missing")
    get_tree().quit(2)
    return
   choose("Sword_Combo");position_clip(55.)
  elif frame==5:
   practice_mode()
   trial.strike();trial.strike();trial.strike()
  elif frame>5 and frame<=45:
   trial.simulate(1./15.)
  elif frame==46:
   practice_mode()
   print("Cen Du / validated ",metadata.size()," actions, ",skeleton.get_bone_count()," joints, ",hits," contacts, ",trial.yard.gongs.size()," targets")
   get_tree().quit(0 if hits==3 and clip=="Sword_Combo" and trial.yard.gongs.size()==5 else 2)
  frame+=1
 elif plates.size():
  var k=floori(frame/6.)
  if k>=plates.size():get_tree().quit();return
  if frame%6==0:showcase(plates[k]);hud.queue_redraw()
  RenderingServer.force_draw(false,1./60.)
  if frame%6==4:
   var out=ProjectSettings.globalize_path("res://../.work/shots/"+prefix+"_"+plates[k]+".png")
   var e=get_viewport().get_texture().get_image().save_png(out)
   print("Saved ",out," ",e)
  frame+=1
 else:
  if not booklet and not exposing:
   advance_lab(minf(dt,.0667))
   fixate(minf(dt,.0667))
 pupil.contour()
 ribbon.trace(metadata[clip],tick,trails)
 hud.queue_redraw()
func showcase(which):
 lens_gaze=which in ["gaze","eyeleft","eyeright","meet","away"]
 _attention=0.
 minimal=false
 if practice:trial.toggle()
 booklet=which in ["help","pad"]
 mood={"warm":1,"cool":2,"soft":3}.get(which,0)
 studio.set_mood(mood)
 pupil.light(mood,true)
 choose("Idle")
 if which in ["pad","court","test1","test2","test3","cliff","fall","air","court_run"]:
  bones=false
  trial.toggle()
  match which:
   "court":pass
   "test1","test2","test3":
    trial.theta=123. if which=="test2" else 212.
    trial.strike();trial.strike();trial.strike()
    for j in int({"test1":29,"test2":59,"test3":112}[which]):trial.simulate(1./60.)
   "cliff","court_run":
    trial.theta=-49.;trial.movement=Vector3(.815,0,.488).normalized()
    trial.running=true
    for j in 97:trial.simulate(1./60.)
    if which=="cliff":trial.pitch=29.;trial.distance=5.863
   "fall":
    trial.theta=-44.;trial.input_key(KEY_I)
    for j in 49:trial.simulate(1./60.)
   "air":
    trial.theta=72.;trial.jump()
    for j in 41:trial.simulate(1./60.)
  trial.update_camera(0.)
  print("Plate ",which," pose ",clip," tick ",tick," hits ",hits)
  return
 center=Vector3(-.095,.757,.07)
 azimuth=8.;elevation=4.;height=2.61
 bones=which=="bones"
 lens=2 if which=="face" else 0
 minimal=which in ["study","orbit","blink","toward","closeup","brows","squeeze","recoil","stress","knot","frontlit","mainscreen","frame4k"]
 match which:
  "study","orbit","blink","toward","closeup","brows","squeeze","recoil","stress","knot","frontlit":
   lens=2
   if which=="recoil":play_clip("Hit_Medium",3.)
   elif which=="stress":play_clip("Sword_Combo",51.)
   else:play_clip("Idle",{"study":0.,"orbit":9.,"blink":28.,"toward":83.,"closeup":1.,"brows":.0,"squeeze":29.4}.get(which,.0))
   var bone=skeleton.get_bone_global_pose(skeleton.find_bone("head"))
   center=bone.origin+Vector3(.0,.028,.043)
   azimuth={"study":5.,"orbit":43.,"blink":9.,"toward":-23.,"closeup":5.,"brows":6.,"knot":116.}.get(which,12.)
   elevation=3.;height=.423
   if which=="frontlit":studio.set_mood(3);pupil.light(3,true)
   if which in ["brows","closeup"]:height=.222;center+=Vector3(0,.022,.06)
  "gaze","eyeleft","eyeright","meet","away","unlit":
   lens=2
   play_clip("Idle",.0)
   reset_lens(2)
   if which!="gaze":
    minimal=true
    azimuth={"eyeleft":-16.,"eyeright":24.,"away":89.,"meet":6.}.get(which,24.)
    var pivot=skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
    center=pivot+Vector3(.0,.029,.075)
    height=.375
  "face","warm","cool","soft":
   lens=2
   center=Vector3(.008,1.659,.116)
   azimuth=22.;height=.689
   play_clip("Idle",7.)
  "back":
   lens=3;azimuth=153.;play_clip("Idle",22.)
  "slash":
   play_clip("Sword_Combo",55.)
   reset_lens(0);azimuth=-59.;frame_studio()
  "running":play_clip("Run",7.);reset_lens(0);azimuth=-63.;frame_studio()
  "crow":play_clip("Crouch_Idle",19.);reset_lens(0)
  _:play_clip("Idle",.0)
 update_camera()
 fixate(0.)

func notify_user(s:String,sec=1.65):
 notice=s;notice_left=sec

func choose(key):
 if key!="Idle":expression_enabled=false
 paused=false;release=0.
 play_clip(key)
 reset_lens(lens)
 report(-1.,0.)
func reset_lens(i):
 lens=i;actor_zoom=1.;pan=Vector3.ZERO
 azimuth=[7.,19.,15.,154.][i]
 elevation=[4.,4.,3.5,4.][i]
 if i==0:
  if clip in ["Jump","Run"]:azimuth=-48.
  if clip.begins_with("Sword"):azimuth=-39.
  if clip=="Hit_Heavy":azimuth=-27.
  if clip=="Crouch_Idle":azimuth=-24.
 frame_studio()
func frame_studio():
 var track=skeleton.get_bone_global_pose(skeleton.find_bone("head")).origin
 var y=track.y
 var h=2.61
 var target=Vector3(-.095,.757,.07)
 if clip in ["Sword_Combo","Sword_03","Jump"]:
  h=3.738;target=Vector3(-.041,1.078,.155)
 elif clip in ["Sword_01","Sword_02","Recover_01","Recover_02","Run"]:
  h=3.157;target=Vector3(-.055,.927,.024)
 elif clip in ["Crouch_Walk","Crouch_Idle"]:
  h=2.127;target=Vector3(-.077,.55,.189)
 if lens==1:
  h=1.429
  target=track+Vector3(0,-.365,0)
 if lens==2:
  h=.538
  target=track+Vector3(0,-.013,.056)
 var desired_height=h*actor_zoom
 height=desired_height
 center=target+pan
 if minimal and lens==0:center.y+=.063*h
 update_camera()
func report(a,b):
 var ev=metadata[clip]["events"]
 for event in ev:
  if ev[event]>a and ev[event]<=b:sound.event(event,clip,Cat.SPEED[rate] if not practice else 1.)
func position_clip(timecode):
 release_gaze()
 grip.restore()
 tick=clampf(timecode,0.,metadata[clip].ticks)
 player.seek(tick/30.,true)
 player.advance(0.)
 grip.steel()
 skeleton.force_update_all_bone_transforms()
func advance_lab(dt):
 notice_left=maxf(notice_left-dt,0.)
 if practice:
  if trial:trial.step(dt)
  return
 for pad in Input.get_connected_joypads():
  var look=Vector2(Input.get_joy_axis(pad,JOY_AXIS_RIGHT_X),Input.get_joy_axis(pad,JOY_AXIS_RIGHT_Y))
  if look.length()>.2:
   turn=false;azimuth-=look.x*dt*116.
   elevation=clampf(elevation+look.y*dt*83.,-12.,73.)
  var delta=Input.get_joy_axis(pad,JOY_AXIS_LEFT_Y)
  if abs(delta)>.2:actor_zoom=clampf(actor_zoom*exp(delta*dt),.347,2.77)
 var n=metadata[clip].ticks
 if not paused:
  if release>0.:
   release-=dt
   if release<=0.:
    report(-1.,0.);position_clip(0.)
  else:
   var timecode=tick+dt*Cat.SPEED[rate]*30.
   report(tick,timecode)
   if timecode>=n:
    if not looping:
     paused=true;timecode=n
    elif metadata[clip].loop:
     timecode=fposmod(timecode,n);report(-1.,timecode)
    else:
     timecode=n;release=.597
   position_clip(timecode)
 if turn:azimuth+=dt*22.
 frame_studio()
 var drop=clampf(1.-(skeleton.get_bone_global_pose(skeleton.find_bone("pelvis")).origin.y-.952)*1.2,.24,1.)
 studio.shadow.material_override.albedo_color=Color(1,1,1,drop)

func jump_next(k=1):
 var list=[]
 for group in Cat.GROUPS:list+=group
 choose(list[posmod(list.find(clip)+k,list.size())])
func toggle_play():
 if paused and tick>=metadata[clip].ticks-.001:
  position_clip(0.);release=0.
 paused=not paused
func cue_point(mouse):
 paused=true;release=0.
 position_clip(hud.seek_ratio(mouse)*metadata[clip].ticks)
func hit(id:String,p:Vector2):
 if id!="seek":sound.play("click",-22.,1.2)
 if id.begins_with("group"):choose(Cat.GROUPS[int(id[-1])][0])
 elif id.begins_with("item"):choose(Cat.GROUPS[Cat.group_for(clip)][int(id[-1])])
 elif id.begins_with("lens"):reset_lens(int(id[-1]))
 elif id.begins_with("rate"):rate=int(id[-1])
 elif id.begins_with("copy"):
  var ink=Cat.SWATCHES[int(id[-1])]
  DisplayServer.clipboard_set("#"+ink[1])
  notify_user("已复制   "+ink[0]+"  #"+ink[1])
 else:
  match id:
   "play":toggle_play()
   "loop":looping=not looping
   "seek":drag="seek";cue_point(p)
   "gaze":toggle_gaze()
   "perform":cycle_expression()
   "hair":restyle()
   "turn":turn=not turn
   "bones":bones=not bones
   "trail":trails=not trails
   "practice":practice_mode()
   "help":manual()
   "light":switch_light()
func practice_mode():
 release_gaze()
 expression_enabled=false
 _attention=0.
 if trial:trial.toggle()
func manual():
 booklet=not booklet
 drag="";hud.hot="";hud.items.clear();hud.queue_redraw()
func switch_light():
 mood=(mood+1)%studio.SETUPS.size()
 studio.set_mood(mood)
 pupil.light(mood)
func plate_folder():
 DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://Plates"))
 return ProjectSettings.globalize_path("user://Plates")
func snapshot():
 exposing=true
 hud.hide()
 await RenderingServer.frame_post_draw
 var result=get_viewport().get_texture().get_image()
 var name0=Time.get_datetime_string_from_system().replace(":","-")
 var path=plate_folder().path_join("%s_%s_%03d_%d.png"%[name0,clip,roundi(tick),Time.get_ticks_msec()])
 var err=result.save_png(path)
 exposing=false;hud.show()
 notify_user("已保存截图，按 O 查看相册" if err==OK else "截图保存失败")
func _input(event):
 if not player or not plates.is_empty() or exposing:return
 if booklet:
  if event is InputEventKey and event.pressed and not event.echo and event.keycode in [KEY_F1,KEY_ESCAPE,KEY_ENTER]:manual()
  elif event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_A,JOY_BUTTON_BACK,JOY_BUTTON_B]:manual()
  elif event is InputEventMouseMotion:hud.point(event.position)
  elif event is InputEventMouseButton and event.pressed and (event.button_index==MOUSE_BUTTON_RIGHT or hud.locate(event.position)=="help"):manual()
  return
 if event is InputEventMouseMotion:
  hud.point(event.position)
  if drag=="seek":cue_point(event.position)
  elif drag=="orbit":
   if practice:
    if trial:trial.orbit(event.relative)
   else:
    azimuth=wrapf(azimuth-event.relative.x*.324,-180.,180.)
    elevation=clampf(elevation+event.relative.y*.204,-12.,73.)
  elif drag=="pan" and not practice:
   var dirs=camera.global_transform.basis
   pan+=(dirs.y*event.relative.y-dirs.x*event.relative.x)*height/maxf(240.,get_viewport().get_visible_rect().size.y)
   pan=pan.limit_length(1.73)
  return
 if event is InputEventMouseButton:
  if event.pressed:
   if event.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
    var q=pow(1.107,event.factor*(1 if event.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1))
    if practice:
     if trial:trial.zoom(q)
    else:actor_zoom=clampf(actor_zoom*q,.347,2.77)
    return
   var id=hud.locate(event.position) if not minimal else ""
   if id!="" and event.button_index==MOUSE_BUTTON_LEFT:
    hit(id,event.position);return
   if practice:
    if event.button_index==MOUSE_BUTTON_LEFT and trial:trial.strike()
    else:drag="orbit"
   elif event.double_click:reset_lens(lens)
   else:
    turn=false
    drag="orbit" if event.button_index==MOUSE_BUTTON_LEFT else "pan"
  elif event.button_index==MOUSE_BUTTON_LEFT or event.button_index==MOUSE_BUTTON_RIGHT:drag=""
  return
 var k=0
 if event is InputEventKey and event.pressed and not event.echo:k=event.keycode
 elif event is InputEventJoypadButton and event.pressed:
  var binds={JOY_BUTTON_BACK:KEY_F1,JOY_BUTTON_START:KEY_TAB,JOY_BUTTON_DPAD_LEFT:KEY_BRACKETLEFT,JOY_BUTTON_DPAD_RIGHT:KEY_BRACKETRIGHT,JOY_BUTTON_A:KEY_SPACE,JOY_BUTTON_RIGHT_STICK:KEY_G,JOY_BUTTON_Y:KEY_C,JOY_BUTTON_X:KEY_J,JOY_BUTTON_B:KEY_ESCAPE,JOY_BUTTON_LEFT_SHOULDER:KEY_B,JOY_BUTTON_RIGHT_SHOULDER:KEY_V,JOY_BUTTON_DPAD_UP:KEY_T,JOY_BUTTON_DPAD_DOWN:KEY_Y}
  if not practice:binds[JOY_BUTTON_LEFT_STICK]=KEY_K
  if practice:binds.merge({JOY_BUTTON_DPAD_LEFT:KEY_K,JOY_BUTTON_DPAD_UP:KEY_L,JOY_BUTTON_DPAD_RIGHT:KEY_I,JOY_BUTTON_DPAD_DOWN:KEY_R},true)
  k=binds.get(event.button_index,0)
 if k==0:return
 match k:
  KEY_TAB:practice_mode();return
  KEY_F1:manual();return
  KEY_P:snapshot();return
  KEY_O:OS.shell_open(plate_folder());return
  KEY_H:minimal=not minimal;return
  KEY_B:bones=not bones;return
  KEY_V:trails=not trails;return
  KEY_M:sound.mute(not sound.muted);notify_user("已静音" if sound.muted else "已开启声音");return
  KEY_F,KEY_F11:
   var mode=DisplayServer.window_get_mode()
   DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if mode==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)
   return
  KEY_ESCAPE:
   if practice:practice_mode()
   elif minimal:minimal=false
   elif DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN:DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
   else:reset_lens(0)
   return
 if practice:
  if trial:trial.input_key(k)
  return
 match k:
  KEY_G:toggle_gaze()
  KEY_T:cycle_expression()
  KEY_K:restyle()
  KEY_Y:cycle_expression(-1)
  KEY_L:switch_light()
  KEY_R:turn=not turn
  KEY_SPACE:toggle_play()
  KEY_LEFT,KEY_RIGHT:
   paused=true;release=0.
   position_clip(round(tick)+(1. if k==KEY_RIGHT else -1.))
  KEY_BRACKETLEFT:jump_next(-1)
  KEY_BRACKETRIGHT:jump_next()
  KEY_ENTER:choose(clip)
  KEY_HOME:position_clip(0.)
  KEY_C:reset_lens((lens+1)%4)
  KEY_J:choose("Sword_Combo")
  KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8:
   var group=Cat.GROUPS[Cat.group_for(clip)]
   if k-KEY_1<group.size():choose(group[k-KEY_1])

