## Deterministic reference checks for the map, pin progress, control routing,
## four-seat travel, respawning and both finale choices. No persistent vault.
extends SceneTree
const J=preload("res://core/journey.gd")
const P=preload("res://core/ports.gd")
const V=preload("res://core/vault.gd")
const C=J.Chronicle
const F=J.Fighter
const B=J.B
var successes:=0
var faults:=0

func check(ok:bool,why:String):
 if ok:successes+=1
 else:
  printerr("FAIL ",why)
  faults+=1

func _initialize():
 examine.call_deferred()
func examine():
 control()
 story()
 through_gates()
 travel()
 abilities()
 print("WAYFINDING ",successes," checks passed, ",faults," failures")
 quit(1 if faults else 0)
func key(source:P,k:Key,pressed:=true):
 var e=InputEventKey.new()
 e.keycode=k
 e.physical_keycode=k
 e.pressed=pressed
 source.feed(e)
func pad(source:P,seat:int,k:JoyButton,pressed:=true):
 var e=InputEventJoypadButton.new()
 e.device=seat
 e.button_index=k
 e.pressed=pressed
 source.feed(e)
func axis(source:P,seat:int,k:JoyAxis,strength:float):
 var e=InputEventJoypadMotion.new()
 e.device=seat
 e.axis=k
 e.axis_value=strength
 source.feed(e)
func control():
 var source=P.new()
 source.setup([P.KEYS],V.DEFAULTS.duplicate())
 key(source,KEY_ESCAPE)
 key(source,KEY_ESCAPE,false)
 source.reset()
 key(source,KEY_UP)
 key(source,KEY_ENTER)
 var expected:=source.frame(B.STEP,0)
 check(source.device_for(0)==P.KEYS and expected.walk.y<-.99 and "attack" in expected.tap,"arrow keys reclaim a sole reassigned seat after pause")
 var ids=[1,3,7,12]
 source.setup(ids,V.DEFAULTS.duplicate())
 for i in 4:
  axis(source,ids[i],JOY_AXIS_LEFT_X,(i+1)*.25)
  axis(source,ids[i],JOY_AXIS_RIGHT_Y,(i+1)*.25)
 pad(source,1,JOY_BUTTON_A)
 pad(source,3,JOY_BUTTON_X)
 axis(source,7,JOY_AXIS_TRIGGER_LEFT,.85)
 pad(source,7,JOY_BUTTON_LEFT_SHOULDER)
 axis(source,12,JOY_AXIS_TRIGGER_RIGHT,.71)
 var all:=source.frames(B.STEP)
 var commands=["interact","jump","heal","attack"]
 for i in 4:
  var f=all[i]
  check(f.tap.has(commands[i]) and f.source==ids[i],"independent pad "+str(ids[i]))
  if i>0:check(f.walk.x>all[i-1].walk.x and f.look.y<all[i-1].look.y,"individual stick intensity")
  for j in 4:
   if i!=j:check(not f.tap.has(commands[j]),"no cross-seat input %s -> %s"%[j,i])
 check(all[2].hold.has("guard") and not all[2].tap.has("skill"),"LT plus LB heals")
 for q in source.frames(B.STEP):check(q.tap.is_empty(),"each tap consumed once")
 source.setup([P.KB,P.KEYS,4,9],V.DEFAULTS.duplicate())
 key(source,KEY_MINUS)
 key(source,KEY_SPACE)
 axis(source,4,JOY_AXIS_TRIGGER_LEFT,.84)
 pad(source,9,JOY_BUTTON_Y)
 var mixed=source.frames(B.STEP)
 for i in 4:
  check(mixed[i].tap.has(["jump","crouch","guard","attack"][i]),"keyboard and controller mix "+str(i))
func verify_pin(s:J,id:String):
 check(s.story.tracked==id,"pin "+id+" / "+s.story.tracked)
 check(s.targets.size()==1 and s.targets.has(id),"single objective "+id)
 if not s.targets.has(id):return
 var dest:Dictionary=s.targets[id]
 check(dest.name!="" and dest.name!="回信线索",id+" has readable objective")
 check(s.land.landmarks.has(id),"marker exists "+id)
 if s.all.has(id):check(dest.p==s.all[id].pos,"marker follows the guardian "+id)
