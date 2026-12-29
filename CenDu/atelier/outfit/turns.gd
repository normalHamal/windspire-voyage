## Compare real mixer/IK output with and without the low bow carry adjustment.
extends SceneTree
const Fighter=preload("res://core/fighter.gd")
const Brush=preload("res://core/book.gd")
const Courier=preload("res://world/courier.gd")
const Outfit=preload("res://outfit/outfit.gd")
class Baseline extends Outfit:
 func _carry_bow(_shot:String,_tick:float,_saved:Dictionary) -> void:
  pass

var a:Courier
var b:Courier
var p:Fighter
var failures:={}
var samples:=0
var assertions:=0
var clock:=0.
var largest:=.0
var max_nock:=.0
var changed:={}
var counts:={}
var arm_max:=.0
var draw_samples:=0
var max_rig:=.0
var transition_angle:=.0
var prior:=Quaternion.IDENTITY
var former:=""
var held:=""
var previous_time:=.0
var sequence:=""
var slopes:=0

func ask(ok:bool,detail:String):
 assertions+=1
 if not ok and not failures.has(detail):
  failures[detail]=[sequence,a.shot,a.tick,p.weapon,samples]

func _initialize():
 call_deferred("_run")

func _pose(obj:Courier,key:String)->Transform3D:
 return obj.skeleton.get_bone_global_pose(obj.joints[key])

func _move(dt:float,grade:=Vector2.ZERO):
 clock+=dt
 p.yaw=p.body_yaw
 p.foot_phase+=dt*(.874 if p.crouched else 1.32)
 p.expire(dt)
 p.pos+=Vector3(p.velocity.x,0.,p.velocity.y)*dt
 for obj:Courier in [a,b]:
  obj.rotation.y=PI-p.body_yaw
  obj.position=p.pos
  obj.attention.head=Vector2(.182*sin(clock*3.41),.071*cos(clock*2.4))
  obj.attention.eyes=Vector2(.087*sin(clock*6.31),.036*cos(clock*5.26))
  obj.footing.active=not grade.is_zero_approx()
  obj.footing.grade=grade
  obj.footing.normal=Vector3(-grade.x,1.,-grade.y).normalized()
  obj.footing.heel_plane=.013
  obj.advance(dt,clock)
 if not grade.is_zero_approx():slopes+=1
 var shot:=a.shot
 counts[shot]=counts.get(shot,0)+1
 ask(shot==b.shot and is_equal_approx(a.tick,b.tick),"clock drift")
 for key:String in ["head","eye_l","eye_r","neck_01","pelvis","foot_l","foot_r","ball_l","ball_r","hand_r","sword_r","hair_04","wind_04"]:
  var first:=_pose(a,key)
  var second:=_pose(b,key)
  max_rig=maxf(max_rig,first.origin.distance_to(second.origin))
  ask(first.is_finite() and first.is_equal_approx(second),"changed "+key)
 var left:=_pose(a,"hand_l")
 var right:=_pose(b,"hand_l")
 var gap:=left.origin.distance_to(right.origin)
 largest=maxf(largest,gap)
 ask(left.is_finite() and gap<.192,"left reach")
 var delta:=(_pose(a,"upperarm_l").basis*_pose(b,"upperarm_l").basis.inverse()).orthonormalized().get_rotation_quaternion()
 if held=="bow" and p.weapon=="bow" and former==shot and absf(a.tick-previous_time)<1.7:
  transition_angle=maxf(transition_angle,prior.angle_to(delta))
 prior=delta
 former=shot
 previous_time=a.tick
 held=p.weapon
 if gap>.00001:
  changed[shot]=changed.get(shot,0)+1
  ask(p.weapon=="bow" and shot in ["Crouch_Up","Crouch_Down","Crouch_Idle","Crouch_Walk","Idle","Walk","Run","Hit_Heavy","Landing"],"unexpected arm correction")
 else:
  ask(left.is_equal_approx(right),"left angular drift")
 for key:String in ["upperarm_l","lowerarm_l","hand_l","index_01_l","thumb_02_l"]:
  var i:int=a.joints[key]
  if key=="upperarm_l":
   arm_max=maxf(arm_max,rad_to_deg(delta.angle_to(Quaternion.IDENTITY)))
  else:
   ask(a.skeleton.get_bone_pose_rotation(i).is_equal_approx(b.skeleton.get_bone_pose_rotation(i)),"joint drift "+key)
 var kit:=a.gear
 if kit.slots.Bow.visible:
  ask(p.weapon=="bow","stale bow")
  var pivot:=left*kit.left_anchor
  var frame:=a.gear.global_transform.affine_inverse()*a.skeleton.global_transform
  ask((frame*pivot).origin.distance_to(kit.bow_origin.origin)<.00001,"bow grip")
  for j in 2:
   var strand:Transform3D=kit.strings[j].transform
   ask((strand*Vector3(.0,.5,.0)).distance_to(kit.arrow_nock)<.00001,"string registration")
  if kit.slots.Arrow.visible and (shot!="Bow_Draw" or a.tick>=7.):
   var gap0:float=(frame*_pose(a,"sword_r")).origin.distance_to(kit.arrow_nock)
   draw_samples+=1
   max_nock=maxf(max_nock,gap0)
   ask(gap0<.000014 and gap<.000001,"arrow or draw drift")
  if shot.begins_with("Bow_"):
   ask(kit.bow_origin.is_equal_approx(b.gear.bow_origin),"archery changed")
   ask(kit.arrow_nock.is_equal_approx(b.gear.arrow_nock),"arrow changed")
   ask(kit.arrow_point.is_equal_approx(b.gear.arrow_point),"direction changed")
 elif p.weapon!="bow":
  ask(not kit.slots.Arrow.visible and not kit.strings[0].visible and not kit.strings[1].visible,"stale string")
 ask(a.outfit.worn==b.outfit.worn,"equipment drift")
 samples+=1

