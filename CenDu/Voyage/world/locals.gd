## Seven Bells. One articulated, individually fitted costume and face per resident.
## The two portrait cameras and the explorable world use exactly the same rig.
extends Node3D
const Surface = preload("res://world/performer.gd")
# energy, brow tension, smile, lateral tilt, speaking hand
const TRAITS={
 "ling":[1.28,-0.24,0.84,0.047,1], "mu":[0.68,0.14,0.32,-0.018,1],
 "lu":[0.78,0.92,-0.11,0.003,-1], "yan":[1.06,0.34,0.52,-0.078,1],
 "su":[0.81,-0.23,0.48,0.032,-1], "po":[0.71,0.27,0.42,0.059,1],
 "chi":[1.14,0.74,0.28,-0.023,-1], "bai":[0.82,-0.13,0.24,0.079,1],
 "ke":[1.42,-0.32,0.89,-0.063,1], "jin":[0.71,0.91,-0.2,0.051,-1],
 "lou":[0.85,0.81,0.05,0.008,-1], "nia":[1.19,-0.16,0.71,-0.048,1],
 "yuan":[0.69,0.31,-0.04,-0.008,-1], "li":[0.64,0.03,0.26,0.041,1]
}
var rig:Skeleton3D
var model:Node3D
var resident:String
var portrait_camera:bool
var offset:float
var pace:float
var temperament:Array
var _idx:Dictionary={}
var _parent:Dictionary={}
var _rest:Dictionary={}
var _lead:=0.
var _tilt:=0.
var _speech:=0.
var _greet:=0.
var _first:=true

func setup(resident_id:String,portrait:bool=false)->bool:
 if not TRAITS.has(resident_id):return false
 var path:="res://residents/"+resident_id+".glb"
 if not ResourceLoader.exists(path):return false
 var scene:=load(path) as PackedScene
 if not scene:return false
 model=scene.instantiate() as Node3D
 if not model:return false
 add_child(model)
 var rigs=model.find_children("*","Skeleton3D",true,false)
 if rigs.is_empty():
  model.queue_free()
  return false
 rig=rigs[0]
 resident=resident_id
 portrait_camera=portrait
 offset=float(resident.hash()%151)*0.095
 temperament=TRAITS[resident]
 pace=temperament[0]
 Surface.prepare(model)
 for idx in rig.get_bone_count():
  var key:=String(rig.get_bone_name(idx))
  _idx[key]=idx
  var par:=rig.get_bone_parent(idx)
  var frame:=rig.get_bone_global_rest(idx).basis.orthonormalized()
  _rest[key]=frame.get_rotation_quaternion()
  _parent[key]=rig.get_bone_global_rest(par).basis.orthonormalized().get_rotation_quaternion().inverse() if par>=0 else Quaternion.IDENTITY
 rig.reset_bone_poses()
 advance(0.,0.,0.,0.,0.,0.)
 _first=true
 return _idx.has("face_jaw") and _idx.has("head")

# Apply a relative anatomical turn in character space. The pre-bent armature
# has different bind axes on the two sides of the body.
func turn(key:String,rx:float,ry:=0.,rz:=0.):
 if not _idx.has(key):return
 var q:Quaternion=_parent[key]*Quaternion.from_euler(Vector3(rx,ry,rz))*_rest[key]
 rig.set_bone_pose_rotation(_idx[key],q.normalized())

