## Enter and leave the title sequence repeatedly with no media readbacks.
extends SceneTree
const App=preload("res://main.gd")
const Test=preload("res://core/self_check.gd")
var app=App.new()
var q=Test.new()
var args=OS.get_cmdline_user_args()
func _initialize():
 q.install(app)
 begin.call_deferred()
func stats(tag:String):
 print("RESIDENT ",tag," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED)," ",int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
func tick(n:=3):
 for frame in n:
  await process_frame
  RenderingServer.force_draw(false,1./30.)
func begin():
 root.add_child(app)
 app.set_process(false)
 app.set_process_input(false)
 app.set_physics_process(false)
 app.menu.select_id("workshop")
 app.field.draw_frame(.071,.0)
 await tick()
 stats("title")
 if args.has("maps"):
  for method in RenderingServer.get_method_list():
   if method.name.contains("texture_get_native") or method.name.contains("texture_debug"):print("API ",method)
 if not args.has("base"):
  for i in (4 if args.has("multi") else 1):
   q.key(KEY_F2)
   q.screen("prologue")
   app.prologue.seek(23.411)
   await tick(2)
   stats("prologue")
   q.key(KEY_ESCAPE)
   q.screen("title")
   await tick(4)
   stats("release"+str(i))
 if "folio" in args:
  q.go("folio")
  if "brief" not in args:await tick()
  app.pop_menu()
  await tick()
  stats("folio")
 app.closing=true
 app.mix.finish()
 app.field.clear()
 app.queue_free()
 var until=Time.get_ticks_msec()+321
 while Time.get_ticks_msec()<until:await process_frame
 await tick(5)
 stats("shutdown")
 print("VERIFIED ",q.passed," / ",q.failed)
 quit(int(q.failed>0))