func story():
 var sim=J.new(4)
 var routes={
  "haven":["start","ling"],"court":["s0","s1","s2","lu"],"fen":["w2","west","su"],
  "kiln":["e2","east","chi"],"bell":["marshal","diverter","ke"],"keep":["knight","lou"],
  "spire":["titan","yuan"]}
 check(sim.story.pin(sim,"lu") and sim.story.route=="","direct visit")
 check(sim.story.pin(sim,"lu") and sim.story.tracked=="","toggle direct visit")
 check(not sim.story.pin(sim,"missing"),"reject nonexistent marker")
 var initial=sim.serialize()
 initial.chronicle.erase("route")
 initial.chronicle.tracked="po"
 var legacy=J.new(1,{},initial)
 check(legacy.story.tracked=="po" and legacy.story.route=="","prior save keeps its existing single pin")
 for idx in C.ORDER.size():
  var region=C.ORDER[idx]
  var stages:Array=routes[region]
  var primary:String=sim.story.waypoint(sim,region)
  check(primary==stages[0],"initial target "+region)
  check(sim.story.pin(sim,primary,region),"start route "+region)
  check(sim.story.pin(sim,primary,region) and sim.story.tracked=="" and sim.story.route=="","cancel route")
  sim.story.pin(sim,primary,region)
  for id in stages:
   verify_pin(sim,id)
   var snapshot=sim.serialize()
   var seats=1+((idx+stages.find(id))%4)
   sim=J.new(seats,{},snapshot)
   verify_pin(sim,id)
   check(sim.story.route==region,"save route "+region)
   var p:F=sim.players.back()
   if sim.all.has(id):
    var f:F=sim.all[id]
    f.pos+=Vector3.RIGHT*.29
    sim.advance(B.STEP,[])
    verify_pin(sim,id)
    sim._damage(f,200000.,"sword",p)
   elif id in ["start","west","east"]:
    check(sim.use_chest(p,sim.land.landmarks[id]),"open "+id)
    check(not sim.use_chest(p,sim.land.landmarks[id]),"single chest "+id)
   elif id=="diverter":
    sim.gears.use(sim,p,sim.land.landmarks[id])
    check(sim.gears.solved.has(id),"brake")
   else:
    sim.story.begin(sim,p,sim.land.landmarks[id])
    check(sim.story.seat==p.index and sim.story.can_learn(sim,id),"teacher "+id)
    sim.story.finish(sim)
    verify_pin(sim,id)
    sim.story.begin(sim,p,sim.land.landmarks[id])
    check(sim.story.learn(sim,id),"study "+id)
    check(not sim.story.learn(sim,id),"no duplicate "+id)
    sim.story.finish(sim)
  check(sim.story.route=="" and sim.story.seals.size()==idx+1,"complete "+region)
 check(sim.victory and sim.story.can_choose(),"all seven seals")
 sim.story.presents.li=true
 check(sim.story.waypoint(sim,"spire")=="li","finale waypoint even after receiving the flask")
 verify_pin(sim,"li")
 for epilogue in ["moor","voices"]:
  var q=J.new(4,{},sim.serialize())
  verify_pin(q,"li")
  q.story.begin(q,q.players[3],q.land.landmarks.li)
  check(q.story.decide(q,epilogue),"last reply "+epilogue)
  q.story.finish(q)
  var loaded=J.new(1,{},q.serialize())
  check(loaded.story.ending==epilogue and loaded.targets.is_empty(),"finished and restored "+epilogue)
  check(not loaded.story.can_choose(),"only one reply "+epilogue)

func through_gates():
 var s=J.new(4)
 var route="spire"
 var pin=s.story.waypoint(s,route)
 check(pin=="w2","first key before the bridge")
 s.story.pin(s,pin,"fen")
 s.story.pin(s,pin,route)
 check(s.story.route==route and s.story.tracked==pin,"switch regions sharing a common prerequisite")
 for part in ["w2","west","e2","east","knight","titan"]:
  verify_pin(s,part)
  if part in ["west","east"]:s.use_chest(s.players[2],s.land.landmarks[part])
  else:s._damage(s.all[part],999999.,"sword",s.players[2])
  s=J.new(3,{},s.serialize())
  check(s.story.route==route,"remember selected destination "+part)
 verify_pin(s,"yuan")
 check(s.story.pin(s,"li") and s.story.route=="" and s.story.tracked=="li","direct portrait pin wins")
