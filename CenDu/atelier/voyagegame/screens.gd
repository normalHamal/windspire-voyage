## Emit clean, interactive UI frames. Temporary slots are separate from user:// and removed on exit.
extends SceneTree
const App=preload("res://main.gd")
const J=App.Journey
const V=App.Vault
var app:=App.new()
var tmp:=""
var frames=0
var shots=[]
var idx=0
var dir=ProjectSettings.globalize_path("res://../.work/shots")
func _initialize():
 tmp=OS.get_cache_dir().path_join("voyage_review_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 app.testing=true
 app.vault=V.new(tmp)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("-to="):dir=arg.trim_prefix("-to=")
  else:shots.append(arg)
 if shots.is_empty():shots=["title","guide","launch","inventory","save","book"]
 root.add_child.call_deferred(app)
 run.call_deferred()
func run():
 for label in shots:
  var q=label.split("-")
  var tag=q[0]
  if tag in ["launch","load","inventory","pause","play","save","map","book","talk","builder","victory","wear","gear"] and not app.sim:app.command("new")
  match tag:
   "save","load","inventory","map","book","builder","guide","lobby","workshop","settings","island","courtyard","lanes":app.command(tag)
   "wear","gear":
    var p=app.sim.players[0]
    for key in ["reed","cleats","cinder","jade","ward"]:p.give(key)
    for k in q.slice(1):
     if k in App.B.ORDER and not p.has(k):
      app.sim.equip(p,k)
      p.cue("idle")
    if tag=="wear":app.switch("pause")
    else:
     app.switch("inventory")
     app.menu.select_id(q[q.size()-1] if q.size()>1 else "jade")
   "pause","title","victory","play":app.switch(tag)
   "talk":
    var id=q[1] if q.size()>1 else "ling"
    app.sim.story.finish(app.sim)
    app.sim.story.begin(app.sim,app.sim.players[0],app.sim.land.landmarks[id])
    app.sim.story.pending=false
    app.switch("talk")
   "continue":
    app.field.title()
    app.switch("title")
   "launch":app.switch("play")
  if tag=="guide" and q.size()>1:app.menu.prepare("guide","guide"+q[1])
  if tag=="title" and q.size()>1:app.field.t=float(q[1])
  for i in 11:
   await process_frame
   if i in [1,7,10]:RenderingServer.force_draw(false)
  var image=root.get_texture().get_image()
  var err=image.save_png(dir.path_join("voyage_ui_"+label+".png"))
  print("UI ",label," ",app.screen," ",err)
 app.mix.finish()
 app.field.clear()
 app.queue_free()
 await process_frame
 for name0 in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(name0))
 DirAccess.remove_absolute(tmp)
 quit()

