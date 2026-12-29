## Local to a single actor. Restore before the next animation evaluation, even
## on a zero-duration seek. Do not accumulate a wrist correction in the mixer.
extends RefCounted
const Pose=preload("res://visage/finger_pose.gd")
const DIGITS=["thumb","index","middle","ring","pinky"]
var sk:Skeleton3D
var left:=PackedInt32Array()
var right:=PackedInt32Array()
var blade:=-1
var offsets:Dictionary={}
var unturned:=Transform3D.IDENTITY
var home_rotation:=Quaternion.IDENTITY
var sword_back:=false

func _side(side:String)->PackedInt32Array:
 var a:=PackedInt32Array([sk.find_bone("hand_"+side)])
 for digit in DIGITS:
  for n in 3:a.append(sk.find_bone(digit+"_0"+str(n+1)+"_"+side))
 return a

func setup(s:Skeleton3D):
 sk=s
 right=_side("r")
 left=_side("l")
 blade=sk.find_bone("sword_r")
 assert(blade>=0 and sk.get_bone_parent(blade)==right[0])

func restore():
 for index in offsets:sk.set_bone_pose_rotation(index,offsets[index])
 offsets.clear()
 if sword_back:
  sk.set_bone_pose_position(blade,unturned.origin)
  sk.set_bone_pose_rotation(blade,home_rotation)
  sword_back=false

func turn(id:int,local:Quaternion):
 if not offsets.has(id):offsets[id]=sk.get_bone_pose_rotation(id)
 sk.set_bone_pose_rotation(id,local.normalized())

func press(hand:PackedInt32Array,one:Array,two:Array=[],blend:=.0,amount:=1.)->Transform3D:
 if amount<.00001:return Transform3D.IDENTITY
 var delta:=Quaternion.IDENTITY
 for j in hand.size():
  var i:=hand[j]
  var q:Quaternion=one[j]
  if not two.is_empty():q=q.slerp(two[j],blend)
  var prev:=sk.get_bone_pose_rotation(i)
  if j==0:
   delta=Quaternion.IDENTITY.slerp(q,amount).normalized()
   turn(i,prev*delta)
  else:
   turn(i,q if amount>.99999 else prev.slerp(q,amount))
 var compensation:=Transform3D(Basis(delta.inverse()),Vector3.ZERO)
 if hand[0]==right[0]:
  # The blade is parented directly to the palm. Compensate in the local
  # child frame so its guard, edge and swept hit window remain unchanged.
  home_rotation=sk.get_bone_pose_rotation(blade)
  unturned=sk.get_bone_pose(blade)
  var m:=compensation*unturned
  sk.set_bone_pose_position(blade,m.origin)
  sk.set_bone_pose_rotation(blade,m.basis.get_rotation_quaternion())
  sword_back=true
 return compensation

func steel()->Transform3D:
 return press(right,Pose.BLADE)
