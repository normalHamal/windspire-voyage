## Cen Du's animation player and weapons share the simulation's 30 Hz action clock.
## Visual blends are short and never change an attack's contact window.
extends Node3D
const Actor=preload("res://assets/CD.glb")
const F=preload("res://core/fighter.gd")
const A=preload("res://core/arsenal.gd")
const B=preload("res://core/book.gd")
const Budget=preload("res://world/rig_budget.gd")
var budget:=Budget.new()
var edge_fit:=preload("res://world/edge_fit.gd").new()
var footing:=preload("res://world/footing.gd").new()
var attention:=preload("res://world/attention.gd").new()
var drape:=preload("res://world/drape.gd").new()
const Gear=preload("res://Kit/kit.gd")
const Outfit=preload("res://outfit/outfit.gd")
const Ribbon=preload("res://world/edge.gd")
const WALK=["Idle","Walk","Run","Crouch_Idle","Crouch_Walk","Crouch_Up","Crouch_Down"]
const LEGS=["thigh_l","calf_l","foot_l","ball_l","thigh_r","calf_r","foot_r","ball_r","skirt_l","skirt_r","tabard_l","tabard_r","skirt_l_tip","skirt_r_tip","tabard_l_tip","tabard_r_tip"]
const ONSHOT={"stagger":"Repelled","break":"Repelled","parry":"Parry","drink":"Drink","eat":"Eat","sun":"Cast_Sun","down":"Fall","rise":"Rise","roll":"Roll","glide":"Glide","dead":"Death"}
const JERK=preload("res://shaders/contact.gdshader")
var p:F
var model:Node3D
var player:AnimationPlayer
var skeleton:Skeleton3D
var gear:=Gear.new()
var contacts:=preload("res://Kit/contacts.gd").new()
var quiver:=preload("res://quiver/quiver.gd").new()
var outfit:=Outfit.new()
var brooch=preload("res://world/insignia.gd").new()
var ribbon:=Ribbon.new()
var shot:=""
var tick:=0.
var shot_serial:=-1
var rest:=0.
var mask:=1
var demo:=false
var portrait:=false
var performing:=false
const Lids=preload("res://visage/blink.gd")
var _sealed:Dictionary={}
var meshes:=[]
var flash:=ShaderMaterial.new()
var glowing:=false
var last_level:=-1
var hand:Vector3
var joints:Dictionary={}
var lower_tracks:Dictionary={}
var saved:Dictionary={}
var torso_offset:=.0
var stride_offset:=.0
var strafe:=.0
var direction:=1.
var brace:Array[Transform3D]=[]

