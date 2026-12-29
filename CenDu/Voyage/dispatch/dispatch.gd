## Scrubbable prologue performance. t is in seconds. All exposed positions are world space.
extends Node3D
const Grip=preload("res://dispatch/grip.gd")
const Scores=preload("res://visage/moods.gd")
const Lids=preload("res://visage/blink.gd")
const LETTER={
 "岑":Vector2(-52.68,3.04),"渡":Vector2(-21.71,4.26),"亲":Vector2(13.84,6.07),"启":Vector2(38.93,5.89),
 "归汀":Vector2(-65.22,-37.71),"北码头":Vector2(-49.30,-37.91),"印":Vector2(38.32,-24.82),
 "岑渡":Vector2(-37.195,3.65),"给领航人":Vector2(-58.73,-23.09)}
var pupil=preload("res://visage/pupil.gd").new()
var rig:Skeleton3D
var c
var letter:Node3D
var actor:Node3D
var player:AnimationPlayer
var j:Dictionary
var rest:Dictionary={}
var restore:Dictionary={}
var length1:=.0
var length2:=.0
var hinge:=Basis.IDENTITY
var eye_focus:=Vector3.ZERO
var wrist_error:=.0
var twist:=.0
var closure:=.0

func setup(puppet,envelope:Node3D):
 actor=puppet
 c=puppet.courier
 j=c.joints
 player=c.player
 rig=c.skeleton
 letter=envelope
 c.performing=true
 if not letter.get_parent():actor.add_child(letter)
 for label in j:rest[label]=rig.get_bone_global_rest(j[label]).basis.orthonormalized()
 length1=rig.get_bone_rest(j.lowerarm_r).origin.length()
 length2=rig.get_bone_rest(j.hand_r).origin.length()
 hinge=pair(rest.upperarm_r.y,rest.lowerarm_r.y)
 pupil.install(c.model,0,true)
 c.gear.update_gear(c.p,"Cast_Sun",0.)
 player.play("Idle",.0)
 pose(0.)

func pair(a:Vector3,b:Vector3)->Basis:
 var v:Vector3=(b-a*a.dot(b)).normalized()
 return Basis(a,v,a.cross(v))

func abs_bone(i:int)->Transform3D:return rig.get_bone_global_pose(i)
func orient(i:int,goal:Basis):
 var owner0=rig.get_bone_parent(i)
 var parent_pose=abs_bone(owner0).basis.orthonormalized()
 rig.set_bone_pose_rotation(i,(parent_pose.inverse()*goal).orthonormalized().get_rotation_quaternion())

func turn(i:int,v:Vector3):
 orient(i,Basis.from_euler(v)*abs_bone(i).basis)

func joint(key:String)->Vector3:return rig.global_transform*abs_bone(j[key]).origin

func eyes()->Vector3:return (joint("eye_l")+joint("eye_r"))*.5

func address(label:String="岑渡")->Vector3:
 var p:Vector2=LETTER.get(label,LETTER["岑渡"])
 return letter.global_transform*(Vector3(p.x,p.y,1.21)*.001)

func ramp(a:float,b:float,t:float)->float:
 var q:=clampf((t-a)/(b-a),.0,1.)
 return q*q*q*(10.+q*(6.*q-15.))

func arc(t:float,a:float,b:float,c0:float,d:float)->float:return ramp(a,b,t)-ramp(c0,d,t)

func page(t:float,lift:float,weight:float,look:float,breath:float)->Transform3D:
 var brief:=arc(t,1.416,2.36,2.428,3.317)
 var center:=Vector3(.006,1.348,.318).lerp(Vector3(-.016,1.549,.478),lift)
 center+=Vector3(-.022,.013,.028)*sin(lift*PI)
 center+=Vector3(.009,.006,.007)*brief
 center+=Vector3(.039,-.009,-.009)*weight
 center+=Vector3(.003*sin(t*2.195),.003*breath,.0021*sin(t*2.492+.64))
 center+=Vector3(.013,-.025,-.013)*look
 var roll:=lerpf(-.102,.054,lift)-.039*brief+.014*sin(2.08*t+.35)+.027*weight
 var pitch:=lerpf(.511,.419,lift)-.052*brief+.016*breath
 var dir:=lerpf(-.107,-.171,lift)+.119*weight+.013*cos(1.463*t)
 var basis:=Basis(Vector3.UP,dir)*Basis(Vector3.RIGHT,pitch)*Basis(Vector3.BACK,roll)*Basis(Vector3(-1.,0.,0.),Vector3.UP,Vector3.FORWARD)
 return Transform3D(basis,center)

