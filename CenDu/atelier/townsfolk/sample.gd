## Capture native poses at simulation rate, without evaluating or writing a game save.
extends SceneTree
const Coach=preload("coach.gd")
func _initialize():
 call_deferred("deliver")

func deliver():
 var args:=OS.get_cmdline_user_args()
 var destination:String=args[0]
 var ids=Array(args[1].split(",")) if args.size()>1 else Coach.PARTS.keys()
 DirAccess.make_dir_recursive_absolute(destination)
 for role in ids:
  var live=Coach.new(root,role)
  var cast=Coach.Chronicle.CAST[role]
  var report={"role":role,"label":cast.name,"job":cast.job,"source":cast.bio,"fps":Coach.FPS,"frames":Coach.COUNT,"clips":[],"joints":[],"notes":Coach.PARTS[role][2]}
  var io=FileAccess.open(destination.path_join(role+".raw"),FileAccess.WRITE)
  if not io:
   push_error("Cannot create cache");quit(2);return
  for cut in Coach.CUTS:
   live.begin(cut)
   var rig=live.sk
   if report.joints.is_empty():
    for i in rig.get_bone_count():
     report.joints.append(String(rig.get_bone_name(i)))
   var points={
    "Field_Rest":[119,[[0,"远处等候"],[240,"移重心"]]],
    "Field_Welcome":[135,[[0,"旅人靠近"],[92,"转身相迎"],[208,"目送穿过"],[396,"落手"]]],
    "Portrait_Listen":[68,[[0,"聆听"],[241,"视线补偿"]]],
    "Portrait_Dialogue":[84,[[1,"起句"],[15,"开口"],[192,"收声"],[256,"停顿"]]],
    "Loop_Rest":[246,[[0,"循环起点"],[430,"开始接环"],[480,"闭合"]]]
   }
   var card=Coach.PARTS[role]
   var cues=[]
   for i in card[2].size():cues.append([card[3][i],card[2][i]])
   points["Loop_Story"]=[card[4],cues]
   report.clips.append({"name":cut,"title":live.title,"kind":Coach.CUTS[cut][1],"detail":live.details,"clock":live.start,
     "cover":points[cut][0],"cues":points[cut][1]})
   for frame in Coach.COUNT:
    live.evaluate(frame)
    io.store_buffer(live.snapshot().to_byte_array())
   live.release()
  io.close()
  Coach.Local.Surface._surfaces.clear()
  Coach.Local.Surface._looks.clear()
  preload("res://world/iris.gd").library.clear()
  var textfile=FileAccess.open(destination.path_join(role+".json"),FileAccess.WRITE)
  textfile.store_string(JSON.stringify(report,"  ",false,true))
  textfile.close()
  print("Sampled ",role," ",report.clips.size()," clips x ",report.frames," frames x ",report.joints.size()," joints")
 quit(0)