func _trial(index:int,grade:int):
 p=Fighter.new();p.setup(index,Vector3.ZERO,PI)
 p.weapon="bow"
 p.slots["护符"]="jade" if index%2==0 else "cinder"
 p.slots["腕具"]="ward"
 p.slots["足具"]="reed" if index<2 else "cleats"
 a=Courier.new();root.add_child(a)
 b=Courier.new();root.add_child(b)
 b.outfit.free();b.outfit=Baseline.new()
 a.setup(p,1,false,grade)
 b.setup(p,1,false,grade)
 var dt:float=1./[60.,30.,45.,24.][index]
 var incline:=Vector2(.107,-.052)
 sequence="turn"
 for i in 116:
  p.body_yaw+=dt*3.41
  p.crouched=i>=12 and i<89
  p.velocity=Vector2.ZERO if i<32 or i>=99 else Brush.front(p.body_yaw+1.45*sin(clock*4.9))*(1.22 if i<74 else 3.9)
  if i>54 and i<79:p.velocity=-p.velocity
  p.lock="guard"
  _move(dt,incline if i>38 and i<88 else Vector2.ZERO)
 p.lock="";p.velocity=Vector2.ZERO
 sequence="switch"
 p.crouched=true
 for key in ["bow","sword","bow","stick","bow","spear","bow"]:
  p.weapon=key
  for i in 9:_move(dt)
 p.crouched=false
 for i in 28:_move(dt)
 sequence="jump"
 p.grounded=false
 for i in 37:
  p.vy=7.33-14.66*i/36.
  _move(dt)
 p.grounded=true;p.land=.264
 for i in 26:_move(dt)
 sequence="shoot"
 for pitch in [-.76,.0,.831]:
  p.pitch=pitch
  p.cue("draw")
  p.velocity=Brush.front(p.body_yaw+.75)*1.14
  for i in range(ceili(1.31/dt)):
   p.body_yaw-=dt*1.52
   _move(dt)
  p.attack("release")
  while p.elapsed<p.duration:_move(dt)
  p.cue("idle")
  for i in 8:_move(dt)
 sequence="hit"
 p.velocity=Vector2.ZERO
 p.force=2;p.pitch=.0;p.cue("hurt",52./30.)
 while p.elapsed<p.duration:
  _move(dt)
  if p.ratio()>.65 and p.ratio()<.71:_move(.0)
 p.cue("idle")
 p.weapon="sword"
 for i in 16:_move(dt)
 a.free();b.free()

func _run():
 for index in 4:_trial(index,[0,0,1,2][index])
 if draw_samples<44:failures["few arrows"]=draw_samples
 if slopes<60:failures["ramp coverage"]=slopes
 print("LQA transition samples ",samples," checks ",assertions," arrows ",draw_samples," slope ",slopes," clips ",counts)
 print("LQA changed ",changed," max elbow chain offset mm ",largest*1000.," turn degrees ",arm_max," consecutive degrees ",rad_to_deg(transition_angle))
 print("LQA unchanged error mm ",max_rig*1000.," arrow anchor error mm ",max_nock*1000.," failures ",failures)
 quit(0 if failures.is_empty() else 1)
