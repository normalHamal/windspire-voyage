## Seven distinct performers, one common resting transform for the handover.
## All world placement belongs to this Node3D. Seconds are absolute.
extends Node3D

const Local=preload("res://world/locals.gd")
const Wardrobe=preload("res://invest_resident/sleeve.gd")
const Grips=preload("res://invest_resident/grips.gd")
const Iris=preload("res://shaders/cornea.gdshader")
const Hand=preload("res://invest_resident/gesture.gd")
const Gaze=preload("res://invest_resident/attention.gd")
const ORDER=["haven","court","fen","kiln","bell","keep","spire"]
const STANCE=Transform3D(Basis(Vector3(-1.,0.,0.),Vector3.UP,Vector3.FORWARD),Vector3(0.,0.,.610))
const DIGITS=["thumb","index","middle","ring","pinky"]
const DURATION:=11.
var actor:Local
var sk:Skeleton3D
var key:String
var role:String
var index:int
var score:=Hand.new()
var gaze:=Gaze.new()
var palm:Dictionary
var ready_to_pose:=false
var taken:=0
var wrist_error:=.0
var twist:=Vector2.ZERO
var goal:Transform3D
var _bone:Dictionary
var _bind:Array[Transform3D]
var _parent:PackedInt32Array
var _digits:PackedInt32Array
var _paint:ShaderMaterial

func clear():
 ready_to_pose=false
 gaze.clear()
 if is_instance_valid(actor):actor.free()
 actor=null
 sk=null
 _paint=null
 _bone.clear()
 _bind.clear()
 _parent.clear()
 _digits.clear()

func setup(region:String)->bool:
 clear()
 if not Grips.PALMS.has(region):return false
 key=region
 palm=Grips.PALMS[key]
 role=palm.person
 index=ORDER.find(key)
 actor=Local.new()
 actor.name="Witness_"+role
 add_child(actor)
 actor.transform=STANCE
 if not actor.setup(role,false):
  clear()
  return false
 sk=actor.rig
 taken=Wardrobe.clear_tools(actor.model,role)
 if taken!=Wardrobe.NUMBER[role]:
  push_error("Award ceremony needs the current resident mesh for "+role+" / "+str(taken))
  clear()
  return false
 # A private iris material avoids introducing a unique entry into the
 # world's persistent surface cache each time an award is viewed.
 for part in actor.model.find_children("*","MeshInstance3D",true,false):
  for j in part.mesh.get_surface_count():
   var m=part.mesh.surface_get_material(j)
   if not m is StandardMaterial3D or not m.resource_name.begins_with("Iris |"):continue
   _paint=ShaderMaterial.new()
   _paint.shader=Iris
   _paint.set_shader_parameter("iris",m.albedo_texture)
   _paint.set_shader_parameter("pigment",m.albedo_color)
   part.set_surface_override_material(j,_paint)
 gaze.install(actor,0)
 if not gaze.installed or gaze.pupil.glasses.size()!=1:
  clear()
  return false
 for j in sk.get_bone_count():
  _bone[String(sk.get_bone_name(j))]=j
  var raw:=sk.get_bone_global_rest(j)
  _bind.append(Transform3D(raw.basis.orthonormalized(),raw.origin))
  _parent.append(sk.get_bone_parent(j))
 for side in ["l","r"]:
  for digit in DIGITS:
   for j in range(1,4):_digits.append(_bone[digit+"_0"+str(j)+"_"+side])
 ready_to_pose=true
 seek(.0)
 return true

func die()->Transform3D:
 return global_transform*score.matrix_pose() if is_inside_tree() else transform*score.matrix_pose()

func eye()->Vector3:
 var p:Vector3=(gaze.centres[0]+gaze.centres[1])*.5
 var m:=global_transform if is_inside_tree() else transform
 return m*STANCE*p

func eyes()->Array:
 var m:Transform3D=(global_transform if is_inside_tree() else transform)*STANCE
 return [m*gaze.centres[0],m*gaze.centres[1],m.basis*gaze.actual[0],m.basis*gaze.actual[1],m*gaze.focus_at]

