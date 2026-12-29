## The release and hand support are presentation only. The original weapon
## transforms have already been published, including the floor correction.
extends RefCounted
const Rig=preload("res://visage/grip.gd")
const Hold=preload("res://Kit/tension.gd")
const Clasp=preload("res://Kit/clasp.gd")
var hands:=Rig.new()
var clasp:Dictionary={}
var stride:=Vector2(.0,.026)
var source:=stride
var gait:=""
var phase:=1.
var left:Transform3D
var right:Transform3D

func setup(kit):
 hands.setup(kit.rig)
 left=kit.left_anchor
 right=kit.right_anchor
 for id in ["Shield","Mirror","Arrow"]:
  if not kit.slots.has(id):continue
  var parts:Array=kit.slots[id].find_children("*","MeshInstance3D",true,false)
  if parts.size()!=1:continue
  if id=="Arrow":
   parts[0].mesh=Clasp.arrow(parts[0].mesh)
  else:
   clasp[id]=Clasp.new()
   clasp[id].mount(parts[0],id)

func reset(kit):
 hands.restore()
 kit.left_anchor=left
 kit.right_anchor=right

func _fingers(shot:String,tick:float)->Transform3D:
 var u:=tick if shot=="Bow_Draw" else tick+91. if shot=="Bow_Loose" else 31.
 var amount:=smoothstep(.0,4.5,u)*(1.-smoothstep(93.74,96.7,u))
 if amount<.00001:return Transform3D.IDENTITY
 var end:=1
 while end<Hold.TICKS.size()-1 and u>Hold.TICKS[end]:end+=1
 var t:=clampf(inverse_lerp(Hold.TICKS[end-1],Hold.TICKS[end],u),.0,1.)
 return hands.press(hands.right,Hold.STRING[end-1],Hold.STRING[end],t,amount)

func settle(kit,shot:String,tick:float):
 var rack:Dictionary=kit.slots
 if kit.blade and kit.blade.visible:
  kit.right_anchor=hands.steel()*right
 elif rack.Club.visible:
  kit.right_anchor=hands.press(hands.right,Hold.CLUB)*right
 elif rack.Spear.visible:
  var world:Transform3D=kit.rig.global_transform.affine_inverse()*kit.global_transform
  var grip:=_align(kit,kit.right_index,world*rack.Spear.transform,right)
  kit.right_anchor=hands.press(hands.right,Hold.SPEAR)*grip
 elif rack.Bow.visible and shot.begins_with("Bow_"):
  kit.right_anchor=_fingers(shot,tick)*right
 if rack.Bow.visible:
  var world:Transform3D=kit.rig.global_transform.affine_inverse()*kit.global_transform
  var bow:=_align(kit,kit.left_index,world*rack.Bow.transform,left)
  kit.left_anchor=hands.press(hands.left,Hold.BOW)*bow
 elif rack.Shield.visible or rack.Mirror.visible:
  var label:="Mirror" if rack.Mirror.visible else "Shield"
  if clasp.has(label):
   var x:Transform3D=kit.global_transform.affine_inverse()*kit.rig.global_transform
   var palm:Transform3D=x*kit.rig.get_bone_global_pose(kit.left_index)*left
   clasp[label].swing(rack[label].basis.inverse()*palm.basis.y)
  kit.left_anchor=hands.press(hands.left,Hold.SHIELD)*left

# Repose two rigid arm segments about the measured socket. Both elbow
# lengths are taken from the current skinned actor, including all blends.
func _bend(i:int,q:Quaternion,limit:float,free:float):
 var old:=hands.sk.get_bone_pose_rotation(i)
 var size:=old.angle_to(q)
 var factor:=1.
 if size>.00001 and free>0.:factor=lerpf(1.,tanh(size/limit)*limit/size,free)
 hands.turn(i,old.slerp(q,factor))