func setup(person:F,layer:int,display:=false,level:=0):
 p=person
 mask=layer
 demo=display
 A.load_clips()
 model=Actor.instantiate()
 add_child(model)
 budget.bind(model,p.index,level)
 player=model.find_children("*","AnimationPlayer",true,false)[0]
 skeleton=model.find_children("*","Skeleton3D",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 flash.shader=JERK
 for id in skeleton.get_bone_count():
  joints[String(skeleton.get_bone_name(id))]=id
 meshes=model.find_children("*","MeshInstance3D",true,false)
 add_child(gear)
 gear.setup(skeleton)
 contacts.setup(gear)
 add_child(quiver)
 quiver.setup(skeleton,mask)
 add_child(outfit)
 outfit.setup(skeleton)
 add_child(brooch)
 brooch.setup(skeleton)
 add_child(ribbon)
 ribbon.layers=mask
 for tag in ["Walk","Run","Crouch_Walk"]:
  if not player.has_animation(tag):continue
  var anim:=player.get_animation(tag)
  var tracks:Dictionary={}
  for i in anim.get_track_count():
   if anim.track_get_type(i)!=Animation.TYPE_ROTATION_3D:continue
   var bone:=String(anim.track_get_path(i).get_concatenated_subnames())
   if bone in LEGS and bone in joints:tracks[joints[bone]]=i
  lower_tracks[tag]=tracks

func _motion()->String:
 if not p.grounded:return "Airborne"
 if p.land>.022:return "Landing"
 if p.crouched and p.stance<.999:return "Crouch_Down"
 if not p.crouched and p.stance>.001:return "Crouch_Up"
 if p.velocity.length()>.215:
  if p.crouched:return "Crouch_Walk"
  return "Run" if p.velocity.length()>3.15 else "Walk"
 return "Crouch_Idle" if p.crouched else "Idle"

func _choose()->String:
 var state:=p.action
 if state in ["attack","recover"]:return A.CLIP.get(p.move,"Idle")
 if state=="draw":return "Bow_Draw" if p.elapsed<31./30. else "Bow_Aim"
 if state=="guard":return "Guard_Raise" if p.elapsed<.2 else "Guard"
 if state=="hurt":return ["Hit_Light","Hit_Medium","Hit_Heavy"][p.force]
 if state=="block":return ["Block_Light","Block_Medium","Block_Heavy"][p.force]
 if state in ONSHOT:return ONSHOT[state]
 return _motion()

# The quick-recovery ability may fire before the knees reach the ground.
# Enter the matching portion of Rise and traverse the remaining arc at a
# near-constant head speed. Ordinary recovery keeps the original clip timing.
# RISE_ARC holds cumulative head travel in metres at 30 Hz. RISE_ENTRY
# maps the matching heights in the outgoing Fall clip to that arc.
const RISE_ARC=[.0,.08,.29,.5,.62,.72,.83,.94,1.04,1.13,1.21,1.33,1.49,1.6,1.73,1.9,2.05,2.17,2.27,2.36,2.45,2.53,2.58]
const RISE_ENTRY=[2.36,2.36,2.36,2.36,2.33,2.29,2.24,2.181,2.11,2.05,1.956,1.73,1.386,.968,.76,.626,.482,.31,.154,.016,.0]
func _quick_recovery()->float:
 var src:=clampf(p.rise_entry*30.,.0,20.)
 var i:=floori(src)
 var start:=lerpf(RISE_ENTRY[i],RISE_ENTRY[mini(20,i+1)],src-i)
 var arc:=footing.ramp.recovery_arc(start,RISE_ARC[-1],p.ratio(),p.rise_entry) if footing.active else lerpf(start,RISE_ARC[-1],p.ratio())
 for j in range(1,RISE_ARC.size()):
  if arc<=RISE_ARC[j]:return float(j-1)+inverse_lerp(RISE_ARC[j-1],RISE_ARC[j],arc)
 return 22.

func _time(name0:String,n:float)->float:
 match name0:
  "Idle","Crouch_Idle":return fposmod((rest+p.anim_seed)*30.,n)
  "Walk","Run","Crouch_Walk":return fposmod(p.foot_phase*direction,1.)*n
  "Crouch_Down":return p.stance*n
  "Crouch_Up":return (1.-p.stance)*n
  "Guard":return fposmod(maxf(0.,p.elapsed-.2)*30.,n)
  "Bow_Aim":return fposmod(maxf(0.,p.elapsed*30.-31.),n)
  "Airborne":return clampf((7.33-p.vy)/14.66,0.,1.)*n
  "Landing":return clampf(1.-p.land/.264,0.,1.)*n
  "Rise":return _quick_recovery() if p.duration<.31 and n==22. else p.ratio()*n
  "Death":return minf(p.elapsed*30.,n)
  "Guard_Raise":return clampf(p.elapsed*30.,0.,n)
  "Bow_Draw":return p.draw_tick()
 if p.duration>0.:return p.ratio()*n
 return minf(n,p.elapsed*30.)

func _blend(clip:String)->float:
 if shot=="":return 0.
 if clip in ["Sword_02","Sword_03","Recover_01","Recover_02"] and shot in ["Sword_01","Sword_02"]:return 0.
 if clip in ["Guard","Bow_Aim","Bow_Loose","Landing"]:return .032
 if clip in WALK:return .126
 # Fall ends in the exact local pose at the start of Rise. A second
 # weighted blend cuts the streamers through the floor during the pivot.
 if clip=="Rise" and (p.duration<.31 or (shot=="Fall" and p.rise_entry>=1.10)):return .0
 if clip.begins_with("Hit") or clip.begins_with("Block") or clip in ["Parry","Repelled","Fall"]:return .043
 return .096

func _pose(dt:float):
 var chosen:=_choose()
 if not player.has_animation(chosen):
  chosen="Idle"
 var changed:=shot!=chosen or (shot_serial!=p.action_serial and chosen not in WALK)
 var n:=float(A.clips[chosen].ticks)
 tick=_time(chosen,n)
 if changed:
  brace.clear()
  if shot=="Fall" and chosen=="Rise" and p.duration<.31 and p.rise_entry<.603:
   # A normal cross-fade would keep advancing Fall during its first
   # few frames, creating an extra dip on a low frame-rate display.
   for j in skeleton.get_bone_count():brace.append(skeleton.get_bone_pose(j))
  var fade:=_blend(chosen) if dt>0. else .0
  player.play(chosen,fade)
  shot=chosen
 shot_serial=p.action_serial
 # Advance only the transition clocks. The replay position itself stays absolute even in hit stop.
 var t:=tick/30.
 var delta:=minf(dt,t)
 player.seek(maxf(.0,t-delta),false)
 player.advance(delta)
 if delta<.000001:player.seek(t,true)
 if shot in ["Death","Airborne"] and tick>=n-.0001:player.seek(n/30.,true)
 if not brace.is_empty():
  var exponent:=footing.ramp.release_power(p.rise_entry) if footing.active else 2.627
  var weight:=1.-pow(1.-p.ratio(),exponent)
  for j in brace.size():
   var x:=brace[j].interpolate_with(skeleton.get_bone_pose(j),weight)
   skeleton.set_bone_pose_position(j,x.origin)
   skeleton.set_bone_pose_rotation(j,x.basis.get_rotation_quaternion())

func _local_turn(id:int,angle:float,axis:Vector3):
 var parent:=skeleton.get_bone_parent(id)
 var base:=skeleton.get_bone_global_pose(parent).basis.get_rotation_quaternion() if parent>=0 else Quaternion.IDENTITY
 var rot:=skeleton.get_bone_pose_rotation(id)
 if not saved.has(id):saved[id]=rot
 skeleton.set_bone_pose_rotation(id,base.inverse()*Quaternion(axis,angle)*base*rot)

func _apply_overrides(dt:float):
 if portrait and shot=="Idle":
  # Let gaze settle towards the spectator. Facial animation still supplies
  # the natural saccades and blinks recorded on the idle take.
  _local_turn(joints.neck_01,.033,Vector3.UP)
  _local_turn(joints.head,.073,Vector3.UP)
  _local_turn(joints.eye_l,.128,Vector3.UP)
  _local_turn(joints.eye_r,.122,Vector3.UP)
 # Keep sight and shield on the target while legs step into the actual travel direction.
 var moving:=p.velocity.length()>.147 and p.grounded
 var pose:=p.action in ["guard","draw","eat","drink"] and shot not in ["Guard_Raise"]
 strafe=move_toward(strafe,1. if pose and moving else 0.,dt*8.9)
 if strafe>.001:
  var style:="Crouch_Walk" if p.crouched else "Walk"
  var track:Animation=player.get_animation(style)
  var t:=fposmod(p.foot_phase*direction,1.)*track.length
  for idx in lower_tracks[style]:
   var rot:=skeleton.get_bone_pose_rotation(idx)
   saved[idx]=rot
   var dest:=track.rotation_track_interpolate(lower_tracks[style][idx],t)
   skeleton.set_bone_pose_rotation(idx,rot.slerp(dest,.94*strafe))
 var adjust:=.0
 if moving and (not p.lock.is_empty() or pose) and (p.action in ["idle","guard","draw","eat","drink"]):
  adjust=angle_difference(B.bearing(p.velocity*direction),p.body_yaw)
  adjust=clampf(adjust,-.963,.963)
 stride_offset=lerpf(stride_offset,adjust,1.-exp(-dt*22.))
 if absf(stride_offset)>.001:
  _local_turn(joints.pelvis,stride_offset,Vector3.UP)
  _local_turn(joints.spine_01,-stride_offset*.682,Vector3.UP)
  _local_turn(joints.spine_02,-stride_offset*.318,Vector3.UP)
 var elevation:=0.
 if p.action=="draw" or p.move=="release":elevation=clampf(-p.pitch,-1.04,1.09)
 torso_offset=elevation if p.move=="release" else lerpf(torso_offset,elevation,1.-exp(-dt*22.))
 var lean:=edge_fit.draw_angle(self,torso_offset)
 if absf(lean)>.001:
  _local_turn(joints.spine_01,lean*F.TURN[0],Vector3.RIGHT)
  _local_turn(joints.spine_02,lean*F.TURN[1],Vector3.RIGHT)
  _local_turn(joints.spine_03,lean*F.TURN[2],Vector3.RIGHT)

 if not demo:
  _attend(joints.neck_01,attention.head*.338)
  _attend(joints.head,attention.head*.662)
  var cross:=Vector2.RIGHT*attention.convergence
  _attend(joints.eye_l,attention.eyes-cross)
  _attend(joints.eye_r,attention.eyes+cross)
  var lid:=Vector2.DOWN*(.236*attention.eyes.y)
  _attend(joints.lid_upper_l,lid)
  _attend(joints.lid_upper_r,lid)
  _attend(joints.lid_lower_l,lid*.48)
  _attend(joints.lid_lower_r,lid*.48)
  drape.update(p,attention.head.x,dt)
  if drape.amount>.001:
   _trail(joints.hair_02,drape.braid.x*.614)
   _trail(joints.hair_03,drape.braid_tip.x*.488)
   _trail(joints.hair_04,drape.braid_tip.x*.415)
   _trail(joints.wind_02,drape.silk.x*.41)
   _trail(joints.wind_03,drape.silk.x*.354)
   _trail(joints.wind_04,drape.silk_tip.x*.416)
   _trail(joints.wind_05,drape.silk_tip.x*.359)
 # The free length follows the shoulder around the fall. Retain its
 # lateral arc through a quick turn, then let the recorded swing take over.
 # One offset, held continuously across the cut. The knot stays anchored.
 if shot=="Fall" or (shot=="Rise" and p.duration<.31):
  var entry:=p.elapsed if shot=="Fall" else p.rise_entry
  var sweep:=smoothstep(.351,.485,entry)*(1.-smoothstep(.563,.695,entry))
  if shot=="Rise":sweep*=1.-smoothstep(.024,.152,p.elapsed)
  if sweep>.0001:_local_turn(joints.hair_02,deg_to_rad(23.5)*sweep,Vector3(1.,-1.,.0).normalized())

func _trail(id:int,angle:float):
 if absf(angle)<.0001:return
 angle*=drape.amount
 var parent:=skeleton.get_bone_global_pose(skeleton.get_bone_parent(id)).basis.get_rotation_quaternion()
 var rot:=skeleton.get_bone_pose_rotation(id)
 if not saved.has(id):saved[id]=rot
 var delta:=Quaternion(Vector3.UP,-.826*angle)*Quaternion(Vector3.BACK,.763*angle)
 skeleton.set_bone_pose_rotation(id,(parent.inverse()*delta*parent*rot).normalized())

func _attend(id:int,look:Vector2):
 if look.length_squared()<.000001:return
 var axis:=skeleton.get_bone_global_pose(skeleton.get_bone_parent(id)).basis.get_rotation_quaternion()
 var rot:=skeleton.get_bone_pose_rotation(id)
 if not saved.has(id):saved[id]=rot
 var turn:=Quaternion(Vector3.UP,look.x)*Quaternion(Vector3.RIGHT,look.y)
 skeleton.set_bone_pose_rotation(id,(axis.inverse()*turn*axis*rot).normalized())

func _pulse():
 var light:=p.flash>.001
 if light!=glowing or last_level!=budget.current:
  glowing=light
  last_level=budget.current
  for m in meshes:m.material_overlay=flash if glowing and not budget.stream.sources.has(m) else null
 var gain:=clampf(p.flash/.126,0.,1.)
 if glowing:flash.set_shader_parameter("power",gain)
 budget.stream.feedback(gain)

func advance(dt:float,_clock:float):
 contacts.reset(gear)
 footing.restore(skeleton)
 Lids.reset(skeleton,_sealed)
 rest+=dt
 if p.velocity.length_squared()>.019:
  var alignment:=p.velocity.normalized().dot(B.front(p.body_yaw))
  if alignment>.122:direction=1.
  elif alignment<-.122:direction=-1.
 elif p.lock=="":direction=1.
 for idx in saved:skeleton.set_bone_pose_rotation(idx,saved[idx])
 saved.clear()
 _pose(dt)
 _apply_overrides(dt)
 outfit.apply_clearance(p,shot,tick,saved)
 footing.settle(p,skeleton,joints,saved,dt)
 if not performing and budget.current==0:Lids.seal(skeleton,_sealed)
 skeleton.force_update_all_bone_transforms()
 budget.fittings.apply()
 gear.update_gear(p,shot,tick)
 contacts.transfer(gear,shot,tick,torso_offset,dt)
 edge_fit.adjust(self)
 contacts.settle(gear,shot,tick)
 quiver.advance(self)
 hand=skeleton.global_transform*skeleton.get_bone_global_pose(joints.hand_r).origin
 outfit.update_gear(p,budget.current<2)
 budget.stream.upload()
 brooch.update()
 var strike:=p.action=="attack" and A.edges.has(p.move)
 var guided:=edge_fit.trail(self,strike)
 ribbon.trace(A.clips[shot],tick,strike,edge_fit if guided else null)
 _pulse()

