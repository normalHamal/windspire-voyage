extends SceneTree
const App=preload("res://main.gd")
var a=App.new()
var record=preload("res://core/self_check.gd").new()
var view=preload("res://photo/chamber.gd").new()
var folder=""
func _initialize():call_deferred("init")
func init():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 record.install(a)
 root.add_child(a)
 await process_frame
 a.command("new")
 a.switch("play")
 for i in 5:await process_frame
 a.switch("pause")
 for v in a.field.views:v.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
 root.add_child(view)
 view.size=Vector2i(1216,684)
 view.setup(a)
 for case in args.slice(1):
  view.frame_id=int(case[0])
  view.depth=int(case[1])
  view.light=int(case[2])
  view.track=case.length()>3
  if case.length()>4:
   var pose=int(case[4])
   view.expression=pose
   view.brush.next(pose-view.brush.state,true)
  else:view.expression=-1
  view.reset()
  for i in 3:
   view.render_target_update_mode=SubViewport.UPDATE_ONCE
   await process_frame
   RenderingServer.force_draw(false,1./60.)
  var im=view.get_texture().get_image()
  print("SHOT ",case," ",im.get_size()," ",view.cam.position," ",view.cam.fov)
  im.save_png(folder+"/"+case+".png")
 view.finish()
 view.free()
 a.queue_free()
 await process_frame
 quit()

