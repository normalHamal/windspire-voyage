## Fallen poses span more than two metres. Fit the actor to the two landings
## and the ramp as a continuous section. Only the displayed skeleton moves.
extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const F=preload("res://core/fighter.gd")
const B=Atlas.B
const Witness=preload("res://world/contacts.gd")
var active:=false
var upright:=false
var kneeling:=false
var grounded_recovery:=false
var sudden:=false
var release:=0.
var quick_phase:=.0
var support:float=NAN
var slab:Dictionary={}
var base:=.0
var along:=.0
var slope:=.0
var floor_h:=.0
var low_h:=.0
var high_h:=.0
var root_id:=-1
var position:=Vector3.ZERO
var moved:=false
var bones:=PackedInt32Array()
var poses:Array[Transform3D]=[]
var cloud:=PackedVector3Array()

static func _landing(ground:Atlas,point:Vector2)->float:
 var layers=ground.cover_index.get(Atlas.bin_at(point),Atlas.EMPTY_LIST)
 for i in range(layers.size()-1,-1,-1):
  var zone=layers[i]
  if Atlas.in_rect(point,zone):
   return .019+minf(.022,ground.zones.find(zone)*.0011) if zone.k in ["stone","wood","grass","ice"] else .0
 return .0

func sample(ground:Atlas,p:F,heel:float,allowed:bool):
 active=false
 upright=false
 kneeling=false
 grounded_recovery=p.action in ["rise","down"]
 sudden=p.action=="rise" and p.duration<.31
 quick_phase=p.ratio() if sudden else .0
 if not sudden:support=NAN
 release=.0
 if not allowed:return
 var low:=p.action in ["down","rise","dead","roll"]
 slab={}
 var point:=p.xy()
 for s in ground.spans:
  if is_equal_approx(s.b.y,s.a.y):continue
  var off:=point-B.flat(s.a)
  var at:=off.dot(s.axis)
  if at< -1.27 or at>s.length+1.27 or absf(off.cross(s.axis))>s.w*.5+.37:continue
  var grade:float=(s.b.y-s.a.y)/s.length
  if absf(s.a.y+grade*clampf(at,.0,s.length)-p.pos.y)>.066:continue
  slab=s
  base=s.a.y-p.pos.y
  along=at
  slope=grade
  floor_h=.0955*sqrt(1.+slope*slope)-.082
  var lateral:Vector2=off-s.axis*along
  low_h=_landing(ground,B.flat(s.a)+lateral-s.axis*.13)
  high_h=_landing(ground,B.flat(s.b)+lateral+s.axis*.13)
  if sudden:release=smoothstep(.025,.415,absf(slope))
  kneeling=p.action=="hurt" and p.force==2
  active=low or kneeling
  upright=not active
  return
 if low and absf(heel)>.002:
  active=true
  base=heel

func restore(sk:Skeleton3D):
 if moved:
  sk.set_bone_pose_position(root_id,position)
  moved=false

func _read(sk:Skeleton3D,joints:Dictionary,coat_only:=false):
 if bones.is_empty():
  for name0 in Witness.JOINTS:bones.append(joints[name0])
  poses.resize(bones.size())
  cloud.resize(Witness.CONTACT.size())
 for j in bones.size():poses[j]=sk.get_bone_global_pose(bones[j])
 for i in Witness.HEM if coat_only else Witness.CONTACT.size():
  var v:Array=Witness.CONTACT[i]
  var pt:Vector3=(poses[v[0]]*v[1])*v[2]
  for j in range(3,v.size(),3):pt+=(poses[v[j]]*v[j+1])*v[j+2]
  cloud[i]=pt

func roll_weight(sk:Skeleton3D,joints:Dictionary)->float:
 # Measure the actual blended pose. This includes early recoveries during
 # knockback, when the cog can still be nearly at standing height.
 if slab.is_empty():return 1.
 if kneeling:return 1.-smoothstep(.599,.917,sk.get_bone_global_pose(joints.pelvis).origin.y)
 var head:=sk.get_bone_global_pose(joints.head).origin.y
 return 1.-smoothstep(.343,1.64,head)

