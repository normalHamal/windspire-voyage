## Cross-load two endings from the same four-player expedition. All enemies
## are defeated by the test harness. Dialogue, saves, and menu transitions
## go through the real controllers. Neither the live vault nor input is used.
extends SceneTree
const Main=preload("res://main.gd")
const J=Main.Journey
const P=Main.Ports
const Route=["start","ling","s0","s1","s2","lu","w2","west","su","e2","east","chi","marshal","diverter","ke","knight","lou","titan","yuan"]
const Seats=[P.KB,P.KEYS,3,9]
const Branches=["moor","voices"]
var app=Main.new()
var test=preload("res://core/self_check.gd").new()
func _initialize():call_deferred("begin")
func choose(id:String):
 app.menu.select_id(id)
 test.check(app.menu.selected()==id,"option "+id)
 test.key(KEY_ENTER)
func route()->Dictionary:
 var s=J.new(4)
 for goal in Route:
  var p=s.players.back()
  if s.all.has(goal):
   var enemy=s.all[goal]
   s._damage(enemy,200000.,"sword",p)
  elif goal in ["start","west","east"]:
   test.check(s.use_chest(p,s.land.landmarks[goal]),"chest "+goal)
  elif goal=="diverter":
   s.gears.use(s,p,s.land.landmarks[goal])
  else:
   s.story.begin(s,p,s.land.landmarks[goal])
   test.check(s.story.learn(s,goal),"seal "+goal)
   s.story.finish(s)
 test.check(s.story.can_choose() and s.story.seals.size()==7 and s.victory,"ready to reply")
 return s.serialize().duplicate(true)
func meet():
 var s=app.sim
 s.story.begin(s,s.players.back(),s.land.landmarks.li)
 app.switch("talk")
 test.screen("talk")
 test.check(s.story.seat==3,"fourth seat conversation")
func watch(tag):
 test.screen("ending")
 var state=app.sim.serialize().duplicate(true)
 var slot=app.vault.read("slot",app.active_slot)
 var ids=app.ports.layout.duplicate()
 test.check(app.field.views.size()==4,"four cameras")
 choose("aftermath")
 test.screen("aftermath")
 var cut=app.aftermath
 if not cut:return
 test.check(cut.kind==tag and cut.markers.size()==3,tag+" backdrop and cuts")
 for j in 12:
  cut.seek(float(j)/11.*cut.duration)
  test.step(2)
 test.pad(JOY_BUTTON_B)
 test.screen("ending")
 test.check(app.ports.layout==ids,"same controllers")
 test.check(app.field.views.size()==4,"return to four cameras")
 test.check(app.vault.read("slot",app.active_slot)==slot,"replay leaves file unchanged")
 var now=app.sim.serialize()
 for item in ["clock","time","heroes","foes","opened","fallen","machinery","chronicle"]:
  test.check(now[item]==state[item],"replay preserves "+item)
 choose("bye")
 test.screen("play")
 test.check(app.sim.players.size()==4,"party restored")
 for p in app.sim.players:test.check(p.alive(),"seat "+str(p.index))
func begin():
 test.install(app)
 root.add_child(app)
 for i in 6:await process_frame
 app.set_process(false)
 app.set_physics_process(false)
 var seed=route()
 for i in 2:test.check(app.vault.write("slot",i,seed),"branch "+str(i))
 for i in [0,1,0,1]:
  app._load(i,Seats.duplicate())
  for t in 3:await process_frame
  test.screen("play")
  var s=app.sim
  test.check(app.active_slot==i and s.players.size()==4 and s.story.seals.size()==7,"load four players and seven seals")
  meet()
  var tag=Branches[i]
  if s.story.ending=="":
   choose("choice")
   test.screen("letter")
   test.check(app.menu.selected()=="back","never commits by default")
   choose(tag)
  else:
   test.check(s.story.ending==tag and not s.story.can_choose(),"loaded only the corresponding reply")
   choose("recall")
  test.check(s.story.ending==tag and app.vault.read("slot",i).chronicle.ending==tag,"saved reply")
  watch(tag)
  for t in 4:await process_frame
 for i in 2:test.check(app.vault.read("slot",i).chronicle.ending==Branches[i],"independent final reply")
 print("BRANCHES ",test.passed," checks, ",test.failed," failures")
 app.mix.finish()
 test.app=null
 app.queue_free()
 for t in 8:await process_frame
 for item in DirAccess.get_files_at(test.tmp):DirAccess.remove_absolute(test.tmp+"/"+item)
 DirAccess.remove_absolute(test.tmp)
 quit(1 if test.failed else 0)
