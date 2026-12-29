## Guiting postal props. Metres, +Y up. No lights, camera or gameplay state.
extends Node3D

const IDS:Array[String]=["haven","court","fen","kiln","bell","keep","spire"]
const PREFIX="res://postbag/"
var field:bool=false
var satchel:Node3D
var bird:Node3D
var _bones:Array[int]=[]
const JOINTS:=["Bridge","Righting","Crown","Knuckle","Tongue"]
const DRAG:=[.043,.023,.011,.0]
const BEND:=[6.5,13.1,19.7,14.8]
var _letters:Dictionary={}
var _joints:Array=[]
var _rest:Transform3D
var _opened:float=-1.
var _extract:float=-1.
var _file:String
var _catch:Node3D
var _skeleton:Skeleton3D
var _tongue:int
var _tongue_point:Vector3

func setup(small:bool=false)->void:
 field=small
 if is_instance_valid(satchel):satchel.free()
 _file="_small.glb" if field else ".glb"
 satchel=load(PREFIX+"Postbag"+_file).instantiate()
 add_child(satchel)
 var playback:=satchel.find_child("AnimationPlayer",true,false)
 if playback:playback.free()
 _catch=satchel.find_child("Catch",true,false)
 _skeleton=satchel.find_child("Skeleton3D",true,false)
 _bones.clear()
 for label in JOINTS:_bones.append(_skeleton.find_bone(label))
 _tongue=_bones[-1]
 _tongue_point=_skeleton.get_bone_global_rest(_tongue).affine_inverse()*Vector3(0.,.0291,.07244)
 _letters.clear()
 for id in IDS:
  var key="Main" if id=="haven" else id.capitalize()
  _letters[id]=satchel.find_child(key,true,false)
 _letters["main"]=_letters["haven"]
 _rest=_letters.main.transform
 _opened=-1.
 _extract=-1.
 pose()

func piece(id:String)->Node3D:
 var key:=id.to_lower()
 match key:
  "bag","postbag":return satchel
  "bird":return bird
 return _letters.get(key)

func pose(opened:float=0.,extract:float=0.)->void:
 var lid:=clampf(opened,0.,1.)
 var take:=clampf(extract,0.,1.)
 if not is_equal_approx(lid,_opened):
  var twist:=94.1*smoothstep(.013,.154,lid)-4.1*smoothstep(.154,.216,lid)
  _catch.quaternion=Quaternion(Vector3.BACK,deg_to_rad(twist))
  var spine:=95.8*smoothstep(.303,.833,lid)-3.2*smoothstep(.827,1.,lid)
  _skeleton.set_bone_pose_rotation(_bones[0],Quaternion(Vector3.RIGHT,deg_to_rad(-spine)))
  for j in 4:
   var t:=lid-float(DRAG[j])
   var roll:=.199*smoothstep(.169,.332,t)+.911*smoothstep(.30,.692,t)-.11*smoothstep(.701,.939,t)
   _skeleton.set_bone_pose_rotation(_bones[j+1],Quaternion(Vector3.RIGHT,deg_to_rad(-BEND[j]*roll)))
  _skeleton.force_update_all_bone_transforms()
  _opened=lid
 var main:Node3D=_letters.main
 if not is_equal_approx(take,_extract) and is_instance_valid(main) and satchel.is_ancestor_of(main):
  var w:=take*take*(3.-2.*take)
  main.transform=Transform3D(Basis(Vector3.BACK,deg_to_rad(-2.7*w))*_rest.basis,_rest.origin+Vector3(0.,.141,.0039)*w)
  _extract=take

func add_bird()->Node3D:
 if is_instance_valid(bird):return bird
 var suffix:="_small.glb" if field else ".glb"
 bird=load(PREFIX+"Bird"+suffix).instantiate()
 add_child(bird)
 _joints.clear()
 for side in ["Left","Right"]:
  _joints.append(bird.find_child("Wing_"+side,true,false))
  _joints.append(bird.find_child("Quill_"+side,true,false))
 fly()
 return bird

func fly(spread:float=1.,phase:float=0.)->void:
 if not is_instance_valid(bird):return
 var f:=clampf(spread,0.,1.)
 for j in 2:
  var s:float=float(2*j-1)
  var arm:float=(1.-f)*58.7+f*(8.7*sin(phase)+.76*s*sin(phase*2.))
  var tip:float=(1.-f)*12.4+f*(5.9*sin(phase-.93)+.49*s*sin(phase*2.))
  _joints[2*j].quaternion=Quaternion(Vector3.BACK,deg_to_rad(s*arm))
  _joints[2*j+1].quaternion=Quaternion(Vector3(0.,-11.,-49.).normalized(),deg_to_rad(-s*tip))


## World-space blocking marks on the bill, quarter-turn stud and moving leather tip.
func beak_tip()->Vector3:
 return bird.to_global(Vector3(0.,.06151,.07413))

func catch_tip(side:float=1.)->Vector3:
 var d:=.00392 if is_zero_approx(side) else .00235
 return _catch.to_global(Vector3(.010*clampf(side,-1.,1.),.0,d))

func strap_tip()->Vector3:
 return _skeleton.to_global(_skeleton.get_bone_global_pose(_tongue)*_tongue_point)