func _align(kit,side:int,target:Transform3D,rest:Transform3D,free:=.0)->Transform3D:
 var s:=hands.sk
 var fore:=s.get_bone_parent(side)
 var upper:=s.get_bone_parent(fore)
 var a:=s.get_bone_global_pose(upper)
 var b:=s.get_bone_global_pose(fore)
 var c:=s.get_bone_global_pose(side)
 var original:=c*rest
 var desired:=target*rest.affine_inverse()
 if (desired.origin-c.origin).length_squared()<.00000000001 and desired.basis.is_equal_approx(c.basis):return rest
 var arm:=b.origin-a.origin
 var outer:=c.origin-b.origin
 var span:=desired.origin-a.origin
 var distance:=span.length()
 var limit:=arm.length()+outer.length()
 if distance<.03:return rest
 var direction:=span/distance
 distance=minf(distance,limit-.00037)
 var along:=(arm.length_squared()-outer.length_squared()+distance*distance)/(2.*distance)
 var pole:=arm.slide(direction)
 if pole.length_squared()<.000006:pole=(-Vector3.FORWARD).slide(direction)
 if pole.length_squared()<.000006:return rest
 var elbow:=direction*along+pole.normalized()*sqrt(maxf(.0,arm.length_squared()-along*along))
 var qa:=Quaternion(arm.normalized(),elbow.normalized())
 var qb:=Quaternion(outer.normalized(),(direction*distance-elbow).normalized())
 var upper_parent:=s.get_bone_global_pose(s.get_bone_parent(upper)).basis.get_rotation_quaternion()
 var aa:=qa*a.basis.get_rotation_quaternion()
 var bb:=qb*b.basis.get_rotation_quaternion()
 if side==kit.left_index:
  # Distribute roll up the forearm, instead of placing it at the wrist.
  var natural:=s.get_bone_pose_rotation(side)
  var swing:=desired.basis.get_rotation_quaternion()*natural.inverse()*bb.inverse()
  if swing.w<.0:swing=-swing
  var axis:=(direction*distance-elbow).normalized()
  var twist:=2.*atan2(Vector3(swing.x,swing.y,swing.z).dot(axis),swing.w)
  bb=Quaternion(axis,clampf(.82*twist,-1.02,1.02))*bb
 _bend(upper,upper_parent.inverse()*aa,.23,free)
 _bend(fore,aa.inverse()*bb,.828,free)
 _bend(side,bb.inverse()*desired.basis.get_rotation_quaternion(),.281,free)
 return s.get_bone_global_pose(side).affine_inverse()*original


# Match the mixer's .126 s walk blends. A held frame retains this blend,
# an absolute seek or another weapon starts from the requested style.
func _carry(shot:String,dt:float)->Vector2:
 var desired:=Vector2(.0,.026)
 match shot:
  "Run":desired.x=.574
  "Walk":desired=Vector2(.554,.079)
  "Crouch_Walk":desired=Vector2(.295,.113)
  "Crouch_Down","Crouch_Idle","Crouch_Up":desired.y=.113
  "Idle":pass
  _:
   gait=""
   return desired
 if shot!=gait:
  source=stride
  phase=.0 if not gait.is_empty() and dt>.0 else 1.
  gait=shot
 elif dt>.0:phase=minf(1.,phase+dt/.126)
 stride=source.lerp(desired,smoothstep(.0,1.,phase))
 return stride

func _soften(kit,amount:float):
 # Retain a reduced version of the free arm swing in a sprint.
 if amount<=.0:return
 const IDLE=[Quaternion(.03159663,.17593777,.46211858,.86861612),
  Quaternion(-.44066901,.01785917,-.04947828,.89612710),
  Quaternion(-.12849612,-.07410313,.04526891,.98790091)]
 for k in 3:
  var id:int=kit.left_index-2+k
  hands.turn(id,hands.sk.get_bone_pose_rotation(id).slerp(IDLE[k],amount))

func _outward(id:int,angle:float,axis:Vector3):
 if absf(angle)<.00001:return
 var s:=hands.sk
 var pq:=s.get_bone_global_pose(s.get_bone_parent(id)).basis.get_rotation_quaternion()
 var q:=s.get_bone_pose_rotation(id)
 hands.turn(id,pq.inverse()*Quaternion(axis,angle)*pq*q)