func arms(goal:Transform3D,lift:float):
 var wrist:Transform3D=goal*Grip.SOCKET
 var shoulder:=abs_bone(j.upperarm_r).origin
 var wanted:Basis=wrist.basis*rest.hand_r.inverse()*rest.lowerarm_r
 var dx:Vector3=wrist.origin-shoulder
 var d:=clampf(dx.length(),.019,length1+length2-.0003)
 var line:=dx.normalized()
 var k:float=(d*d+length1*length1-length2*length2)/(2.*d)
 var w:=sqrt(maxf(.0,length1*length1-k*k))
 var pole:Vector3=-(wanted.y+.18*Vector3(.66,.92,.19))
 var bend:Vector3=Basis(line,lerpf(.208,.317,lift))*(pole-line*line.dot(pole)).normalized()
 var elbow:=shoulder+line*k+bend*w
 var a:Vector3=shoulder.direction_to(elbow)
 var b:Vector3=elbow.direction_to(wrist.origin)
 var swing:=pair(a,b)*hinge.inverse()
 var upper:Basis=swing*rest.upperarm_r
 var low:Basis=swing*rest.lowerarm_r
 low=Basis(Quaternion(low.y.normalized(),b))*low
 var fore:=Basis(Quaternion(wanted.y.normalized(),b))*wanted
 twist=low.x.signed_angle_to(fore.x,b)
 low=Basis(b,twist*.872)*low
 orient(j.upperarm_r,upper)
 orient(j.lowerarm_r,low)
 orient(j.hand_r,wrist.basis)
 for key in Grip.POSE:rig.set_bone_pose_rotation(j[key],Grip.POSE[key].normalized())
 var relative:Transform3D=abs_bone(j.hand_r)*Grip.SOCKET.affine_inverse()
 wrist_error=relative.origin.distance_to(goal.origin)
 letter.global_transform=rig.global_transform*relative

func eyelids(t:float)->float:
 var amount:=.0
 for q in [[.452,.057,.025,.114,.93],[2.968,.067,.043,.159,1.],[4.758,.066,.041,.126,1.],[6.782,.059,.04,.161,1.],[9.473,.068,.034,.157,1.]]:
  var a:float=q[0]
  var b:float=a+q[1]
  var stop:float=b+q[2]
  amount+=q[4]*arc(t,a,b,stop,stop+q[3])
 return clampf(amount,.0,1.)

func express(t:float,lookdown:float):
 closure=eyelids(t)
 var hesitate:=arc(t,.48,1.582,3.006,3.822)
 var recall:=arc(t,2.81,3.628,4.57,5.363)
 var hear:=arc(t,4.42,4.87,5.114,6.344)
 var resolve:=ramp(5.449,6.529,t)-.58*ramp(8.557,10.704,t)
 var smile:=arc(t,7.786,8.993,10.115,11.152)
 var moods=[.51,.41*smile,.87*hear,.68*resolve,.618*hesitate,.718*recall]
 for key in Scores.MAP[0].bones:
  if key=="head" or not j.has(key):continue
  var i:int=j[key]
  var n:=rig.get_bone_parent(i)
  var parent:=rig.get_bone_global_rest(n).basis.orthonormalized()
  var loc:=Vector3.ZERO
  var v:=Vector3.ZERO
  for k in moods.size():
   var values=Scores.MAP[k].bones[key]
   loc+=Vector3(values[0],values[1],values[2])*moods[k]
   v+=Vector3(values[3],values[4],values[5])*moods[k]
  v*=PI/180.
  var top=key.begins_with("lid_upper")
  if top or key.begins_with("lid_lower"):
   var base:Basis=parent*rig.get_bone_pose(i).basis*rest[key].inverse()
   var x=base.orthonormalized().get_euler().x
   var stop:=.386 if top else -.126
   v.x=lerpf(clampf(lookdown,-.197,.196)*(.221 if top else .099)+v.x,stop,closure)-x
   loc*=1.-closure
  var q:Basis=parent.inverse()*Basis.from_euler(v)*parent*rig.get_bone_pose(i).basis
  rig.set_bone_pose_rotation(i,q.orthonormalized().get_rotation_quaternion())
  if loc.length_squared()>.0000001:
   rig.set_bone_pose_position(i,rig.get_bone_pose_position(i)+parent.inverse()*loc*.001)

