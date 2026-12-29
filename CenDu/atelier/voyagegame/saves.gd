## Destructive tests use a process-specific temporary directory.
## Exercise the title, pause, blueprint, overwrite and back-up routes in the actual app.
extends SceneTree
const App=preload("res://main.gd")
const V=App.Vault
const Ports=App.Ports
var app:=App.new()
var tmp:=""
var checks:=0
var errors:=0
func ok(condition:bool,why:String):
 checks+=1
 if condition:return
 errors+=1
 if errors<=10:printerr("FAIL ",why," page ",app.screen," active ",app.active_slot," selected ",app.menu.selected())
func choose(item:String):
 app.menu.select_id(item)
 ok(app.menu.selected()==item,"menu missing "+item)
 app.menu.navigate("accept")
func _initialize():
 tmp=OS.get_cache_dir().path_join("voyage_slots_%d_%d"%[OS.get_process_id(),Time.get_ticks_usec()])
 app.testing=true
 app.vault=V.new(tmp)
 root.add_child.call_deferred(app)
 go.call_deferred()
func go():
 app.set_process(false)
 app.set_physics_process(false)
 app.set_process_input(false)
 var vault=app.vault
 ok(ProjectSettings.get_setting("application/config/custom_user_dir_name")=="Windspire Voyage","save namespace")
 ok(vault.home.begins_with(tmp) and vault.home!=OS.get_user_data_dir(),"isolated directory")
 ok(app.menu.selected()=="new" and vault.latest()==-1,"new profile")
 choose("load")
 ok(app.intent=="load" and app.screen=="slots" and app.menu.state.size()==V.COUNT,"title slot picker")
 for row in app.menu.state:ok(row.empty and row.issue=="","unused slot")
 choose("slot3")
 ok(app.active_slot==3 and app.screen=="play" and vault.latest()==3,"pick fourth slot explicitly")
 var p=app.sim.players[0]
 var chest=app.sim.land.landmarks.start
 app.sim.use_chest(p,chest)
 ok(p.has("reed") and p.count("cleats")==1 and app.sim.opened.has("start"),"first chest")
 app.sim.story.begin(app.sim,p,app.sim.land.landmarks.ling)
 ok(app.sim.story.learn(app.sim,"ling"),"first seal")
 app.sim.story.finish(app.sim)
 app.sim.story.pending=false
 p.give("jade")
 p.give("ward")
 app.back()
 choose("inventory")
 choose("cleats")
 ok(p.has("cleats") and not p.has("reed") and p.count("reed")==1 and app.screen=="play","switch footwear")
 p.cue("idle")
 app.back()
 ok(app.menu.bust.actor.actor.has("cleats") and app.menu.bust.actor.actor.has("jade"),"visible gear")
 choose("save")
 choose("slot3")
 ok(app.screen=="pause" and app.active_slot==3,"save owned progress")
 choose("inventory")
 choose("jade")
 ok(not p.has("jade") and p.count("jade")==1,"remove mask")
 p.cue("idle")
 app.back()
 ok(not app.menu.bust.actor.actor.has("jade"),"removed mask reflected")
 for i in [0,1,2,4]:
  p.weapon=App.B.WEAPONS[i%App.B.WEAPONS.size()]
  p.hp=70.+i
  choose("save")
  choose("slot"+str(i))
  ok(app.active_slot==i and app.screen=="pause" and vault.latest()==i,"save-as "+str(i))
  await process_frame
 var rows=vault.info("slot")
 for i in V.COUNT:
  ok(not rows[i].empty and rows[i].issue=="" and rows[i].abilities==1 and rows[i].chests==1,"slot metadata "+str(i))
  var actor=vault.read("slot",i).heroes[0]
  ok(actor.slots["足具"]=="cleats" and actor.slots["腕具"]=="ward","skill and accessories "+str(i))
  ok(actor.slots["护符"]==("jade" if i==3 else ""),"mask persistence "+str(i))
  if i!=3:ok(int(actor.hp)==70+i,"independent hero "+str(i))
 choose("save")
 choose("slot0")
 ok(app.screen=="confirm" and app.menu.selected()=="back","overwrite default")
 app.menu.navigate("accept")
 ok(app.screen=="slots" and app.active_slot==4 and int(vault.read("slot",0).heroes[0].hp)==70,"cancel retains old save")
 app.back()
 choose("load")
 choose("slot4")
 ok(app.screen=="confirm" and app.menu.selected()=="back","reload default")
 app.back()
 app.back()
 choose("home")
 ok(app.screen=="title" and app.menu.selected()=="continue" and app.menu.last_slot==4,"continue card")
 choose("continue")
 ok(app.active_slot==4 and int(app.sim.players[0].hp)==74 and app.sim.opened.has("start") and app.sim.story.seals.has("haven"),"recover latest")
 await process_frame
 app._load(3,[Ports.KB,Ports.KEYS,2002,2003])
 ok(app.field.views.size()==4 and app.sim.players[0].has("jade"),"expand to four seats")
 for i in range(1,4):
  var q=app.sim.players[i]
  ok(q.count("cleats")==1 and q.count("reed")==1 and q.count("jade")==0,"share earned treasure "+str(i))
  q.hp=40.+i
  q.give("cinder")
 app.back()
 choose("inventory")
 app.menu.navigate("after")
 ok(app.seat==1 and app.menu.player()==app.sim.players[1],"owner seat")
 choose("cinder")
 ok(not app.sim.players[1].has("cinder") and app.sim.players[2].has("cinder"),"independent wear")
 app.back()
 ok(app.menu.bust.actor.actor.index==1 and not app.menu.bust.actor.actor.has("cinder"),"owner portrait")
 choose("home")
 await process_frame
 choose("continue")
 ok(app.sim.limit==1 and app.active_slot==3 and app.sim.serialize().heroes.size()==4,"solo keeps reserves")
 app.back()
 choose("home")
 app._load(3,[Ports.KB,Ports.KEYS,2002,2003])
 for i in range(1,4):
  var q=app.sim.players[i]
  ok(int(q.hp)==40+i and q.has("cinder")==bool(i!=1),"restore seat "+str(i))
 app.back()
 choose("home")
 await process_frame
 choose("new")
 ok(app.screen=="slots" and app.intent=="new","all occupied prompt")
 choose("slot2")
 ok(app.screen=="confirm" and app.menu.selected()=="back","cancel new game overwrite")
 app.back()
 app.back()
 choose("workshop")
 choose("courtyard")
 ok(app.screen=="builder" and app.draft.plan.parts.size()>10,"castle")
 app.back()
 choose("save_plan")
 choose("slot4")
 ok(app.screen=="build_pause" and vault.info("scene")[4].studio and not vault.info("slot")[4].studio,"separate blueprint")
 choose("apply")
 ok(app.screen=="slots" and app.intent=="new","apply castle")
 choose("slot2")
 choose("yes")
 ok(app.screen=="play" and app.active_slot==2 and app.sim.land.custom,"launch castle")
 app.back()
 choose("home")
 await process_frame
 var safe_backup=vault.read("slot",2)
 ok(safe_backup.plan.parts.size()==vault.read("scene",4).plan.parts.size(),"applicable blueprint")
 var path=vault.path("slot",2)
 ok(FileAccess.file_exists(path+".bak"),"recovery image exists")
 if path.begins_with(tmp+"/"):
  var f=FileAccess.open(path,FileAccess.WRITE)
  f.store_string("simulated interrupted write")
  f.close()
 choose("load")
 ok(not app.menu.state[2].empty and app.menu.state[2].issue!="","show recovered slot")
 choose("slot2")
 ok(app.screen=="play" and app.sim.land.custom and app.sim.players[0].note.contains("备用"),"recover from backup")
 app.back()
 choose("home")
 ok(not vault.read("slot",2).is_empty() and vault.issue=="","primary repaired")
 app.closing=true
 app.field.clear()
 app.mix.finish()
 app.queue_free()
 await process_frame
 OS.delay_msec(187)
 for item in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(item))
 DirAccess.remove_absolute(tmp)
 print("Slots ",checks," menu, backup and reserve checks / ",errors," failures")
 quit(1 if errors else 0)
