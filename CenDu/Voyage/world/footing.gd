## Visual contact patch against the same ramps as the authoritative map.
## Effects never change world collisions, movement speed, or the blade sweep.
extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const Person=preload("res://core/fighter.gd")
const B=Atlas.B
var normal:=Vector3.UP
var plane:=Vector3.ZERO
var grade:=Vector2.ZERO
var elevation:=.0
var heel_plane:=.0
var active:=false
var drop:=0.
var pelvis_id:=-1
var pelvis_position:=Vector3.ZERO
var displaced:=false
var ramp:=preload("res://world/ramp_pose.gd").new()

func sample(ground:Atlas,p:Person):
 var point:=p.xy()
 grade=Vector2.ZERO
 var h:=ground.height(point)
 var top:=.0
 var solid:=.0
 var cell=ground.floor_cells.get(Atlas.cell(point)) if not ground.floor_cells.is_empty() else null
 if cell!=null:
  top=.064 if ground.base_height(point)>Atlas.VOID else .003
  if cell.k in ["stone","wood","grass","bridge","ice"]:solid=top
 else:
  var key=Atlas.bin_at(point)
  for slab in ground.ground_index.get(key,Atlas.EMPTY_LIST):
   if not Atlas.in_rect(point,slab):continue
   if not slab.has("h"):
    grade=slab.axis*((slab.b.y-slab.a.y)/slab.length)
    top=.0955*sqrt(1.+grade.length_squared())-.082
    solid=top
   break
  var overlays=ground.cover_index.get(key,Atlas.EMPTY_LIST)
  for n in range(overlays.size()-1,-1,-1):
   var zone=overlays[n]
   if not Atlas.in_rect(point,zone):continue
   top=.019+minf(.022,ground.zones.find(zone)*.0011)
   if zone.k in ["stone","wood","grass","ice"]:solid=top
   break
 # Raised strips on the threshold and the thin ceremonial inlay.
 if not ground.custom and cell==null and grade==Vector2.ZERO:
  if point.length_squared()<23.4:top=maxf(top,.059)
  if point.distance_squared_to(Vector2(0.,-70.))<82.:top=maxf(top,.055)
  if absf(point.x)<1.628:
   for room in [Vector2(-38.,6.735),Vector2(-70.,10.477)]:
    if absf(absf(point.y-room.x)-room.y)<1.626:
     top=maxf(top,.076)
     solid=maxf(solid,.067)
 plane=B.v3(point,h)
 elevation=h-p.pos.y+top
 heel_plane=h-p.pos.y+solid
 normal=B.v3(-grade,1.).normalized()
 var contact:=p.grounded and absf(h-p.pos.y)<.064
 ramp.sample(ground,p,heel_plane,contact and cell==null)
 active=contact and (absf(heel_plane)>.002 or grade.length_squared()>.0001 or ramp.active or ramp.upright)

func shadow(p:Person,spot:MeshInstance3D,yaw:float,sk:Skeleton3D,joints:Dictionary):
 spot.visible=p.action!="dead" and elevation> -4.25 and elevation<.18
 if not spot.visible:return
 var altitude:=smoothstep(.0,4.25,-elevation)
 spot.transform=Transform3D(Basis(Quaternion(Vector3.UP,normal.rotated(Vector3.UP,-yaw))),Vector3.UP*(elevation+.017))
 var material:ShaderMaterial=spot.material_override
 var pressure:=Vector2.ZERO
 if p.grounded:
  var local:=spot.global_transform.affine_inverse()*sk.global_transform
  for i in 2:
   var end="_l" if i==0 else "_r"
   var ankle:=local*sk.get_bone_global_pose(joints["foot"+end]).origin
   var toe:=local*sk.get_bone_global_pose(joints["ball"+end]).origin
   var sole=Vector4(ankle.x,ankle.z,toe.x,toe.z)
   material.set_shader_parameter("left_boot" if i==0 else "right_boot",sole)
   pressure[i]=1.-smoothstep(.011,.173,minf(ankle.y-.085,toe.y-.018))
 material.set_shader_parameter("pressure",pressure)
 material.set_shader_parameter("density",1.-altitude)

func restore(sk:Skeleton3D):
 ramp.restore(sk)
 if displaced:
  sk.set_bone_pose_position(pelvis_id,pelvis_position)
  displaced=false

## Leave the authored airborne arc intact and solve only the planted end of
## each stride. Both leg segments retain their skinned rest lengths.
func settle(p:Person,sk:Skeleton3D,joints:Dictionary,saved:Dictionary,dt:float):
 if active and ramp.active:
  var tilt:=ramp.roll_weight(sk,joints)
  if tilt<.999:
   var residual:=grade*(1.-tilt)
   _feet(p,sk,joints,saved,dt,residual,B.v3(-residual,1.).normalized(),.0)
  else:drop=.0
  ramp.solve(sk,joints,saved,tilt,dt)
  return
 if not active or (not ramp.upright and p.action not in ["idle","guard","eat","drink"]):
  drop=0.
  return
 _feet(p,sk,joints,saved,dt,grade,normal,heel_plane)
 if ramp.upright and p.action in ["attack","block","hurt","stagger","break","recover"]:ramp.hems(sk,joints,saved)