func _deck(t:float)->float:
 # The landing and ramp tops are independent meshes. Spread the higher
 # rim into the lower face over one boot sole, monotonically, so any two
 # neighbouring contact witnesses still bound the lip between them.
 var end:float=slab.length
 var trim:=floor_h
 if t<.19:
  trim=maxf(trim,low_h)+(low_h-maxf(trim,low_h))*smoothstep(.0,.19,-t)+(floor_h-maxf(trim,low_h))*smoothstep(.0,.19,t)
 elif t>end-.19:
  trim=maxf(trim,high_h)+(high_h-maxf(trim,high_h))*smoothstep(.0,.19,t-end)+(floor_h-maxf(trim,high_h))*smoothstep(.0,.19,end-t)
  trim+=absf(slope)*.018*(1.-smoothstep(.014,.168,absf(end-t)))
 return slope*clampf(t,.0,end)+trim

func _bend(sk:Skeleton3D,joints:Dictionary,saved:Dictionary,dir:Vector3,angle:float):
 # A body can flex on a change of grade. Tilt the torso and upper legs
 # around their own joint pivots; preserve bone lengths and neck motion.
 if along>1.21 and along<slab.length-1.21:return
 var loaded:=1.-smoothstep(.198,1.318 if grounded_recovery else .632,sk.get_bone_global_pose(joints.head).origin.y)
 if loaded<.001:return
 var cs:=cos(angle)
 var sn:=sin(angle)
 var axis:=dir.cross(Vector3.UP).normalized()
 var pelvis:=sk.get_bone_global_pose(joints.pelvis).basis.orthonormalized().get_rotation_quaternion()
 for link in [[joints.spine_01,joints.head],[joints.thigh_l,joints.foot_l],[joints.thigh_r,joints.foot_r]]:
  var j:int=link[0]
  var anchor:=sk.get_bone_global_pose(j).origin
  var end:=sk.get_bone_global_pose(link[1]).origin
  var u:=along+cs*anchor.dot(dir)-sn*anchor.y
  var v:=along+cs*end.dot(dir)-sn*end.y
  var portion:=smoothstep(.114,.561,absf(v-u))*loaded
  if portion<.001:continue
  var tilt:=atan(slope*(clampf(v,.0,slab.length)-clampf(u,.0,slab.length))/(v-u))
  var delta:=clampf(tilt-angle,-.219,.219)*portion
  if absf(delta)<.0001:continue
  var original:=sk.get_bone_pose_rotation(j)
  if not saved.has(j):saved[j]=original
  sk.set_bone_pose_rotation(j,(pelvis.inverse()*Quaternion(axis,delta)*pelvis*original).normalized())
 _read(sk,joints)
 # At the crest the nominal secant can leave a heel in the air. Balance
 # the contacts around the pelvis using the actual supporting shoulders
 # and boots, including asymmetric poses and the projected tail.
 var rest:=1.-smoothstep(.198,.917 if grounded_recovery else .51,sk.get_bone_global_pose(joints.head).origin.y)
 if rest<.001:return
 var centre:=sk.get_bone_global_pose(joints.pelvis).origin
 var feet:=(sk.get_bone_global_pose(joints.foot_l).origin+sk.get_bone_global_pose(joints.foot_r).origin)*.5
 var prone:=(feet-sk.get_bone_global_pose(joints.head).origin).slide(Vector3.UP).normalized()
 var influence:=absf(prone.dot(dir))
 rest*=smoothstep(.227,.823,influence)*smoothstep(.074,.35,absf(slope))
 if rest<.001:return
 var core:=-INF
 var span:=-INF
 var heel:=-INF
 var shoulders:=-INF
 for p in cloud:
  var d:=p.dot(dir)
  var z:=(p-centre).dot(prone)
  var gap:=_deck(along+d*cs-p.y*sn)-p.y*cs-d*sn
  if absf(z)<.222:core=maxf(core,gap)
  elif z>0.:heel=maxf(heel,gap)
  else:shoulders=maxf(shoulders,gap)
  span=maxf(span,gap)
 if not is_finite(core) or not is_finite(heel) or not is_finite(shoulders):return
 var bend:=[.0,.0]
 var span_max:=maxf(core,span-.073)
 for end in 2:
  # Include a small clearance behind the head, matching the flat pose.
  var d:float=(maxf(shoulders,core-.076)-span_max+.009 if end==0 else maxf(heel,core-.083)-span_max+.002)
  bend[end]=clampf(d*(1.42 if end==0 else 1.157),-.105,.117)*rest
 var curl:=prone.cross(Vector3.UP).normalized()
 for j in [joints.spine_01,joints.thigh_l,joints.thigh_r]:
  var delta:float= -bend[0] if j==joints.spine_01 else bend[1]
  if absf(delta)<.0002:continue
  var original:=sk.get_bone_pose_rotation(j)
  if not saved.has(j):saved[j]=original
  sk.set_bone_pose_rotation(j,(pelvis.inverse()*Quaternion(curl,delta)*pelvis*original).normalized())
 _read(sk,joints)