func _align_joint(j:int,b:Basis):
 var old:=sk.get_bone_global_pose(_parent[j]).basis.orthonormalized()
 sk.set_bone_pose_rotation(j,(old.transposed()*b).orthonormalized().get_rotation_quaternion())

func _face():
 var t:=score.time
 var a:=score.lead
 var beat:=score.beat
 var flex:=score.tension
 var lips:=score.lips
 var response:=score.response
 var wait:=score.head_down
 var lift:=score.lift
 var bow:=score.nod
 var close:=score.blink
 var tilt:float=score.roll
 var lean:=.066+.137*a+.027*wait+.27*bow+.009*beat
 var turn:=.025+.046*a-.025*response
 actor.turn("spine_01",lean*.382,turn*.314,-.008*beat)
 actor.turn("spine_02",lean*.344,turn*.337,.004*beat-.007*a)
 actor.turn("spine_03",lean*.274,turn*.349,.012*beat)
 for side in ["l","r"]:
  var signum:=1. if side=="l" else -1.
  var lifted:=1. if side=="l" else .24
  actor.turn("clavicle_"+side,-.01*beat+.016*lifted,-signum*(.016+.113*a*lifted),signum*(.012+.018*wait+.016*beat))
  actor.turn("face_brow_in_"+side,.067*flex+.021*close-.015*lips,signum*(-.032*flex+.005*beat))
  actor.turn("face_brow_out_"+side,.021*flex-.025*lips+.009*signum*score.tempo)
  actor.turn("face_cheek_"+side,-.03*score.smile-.006*beat-.014*close)
  actor.turn("face_ala_"+side,-.013*lips-.01*beat,.008*signum*beat)
  actor.turn("face_corner_"+side,-.056*score.smile-.021*lips-.01*signum*beat,signum*(.024*score.smile-.021*lips))
 actor.turn("face_lip",-.028*lips)
 actor.turn("face_jaw",.077*lips+.0048*beat+.002)
 for j in 4:
  actor.turn("hair_0"+str(j+1),.017*sin(1.88*t-.57*j)-.034*wait-.18*bow,-.012*score.tempo,.016*sin(1.427*t-.359*j))
 var n:int=_bone.neck_01
 var h:int=_bone.head
 var root:=sk.get_bone_global_pose(_parent[n]).basis.orthonormalized()*_bind[_parent[n]].basis.transposed()
 var target:Vector3=STANCE.affine_inverse()*score.focus(true)
 # Iterate the head pivot because the eyes move toward the table on a bow.
 for rep in 4:
  var dir:Vector3=(target-gaze.eye_midpoint()).normalized()
  var level:=atan2(dir.x,dir.z)
  var slope:float=-asin(clampf(dir.y,-1.,1.))
  var pitch:=clampf(slope*.876+.021*beat+bow-lift,-.21,1.044)
  var look:=Basis.from_euler(Vector3(pitch,.798*level+.013*score.tempo,tilt+.012*beat))
  _align_joint(n,root.slerp(look,.372)*_bind[n].basis)
  _align_joint(h,look*_bind[h].basis)
 var attention:Vector3=STANCE.affine_inverse()*score.focus(false)
 gaze.focus(attention,close,flex,-.25+.29*response-.17*wait)

