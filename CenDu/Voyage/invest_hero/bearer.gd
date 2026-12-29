## An editable, history-free performance, driven at arbitrary subframes.
## Local +Z faces the resident. This actor owns no stamp, stage, camera or light.
extends Node3D
const Actor=preload("res://assets/CD.glb")
const Hair=preload("res://hairpin/mount.gd")
const Cloth=preload("res://world/performer.gd")
const Rigids=preload("res://world/fittings.gd")
const Iris=preload("res://world/iris.gd")
const Emblem=preload("res://world/insignia.gd")
const Pupil=preload("res://visage/pupil.gd")
const Blinks=preload("res://visage/blink.gd")
const Score=preload("res://invest_hero/score.gd")
const Socket=preload("res://invest_hero/socket.gd")
const Regard=preload("res://invest_hero/regard.gd")
var style_mesh:MeshInstance3D
var style_source:ArrayMesh
var style_sets:Dictionary={}
var current_style:=-1
var model:Node3D
var player:AnimationPlayer
var rig:Skeleton3D
var clasp:Emblem
var fixed:=Rigids.new()
var pupil:=Pupil.new()
var j:Dictionary={}
var rest:Dictionary={}
var saved:Dictionary={}
var finger_chart:Array=[]
var lengths:=Vector2.ZERO
var hinge:=Basis.IDENTITY
var district:=""
var current:=1.
var aiming:=Vector3.ZERO
var closure:=.0
var wrist_error:=.0
var twist:=.0
var flex:=.0
var clearance:=.0
var frames:=331.
var duration:=11.

func setup(key:String,style:int):
 assert(Socket.GRASP.has(key))
 if is_instance_valid(model):
  pupil.clear()
  model.free()
  clasp.free()
  fixed=Rigids.new()
  style_sets.clear()
  current_style=-1
  j.clear()
  rest.clear()
  saved.clear()
 district=key
 finger_chart=Socket.GRASP[key]
 model=Actor.instantiate()
 add_child(model)
 model.position=Score.BASE
 player=model.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 rig=model.find_children("*","Skeleton3D",true,false)[0]
 for n in rig.get_bone_count():
  var label:=String(rig.get_bone_name(n))
  j[label]=n
  rest[label]=rig.get_bone_global_rest(n).basis.orthonormalized()
 lengths=Vector2(rig.get_bone_rest(j.lowerarm_r).origin.length(),rig.get_bone_rest(j.hand_r).origin.length())
 hinge=pair(rest.upperarm_r.y,rest.lowerarm_r.y)
 for ob in model.find_children("*","MeshInstance3D",true,false):
  var label:=String(ob.name)+" "+String(ob.mesh.resource_name)
  if "Sleet" in label:ob.visible="Scabbard" in label
  if "Hair and" in label:
   style_mesh=ob
   style_source=ob.mesh
   if style==1:ob.mesh=Hair.mount(style_source,0)
 Cloth.prepare(model,0)
 fixed.bind(model)
 Iris.coat(model)
 # Each instance owns its own parameters, including eyelid matrices.
 for ob in model.find_children("*","MeshInstance3D",true,false):
  if ob==fixed.jewellery or ob==style_mesh:continue
  for i in ob.mesh.get_surface_count():
   var m:Material=ob.get_active_material(i)
   if m:ob.set_surface_override_material(i,m.duplicate(false))
 hair_mode(style)
 pupil.install(model,0,true)
 clasp=Emblem.new()
 add_child(clasp)
 clasp.setup(rig)
 clasp.material_override=clasp.material_override.duplicate(false)
 player.play("Idle",.0)
 seek(.0)

func copy_hair(src:ArrayMesh)->ArrayMesh:
 var result:=src.duplicate(false) as ArrayMesh
 for i in result.get_surface_count():
  var m:=src.surface_get_material(i)
  if not m:continue
  var coat:=m.duplicate(false)
  coat.resource_name=m.resource_name
  result.surface_set_material(i,coat)
 return result

func hair_mode(style:int):
 var pick:=clampi(style,0,1)
 if pick==current_style:return
 if not style_sets.has(pick):
  var source:ArrayMesh=Hair.mount(style_source,0) if pick else style_source
  var shown:=Cloth.mesh_for(source,0)
  var index:=-1
  var skin:=style_mesh.skin
  for i in skin.get_bind_count():
   if skin.get_bind_bone(i)==j.head or skin.get_bind_name(i)==&"head":
    index=i
    break
  assert(index>=0)
  var parts:=Rigids.partition(shown,index)
  style_sets[pick]=[copy_hair(parts.moving),copy_hair(parts.solid)]
 style_mesh.mesh=style_sets[pick][0]
 fixed.jewellery.mesh=style_sets[pick][1]
 fixed.apply()
 current_style=pick

func pose(n:int)->Transform3D:
 return rig.get_bone_global_pose(n)

func orient(n:int,rotation:Basis):
 var prior:=pose(rig.get_bone_parent(n)).basis.orthonormalized()
 rig.set_bone_pose_rotation(n,(prior.inverse()*rotation).orthonormalized().get_rotation_quaternion())

func tilt(n:int,a:Vector3):
 orient(n,Basis.from_euler(a)*pose(n).basis)

func pair(a:Vector3,b:Vector3)->Basis:
 var q:=(b-a*a.dot(b)).normalized()
 return Basis(a,q,a.cross(q))

