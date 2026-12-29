extends SceneTree
const CD=preload("res://assets/CD.glb")
const Correction=preload("res://visage/grip.gd")
func _init():call_deferred("trial")
func trial():
 var model:Node3D=CD.instantiate()
 root.add_child(model)
 var sk:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
 var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://assets/actions.json")).clips
 var grip:=Correction.new()
 grip.setup(sk)
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var ids=[sk.find_bone("sword_r"),sk.find_bone("blade_tip"),sk.find_bone("hand_r")]
 var peak:=.0
 var angle:=.0
 var restored:=.0
 var poses:=0
 var order:=data.keys()
 for sign0 in 2:
  order.reverse()
  for tag in order:
   player.play(tag,.0)
   for t in range(int(data[tag].ticks)+1):
    player.seek(((float(t) if sign0==0 else float(data[tag].ticks)-t)/30.),true)
    player.advance(0.)
    var old:Array[Transform3D]=[]
    for id in ids:old.append(sk.get_bone_global_pose(id))
    var previous:Array[Quaternion]=[]
    for id in grip.right:previous.append(sk.get_bone_pose_rotation(id))
    grip.steel()
    for j in 3:
     var now:=sk.get_bone_global_pose(ids[j])
     peak=maxf(peak,old[j].origin.distance_to(now.origin))
     if j<2:angle=maxf(angle,old[j].basis.x.angle_to(now.basis.x))
    poses+=1
    grip.restore()
    for j in grip.right.size():
     var r=sk.get_bone_pose_rotation(grip.right[j])
     restored=maxf(restored,previous[j].angle_to(r))
 print("LAB_SWORD ",poses," poses, ",data.size()," clips, drift mm ",peak*1e3," deg ",rad_to_deg(angle)," restore ",restored)
 var valid=poses>1100 and peak<.000003 and angle<.00001 and restored<.001
 model.free()
 quit(0 if valid else 1)
