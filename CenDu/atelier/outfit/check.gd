## Exercise the actual courier and all legal equipment transitions.
## Optionally capture transforms for the geometric fit checks.
extends SceneTree
const Courier = preload("res://world/courier.gd")
const Fighter = preload("res://core/fighter.gd")
const Arsenal = preload("res://core/arsenal.gd")
const Kit = preload("res://Kit/kit.gd")
const Outfit = preload("res://outfit/outfit.gd")
const GearOrder = ["Club","Spear","Shield","Mirror","Bow","Arrow","Flask","Food","String1","String2"]
var failed := false
var count := 0
var checks := 0
var max_triangles := 0
var max_low := 0
var arrow_offsets := .0
var aimed := .0
var arrow_count := 0
var masks := {}
var out: FileAccess
var book := []
var directory := ProjectSettings.globalize_path("res://").path_join("../")

func _initialize():
 call_deferred("verify")

func demand(valid: bool, detail: String) -> void:
 checks += 1
 if valid:
  return
 if not failed:
  printerr("LQA Failure ",detail)
 failed = true

func matrix(f:Transform3D):
 var b := f.basis
 var row := PackedFloat32Array([b.x.x,b.y.x,b.z.x,f.origin.x,b.x.y,b.y.y,b.z.y,f.origin.y,b.x.z,b.y.z,b.z.z,f.origin.z])
 out.store_buffer(row.to_byte_array())

func cuts(actor: Courier) -> void:
 var sk := actor.skeleton
 var suit: Outfit = actor.outfit
 var p := actor.p
 var original := []
 for i in sk.get_bone_count():original.append(sk.get_bone_global_pose(i))
 for charm: String in ["","jade","cinder"]:
  for foot: String in ["","reed","cleats"]:
   for arm: String in ["","ward"]:
    p.slots["护符"]=charm
    p.slots["足具"]=foot
    p.slots["腕具"]=arm
    suit.update_gear(p,true)
    var want:int=Outfit.PARTS.get(charm,0)+Outfit.PARTS.get(foot,0)+Outfit.PARTS.get(arm,0)
    demand(want==suit.worn and suit.visible==(want!=0),"incorrect slots")
    if want==0:
     demand(not suit.mesh,"blank set should be detached")
     continue
    var tris:=0
    for key in [charm,foot,arm]:
     if key!="":tris+=Outfit._panels[key][Mesh.ARRAY_INDEX].size()/3
    var n:int=(suit.mesh as ArrayMesh).surface_get_array_index_len(0)/3
    demand(n==tris and suit.mesh.get_surface_count()==1,"unexpected draw cost")
    demand(suit.get_node(suit.skeleton)==sk,"binding mismatch")
    demand(suit.skin.get_bind_count()==9,"joint count")
    max_triangles=maxi(max_triangles,n)
    for j in suit.skin.get_bind_count():
     var k:=sk.find_bone(suit.skin.get_bind_name(j))
     demand(k>=0,"missing joint")
     if k>=0:
      var delta:=sk.get_bone_global_rest(k)*suit.skin.get_bind_pose(j)
      demand(delta.origin.length()<.000005 and delta.basis.is_equal_approx(Basis.IDENTITY),"changed inverse bind")
    if masks.has(want):demand(masks[want]==suit.mesh,"duplicate non-dye mesh")
    masks[want]=suit.mesh
    suit.update_gear(p,false)
    demand(suit.visible and suit.worn==want+32 and suit.mesh.get_surface_count()==1,"reduced set invisible")
    var low_count:int=(suit.mesh as ArrayMesh).surface_get_array_index_len(0)/3
    max_low=maxi(max_low,low_count)
    demand(low_count<tris*.43,"costly LOD")
    suit.update_gear(p,true)
    demand(suit.mesh==masks[want],"cache miss")
 for i in sk.get_bone_count():
  demand(original[i].is_equal_approx(sk.get_bone_global_pose(i)),"write to character skeleton")