func eye()->Vector3:
 return rig.global_transform*((pose(j.eye_l).origin+pose(j.eye_r).origin)*.5)

func eyes()->Array:
 var points=[]
 var rays=[]
 for label in ["eye_l","eye_r"]:
  var p:=pose(j[label])
  points.append(rig.global_transform*p.origin)
  rays.append((rig.global_basis*p.basis*rest[label].inverse()*Vector3.BACK).normalized())
 return [points[0],points[1],rays[0],rays[1],aiming]

func die()->Transform3D:
 var mark:=Score.lift(current)
 mark.basis=mark.basis*Score.POSE
 return global_transform*mark

func body(f:float):
 var reach:=Score.ask(f)
 var rise:=Score.observe(f)
 var nod:=Score.assent(f)
 var settle:=Score.ramp(210.,276.,f)
 var b:=Score.breath(f)
 var pre:=Score.swell(f,16.,54.,82.,112.)
 var yaw:=.109*reach+.055*rise-.016*settle+.007*sin(f*.052)
 var lean:=.064*reach+.027*pre-.019*rise+.023*nod+.0092*b
 for item in [["spine_01",.271],["spine_02",.302],["spine_03",.427]]:
  tilt(j[item[0]],Vector3(lean,yaw,-.05*reach-.018*rise+.005*b)*float(item[1]))
 tilt(j.clavicle_r,Vector3(.0,.048+.186*reach+.061*rise,-.026-.093*reach-.131*rise-.022*b))
 tilt(j.upperarm_r,Vector3(.143,.0,.0))
 tilt(j.upperarm_l,Vector3(.131,.0,.0))
 tilt(j.clavicle_l,Vector3(.013*b,-.015+.021*reach,.037*reach+.01*b))

func right_hand(f:float):
 var blend:=smoothstep(81.,99.,f)
 var gather:=Score.ramp(78.,101.,f)
 var close:=Score.ramp(107.5,114.9,f)
 var wrist:Transform3D=Score.hand(f)*finger_chart[0]
 wrist.origin-=Score.BASE
 var shoulder:=pose(j.upperarm_r).origin
 var goal:Basis=wrist.basis*rest.hand_r.inverse()*rest.lowerarm_r
 var delta:=wrist.origin-shoulder
 var line:=delta.normalized()
 var length:=clampf(delta.length(),.018,lengths.x+lengths.y-.0004)
 clearance=lengths.x+lengths.y-delta.length()
 var h:=(length*length+lengths.x*lengths.x-lengths.y*lengths.y)/(2.*length)
 var r:=sqrt(maxf(.0,lengths.x*lengths.x-h*h))
 var pole:Vector3=-goal.y+Vector3(-.412,-.197,-.052)
 var bend:Vector3=(pole-line*line.dot(pole)).normalized()
 var elbow:=shoulder+line*h+bend*r
 var a:=shoulder.direction_to(elbow)
 var b:=elbow.direction_to(wrist.origin)
 var swing:=pair(a,b)*hinge.inverse()
 var upper:Basis=swing*rest.upperarm_r
 var lower:Basis=swing*rest.lowerarm_r
 # Exact bend alignment even when the vectors are only 0.0001 rad apart.
 var lateral:Vector3=lower.x.slide(b).normalized()
 lower=Basis(lateral,b,lateral.cross(b))
 var fore:=Basis(Quaternion(goal.y.normalized(),b))*goal
 twist=lower.x.signed_angle_to(fore.x,b)
 flex=goal.y.angle_to(b)
 lower=Basis(b,twist*.86)*lower
 var upper_idle:=pose(j.upperarm_r).basis.orthonormalized()
 var lower_idle:=pose(j.lowerarm_r).basis.orthonormalized()
 var hand_idle:=pose(j.hand_r).basis.orthonormalized()
 orient(j.upperarm_r,upper_idle.slerp(upper,blend))
 orient(j.lowerarm_r,lower_idle.slerp(lower,blend))
 orient(j.hand_r,hand_idle.slerp(wrist.basis,blend))
 for i in Socket.JOINTS.size():
  var id:int=j[Socket.JOINTS[i]]
  var chime:float=sin(f*.087+.42*i)
  var open:Quaternion=finger_chart[1][i]
  var settled:Quaternion=finger_chart[2][i]
  var base:=rig.get_bone_rest(id).basis.get_rotation_quaternion()
  var loose:=base.slerp(open,.21+.023*chime+(.041 if i>=9 else .0))
  rig.set_bone_pose_rotation(id,loose.slerp(open,gather).slerp(settled,close).normalized())
 tilt(j.upperarm_r,Vector3(.254*Score.swell(f,76.,86.,90.,98.),.0,.0))
 wrist_error=pose(j.hand_r).origin.distance_to(wrist.origin)

func seek(seconds:float):
 current=clampf(seconds*30.+1.,1.,331.)
 Blinks.reset(rig,saved)
 rig.reset_bone_poses()
 var moment:=fposmod(.412+(current-1.)*.0247,player.current_animation_length)
 player.seek(moment,true,true)
 body(current)
 right_hand(current)
 Regard.watch(self,current)
 rig.force_update_all_bone_transforms()
 fixed.apply()
 clasp.update()
 pupil.contour()
