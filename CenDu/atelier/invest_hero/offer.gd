## Exact quarter-frame data from the partner's own helper, in Godot metres.
extends SceneTree
const Presenter=preload("res://invest_resident/gesture.gd")
const KEYS=["haven","court","fen","kiln","bell","keep","spire"]
func _init():
 var folder:=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(folder)
 var animator:=Presenter.new()
 for i in KEYS.size():
  animator.index=i
  var out:=FileAccess.open(folder.path_join("resident_"+KEYS[i]+".bin"),FileAccess.WRITE)
  for j in 421:
   animator.f=1.+j*.25
   var h:Transform3D=animator.matrix_pose()
   for v in [h.basis.x,h.basis.y,h.basis.z,h.origin]:
    out.store_float(v.x)
    out.store_float(v.y)
    out.store_float(v.z)
  out.close()
 print("OFFER_CLOCK ",KEYS.size()*421)
 quit()