func solve(sk:Skeleton3D,joints:Dictionary,saved:Dictionary,weight:float,dt:float):
 var roll:=Quaternion.IDENTITY
 var lift:=base
 if not slab.is_empty():
  _read(sk,joints)
  var dir:=sk.global_basis.inverse()*B.v3(slab.axis)
  var start:=-.27
  var end:=.27
  for p in cloud:
   var coord:=p.dot(dir)*(1.-smoothstep(.107,.471,p.y))
   start=minf(start,coord)
   end=maxf(end,coord)
  if grounded_recovery:
   var half:=.95*absf(dir.z)+.293*absf(dir.x)
   start= -half
   end=half
  # Use the secant through both supports instead of the gradient under
  # the pivot. Reproject once to account for shortening when tilted.
  var angle:=.0
  for pass_idx in 2:
   var a:=along+start*cos(angle)
   var b:=along+end*cos(angle)
   angle=atan(slope*(clampf(b,0.,slab.length)-clampf(a,0.,slab.length))/(b-a))*weight
  _bend(sk,joints,saved,dir,angle)
  var cs:=cos(angle)
  var sn:=sin(angle)
  var pressure:=-INF
  var air:=.076
  for p in cloud:
   air=minf(air,p.y)
   var d:=p.dot(dir)
   var t:=along+d*cs-p.y*sn
   pressure=maxf(pressure,_deck(t)-p.y*cs-d*sn)
  # Preserve the authored gap on poses with a short airborne interval.
  var reach:=pressure+maxf(.0074,air)
  if sudden:
   # Match the outgoing airborne margin before leaning onto the hands.
   var brace:=maxf(pressure+.0074,_deck(along)-.002)
   reach=lerpf(reach,brace,smoothstep(.0,.282,quick_phase))
   # Dampen the release of a high support as it transfers to the other
   # hand. Never smooth an upward step into the physical floor.
   if dt>.0 and is_finite(support):reach=maxf(reach,support-dt*4.83)
   support=reach
  lift+=reach
  roll=Quaternion(dir.cross(Vector3.UP).normalized(),angle)
 root_id=joints.Root
 var original:=sk.get_bone_pose_rotation(root_id)
 if not saved.has(root_id):saved[root_id]=original
 position=sk.get_bone_pose_position(root_id)
 sk.set_bone_pose_position(root_id,roll*position+Vector3.UP*lift)
 sk.set_bone_pose_rotation(root_id,(roll*original).normalized())
 moved=true