func _feet(p:Person,sk:Skeleton3D,joints:Dictionary,saved:Dictionary,dt:float,incline:Vector2,up:Vector3,offset:float):
 var to_world:=sk.global_transform
 var travel:=p.velocity.length()
 var desired:=0.
 var legs:=[]
 for side in ["_l","_r"]:
  var chain=[joints["thigh"+side],joints["calf"+side],joints["foot"+side]]
  var x:Transform3D=to_world*sk.get_bone_global_pose(chain[0])
  var y:Transform3D=to_world*sk.get_bone_global_pose(chain[1])
  var z:Transform3D=to_world*sk.get_bone_global_pose(chain[2])
  var ankle:=z.origin-p.pos
  var planted:=1.-smoothstep(.129,.381,ankle.y)
  var correction:float=incline.dot(B.flat(ankle))+offset+.1021*(1./up.y-1.)
  var target:=z.origin+Vector3.UP*clampf(correction*planted,-.199,.199)
  var local_up:=up
  var footprint:=Vector2.ZERO
  if ramp.upright:
   planted=1.-smoothstep(.246,.498,ankle.y)
   var toe:Transform3D=to_world*sk.get_bone_global_pose(joints["ball"+side])
   footprint.x=B.flat(toe.origin-z.origin).dot(ramp.slab.axis)*1.831
   var pad:=ramp.boot(z.origin,footprint,planted,p)
   target=z.origin+Vector3.UP*pad.w
   local_up=Vector3(pad.x,pad.y,pad.z)
  var thigh:=x.origin.distance_to(y.origin)
  var shin:=y.origin.distance_to(z.origin)
  var reach:=thigh+shin-.0011
  var clearance:=sqrt(maxf(.001,reach*reach-B.flat(x.origin-target).length_squared()))
  desired=maxf(desired,(x.origin.y-target.y-clearance)*planted)
  legs.append([chain,x,y,z,target,thigh,shin,planted,local_up,footprint])
 var cap:=lerpf(.077,.024,smoothstep(.01,3.,travel))
 if ramp.upright:cap=lerpf(.112,.063,smoothstep(.01,4.5,travel))
 desired=clampf(desired,0.,cap)
 drop=desired if dt<=0. else lerpf(drop,desired,1.-exp(-dt*25.))
 var shift:=Vector3.DOWN*drop
 if drop>.0001:
  pelvis_id=joints.pelvis
  pelvis_position=sk.get_bone_pose_position(pelvis_id)
  var pivot:=to_world*sk.get_bone_global_pose(sk.get_bone_parent(pelvis_id))
  sk.set_bone_pose_position(pelvis_id,pelvis_position+pivot.basis.inverse()*shift)
  displaced=true
 var parent:=(to_world*sk.get_bone_global_pose(joints.pelvis)).basis.orthonormalized().get_rotation_quaternion()
 for leg in legs:
  var chain:Array=leg[0]
  var x:Transform3D=leg[1]
  var y:Transform3D=leg[2]
  var z:Transform3D=leg[3]
  var target:Vector3=leg[4]
  var thigh:float=leg[5]
  var shin:float=leg[6]
  var planted:float=leg[7]
  var hip:=x.origin+shift
  var local_up:Vector3=leg[8]
  if ramp.upright and planted>.001 and hip.distance_to(target)>thigh+shin-.0011:
   # Shorten the step down the deck instead of stretching a shin or
   # leaving a straight trailing leg pointing through the surface.
   var lo:=.0
   var hi:=1.
   var origin:=z.origin
   var under:=Vector3(hip.x,origin.y,hip.z)
   for j in 7:
    var t:=(lo+hi)*.5
    var mid:=origin.lerp(under,t)
    var pad:=ramp.boot(mid,leg[9],planted,p)
    mid.y+=pad.w
    if hip.distance_to(mid)<thigh+shin-.0011:
     hi=t
     target=mid
     local_up=Vector3(pad.x,pad.y,pad.z)
    else:lo=t
  var axis:=hip.direction_to(target)
  var distance:=clampf(hip.distance_to(target),absf(thigh-shin)+.002,thigh+shin-.0011)
  var along:=(distance*distance+thigh*thigh-shin*shin)/(2.*distance)
  var direction:=(y.origin-x.origin).slide(axis)
  if direction.length_squared()<.00006:direction=B.v3(B.front(p.body_yaw)).slide(axis)
  var knee_delta:=axis*along+direction.normalized()*sqrt(maxf(.0,thigh*thigh-along*along))
  var shin_delta:=axis*distance-knee_delta
  var q0:=Quaternion(x.origin.direction_to(y.origin),knee_delta.normalized())*x.basis.orthonormalized().get_rotation_quaternion()
  var q1:=Quaternion(y.origin.direction_to(z.origin),shin_delta.normalized())*y.basis.orthonormalized().get_rotation_quaternion()
  var q2:=Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,local_up),planted)*z.basis.orthonormalized().get_rotation_quaternion()
  var locals=[parent.inverse()*q0,q0.inverse()*q1,q1.inverse()*q2]
  for i in 3:
   var joint:int=chain[i]
   if not saved.has(joint):saved[joint]=sk.get_bone_pose_rotation(joint)
   sk.set_bone_pose_rotation(joint,locals[i].normalized())

