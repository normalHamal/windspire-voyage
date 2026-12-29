## Local performance overlay for the gallery. Keep every sampled source
## transform so a paused pose, a switch of clips or a reverse scrub is lossless.
extends RefCounted
const Scores=preload("res://visage/moods.gd")
const POSES=Scores.MAP
const RAD=PI/180.
const Letter=preload("res://visage/ferry.gd")
var speech_at:=-1.
var voice_mix:=0.
func options()->int:return POSES.size()+1
func speaking()->bool:return state==POSES.size() or speech_at>=.0
func line_time()->float:return fposmod(speech_at if speech_at>=.0 else _change,Letter.CYCLE)
func line()->String:return Letter.timing(line_time()) if speaking() else ""
var state:=0
var time:=0.
var _weight:=0.
var _turned:=Vector2.ZERO
var _change:=.0
var _mix:PackedFloat32Array
var _ids:Dictionary={}
var _base:Dictionary={}
const Blink=preload("res://visage/blink.gd")
var _lids:Dictionary={}
var offset:=Vector2.ZERO
func start(rig:Skeleton3D):
 _base.clear()
 _ids.clear()
 state=0
 speech_at=-1.
 voice_mix=.0
 time=0.
 _mix.resize(POSES.size())
 _mix.fill(.0)
 _mix[0]=1.
 _weight=1.
 _turned=Vector2.ZERO
 _change=1.
 for name0 in POSES[0].bones:
  var index=rig.find_bone(name0)
  if index>=0:
   var parent=rig.get_bone_parent(index)
   var inverse=rig.get_bone_global_rest(parent).basis.orthonormalized().inverse()
   _ids[name0]=[index,inverse]
func caption()->String:return "带信" if speaking() else POSES[state].title
func next(direction:int,instant:=false):
 state=posmod(state+direction,options())
 _change=0.
 if instant:
  _mix.fill(.0)
  voice_mix=1. if speaking() else 0.
  _mix[state%POSES.size()]=1.
func restore(rig:Skeleton3D):
 Blink.reset(rig,_lids)
 if rig:
  for i in _base:
   var t:Transform3D=_base[i]
   rig.set_bone_pose_position(i,t.origin)
   rig.set_bone_pose_rotation(i,t.basis.orthonormalized().get_rotation_quaternion())
 _base.clear()
func fleck(t:float,enter:float,leave:float,duration:float)->float:
 return smoothstep(enter,enter+duration,t)-smoothstep(leave,leave+duration,t)
func settle(rig:Skeleton3D,dt:float,facing:Vector3,following:bool,engaged:bool,held:bool):
 var alpha:=1. if dt<=.0 else 1.-exp(-dt*10.73)
 if not held:
  time+=dt
  _change+=dt
  voice_mix=lerpf(voice_mix,1. if speaking() else 0.,alpha)
  for i in _mix.size():
   _mix[i]=lerpf(_mix[i],1. if state%POSES.size()==i else .0,alpha)
 _weight=lerpf(_weight,1. if engaged else .0,1. if dt<=.0 else 1.-exp(-dt*24.))
 offset=Vector2.ZERO
 if _weight<.0002:return
 var wait:=fposmod(time,9.392)
 var glimpse:=fleck(wait,2.113,2.491,.071)+fleck(wait,6.047,6.89,.096)
 var catch:=fleck(wait,.753,1.342,.079)-.83*fleck(wait,3.469,4.734,.094)+1.18*fleck(wait,8.19,8.47,.057)
 var lift:=fleck(wait,1.234,1.479,.098)-.67*fleck(wait,3.678,5.291,.116)-.41*fleck(wait,6.976,7.454,.087)
 var factor:=smoothstep(.49,.84,facing.z) if following else .0
 var angle:=Vector2(atan2(facing.x,facing.z),-asin(clampf(facing.y,-1.,1.)))
 var look:=Vector2(clampf(angle.x*.317,-.192,.192),clampf(angle.y*.29,-.067,.114))*factor
 _turned=_turned.lerp(look,1. if dt<=.0 else 1.-exp(-dt*4.414))
 var breath:=sin(3.17*time+.52)*.56+.44*sin(1.613*time-.64)
 var strength:=_weight*(.974+.021*breath+.066*fleck(_change,.216,.446,.141))
 var scan:=Vector2(.421*catch,.312*lift)
 for idx in _mix.size():
  if _mix[idx]<.00001:continue
  var sq=POSES[idx]
  scan+=_mix[idx]*(Vector2(sq.fix[0],sq.fix[1])+glimpse*Vector2(sq.aside[0],sq.aside[1]))
 var mouth:=PackedFloat32Array()
 if speaking() or voice_mix>.00001:
  mouth=Letter.sample(line_time())
  var mixture:=1. if speech_at>=.0 else voice_mix
  for i in mouth.size():mouth[i]*=mixture
  scan+=Vector2(-5.3*mouth[8],1.07*mouth[7])
 offset=scan*RAD*strength
 for key in _ids:
  var node=_ids[key]
  var i:int=node[0]
  var basis:Basis=node[1]
  var loc:=Vector3.ZERO
  var spin:=Vector3.ZERO
  var upper=key.begins_with("lid_upper")
  var lid=upper or key.begins_with("lid_lower")
  var old:=rig.get_bone_pose(i)
  _base[i]=old
  for idx in _mix.size():
   if _mix[idx]<.00001:continue
   var k:Array=POSES[idx].bones[key]
   loc+=Vector3(k[0],k[1],k[2])*_mix[idx]
   spin+=Vector3(k[3],k[4],k[5])*_mix[idx]
  if not mouth.is_empty():
   var combined=Letter.perform(key,loc,spin,mouth)
   loc=combined[0]
   spin=combined[1]
  spin*=RAD*strength
  if key=="head":
   spin+=Vector3(_turned.y+.0038*breath,_turned.x+.0036*catch,.0023*lift)*_weight
  elif lid:
   # An authored blink takes precedence over a squint. Closing eyes in the
   # breathing pose reaches the same limit without doubling any lid rotation.
   var source=basis.inverse()*old.basis*rig.get_bone_global_rest(i).basis.inverse()
   var current:=source.orthonormalized().get_euler().x
   var cap:=.386 if upper else -.126
   var blink:=smoothstep(.074,.949,clampf(current/cap,.0,1.))
   var tension:=1.-blink
   var chase:=angle.y*factor-_turned.y+offset.y
   spin.x=(spin.x+clampf(chase,-.149,.153)*(.206 if upper else .116)*(1.-_mix[7])*_weight)*tension
   if _mix[7]>.001:
    spin.x=lerpf(spin.x,cap-current,clampf(_mix[7]*_weight,0.,1.))
   spin.x=minf(spin.x,cap-current) if upper else maxf(spin.x,cap-current)
  var rotation:Basis=basis*Basis.from_euler(spin)*basis.inverse()*old.basis
  rig.set_bone_pose_rotation(i,rotation.orthonormalized().get_rotation_quaternion())
  if loc.length_squared()>.00000001:
   rig.set_bone_pose_position(i,old.origin+basis*loc*(.001*strength))
 Blink.seal(rig,_lids)
 rig.force_update_all_bone_transforms()

