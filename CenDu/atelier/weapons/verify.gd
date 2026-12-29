## Standalone Godot smoke test. See README.md in this directory.
extends SceneTree

class Courier:
 var weapon := "sword"
 var mirror := false
 func has(item: String) -> bool:
  return item == "mirror" and mirror

func _initialize() -> void:
 call_deferred("_inspect")

func _inspect() -> void:
 var clips: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/actions.json")).clips
 var actor: Node3D = load("res://assets/CD.glb").instantiate()
 root.add_child(actor)
 var sk: Skeleton3D = actor.find_children("*", "Skeleton3D",true,false)[0]
 var player: AnimationPlayer = actor.find_children("*", "AnimationPlayer",true,false)[0]
 player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var kit = load("res://Kit/kit.gd").new()
 root.add_child(kit)
 kit.setup(sk)
 var fighter := Courier.new()
 print("KQA bones ",sk.get_bone_count()," clips ",clips.size()," props ",kit.slots.size()," flex ",kit.flex.keys())
 print("KQA blade ",kit.blade," sheath ",kit.sheath," grasp ",kit._grasp.size())
 if sk.get_bone_count() != 91 or clips.size()<47 or kit.slots.size()!=8 or kit.flex.size()!=2 or kit._grasp.size()<12 or not kit.blade or not kit.sheath:
  quit(1)
  return
 var samples := 0
 var peak_pos := .0
 var peak_tip := .0
 var peak_axis := .0
 var peak_aim := .0
 var peak_nock := .0
 var through := {}
 var low := {}
 var peak_bend := .0
 var peak_bite := .0
 var shield_delta := 0.
 var max_clip := ""
 var sword := sk.find_bone("sword_r")
 var tip := sk.find_bone("blade_tip")
 for key: String in clips:
  if not player.has_animation(key):
   printerr("Missing clip ",key)
   quit(1)
   return
  var spec: Dictionary = clips[key]
  var n := int(spec.ticks)
  player.play(key)
  player.advance(0.)
  var last_cover: Basis
  for j in range(n+1):
   player.seek(j/30.,true)
   sk.force_update_all_bone_transforms()
   var g := sk.get_bone_global_pose(sword).origin
   var point := sk.get_bone_global_pose(tip).origin
   var guide := (point-g).normalized()
   var weapons := ["sword"]
   if key.begins_with("Bow"):
    weapons = ["bow"]
   elif key.begins_with("Club"):
    weapons = ["stick"]
   elif key.begins_with("Spear"):
    weapons = ["spear"]
   elif key in kit.GUARD or key in kit.HIDDEN or key in kit.USE or key in ["Walk","Idle","Run","Crouch_Idle","Crouch_Walk","Crouch_Down","Crouch_Up","Airborne","Landing","Repelled","Hit_Light","Hit_Medium","Hit_Heavy","Glide"]:
    weapons = ["sword","stick","spear","bow"]
   for choice: String in weapons:
    fighter.weapon = choice
    fighter.mirror = j%2==0
    kit.update_gear(fighter,key,float(j))
    samples += 1
    for tag in kit.slots.keys():
     var node: Node3D = kit.slots[tag]
     if not node.visible:
      continue
     var grip := node.transform.origin
     if tag in ["Club","Spear","Flask","Food"]:
      peak_pos = maxf(peak_pos,g.distance_to(grip))
     if tag in ["Club","Spear"]:
      var d := 1.018 if tag=="Club" else 1.756
      var rod := node.transform.basis.y.normalized()
      var end := grip+rod*d
      if key.begins_with("Club") or key.begins_with("Spear"):
       peak_axis = maxf(peak_axis,rad_to_deg(guide.angle_to(rod)))
       var actual = spec.blade[j][1]
       peak_tip = maxf(peak_tip,end.distance_to(Vector3(actual[0],actual[1],actual[2])))
      var label: String = tag+"/"+key
      if end.y < .014:
       low[label] = minf(low.get(label,1.),end.y)
     elif tag == "Arrow":
      if key == "Bow_Aim" or (key=="Bow_Draw" and j>7) or key=="Bow_Loose":
       peak_nock = maxf(peak_nock,grip.distance_to(g))
       peak_aim = maxf(peak_aim,rad_to_deg(node.transform.basis.y.angle_to(Vector3.BACK)))
     elif tag == "Bow":
      peak_bend = maxf(peak_bend,kit.flex.Bow.get_blend_shape_value(0))
     elif tag == "Food":
      peak_bite = maxf(peak_bite,kit.flex.Food.get_blend_shape_value(0))
     elif tag in ["Shield","Mirror"] and choice != "bow":
      if choice=="stick":
       if j>0:
        var delta := rad_to_deg(last_cover.get_rotation_quaternion().angle_to(node.transform.basis.get_rotation_quaternion()))
        if delta>shield_delta:
         shield_delta = delta
         max_clip = key+"/"+str(j)
       last_cover=node.transform.basis
      var reach := 1.756 if choice=="spear" else 1.018
      var radius := .354 if tag=="Mirror" else .328
      var inv := node.transform.affine_inverse()
      for k in range(65):
       var check := inv*(g+guide*reach*k/64.)
       var r2 := Vector2(check.x,check.y).length_squared()/(radius*radius)
       var dz := check.z-(.148-.084*r2)
       if r2<1.01 and -.038 < dz and dz < .012:
        var id := choice+"/"+key
        if not through.has(id):
         through[id]=[]
        through[id].append(j)
        break
 print("KQA samples ",samples," grip m ",peak_pos," point m ",peak_tip," axis degrees ",peak_axis)
 print("KQA aim degrees ",peak_aim," nock m ",peak_nock," draw ",peak_bend," bite ",peak_bite)
 print("KQA shield crossings ",through," peak rotation ",shield_delta," ",max_clip)
 print("KQA low tip ",low)
 var ok := peak_pos<.0003 and peak_tip<.001 and peak_nock<.001 and peak_aim<1.8 and peak_bend>.96 and peak_bite>.99 and through.is_empty() and low.is_empty()
 quit(0 if ok else 1)