func transfer(kit,shot:String,tick:float,lean:float,dt:float):
 var bow:Node3D=kit.slots.Bow
 if not bow.visible:
  gait=""
  return
 var posture:=_carry(shot,dt)
 var free:=1.
 if shot=="Bow_Aim":return
 if shot=="Bow_Draw":free=1.-smoothstep(3.23,5.,tick)
 elif shot=="Bow_Loose":free=smoothstep(5.81,8.71,tick)
 if free<.00001:
  if shot=="Bow_Draw" and tick<6.72:_cant(kit,bow,tick,lean)
  return
 _soften(kit,posture.x)
 var frame:Transform3D=kit.rig.global_transform.affine_inverse()*kit.global_transform
 var old:Transform3D=frame*bow.transform
 var carry:=shot=="Bow_Draw" or shot=="Bow_Loose"
 if carry or absf(lean)>.0001:
  var old_hand:Transform3D=kit.rig.get_bone_global_pose(kit.left_index)*left
  var reach:=smoothstep(.1,6.9,tick) if shot=="Bow_Draw" else 1.-smoothstep(5.8,14.,tick) if carry else .0
  var home:=Basis(Vector3.RIGHT,.794+lean*free)
  old.basis=home.slerp(old_hand.basis.orthonormalized(),reach)
 if posture.x>.0:
  old.origin=(kit.rig.get_bone_global_pose(kit.left_index)*left).origin
 _align(kit,kit.left_index,old,left,free)
 var upper:int=kit.left_index-2
 var spread:=posture.y
 if carry:
  var time:=tick if shot=="Bow_Draw" else (14.-tick)*.826
  var dip:=smoothstep(.22,.98,lean)
  spread=.026+.187*smoothstep(.0,1.56,time)*(1.-smoothstep(3.8,5.,time))
  spread+=dip*(.187+.21*smoothstep(1.12,2.68,time))
  var reach:=smoothstep(1.55,3.82,time)*(1.-smoothstep(4.0,5.,time))
  _outward(upper,-.267*dip*reach,Vector3.RIGHT)
 if not carry:spread+=.187*smoothstep(.22,.98,lean)
 var axis:=Vector3.BACK.rotated(Vector3.RIGHT,lean*free)
 if shot=="Hit_Heavy":
  var jerk:=smoothstep(14.8,18.85,tick)*(1.-smoothstep(21.,25.3,tick))
  spread+=.146*smoothstep(.0,1.04,tick)*(1.-smoothstep(2.41,4.85,tick))
  var rise:=smoothstep(1.55,3.67,tick)*(1.-smoothstep(4.64,7.32,tick))
  _outward(upper,.293*rise,Vector3.UP)
  spread+=.368*smoothstep(37.,41.26,tick)*(1.-smoothstep(44.25,48.,tick))
  var brace:=smoothstep(21.,24.4,tick)*(1.-smoothstep(35.8,38.7,tick))
  _outward(upper,-.196*brace,Vector3.RIGHT)
  _outward(upper,-.273*brace,Vector3.UP)
  _outward(upper,.477*jerk,Vector3.UP)
  _outward(upper,.31*jerk,Vector3.RIGHT)
  spread-=.253*jerk
  spread+=.181*smoothstep(15.4,17.,tick)*(1.-smoothstep(17.,18.46,tick))
 elif shot=="Hit_Light":
  spread+=.149*smoothstep(3.,6.5,tick)*(1.-smoothstep(10.,13.2,tick))
 elif shot=="Hit_Medium":
  _outward(upper,.582*smoothstep(10.28,14.28,tick)*(1.-smoothstep(17.6,21.,tick)),Vector3.UP)
  spread+=.366*smoothstep(10.42,14.71,tick)*(1.-smoothstep(22.,28.6,tick))
  spread+=.12*smoothstep(20.,23.24,tick)*(1.-smoothstep(26.,28.85,tick))
 elif shot=="Repelled":
  _outward(upper,.584*smoothstep(12.,16.22,tick)*(1.-smoothstep(18.23,22.7,tick)),Vector3.UP)
  spread+=.332*smoothstep(26.,30.21,tick)*(1.-smoothstep(35.52,39.8,tick))
 _outward(upper,spread*free,axis)
 if shot=="Hit_Heavy":
  _arc(upper,tick,IMPACT,1.)
  _outward(upper,.238*smoothstep(15.83,17.31,tick)*(1.-smoothstep(17.63,18.93,tick)),Vector3.RIGHT)
  if tick>=15. and tick<=24.:
   var index:=clampf((tick-16.)*4.,.0,28.)
   var pos:=floori(index)
   var now:Vector3=RECOIL[pos].lerp(RECOIL[mini(28,pos+1)],index-pos)
   now*=smoothstep(15.,16.,tick)*(1.-smoothstep(23.,24.,tick))
   _outward(upper,now.x,Vector3.RIGHT)
   _outward(upper,now.y,Vector3.UP)
   _outward(upper,now.z,Vector3.BACK)
 elif shot=="Bow_Draw" and lean>.00001:
  _arc(upper,tick,PREPARE,smoothstep(.18,1.07,lean))
  var knee:=smoothstep(.01,.303,lean)*(1.+.269*smoothstep(.57,1.,lean))
  var through:=smoothstep(1.12,3.97,tick)*(1.-smoothstep(4.0,5.,tick))
  _outward(upper,-.358*knee*through,Vector3.RIGHT)
 elif shot=="Bow_Loose" and lean>.00001:
  _arc(upper,tick,SINK,smoothstep(.18,1.07,lean))
  var knee:=smoothstep(.078,.378,lean)*(1.-smoothstep(.67,.94,lean))
  var through:=smoothstep(6.32,7.56,tick)*(1.-smoothstep(8.26,9.44,tick))
  _outward(upper,-.373*knee*through,Vector3.RIGHT)
  _outward(upper,.151*knee*through,Vector3.BACK)
 var shown:Transform3D=frame.affine_inverse()*kit.rig.get_bone_global_pose(kit.left_index)*left
 var move:=shown*bow.transform.affine_inverse()
 bow.transform=shown
 kit.bow_origin=shown
 kit.arrow_nock=move*kit.arrow_nock
 for strand in kit.strings:strand.transform=move*strand.transform
 if shot=="Bow_Draw":_cant(kit,bow,tick,lean)

