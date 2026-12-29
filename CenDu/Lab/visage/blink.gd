## The corneal bulge is proud of the white surface. Ease it behind the
## narrowing fissure on the last part of a blink, in the skull's local frame.
extends RefCounted
static func seal(rig:Skeleton3D,saved:Dictionary):
 if not rig:return
 var head:=rig.find_bone("head")
 if head<0:return
 var bind:=rig.get_bone_global_rest(head).basis.orthonormalized()
 for key in ["r","l"]:
  var top:=rig.find_bone("lid_upper_"+key)
  var globe:=rig.find_bone("eye_"+key)
  if top<0 or globe<0:continue
  var relative:=bind*rig.get_bone_pose(top).basis*rig.get_bone_global_rest(top).basis.inverse()
  var depth:=smoothstep(.132,.367,relative.orthonormalized().get_euler().x)
  if depth<.0005:continue
  var base:=rig.get_bone_pose_position(globe)
  saved[globe]=base
  rig.set_bone_pose_position(globe,base+bind.inverse()*Vector3(.0,.000147,-.00163)*depth)
static func reset(rig:Skeleton3D,saved:Dictionary):
 if rig:
  for i in saved:rig.set_bone_pose_position(i,saved[i])
 saved.clear()
