## Local live-actor transforms for an independent web player.
extends SceneTree
const Hero=preload("res://invest_hero/bearer.gd")
const KEYS=["haven","court","fen","kiln","bell","keep","spire"]
func _init():call_deferred("sample")

func matrix(t:Transform3D)->Array:
 return [t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z,t.origin.x,t.origin.y,t.origin.z]

func sample():
 var target:=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(target)
 for key in KEYS:
  var actor:=Hero.new()
  root.add_child(actor)
  actor.setup(key,0)
  var arm:=actor.rig
  var n:=arm.get_bone_count()
  var world:=arm.global_transform
  var info:={"key":key,"rate":30,"frames":331,"start":1,"count":n,"origin":matrix(world).slice(9),"rig":matrix(world),"names":[],"parents":[],"closure":[],"format":"<f4 [331,91,12] local pose. basis x/y/z columns then origin. Metres. Add rig transform once."}
  for i in n:
   info.names.append(String(arm.get_bone_name(i)))
   info.parents.append(arm.get_bone_parent(i))
  var file:=FileAccess.open(target.path_join(key+".bin"),FileAccess.WRITE)
  for t in 331:
   actor.seek(t/30.)
   info.closure.append(actor.closure)
   assert(arm.global_transform==world)
   var samples:=PackedFloat32Array()
   for j in n:samples.append_array(PackedFloat32Array(matrix(arm.get_bone_pose(j))))
   file.store_buffer(samples.to_byte_array())
  var bytes:=file.get_position()
  assert(bytes==331*91*12*4)
  file.close()
  var index:=FileAccess.open(target.path_join(key+".json"),FileAccess.WRITE)
  index.store_string(JSON.stringify(info))
  index.close()
  actor.free()
  print("CUE_LOCAL ",key," ",n," ",bytes," ",world.origin)
 quit()
