## Capture the real player, its optional captions and its native stereo mix.
## MovieWriter flushes the preceding frame, as in voyagegame/reel.gd.
extends SceneTree
const Main=preload("res://main.gd")
const Plot=Main.Journey.Chronicle
const FPS=30
const STEP=1./FPS
var app:=Main.new()
var view
var epilogue:=""
var track:=[]
var dir:=""
var rehearsal:=false
var slot:=-1
var f:=0
var first:=0
var count:=0
var tmp:=""
var start:=false
var complete:=false
var done:=[]
var options:=[]
func _initialize():
 options=Array(OS.get_cmdline_user_args())
 dir=options[0]
 match options[1]:
  "moor","voices":
   epilogue=options[1]
   track=[epilogue]
  "seven":track=Plot.ORDER.duplicate()
  _:track=[options[1]]
 rehearsal="dry" in options
 app.testing=true
 tmp=OS.get_cache_dir()+"/Windspire_Replay_"+str(Time.get_ticks_usec())
 app.vault=Main.Vault.new(tmp)
 root.add_child.call_deferred(app)
func prepare():
 seed(221179)
 app.set_process(false)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.hints=false
 app.opts.quality=2
 app.opts.hair=0 if "braid" in options else 1
 Main.Budget.style=app.opts.hair
 app.opts.music=.562
 app.opts.effects=.96
 app.opts.vibration=false
 app.field.t=2.414
 app.field.resize()
 app.mix.configure(app.opts)
 var scene=Main.Journey.new(1)
 for key in Plot.ORDER:scene.story.seals[key]=true
 app._start(scene,[Main.Ports.KB],-1)
 print("SCREENING ",root.size," ",root.get_visible_rect().size," ",track)
 start=true
 advance()
func advance():
 slot+=1
 if slot==track.size():finish();return
 var tag:String=track[slot]
 var name0:String
 if epilogue!="":
  app.sim.story.ending=tag
  app.switch("ending")
  app.command("aftermath")
  view=app.aftermath
  name0=Plot.EPILOGUES[tag].title
 else:
  if is_instance_valid(app.ceremony):
   app.close_ceremony()
   app.sim.story.finish(app.sim)
  var who:String=Plot.AREAS[tag].folk[0]
  app.sim.story.begin(app.sim,app.sim.players[0],app.sim.land.landmarks[who])
  app.switch("talk")
  app.open_ceremony(tag)
  view=app.ceremony
  name0=Plot.AREAS[tag].title+" · "+Plot.CAST[who].name
 if not is_instance_valid(view):
  printerr("Failed to open ",tag)
  complete=true
  quit(1)
  return
 view.paused=false
 view.idle=10.
 view.caption=true
 view.target_width=1920
 view.reshape()
 view.seek(.0)
 first=f
 count=roundi(float(view.duration)*FPS)
 print("TAKE ",tag," ",name0," ",first," ",count)
 done.append({"id":tag,"title":name0,"first":first,"frames":count,"markers":view.markers})
func finish():
 var meta={"chapters":done,"fps":FPS,"frames":f,"ending":epilogue,"hair":app.opts.hair}
 DirAccess.make_dir_recursive_absolute(dir)
 var file=FileAccess.open(dir.path_join("report.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(meta," ",false,true))
 file.close()
 app.closing=true
 if is_instance_valid(view):view.depart()
 app.mix.finish()
 for item in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp+"/"+item)
 DirAccess.remove_absolute(tmp)
 print("CAPTURED ",f," frames, ",done.size()," scenes")
 complete=true
 quit(0)
func _process(_delta:float):
 if not app.ready_now or complete:return false
 if not start:prepare()
 if not rehearsal and f>0:RenderingServer.force_draw(false,STEP)
 if f==first+count:advance()
 if complete:return false
 # Suppress idle controls only. The location, imprint and original dialogue stay in frame.
 view.idle=10.
 var u=float(f-first)/FPS
 if f==first:app.mix.track(STEP,"impress" if epilogue=="" else "aftermath",app.sim)
 else:app._process(STEP)
 if absf(view.present-u)>.0002 or view.paused:
  printerr("Time drift ",slot," ",f," ",view.present," expected ",u)
  complete=true
  quit(1)
  return false
 view.seek(u)
 f+=1
 return false