func travel():
 var sim=J.new(4)
 check(sim.land.markers.size()==7,"seven standard lamps")
 for lamp in sim.land.markers:
  var caster:F=sim.players[2]
  check(sim.warp(caster,lamp.id)!="","inactive warp "+lamp.id)
  caster.pos=lamp.pos+Vector3.RIGHT
  sim.light(lamp,caster)
  sim.combat=1
  check(sim.warp(caster,lamp.id)!="","combat warp block")
  sim.combat=0
  for p in sim.players:
   var first_pos:=sim.players[0].pos as Vector3
   check(sim.warp(p,lamp.id)=="","warp "+lamp.id+" "+str(p.index))
   if p.index!=0:check(sim.players[0].pos==first_pos,"warp leaves other travellers")
   check(B.safe(sim.land.material(p.xy())) and not sim.land.blocked(p.xy(),p.pos.y,p.radius),"safe landing "+lamp.id+" "+str(p.index))
   check(sim.land.height(p.xy())>J.Atlas.VOID and p.pos.distance_to(lamp.pos)<5.8,"near marked lamp")
   check(p.region==sim.land.region(p.xy()),"current landmark at arrival")
  var saved=J.new(4,{},sim.serialize())
  for p in saved.players:
   check(p.checkpoint==lamp.id,"independent checkpoint "+lamp.id)
 var second:F=sim.players[1]
 second.reborn=true
 second.hp=0.
 second.cue("dead")
 second.elapsed=.95
 var first:F=sim.players[0]
 first.pos=second.pos+Vector3.RIGHT*.7
 first.yaw=-PI*.5
 check(sim.nearby(first).get("k")=="ally","nearby ally available for rescue")
 sim.interact(first)
 check(second.alive() and second.hp<second.max_hp and second.reborn,"ally recovered without camp recharge")
func abilities():
 var s=J.new(4)
 for region in C.ORDER:s.story.seals[region]=true
 for i in 4:
  var p:F=s.players[i]
  var tap:=J.EMPTY.duplicate(true)
  tap.tap.jump=true
  s._play(p,B.STEP,tap)
  s._play(p,B.STEP,tap)
  check(p.air_jump and is_equal_approx(p.mp,88.+B.STEP*2.24),"double leap "+str(i))
  var dash:=J.EMPTY.duplicate(true)
  dash.tap.roll=true
  s._play(p,B.STEP,dash)
  check(p.air_step and p.action=="glide" and is_equal_approx(p.mp,72.+B.STEP*4.48),"air dash "+str(i))
  p.cue("idle")
  p.grounded=true
  s._play(p,B.STEP,dash)
  check(p.tags.has("ember"),"roll protection "+str(i))
  p.cue("down",1.12)
  p.elapsed=.233
  s._play(p,B.STEP,tap)
  check(p.action=="rise" and p.invincible>.3,"recovery "+str(i))
  p.cue("idle")
  p.toxins=85.
  p.poisoned=4.
  p.hp=57.
  p.mp=100.
  check(s.consume(p,"water"),"water at full "+str(i))
  s._consume(p)
  check(p.toxins==0 and p.poisoned==0 and p.hp==81.,"healing water "+str(i))
  p.cue("idle")
  s._damage(p,10000.,"test")
  check(p.alive() and p.reborn,"one rescue "+str(i))
  s._damage(p,10000.,"test")
  check(not p.alive(),"second defeat "+str(i))
  s.respawn(p)
  var attacker:F=s.all.s0
  var guard:F=s.all.s1
  attacker.pos=p.pos+Vector3.FORWARD*2.
  guard.pos=p.pos+Vector3.FORWARD*2.6
  p.yaw=.0
  p.invincible=.0
  p.guard()
  var before:=guard.hp
  var reaction:=s.strike(attacker,p,11.,1,"swipe")
  check(reaction=="parry" and guard.hp==before-18.,"repercussion "+str(i))
  guard.hp=guard.max_hp
  attacker.cue("idle")
  attacker.hp=attacker.max_hp
