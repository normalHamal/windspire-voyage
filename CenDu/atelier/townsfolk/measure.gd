## Eye axes and hand marks are measured in metres in the same armature space.
extends SceneTree
const C=preload("coach.gd")
func _initialize():
 call_deferred("report")

func report():
 var args:=OS.get_cmdline_user_args()
 var where=args[0]
 var ids=Array(args[1].split(",")) if args.size()>1 else C.PARTS.keys()
 for who in ids:
  var director=C.new(root,who)
  director.begin("Loop_Story")
  var sk=director.sk
  var start=sk.get_bone_global_rest(sk.find_bone("eye_l"))
  var data=[]
  var peaks=[.0,.0]
  var legs=[0.,0.]
  for sample in C.COUNT:
   director.evaluate(sample)
   sk.force_update_all_bone_transforms()
   var goal=director.interest()+director.shift_on_page
   var frame=[sample]
   for j in 2:
    var side=["l","r"][j]
    var idx=sk.find_bone("eye_"+side)
    var eye=sk.get_bone_global_pose(idx)
    var gaze=eye.basis.y.normalized()
    var actual=eye.origin.direction_to(goal)
    var err=rad_to_deg(actual.angle_to(gaze))
    var turn=rad_to_deg(sk.get_bone_rest(idx).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(idx)))
    frame.append([err,turn])
    peaks[j]=maxf(peaks[j],turn)
    var ankle=sk.find_bone("foot_"+side)
    legs[j]=maxf(legs[j],sk.get_bone_global_pose(ankle).origin.distance_to(sk.get_bone_global_rest(ankle).origin))
    if args.size()>2 and j==0 and sample%40==0:
     print("%s %3d · gaze (%.3f, %.3f, %.3f) goal (%.3f, %.3f, %.3f) · missing by %.3f° actual local %.3f°"%[who,sample,gaze.x,gaze.y,gaze.z,actual.x,actual.y,actual.z,err,turn])
   data.append(frame)
  var f=FileAccess.open(where.path_join(who+".gaze.json"),FileAccess.WRITE)
  f.store_string(JSON.stringify({"eyeAngles":data,"maxLocalDegrees":peaks,"maxAnkleShift":legs}))
  f.close()
  print("Story ",who," max local angles ",peaks," max ankle movement ",legs)
  director.release()
 quit()

