## A full-detail observer for title portraits and the mail sequence.
## Keep the performance reversible. Apply head motion once, let the eyes
## acquire the mark sooner and let the eyelids shade the *new* eye pose.
extends RefCounted
const Actor=preload("res://visage/expression.gd")
var score:=Actor.new()
var light:=preload("res://visage/pupil.gd").new()
var rig:Skeleton3D
var head:=-1
var eyes:=PackedInt32Array()
var binds:Array[Basis]=[]
var reference:=Basis.IDENTITY
var originals:Array[Quaternion]=[]
var courier
var aiming:=Vector2.ZERO
var first:=true

func setup(puppet,light_index:int=0):
 if not puppet or not puppet.courier:return
 courier=puppet.courier
 rig=courier.skeleton
 head=rig.find_bone("head")
 if head<0:return
 reference=rig.get_bone_global_rest(head).basis.orthonormalized()
 eyes.clear()
 binds.clear()
 for name0 in ["eye_l","eye_r"]:
  var j:=rig.find_bone(name0)
  if j<0:return
  eyes.append(j)
  binds.append(rig.get_bone_global_rest(j).basis.orthonormalized())
 score.start(rig)
 light.install(courier.model,light_index)
 courier.performing=true
 first=true

func before_pose():
 if not is_instance_valid(rig):return
 for i in originals.size():rig.set_bone_pose_rotation(eyes[i],originals[i])
 originals.clear()
 score.restore(rig)

func look(target:Vector3,dt:float,expression:int=0,weight:=1.,hold:=false):
 if not is_instance_valid(rig) or eyes.size()!=2:return
 if score.state!=expression:score.next(expression-score.state,first or dt==0.)
 var local:=rig.to_local(target)
 var posed:=rig.get_bone_global_pose(head)
 var inverse:=reference*posed.basis.orthonormalized().inverse()
 var front:=inverse*(local-posed.origin).normalized()
 score.settle(rig,dt,front,true,true,hold)
 posed=rig.get_bone_global_pose(head)
 inverse=reference*posed.basis.orthonormalized().inverse()
 front=inverse*(local-posed.origin).normalized()
 var delta:=Vector2(atan2(front.x,front.z),-asin(clampf(front.y,-1.,1.)))
 var reach:=clampf(weight*smoothstep(.532,.852,front.z),0.,1.)
 aiming=delta if first or dt<=0. else aiming.lerp(delta,1.-exp(-22.5*dt))
 var direction:=Vector3(sin(aiming.x)*cos(aiming.y),-sin(aiming.y),cos(aiming.x)*cos(aiming.y))
 var goal:=posed.origin+inverse.inverse()*direction*maxf(.994,local.distance_to(posed.origin))
 for i in eyes.size():
  var j=eyes[i]
  var neutral:=rig.get_bone_pose_rotation(j)
  originals.append(neutral)
  var ray:=inverse*(goal-rig.get_bone_global_pose(j).origin).normalized()
  var angles0:=light.steer(ray,score.offset,i==0)
  var yaw:=angles0.x
  var pitch:=angles0.y
  var shift:=Basis.from_euler(Vector3(clampf(pitch,-.131,.168),clampf(yaw,-.306,.306),0.))
  var eye:=(reference.inverse()*shift*binds[i]).get_rotation_quaternion()
  rig.set_bone_pose_rotation(j,neutral.slerp(eye,reach*.993))
 rig.force_update_all_bone_transforms()
 courier.budget.fittings.apply()
 light.contour()
 if not hold:light.evolve(dt)
 first=false