func capture(actor: Courier,clip: String,t: float,weapon: String,poses: Array):
 var p:=actor.p
 p.weapon=weapon
 var sk:=actor.skeleton
 var kit:=actor.gear
 var suit:Outfit=actor.outfit
 var saved := {}
 var g0 := sk.get_bone_global_pose(actor.joints.hand_r)
 var gaze0 := sk.get_bone_global_pose(actor.joints.eye_l).basis
 var g1 := sk.get_bone_global_pose(actor.joints.hand_l)
 if OS.get_environment("ORIGINAL").is_empty():suit.apply_clearance(p,clip,t,saved)
 sk.force_update_all_bone_transforms()
 demand(sk.get_bone_global_pose(actor.joints.hand_r).is_equal_approx(g0),"moved grip")
 demand(sk.get_bone_global_pose(actor.joints.eye_l).basis.is_equal_approx(gaze0),"changed gaze")
 if clip.begins_with("Bow"):
  demand(sk.get_bone_global_pose(actor.joints.hand_l).is_equal_approx(g1),"moved bow")
 kit.update_gear(p,clip,t)
 sk.force_update_all_bone_transforms()
 if clip in ["Bow_Aim","Bow_Draw","Bow_Loose"] and kit.slots.Arrow.visible:
  var nock := sk.get_bone_global_pose(actor.joints.sword_r).origin
  if clip!="Bow_Draw" or t>=7.:
   var offset := kit.arrow_nock.distance_to(nock)
   arrow_count += 1
   arrow_offsets=maxf(arrow_offsets,offset)
   demand(offset<.000012,"nock registration")
  if clip=="Bow_Aim":
   var forward := kit.arrow_nock.direction_to(kit.arrow_point)
   aimed=maxf(aimed,rad_to_deg(forward.angle_to(Vector3.BACK)))
 var hand:=sk.get_bone_global_pose(actor.joints.hand_r)
 var eyes:=sk.get_bone_global_pose(actor.joints.eye_l)
 suit.update_gear(p,true)
 demand(hand.is_equal_approx(sk.get_bone_global_pose(actor.joints.hand_r)),"grip displaced")
 demand(eyes.is_equal_approx(sk.get_bone_global_pose(actor.joints.eye_l)),"gaze displaced")
 if out:
  var tags := []
  for j in poses.size():
   matrix(sk.get_bone_global_pose(j)*poses[j])
  for tag in GearOrder:
   var node:Node3D=kit.strings[0] if tag=="String1" else kit.strings[1] if tag=="String2" else kit.slots[tag]
   if node.visible:tags.append(tag)
   matrix(node.transform)
  if kit.sheath.visible:tags.append("Scabbard")
  if kit.blade.visible:tags.append("Sword")
  book.append([clip,t,weapon,tags,kit.flex.Food.get_blend_shape_value(0),kit.flex.Bow.get_blend_shape_value(0)])
 for id in saved:sk.set_bone_pose_rotation(id,saved[id])
 count+=1

func motion(actor: Courier):
 var sk:=actor.skeleton
 var player:=actor.player
 var p:=actor.p
 var poses:=[]
 var labels:=[]
 for i in sk.get_bone_count():
  poses.append(sk.get_bone_global_rest(i).affine_inverse())
  labels.append(String(sk.get_bone_name(i)))
 if OS.get_environment("POSES")!="":
  out=FileAccess.open(directory+("poses.bin" if OS.get_environment("ORIGINAL").is_empty() else "original.bin"),FileAccess.WRITE)
 var q:=0
 for key: String in Arsenal.clips:
  demand(player.has_animation(key),"missing "+key)
  var n:=int(Arsenal.clips[key].ticks)
  var step:=4 if key in ["Cast_Wind","Hit_Heavy"] else 2 if key in ["Eat","Drink","Bow_Draw","Bow_Loose","Roll","Fall","Rise"] else 1
  player.play(key)
  player.advance(.0)
  var weapons:=["sword"]
  if key.begins_with("Bow"):weapons=["bow"]
  elif key.begins_with("Club"):weapons=["stick"]
  elif key.begins_with("Spear"):weapons=["spear"]
  elif key in Kit.GUARD or key in ["Idle","Run","Walk","Crouch_Idle","Crouch_Walk","Airborne","Landing","Glide","Hit_Heavy","Repelled"]:
   weapons=["sword","stick","spear","bow"]
  if OS.get_environment("RANGE")=="1" and key in ["Crouch_Down","Crouch_Up","Hit_Light","Hit_Medium"]:
   weapons=["sword","bow"]
  for j in range(n*step+1):
   var t:=float(j)/step
   player.seek(t/30.,true)
   sk.force_update_all_bone_transforms()
   p.slots["护盾"]="mirror" if j%2 else "buckler"
   p.slots["护符"]="jade" if q%2 or key.begins_with("Bow") or key=="Cast_Wind" else "cinder"
   p.slots["足具"]="reed" if q%3 else "cleats"
   if OS.get_environment("BARE")!="":p.slots["护符"]=""
   for weapon: String in weapons:
    capture(actor,key,t,weapon,poses)
    if key=="Hit_Heavy" and weapon in ["spear","stick"]:
     p.slots["护盾"]="buckler" if j%2 else "mirror"
     capture(actor,key,t,weapon,poses)
     p.slots["护盾"]="mirror" if j%2 else "buckler"
   q+=1
 if out:
  out.close()
  out=null
  var desc:=FileAccess.open(directory+"poses.json",FileAccess.WRITE)
  desc.store_string(JSON.stringify({"joints":labels,"props":GearOrder,"frames":book}))
  desc.close()

func verify():
 var a := Time.get_ticks_msec()
 for seat in range(4):
  var p:=Fighter.new()
  p.setup(seat,Vector3.ZERO,PI)
  var actor:=Courier.new()
  root.add_child(actor)
  actor.setup(p,1,true,[0,0,1,2][seat])
  if not actor.outfit:
   printerr("Missing outfit")
   quit(1)
   return
  actor.portrait=true
  actor.advance(.0,.0)
  cuts(actor)
  actor.advance(1./30.,.0)
  demand(actor.outfit.visible,"on-screen set hidden")
  print("LQA dye ",seat," LOD ",actor.budget.current," stream ",actor.budget.stream.active," fitted ",actor.outfit.worn)
  if seat==0:motion(actor)
  actor.free()
 print("LQA arrow frames ",arrow_count," max nock error mm ",arrow_offsets*1000.," aim ",aimed)
 print("LQA ",checks," checks, ",count," motion samples, ",masks.size()," outfits, ",max_triangles," max tris, ",max_low," low, ",Time.get_ticks_msec()-a," ms")
 quit(1 if failed else 0)