# Height and normal of the tangent supporting one oriented boot. At a change
# of grade the contact may be at the heel, tip, or at the break itself.
func boot(point:Vector3,reach:Vector2,amount:float,p:F)->Vector4:
 var station:float=along+B.flat(point-p.pos).dot(slab.axis)
 var a:=station+minf(-.096,reach.x-.069)
 var b:=station+maxf(.096,reach.x+.069)
 var q:=slope*(clampf(b,.0,slab.length)-clampf(a,.0,slab.length))/(b-a)
 var height:=maxf(_deck(a)-q*(a-station),_deck(b)-q*(b-station))
 if a<slab.length and b>slab.length:
  height=maxf(height,_deck(slab.length)-q*(slab.length-station))
 if a<.0 and b>.0:height=maxf(height,_deck(.0)+q*station)
 var y:=point.y-p.pos.y
 var delta:float=(height+base+y*(sqrt(1.+q*q)-1.))*amount
 var bias:=.0008 if p.action=="idle" and p.velocity.length_squared()<.06 else .0026
 bias+=.004*(1.-smoothstep(.183,.363,minf(absf(station),absf(station-slab.length))))
 var n:Vector3=B.v3(-slab.axis*q,1.).normalized()
 return Vector4(n.x,n.y,n.z,delta+bias*amount)


# The loose vents on the coat swing below knee height when bracing.
# Lift only the affected panel around its own sewn attachment point.
func hems(sk:Skeleton3D,joints:Dictionary,saved:Dictionary):
 if absf(slope)<.143:return
 var dir:=sk.global_basis.inverse()*B.v3(slab.axis)
 var turns:Dictionary={}
 _read(sk,joints,true)
 for i in Witness.HEM:
  var p:=cloud[i]
  var station:=along+p.dot(dir)
  var need:=base+_deck(station)+.003-p.y
  if need<=.0:continue
  var key:=String(Witness.JOINTS[Witness.CONTACT[i][0]]).trim_suffix("_tip")
  var id:int=joints[key]
  var arm:=p-sk.get_bone_global_pose(id).origin
  var n:=Vector3.UP-dir*slope if station>.0 and station<slab.length else Vector3.UP
  var axis:=arm.cross(n)
  var travel:=axis.length()
  if travel<.002:continue
  var angle:=clampf(1.147*need/travel,.0,.241)
  if id not in turns or angle>turns[id].w:
   axis/=travel
   turns[id]=Vector4(axis.x,axis.y,axis.z,angle)
 for id in turns:
  var t:Vector4=turns[id]
  var q:=Quaternion(Vector3(t.x,t.y,t.z),t.w)
  var parent:=sk.get_bone_global_pose(sk.get_bone_parent(id)).basis.orthonormalized().get_rotation_quaternion()
  var original:=sk.get_bone_pose_rotation(id)
  if not saved.has(id):saved[id]=original
  sk.set_bone_pose_rotation(id,(parent.inverse()*q*parent*original).normalized())


# Retain the two endpoints and the simulated recovery time. On a steep
# incline allow more of the available interval for the foot to take load.
func recovery_arc(start:float,end:float,ratio:float,entry:float)->float:
 if not active or release<=.001:return lerpf(start,end,ratio)
 # The hinge of the hip travels a longer arc while crossing a landing.
 # Ease the extra travel into the middle of the recovery, not the input.
 var corner:=1.-smoothstep(.066,1.116,minf(absf(along),absf(along-slab.length)))
 if entry>=.603:
  var onset:=smoothstep(.01,.412,ratio)*(1.-smoothstep(.412,.87,ratio))
  return lerpf(start,end,ratio-.026*onset*corner*release)
 if start>1.44:return lerpf(start,end,ratio)
 var gather:=smoothstep(.188,.571,ratio)*(1.-smoothstep(.571,.984,ratio))
 ratio-=.036*gather*corner*release*smoothstep(.464,.57,entry)
 var cost:=.128*release*smoothstep(.364,.556,entry)
 var source:=start+cost*smoothstep(.768,1.427,start)
 var reach:=lerpf(source,end+cost,ratio)
 if reach<.768:return reach
 if reach>1.427+cost:return reach-cost
 var t:=lerpf(.768,1.427,inverse_lerp(.768,1.427+cost,reach))
 for i in 3:t=reach-cost*smoothstep(.768,1.427,t)
 return t

func release_power(entry:float)->float:
 return lerpf(2.627,lerpf(1.747,3.324,smoothstep(.329,.603,entry)),release if active else .0)