func advance(dt:float,time:float,yaw:float,tilt:float,gesture:float,reading:float):
 if not rig or not visible:return
 var snap:=_first or dt<=0. or dt>.23
 var follow:=1. if snap else 1.-exp(-10.4*dt)
 _first=false
 _lead=lerpf(_lead,clampf(yaw,-.868,.868),follow)
 _tilt=lerpf(_tilt,clampf(tilt,-.339,.42),follow)
 _speech=lerpf(_speech,clampf(reading,0.,1.),follow)
 _greet=lerpf(_greet,clampf(gesture,0.,1.),follow)
 var t:=time*sqrt(pace)+offset
 var inhale:=sin(t*1.744+sin(t*.521)*.37)
 var weight:=sin(t*.821)
 var talk:=_speech*(.5+.5*sin(t*5.03+.7))
 var focus:float=temperament[1]
 var smile:float=temperament[2]
 var hand:float=temperament[4]
 var head_turn:=_lead*.83+.022*pace*sin(t*.833)
 var pitch:=_tilt*.83+.019*inhale+.041*talk
 var roll:float=temperament[3]+.011*weight+.013*hand*talk
 turn("spine_01",-.006*inhale,_lead*.052,.007*weight)
 turn("spine_02",.005*inhale,_lead*.06,-.004*weight)
 turn("spine_03",-.011*inhale,.017*weight+.037*_greet*hand,.0045*weight)
 turn("neck_01",pitch*.29,head_turn*.23,roll*.39)
 turn("head",pitch*.71,head_turn*.77,roll*.61)
 # A saccade in a fraction of a second followed by a comparatively long fixation.
 var phase:=fposmod(t,3.786+sin(offset)*.59)
 var blink:=smoothstep(.0,.053,phase)-smoothstep(.073,.172,phase)
 if sin(offset*12.3)>.51:blink+=smoothstep(.267,.315,phase)-smoothstep(.36,.449,phase)
 var scan:=smoothstep(.29,.369,phase)-smoothstep(1.28,1.389,phase)
 var eye_x:=clampf((yaw-_lead)*.44+_lead*.047+.036*hand*scan,-.187,.187)
 var eye_y:=clampf((tilt-_tilt)*.43+.017*scan,-.119,.121)
 if portrait_camera:
  eye_x=clampf(-head_turn*.78+.026*hand*scan,-.18,.18)
  eye_y=clampf(.039-pitch+.012*scan,-.133,.129)
 var syllable:=_speech*clampf(.452+.342*sin(t*24.24)+.211*sin(13.7*t+.4)+.139*sin(28.72*t),0.,1.)
 for k in ["l","r"]:
  var signum:=1. if k=="l" else -1.
  var side:=String(k)
  turn("eye_"+side,eye_y,eye_x)
  turn("lid_upper_"+side,.383*blink+.25*eye_y*(1.-blink))
  turn("lid_lower_"+side,-.124*blink-.027*maxf(.0,focus)*(1.-blink))
  turn("face_brow_in_"+side,.056*focus-.054*talk+.019*blink,-signum*.033*focus)
  turn("face_brow_out_"+side,.012*focus-.043*talk*(1.+.4*signum*hand))
  turn("face_cheek_"+side,-.024*smile-.006*inhale-.01*blink)
  turn("face_ala_"+side,-.019*syllable-.009*inhale,.007*signum*inhale)
  turn("face_corner_"+side,-.052*smile-.026*syllable-.013*signum*hand*talk,signum*(.024*smile-.035*syllable))
  var raising:=_greet*minf(1.,.57+pace*.375) if hand==signum else .0
  var beat:=sin(t*3.31)
  turn("clavicle_"+side,-.011*inhale-.044*raising,.008*signum*weight,.016*signum*inhale)
  turn("upperarm_"+side,-.17*raising+.012*weight,.021*beat*raising,signum*(.152*raising+.008*inhale))
  turn("lowerarm_"+side,-(.642+.104*beat)*raising-.011*inhale,.035*weight*raising,-signum*.048*raising)
  turn("hand_"+side,.086*beat*raising,-signum*.18*raising,.064*beat*raising)
  for finger in ["index","middle","ring","pinky"]:
   turn(finger+"_01_"+side,.013*inhale,0.,signum*raising*.048)
 if resident=="nia":
  # A falcon stabilises its head, glances suddenly at the player, then checks
  # the horizon. The branch contains no player input or random samples.
  var beat0:=fposmod(t*.831,6.331)
  var glance:=smoothstep(.811,.918,beat0)-smoothstep(2.4,2.53,beat0)
  var search:=smoothstep(3.74,3.881,beat0)-smoothstep(4.612,4.736,beat0)
  var cock:=smoothstep(1.302,1.47,beat0)-smoothstep(1.82,2.002,beat0)
  var bob:=sin(t*3.871)
  turn("bird_chest",-.024*bob,.039*weight,-.031*inhale)
  turn("bird_head",.088+.052*bob-.083*glance+.182*search,
       -.11+.624*glance-.721*search+.124*_lead+.012*sin(t*7.881),
       .211*cock-.076*search+.031*inhale)
  # Cant the fan outward, clear of the right bracer even at the
  # deepest downward bob. Both talons still follow the same glove.
  turn("bird_tail",-.054+.029*bob+.043*inhale,.082+.046*weight-.081*glance,-.054+.06*search)
 turn("face_lip",-.022*syllable)
 turn("face_jaw",.045*syllable+.0041*inhale)
 for i in 4:
  turn("hair_0"+str(i+1),.006*inhale+.008*sin(1.94*t-.51*i),-.012*weight,.014*sin(1.57*t-.407*i))

