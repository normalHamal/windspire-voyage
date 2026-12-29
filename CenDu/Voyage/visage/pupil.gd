## A light adaptation response belongs to the observer's setup, never to the
## shared mesh or the other seats. One value drives both eyes of a performer.
extends RefCounted
const Lens=preload("res://shaders/cornea.gdshader")
const Sumi=preload("res://shaders/sumi.gdshader")
const MOODS=[Vector3(.952,.82,.0),Vector3(.809,1.04,.209),Vector3(1.293,.624,-.328),Vector3(1.038,.887,-.038)]
var glasses:Array=[]
var requested:=MOODS[0]
var value=MOODS[0]
var _wait:=.0
var _changing:=false
var actor_rig:Skeleton3D
var face_joint:=-1
var skull_rest:=Transform3D.IDENTITY
var globe_ids:=PackedInt32Array()
var zero_globe:Array[Basis]=[]
var lids:=PackedInt32Array()
var offsets:Array[Transform3D]=[]
func contour():
 if not is_instance_valid(actor_rig) or face_joint<0 or lids.size()!=4 or glasses.is_empty():return
 var previous:=skull_rest*actor_rig.get_bone_global_pose(face_joint).affine_inverse()
 var angles:=Vector4.ZERO
 for i in 4:
  var motion:=previous*actor_rig.get_bone_global_pose(lids[i])*offsets[i]
  angles[i]=motion.basis.z.y
 for g in glasses:
  g[4].set_shader_parameter("lid_flex",angles)
  g[4].set_shader_parameter("to_socket",previous)
  if g[4].shader==Sumi and globe_ids.size()==2:
   var a:Basis=actor_rig.get_bone_global_pose(globe_ids[0]).basis*zero_globe[0]
   var b:Basis=actor_rig.get_bone_global_pose(globe_ids[1]).basis*zero_globe[1]
   g[4].set_shader_parameter("left_globe",a.orthonormalized())
   g[4].set_shader_parameter("right_globe",b.orthonormalized())
# A close portrait changes framing without forcing a human gaze to
# converge on the end of a macro lens. Aim from the pupil baseline,
# independent of how far behind it the skull bone was placed.
func fixation(eyes:Skeleton3D,local:Vector3,closest:=1.)->Vector3:
 var a:=eyes.get_bone_global_pose(eyes.find_bone("eye_l")).origin
 var b:=eyes.get_bone_global_pose(eyes.find_bone("eye_r")).origin
 var centre:Vector3=(a+b)*.5
 return centre+(local-centre).normalized()*maxf(closest,local.distance_to(centre))
# Project the measured pupil pole through the same Y-X order as the eye
# bone. Preserve the eye's roll, the actor's expression scan and mechanical
# limits. Observe the two slightly different triangles independently.
func steer(ray:Vector3,scan:Vector2,left:bool)->Vector2:
 var pole:=Vector3(-.0270418,.0090701,.9995932) if left else Vector3(.0270931,.0099928,.999583)
 var aim:=-asin(clampf(ray.y,-1.,1.))+scan.y
 var pitch:=atan2(pole.y,pole.z)+asin(clampf(sin(aim)/sqrt(1.-pole.x*pole.x),-1.,1.))
 var yaw:=atan2(ray.x,ray.z)+scan.x-atan2(pole.x,pole.y*sin(pitch)+pole.z*cos(pitch))
 return Vector2(yaw,pitch)
func clear():
 actor_rig=null
 face_joint=-1
 offsets.clear()
 lids.clear()
 globe_ids.clear()
 zero_globe.clear()
 for g in glasses:
  if is_instance_valid(g[0]) and g[0].mesh==g[1] and g[0].get_surface_override_material(g[2])==g[4]:
   g[0].set_surface_override_material(g[2],g[3])
 glasses.clear()
 _changing=false
 _wait=.0
func install(actor:Node3D,index:int,axis_locked:=false):
 clear()
 for child in actor.find_children("*","MeshInstance3D",true,false):
  if not child.mesh:continue
  for i in child.mesh.get_surface_count():
   var paint=child.get_surface_override_material(i)
   if paint is ShaderMaterial and (paint.shader==Lens or paint.shader==Sumi):
    var single=paint.duplicate(false)
    if paint.shader==Sumi and axis_locked:
     # The recipient and the staged reading aim along each bone's +Z.
     # Retain their authored timing, using the actual pole of this globe.
     single.set_shader_parameter("settle_mm",Vector2(-.452226,.162454))
    glasses.append([child,child.mesh,i,paint,single])
    child.set_surface_override_material(i,single)
 light(index,true)
 if glasses.is_empty():return
 var rigs=actor.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():return
 actor_rig=rigs[0]
 face_joint=actor_rig.find_bone("head")
 if face_joint<0:return
 skull_rest=actor_rig.get_bone_global_rest(face_joint)
 if glasses[0][4].shader==Sumi:
  for name0 in ["eye_l","eye_r"]:
   var bone:=actor_rig.find_bone(name0)
   if bone<0:return
   globe_ids.append(bone)
   zero_globe.append(actor_rig.get_bone_global_rest(bone).basis.inverse())
 for key in ["lid_upper_l","lid_lower_l","lid_upper_r","lid_lower_r"]:
  var slot:=actor_rig.find_bone(key)
  if slot<0:return
  lids.append(slot)
  offsets.append(actor_rig.get_bone_global_rest(slot).affine_inverse())
 contour()
func light(index:int,snap:=false):
 var source=MOODS[posmod(index,4)]
 if snap:
  requested=source
  value=source
  _changing=false
  _wait=.0
  show_value()
 elif requested!=source:
  requested=source
  _wait=.105
  _changing=true
func show_value():
 for g in glasses:
  var shader=g[4]
  shader.set_shader_parameter("response",value)
func evolve(dt:float):
 if not _changing or dt<=.0:return
 if _wait>.0:_wait=maxf(.0,_wait-dt);return
 var k=5.76 if value.x>requested.x else 2.91
 value=value.lerp(requested,1.-exp(-k*dt))
 if value.distance_squared_to(requested)<.0000015:
  _changing=false
  value=requested
 show_value()

