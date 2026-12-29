extends SceneTree
var game
var t
var tests=0
var failures=0
func _init():
 call_deferred("suite")
func check(ok,label):
 tests+=1
 if not ok:
  print("FAIL ",label)
  failures+=1
func roll(n,dt=1./60.):
 for j in n:t.simulate(dt)
func press(k):
 var key=InputEventKey.new();key.keycode=k;key.pressed=true
 game._input(key)
func check_groom(mesh:ArrayMesh,style:int):
 var name0="Fuyun" if style==0 else "Guyan"
 var other="Guyan" if style==0 else "Fuyun"
 var materials=[]
 for i in mesh.get_surface_count():
  var paint=mesh.surface_get_material(i)
  if paint:materials.append(paint.resource_name)
 check(game.COIFFURES[style]==("拂云" if style==0 else "归雁"),"name of "+name0)
 check(materials.count("Hair cards | "+name0)==1 and materials.count(name0+" | Fine silk")==1,"atlas and fine silk of "+name0)
 check(not materials.has("Hair cards | "+other) and not materials.has(other+" | Fine silk"),"no mixed hairstyles")
 check(not materials.has("Hair cards | Cinder") and not materials.has("CenDu | Vellus"),"no archived hair overlays")
func suite():
 game=load("res://Lab.tscn").instantiate()
 root.add_child(game)
 game.set_process(false)
 game.sound.mute(true)
 t=game.trial
 var skeleton=game.skeleton
 var clips=game.metadata.keys()
 check(skeleton.get_bone_count()==91,"91 bones")
 check(clips.size()==17,"17 clips")
 game.interactive_style=false
 var base_hair=game.hair_node.mesh
 var before_style=game.coiffure
 check(game.hair_source and game.hair_node.skin,"hair bound")
 check_groom(base_hair,before_style)
 press(KEY_K)
 var alternate=game.hair_node.mesh
 check(game.coiffure!=before_style and alternate!=base_hair,"K exchanges only hair")
 check_groom(alternate,game.coiffure)
 var left=InputEventJoypadButton.new()
 left.pressed=true
 left.button_index=JOY_BUTTON_LEFT_STICK
 game._input(left)
 check(game.hair_node.mesh==base_hair,"cached origin")
 game.hit("hair",Vector2.ZERO)
 check(game.hair_node.mesh==alternate,"cached alternative")
 press(KEY_K)
 check(game.pupil.glasses.size()==1,"one light response controls both eyes")
 var day=game.pupil.value
 game.switch_light()
 game.pupil.evolve(.033)
 check(game.pupil.value==day,"adaptation latency")
 for j in 18:game.pupil.evolve(1./60.)
 check(game.pupil.value.x<day.x and game.pupil.value.x>game.pupil.requested.x,"smooth response")
 game.switch_light()
 for j in 223:game.pupil.evolve(1./60.)
 check(game.pupil.value.x>day.x and game.pupil.value==game.pupil.requested,"moonlight dilation")
 game.switch_light()
 game.switch_light()
 for j in 223:game.pupil.evolve(1./60.)
 check(game.pupil.value==day and game.mood==0,"full daylight restored")
 var drift=0.
 var pose=0.
 var anchors=0
 for label in clips:
  var data=game.metadata[label]
  game.choose(label)
  check(abs(game.player.get_animation(label).length-data.duration)<.0001,label+" duration")
  for j in int(data.ticks)+1:
   game.position_clip(j)
   for bn in ["sword_r","blade_tip"]:
    var id=skeleton.find_bone(bn)
    var actual=skeleton.get_bone_global_pose(id).origin
    check(actual.is_finite(),label+" / "+bn+" "+str(j))
    if data.has("blade"):
     var xyz=data.blade[j][0 if bn=="sword_r" else 1]
     var expected=Vector3(xyz[0],xyz[1],xyz[2])
     if actual.distance_to(expected)>drift+.00012:print(label," ",j," ",bn," actual ",actual," expected ",expected," diff ",actual.distance_to(expected))
     drift=maxf(drift,actual.distance_to(expected));anchors+=1
  if label=="Sword_Combo":
   var anim=game.player.get_animation(label)
   for idx in anim.get_track_count():
    if anim.track_get_path(idx).get_concatenated_subnames() in ["pelvis","hand_r","sword_r","upperarm_r","lowerarm_r","blade_tip"]:print(anim.track_get_path(idx)," ",anim.track_get_type(idx)," ",anim.track_get_key_count(idx))
  if data.loop:
   var held=[]
   for i in skeleton.get_bone_count():held.append(skeleton.get_bone_global_pose(i))
   game.position_clip(.0)
   for i in skeleton.get_bone_count():
    var bp=skeleton.get_bone_global_pose(i)
    pose=maxf(pose,held[i].origin.distance_to(bp.origin))
  game.looping=false;game.paused=false
  game.advance_lab(.0)
  for i in int(data.ticks)*2+5:game.advance_lab(1./60.)
  check(game.paused and is_equal_approx(float(game.tick),float(data.ticks)),label+" end")
  game.looping=true;game.toggle_play()
  check(not game.paused and abs(game.tick)<.0001,label+" replay")
 print("Blades ",anchors," max drift mm ",drift*1000.," loop seam mm ",pose*1000.)
 check(drift<.00002,"blade positions")
 check(pose<.0002,"cycle")
 game.choose("Idle");game.position_clip(8.);game.reset_lens(2)
 var eye=skeleton.find_bone("eye_r")
 var brow=skeleton.find_bone("face_brow_in_r")
 var initial=skeleton.get_bone_pose_rotation(eye)
 var held_brow=skeleton.get_bone_pose_rotation(brow)
 press(KEY_G)
 check(game.lens_gaze,"G for eye contact")
 game.azimuth=-19.;game.frame_studio();game.fixate(0.)
 var turned_eye=skeleton.get_bone_pose_rotation(eye)
 check(turned_eye.angle_to(initial)>.1,"eye turned")
 var frame_before=game.tick
 press(KEY_K)
 check(skeleton.get_bone_pose_rotation(eye)==turned_eye and game.tick==frame_before,"switching hairstyle preserves eye pose and clock")
 press(KEY_K)
 for step in 146:game.fixate(1./60.)
 check(turned_eye.is_equal_approx(skeleton.get_bone_pose_rotation(eye)),"no drift on paused timeline")
 check(held_brow.is_equal_approx(skeleton.get_bone_pose_rotation(brow)),"independent facial response")
 game.azimuth=157.;game.frame_studio();game.fixate(0.)
 check(initial.is_equal_approx(skeleton.get_bone_pose_rotation(eye)),"natural rear gaze")
 game.azimuth=13.;game.frame_studio();game.fixate(0.)
 game.position_clip(8.)
 check(initial.is_equal_approx(skeleton.get_bone_pose_rotation(eye)),"unmodified source clip")
 game.hit("gaze",Vector2.ZERO)
 check(not game.lens_gaze,"mouse gaze control")
 game.position_clip(12.)
 game.paused=true
 var originals=[]
 for i in skeleton.get_bone_count():originals.append(skeleton.get_bone_pose(i))
 check(game.acting.POSES.size()==8 and game.acting.options()==9,"eight expressions and one letter performance")
 for score in game.acting.options():
  if score==0:game.hit("perform",Vector2.ZERO)
  else:press(KEY_T)
  check(game.expression_enabled and game.lens==2,"portrait selection")
  check(game.acting.state==score,"pose "+str(score))
  if score==7:check(game.acting.caption()=="合眸","last static expression")
  if score==8:check(game.acting.speaking() and game.acting.caption()=="带信","letter performance")
  game.fixate(.0)
  var held=[]
  for i in skeleton.get_bone_count():held.append(skeleton.get_bone_pose(i))
  for j in 19:game.fixate(1./60.)
  for i in skeleton.get_bone_count():
   var result:Transform3D=skeleton.get_bone_pose(i)
   check(held[i].is_equal_approx(result),"held face "+str(score)+" "+str(i))
 press(KEY_T)
 check(not game.expression_enabled,"return to clip")
 game.release_gaze()
 for i in skeleton.get_bone_count():check(originals[i].is_equal_approx(skeleton.get_bone_pose(i)),"restored "+str(i))
 press(KEY_Y)
 check(game.acting.state==8 and game.acting.speaking() and game.expression_enabled,"cycle backward to letter")
 press(KEY_Y)
 check(game.acting.state==7 and not game.acting.speaking() and game.expression_enabled,"cycle backward to resting expression")
 press(KEY_T)
 press(KEY_T)
 game.choose("Idle")
 game.reset_lens(0)
 game.choose("Run");game.position_clip(6.)
 press(KEY_SPACE);press(KEY_C)
 check(game.lens==1 and game.paused,"controls")
 press(KEY_L)
 check(game.mood==1 and game.studio.key.light_color.is_equal_approx(Color("ffdeb8")),"warm light")
 var warm=game.studio.key.light_color
 press(KEY_F1);press(KEY_SPACE)
 check(game.booklet and game.paused,"manual masks input")
 press(KEY_ESCAPE);check(not game.booklet,"close manual")
 press(KEY_TAB)
 check(game.practice and t.yard.gongs.size()==5,"enter courtyard")
 press(KEY_K)
 check(game.clip=="Hit_Light" and game.coiffure==before_style,"practice light hit takes precedence")
 t.reset_round()
 for fps in [17,24,30,60,120]:
  var slice=1./fps
  for presses in range(1,4):
   t.reset_round()
   for j in presses:press(KEY_J)
   roll(fps*3,slice)
   check(game.hits==presses,"chain %s at %s fps got %s"%[presses,fps,game.hits])
   check(game.clip=="Idle","idle release "+game.clip)
  t.reset_round()
  t.hold_attack=true;roll(roundi(2.47*fps),slice);t.hold_attack=false;roll(fps,slice)
  check(game.hits==3,"held attack %s"%fps)
 t.reset_round()
 game.model.position=Vector3(0.,0.,-4.9)
 t.strike();roll(97)
 check(game.hits==0,"range")
 t.reset_round();t.strike();roll(44)
 check(game.clip=="Recover_01","no chain 1")
 t.reset_round();t.strike();roll(42);t.strike();roll(41)
 check(game.clip=="Recover_02","no chain 2")
 t.reset_round();press(KEY_C);roll(40)
 check(game.clip=="Crouch_Idle","crouch hold "+game.clip)
 t.movement=Vector3.RIGHT;roll(36)
 check(game.clip=="Crouch_Walk","crouch stride")
 press(KEY_C);roll(40)
 check(game.clip=="Walk","rise to walk")
 t.running=true;roll(60)
 check(game.clip=="Run","running")
 press(KEY_SPACE);roll(40)
 check(game.clip=="Jump" and game.skeleton.get_bone_global_pose(1).origin.y>1.36,"jump height")
 roll(66)
 check(game.clip=="Run","resume run")
 roll(460)
 check(game.model.position.length()<=9.376,"rail")
 t.reset_round()
 for k in t.REACTIONS:
  var label=t.REACTIONS[k]
  press(k)
  check(game.clip==label,"trigger "+label)
  roll(game.metadata[label].ticks*2-1)
  check(game.clip==label,"duration "+label)
  roll(3)
  check(game.clip=="Idle","recovery "+label)
 t.reset_round()
 press(KEY_J);roll(12);press(KEY_I);roll(150)
 check(game.hits==0 and game.clip=="Idle","stagger broke chain")
 press(KEY_TAB)
 check(not game.practice and game.paused and game.lens==1 and abs(game.tick-6.)<.00001 and game.clip=="Run","restore lab")
 check(game.mood==1 and game.studio.key.light_color.is_equal_approx(warm),"restore studio lighting")
 print("Checks ",tests," failed ",failures)
 game.queue_free()
 await process_frame
 await process_frame
 quit(1 if failures else 0)

