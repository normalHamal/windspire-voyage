extends SceneTree
const Ritual=preload("res://desk/ritual.gd")
var view
var folder:String
var width:=1280
var proof:=false
func _initialize():call_deferred("start")
func shot(label:String):
 for i in 3:
  view.update_image()
  await RenderingServer.frame_post_draw
 var image=view.get_texture().get_image()
 if image==null or image.get_width()!=width or image.save_png(folder.path_join(label+".png"))!=OK:
  push_error(label+" could not save")
  quit(1)
 print(label,": ",view.lens.position," ",view.lens.fov)
func start():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 if args.size()>1:width=int(args[1])
 proof="proof" in args
 DirAccess.make_dir_recursive_absolute(folder)
 view=Ritual.new()
 root.add_child(view)
 var acquired:Dictionary={}
 for key in Ritual.Story.ORDER:acquired[key]=true
 view.build(acquired,0,Vector2i(width,width*9/16),2)
 await process_frame
 if not proof:
  await shot("closed")
  view.open(.89)
  await shot("midway")
 view.open(1.671)
 await shot("open")
 print("slots ",range(7).map(func(i):return view.slot_at(i)))
 for i in (range(7) if proof else [0,5]):
  view.choose(i)
  view.study()
  await shot("front"+str(i))
  view.flip=1.
  view.study()
  await shot("back"+str(i))
 view.start_motion()
 if not proof:
  for tt in [.284,.613,1.1,1.79,2.39,2.48,2.94,3.331]:
   view.seal(tt)
   await shot("p%03d"%roundi(tt*100.))
 view.seal(3.96)
 await shot("reply")
 view.finish()
 view.queue_free()
 await process_frame
 quit()
