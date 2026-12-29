## Uncropped Godot check frames. Includes the live depth gate and all light masks.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Set=preload("res://prologue/waystation.gd")
const Move=preload("res://prologue/coverage.gd")
const Budget=preload("res://world/rig_budget.gd")
func _initialize():call_deferred("begin")
func begin():
 var args:=OS.get_cmdline_user_args()
 var where:=args[0]
 var sx:=int(args[1])
 var level:=int(args[2])
 Budget.style=0 if OS.get_environment("PORTRAIT_HAIR")=="tied" else 1
 var field=Field.new()
 root.add_child(field)
 field.setup({"quality":level},null,null)
 field.sky.concord("title")
 var view=field._view(0,false)
 view.vp.size=Vector2i(sx,roundi(sx*.5625))
 view.vp.msaa_3d=[0,1,2][level]
 view.vp.mesh_lod_threshold=1.11
 var stage:=Set.new()
 field.add_child(stage)
 stage.setup(field,level)
 var roll=Move.new()
 roll.setup(stage,view.cam)
 print("SET READY ",stage.table.get_child_count()," lamps ",stage.mail.find_children("*","MeshInstance3D",true,false).size()," pier ",is_instance_valid(stage.pier))
 await process_frame
 for i in range(3,args.size()):
  var t:=float(args[i])
  roll.move(t)
  for j in (4 if i==3 else 2):
   RenderingServer.force_draw(false,.033333)
   await process_frame
  var p:String=where+"/%04d.png"%roundi(t*30.)
  var image=view.vp.get_texture().get_image()
  if image==null or image.save_png(p)!=OK:
   push_error("Could not write "+p)
   quit(1)
   return
  print("CUE ",roll.shot," ",t," written ",image.get_size()," ",p)
 field._views_clear()
 stage.finish()
 field.queue_free()
 await process_frame
 await process_frame
 quit()