func _arm(side:String,requested:Transform3D):
 var u:int=_bone["upperarm_"+side]
 var v:int=_bone["lowerarm_"+side]
 var w:int=_bone["hand_"+side]
 var start:=sk.get_bone_global_pose(u).origin
 var d:=requested.origin-start
 var long:=_bind[v].origin-_bind[u].origin
 var short:=_bind[w].origin-_bind[v].origin
 var len_a:=long.length()
 var len_b:=short.length()
 var distance:=clampf(d.length(),absf(len_a-len_b)+.001,len_a+len_b-.001)
 var dir:=d.normalized()
 var signum:=1. if side=="l" else -1.
 var point:=Vector3(.851*signum,-.689,-.74)
 var pole:=(point-dir*point.dot(dir)).normalized()
 var along:=(len_a*len_a-len_b*len_b+distance*distance)/(2.*distance)
 var radius:=sqrt(maxf(0.,len_a*len_a-along*along))
 var bend:=dir*along+pole*radius
 var lower:=(dir*distance-bend).normalized()
 var r:=Basis(Quaternion(long.normalized(),bend.normalized()))
 var h:=Basis(Quaternion(short.normalized(),lower))
 var wrist:=requested.basis*_bind[w].basis.transposed()
 var fore:=h.transposed()*wrist
 var q:=fore.get_rotation_quaternion()
 var spin:=Vector3(q.x,q.y,q.z).dot(short.normalized())
 var theta:=wrapf(2.*atan2(spin,q.w),-PI,PI)
 # The bowl and astrolabe bind wrist-up. Keep that pair on the same
 # pronation branch as they pass through 180 degrees during withdrawal.
 if side=="l" and index in [2,6] and theta<.0:theta+=TAU
 twist[0 if side=="l" else 1]=theta
 var spread:=.221*theta
 var upper:=Basis(bend.normalized(),spread)*r
 var arm:=Basis(lower,.788*theta)*h
 _align_joint(u,upper*_bind[u].basis)
 _align_joint(v,arm*_bind[v].basis)
 _align_joint(w,requested.basis)
 var gap:=sk.get_bone_global_pose(w).origin.distance_to(requested.origin)
 wrist_error=maxf(wrist_error,gap)

func _digits_pose():
 var release:=score.s(64.,74.)
 var relax:=score.s(76.,110.)
 var perform:=.0
 var intent:="restl"
 var cross:="cupr"
 var amount:=.0
 match index:
  0:
   intent="pointl";perform=score.pulse(196.,221.,239.,269.)
   amount=.22+score.lead*.37
  1:
   intent="unfoldl";perform=score.pulse(174.,219.,257.,307.)
   cross="unfoldr";amount=1.-score.s(61.,143.)
  2:
   intent="cupl";perform=.47+.42*score.s(171.,215.)
   amount=.84-.49*score.s(113.,164.)
  3:
   intent="pledgel";perform=.18+.79*score.pulse(171.,224.,265.,308.)
   cross="pledger";amount=.29+.452*score.arc(134.,207.,260.)
  4:
   intent="onel";perform=score.pulse(167.,210.,265.,307.)
   amount=.22+.31*score.lead
  5:
   intent="pledgel";perform=.23+.77*score.pulse(156.,219.,267.,306.)
   cross="pledger";amount=.51
  6:
   intent="unfoldl";perform=score.pulse(167.,223.,259.,321.)
   cross="unfoldr";amount=.17+.73*score.pulse(157.,222.,264.,320.)
 for j in 15:
  var grasp:Quaternion=palm.holdl[j].slerp(palm.easel[j],release)
  var chosen:Quaternion=palm[intent][j]
  if index==4:
   chosen=chosen.slerp(palm.twol[j],score.s(218.,229.))
   chosen=chosen.slerp(palm.threel[j],score.s(235.,246.))
  elif index==0:
   chosen=chosen.slerp(palm.unfoldl[j],score.s(237.,254.))
  var end:Quaternion=palm.restl[j].slerp(chosen,perform)
  sk.set_bone_pose_rotation(_digits[j],grasp.slerp(end,relax).normalized())
  sk.set_bone_pose_rotation(_digits[15+j],palm.restr[j].slerp(palm[cross][j],amount).normalized())

func seek(seconds:float):
 if not ready_to_pose:return
 var frame:=clampf(seconds,.0,DURATION)*30.+1.
 sk.reset_bone_poses()
 score.pose(frame,index,palm)
 _face()
 goal=score.carry(STANCE.affine_inverse()*score.matrix_pose())
 wrist_error=.0
 _arm("l",goal)
 _arm("r",score.other())
 _digits_pose()
 sk.force_update_all_bone_transforms()