func lookat(t:float,external:Vector3,lift:float,breath:float):
 var seek:=ramp(.283,.674,t)
 var release:=ramp(4.693,4.887,t)
 var head_start:=ramp(.47,1.53,t)
 var follow:=ramp(4.66,5.738,t)
 var base:=Vector3(.445,1.578,2.963)
 var world_target=rig.to_local(external) if external.is_finite() else Vector3(2.025,1.861,2.947)
 var reading:Vector3=address("岑").lerp(address("渡"),ramp(2.354,2.482,t))
 reading=reading.lerp(address("亲"),ramp(2.777,2.836,t))
 reading=reading.lerp(address("启"),ramp(2.836,2.925,t))
 reading=reading.lerp(address("岑渡"),ramp(3.062,3.145,t))
 reading=reading.lerp(address("印"),ramp(3.677,3.817,t))
 reading=reading.lerp(address("岑渡"),ramp(4.181,4.306,t))
 var close=rig.to_local(reading)
 var yaw:float=clampf(atan2(world_target.x,world_target.z),-.946,.946)
 var pitch:float=clampf(-atan2(world_target.y-1.7,Vector2(world_target.x,world_target.z).length()),-.33,.43)
 var tilt:=.018*sin(t*1.552)-.052*arc(t,1.85,2.65,3.461,4.535)+.038*arc(t,4.95,5.651,6.336,8.917)
 var lower:=lerpf(.396,.293,lift)+.038*arc(t,3.148,3.916,4.299,4.744)
 var y0:=lerpf(.071,-.08,head_start)+.072*arc(t,2.3,3.056,3.923,4.568)
 var angle:=Vector3(lerpf(lerpf(.025,lower,head_start),pitch*.79,follow)+.0079*breath,lerpf(y0,yaw*.809,follow)+.0062*sin(t*1.802),tilt)
 var head_delta:=Basis.from_euler(angle)
 orient(j.neck_01,Basis.from_euler(angle*.321)*rest.neck_01)
 orient(j.head,head_delta*rest.head)
 var start:Vector3=rig.to_local(eyes())
 var close_dir:=start.direction_to(close)
 var distant_dir:=start.direction_to(world_target)
 var focus:=start.direction_to(base).slerp(close_dir,seek).slerp(distant_dir,release)
 var distance:=lerpf(lerpf(start.distance_to(base),start.distance_to(close),seek),start.distance_to(world_target),release)
 var eye_mark:=start+focus*distance
 eye_focus=rig.to_global(eye_mark)
 var shifted:=head_delta.inverse()*(eye_mark-start).normalized()
 var max_up:=lerpf(.197,.108,release)
 var wander:=lerpf(.332,.231,release)
 var down:=clampf(-asin(clampf(shifted.y,-1.,1.)),-max_up,.226)
 express(t,down)
 for i in [j.eye_l,j.eye_r]:
  var ray:=head_delta.inverse()*(eye_mark-abs_bone(i).origin).normalized()
  var dx:=clampf(atan2(ray.x,ray.z),-wander,wander)+.00178*sin(t*12.43)
  var dy:=clampf(-asin(clampf(ray.y,-1.,1.)),-max_up,.226)+.0019*sin(t*7.61)
  var name0="eye_l" if i==j.eye_l else "eye_r"
  orient(i,head_delta*Basis.from_euler(Vector3(dy,dx,0.))*rest[name0])
 Lids.seal(rig,restore)
 follow_through(t,yaw,pitch)

# Delay the ends of the queue in the same local frame as the head turn.
# Sampling from the score, instead of a spring accumulator, also permits reverse cuts.
func follow_through(t:float,yaw:float,pitch:float):
 var amount:=clampf((yaw+.08)/.678,-1.26,1.26)
 var nod:=clampf((.299-pitch*.79)/.33,-.6,1.37)
 for i in 4:
  var q:=t-.073*i
  var settle:=arc(q,.5,1.04,1.11,1.64)-.24*arc(q,1.14,1.61,1.68,2.13)
  var cue:=arc(q,4.691,5.268,5.318,5.892)-.34*arc(q,5.453,5.944,5.981,6.388)+.14*arc(q,6.051,6.424,6.53,6.986)
  var drift:=.31*sin(q*3.04)+.18*sin(q*5.174)
  var side:=amount*cue-.22*settle+.29*drift
  var dip:=nod*cue-.84*settle+.28*drift
  var hinge_y:=(-.078 if i==0 else -.022)*side
  var hinge_z:=(.02 if i==0 else .071)*side
  turn(j["hair_0"+str(i+1)],Vector3(.041*dip,hinge_y,hinge_z))
 for i in 4:
  var u:=t-.104*i
  var air:=arc(u,4.943,5.735,5.864,6.627)-.29*arc(u,6.068,6.624,6.756,7.611)
  turn(j["wind_0"+str(i+2)],Vector3(.006*air,-.021*air,.017*air))

func pose(time:float,target:=Vector3.INF):
 var t:=clampf(time,.0,11.)
 var breath:=.68*sin(t*1.997+.317)+.32*sin(t*3.031-.14)
 var lift:=arc(t,.651,2.557,6.43,8.253)
 var weight:=ramp(4.914,6.465,t)
 var turn_out:=ramp(5.871,8.518,t)
 var motion:=.159*weight-.047*lift
 Lids.reset(rig,restore)
 rig.reset_bone_poses()
 player.seek(fposmod(.312+t*.751,player.current_animation_length),true,true)
 turn(j.spine_01,Vector3(.0038*breath,motion*.207,.0))
 turn(j.spine_02,Vector3(.004*breath,motion*.328,.0))
 turn(j.spine_03,Vector3(.024*lift+.003*breath,motion*.465,-.024*lift))
 turn(j.clavicle_r,Vector3(.0,.111*lift+.05,-.081*lift))
 arms(page(t,lift,weight,turn_out,breath),lift)
 lookat(t,target,lift,breath)
 rig.force_update_all_bone_transforms()
 c.budget.fittings.apply()
 c.brooch.update()
 pupil.contour()
