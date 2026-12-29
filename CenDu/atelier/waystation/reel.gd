## Real Godot MovieWriter capture, with the same foreshortening, lights,
## subtitle layer and audio streams as selecting F2 on the title menu.
extends SceneTree
const App=preload("res://main.gd")
const Flight=preload("res://prologue/airmail.gd")
const Sound=preload("res://prologue/foley.gd")
const FPS=30
var app=App.new()
var tmp:=""
var active:=false
var frame:=0
var start:=0
var count:=0
var prev:=-1.
var last:=-1
func _initialize():
 tmp=OS.get_cache_dir()+"/windspire_letters_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
 app.vault=App.Vault.new(tmp)
 app.testing=true
 var args:=OS.get_cmdline_user_args()
 start=int(args[0]) if args.size() else 0
 count=int(args[1]) if args.size()>1 else roundi(Flight.END*FPS)
 root.add_child.call_deferred(app)
func _process(_dt):
 if not app.ready_now or app.closing:return false
 if not active:
  active=true
  app.set_process(false)
  app.set_process_input(false)
  app.set_physics_process(false)
  app.opts.music=.392
  app.opts.effects=.797
  app.opts.quality=2
  app.opts.vibration=false
  app.mix.configure(app.opts)
  app.field.resize()
  app.command("prologue")
  app.prologue.hidden_controls=true
  app.prologue.target_width=2112
  app.prologue.reshape()
  prev=float(start-1)/FPS
 if frame>0:
  # Flush the preceding frame's UI and skin data before moving every rig.
  RenderingServer.force_draw(false,1./FPS)
 if frame==count:
  app.closing=true
  app.mix.finish()
  app.prologue.depart()
  for file in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(file))
  DirAccess.remove_absolute(tmp)
  print("RELAY_END ",frame," ",root.get_texture().get_size())
  quit()
  return false
 var film=app.prologue
 var t:=float(start+frame)/FPS
 film.seek(t)
 Sound.cross(app.mix,prev,t)
 app.mix.track(1./FPS,"title")
 prev=t
 if film.roll.shot!=last:
  last=film.roll.shot
  var cut={"first":frame,"time":t,"index":last,"label":Flight.MARKS[last][1]}
  print("RELAY_CUT ",JSON.stringify(cut))
 if frame%60==0:print("RELAY ",frame," / ",count)
 frame+=1
 return false