# Roll about the line through shelf and nock. Both points, the arrow and
# the brace length remain fixed. Ease to zero before the settled draw.
func _cant(kit,bow:Node3D,tick:float,lean:float):
 var amount:=smoothstep(.04,.38,lean)*(1.-.73*smoothstep(.76,1.05,lean))
 amount*=smoothstep(3.13,4.48,tick)*(1.-smoothstep(5.,6.62,tick))
 if amount<.00001:return
 var anchor:Vector3=kit.arrow_nock
 var direction:=anchor.direction_to(bow.transform*Vector3(-.043,.058,.0))
 var spin:=Basis(direction,-.145*amount)
 var movement:=Transform3D(spin,anchor-spin*anchor)
 bow.transform=movement*bow.transform
 kit.bow_origin=bow.transform
 for strand in kit.strings:strand.transform=movement*strand.transform

const IMPACT=[
 Vector3(13.,.0,.0),Vector3(16.,.115,.15),Vector3(17.,.16,.25),
 Vector3(18.,.073,.089),Vector3(19.,.041,.0),Vector3(21.,.028,-.083),Vector3(24.,.0,.0),
 Vector3(26.,.0,.0),Vector3(29.,-.089,.0),Vector3(31.,-.178,.0),Vector3(32.,-.267,.0),
 Vector3(33.,-.283,.104),Vector3(35.,-.338,.177),Vector3(38.,-.417,.292),
 Vector3(39.,-.381,.284),Vector3(40.,-.275,.217),Vector3(41.,-.169,.148),Vector3(45.,.0,.0)]
const PREPARE=[
 Vector3(2.,.0,.0),Vector3(3.02,-.051,.0),Vector3(3.66,-.069,-.204),
 Vector3(4.18,-.038,-.416),Vector3(5.,.0,.0)]
const SINK=[
 Vector3(5.8,.0,.0),Vector3(6.5,-.36,.0),Vector3(7.,-.646,.0),
 Vector3(7.25,-.66,.168),Vector3(7.75,-.396,.154),Vector3(8.25,-.225,.131),
 Vector3(8.75,-.138,.052),Vector3(9.53,-.094,.047),Vector3(10.42,.0,.0)]
func _arc(id:int,t:float,points:Array,gain:float):
 if t<=points[0].x or t>=points[-1].x:return
 var j:=1
 while j<points.size()-1 and points[j].x<t:j+=1
 var a:Vector3=points[j-1]
 var b:Vector3=points[j]
 var c:Vector3=points[maxi(0,j-2)]
 var d:Vector3=points[mini(points.size()-1,j+1)]
 var u:=inverse_lerp(a.x,b.x,t)
 var v:=a.cubic_interpolate_in_time(b,c,d,u,b.x-a.x,c.x-a.x,d.x-a.x)
 _outward(id,gain*v.y,Vector3.RIGHT)
 _outward(id,gain*v.z,Vector3.BACK)

const RECOIL=[Vector3(-0.028,0.084,0.06),
 Vector3(-0.04056,0.084,0.07127),
 Vector3(-0.09344,0.09752,0.13),
 Vector3(-0.11856,0.15448,0.2),
 Vector3(-0.184,0.18152,0.25873),
 Vector3(-0.262,0.252,0.27),
 Vector3(-0.34,0.336,0.27),
 Vector3(-0.418,0.40648,0.27),
 Vector3(-0.48344,0.42,0.27),
 Vector3(-0.496,0.40648,0.27),
 Vector3(-0.50856,0.34952,0.25873),
 Vector3(-0.56144,0.32248,0.2),
 Vector3(-0.56144,0.26552,0.13),
 Vector3(-0.496,0.23848,0.07127),
 Vector3(-0.418,0.168,0.06),
 Vector3(-0.34,0.09752,0.04873),
 Vector3(-0.262,0.084,0.00127),
 Vector3(-0.19656,0.084,-0.01),
 Vector3(-0.184,0.084,-0.01),
 Vector3(-0.184,0.084,-0.01),
 Vector3(-0.17144,0.084,-0.01),
 Vector3(-0.11856,0.084,-0.01),
 Vector3(-0.106,0.084,-0.01),
 Vector3(-0.106,0.084,-0.01),
 Vector3(-0.106,0.084,-0.01),
 Vector3(-0.106,0.084,-0.01),
 Vector3(-0.106,0.084,-0.01),
 Vector3(-0.09344,0.084,-0.01),
 Vector3(-0.04056,0.084,-0.01)]
