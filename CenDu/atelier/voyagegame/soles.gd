## Anatomical reference landmarks and measured sole placement on sloped bridges.
extends SceneTree
const J=preload("res://core/journey.gd")
const B=J.B
const Puppet=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
func _initialize():run.call_deferred()
func run():
 var game=J.new()
 var p=game.players[0]
 var figure=Puppet.new()
 root.add_child(figure)
 p.pos=game.land.position(0,12)
 p.yaw=.0
 p.body_yaw=.0
 figure.build(Art.new(),p)
 var c=figure.courier
 var s:Skeleton3D=c.skeleton
 print("PIVOT ",p.pos," ",p.tall," relative ",s.global_transform)
 for stance in ["Idle","Guard","Walk","Crouch_Idle","Run","Crouch_Walk"]:
  c.player.play(stance,.0)
  c.player.seek(.0,true)
  s.force_update_all_bone_transforms()
  print(stance)
  for side in ["_l","_r"]:
   var here=[]
   for key in ["thigh","calf","foot","ball"]:
    var t=s.get_bone_global_pose(c.joints[key+side])
    here.append(t.origin)
   print( side, " ",here)
 figure.queue_free()
 await process_frame
 quit()
