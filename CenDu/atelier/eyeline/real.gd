## Pause the native application clock and reproduce dialogue/menu poses by phase.
## All state is confined to an empty per-run vault, never a player's slots.
extends SceneTree
const App=preload("res://main.gd")
var app:=App.new()
var tmp:String
var dest:String
var casts:Array=[]

func _initialize():
 var argv=OS.get_cmdline_user_args()
 dest=argv[0]
 DirAccess.make_dir_recursive_absolute(dest)
 for k in argv.slice(1):casts.append(k)
 if casts.is_empty():casts=["mu","ling","nia"]
 tmp=dest.path_join("temporary_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 app.testing=true
 app.vault=App.Vault.new(tmp)
 root.add_child.call_deferred(app)
 run.call_deferred()

func time_for(actor,phase:float):
 return (4.*(3.786+sin(actor.offset)*.59)-actor.offset+phase)/sqrt(actor.pace)

func still(key:String):
 for i in 3:
  await process_frame
  if DisplayServer.get_name()!="headless":RenderingServer.force_draw(false,1./60.)
 if DisplayServer.get_name()!="headless":
  var image=root.get_texture().get_image()
  if image.save_png(dest.path_join(key+".png"))!=OK:push_error("Output "+key)
 print("CAMERA ",key," ",app.screen)

func run():
 app.set_process(false)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.switch("folio")
 var f=app.folio
 var gallery=f.exhibit
 for id in casts:
  f.change(0,f.shelves[0].find(id),true)
  gallery.frame(2,true)
  var local=gallery.actor.local_actor
  gallery.clock=time_for(local,.883)
  gallery.magnify(.442)
  gallery.advance(.0)
  f.queue_redraw()
  await still(id+"_folio")
 app.switch("title")
 await process_frame
 app.command("new")
 app.field.draw_frame(.0,.0)
 for id in casts:
  app.sim.story.finish(app.sim)
  app.sim.story.begin(app.sim,app.sim.players[0],app.sim.land.landmarks[id])
  app.sim.story.pending=false
  app.switch("talk")
  var bust=app.menu.bust
  var actor=bust.actor.local_actor
  bust.time=time_for(actor,.883)
  bust.sentence=1.176
  app.menu.age=.73
  app.menu.clock=1.521
  app.menu.tick(.0)
  app.field.draw_frame(.0,.0)
  await still(id+"_dialogue")
 app.mix.finish()
 app.field.clear()
 app.queue_free()
 await process_frame
 for f0 in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(f0))
 DirAccess.remove_absolute(tmp)
 quit()

