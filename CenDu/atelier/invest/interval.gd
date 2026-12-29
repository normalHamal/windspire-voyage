## Real screen stack, real dialogue, V/Y and pointer routes. The save vault
## and keyboard/joypad events exist for this test only.
extends SceneTree
const Main=preload("res://main.gd")
const P=Main.Ports
const J=Main.Journey
const Plot=J.Chronicle
const Seats=[P.KB,P.KEYS,3,9]
const Art=preload("res://invest/film.gd")
var shell:=Main.new()
var test:=preload("res://core/self_check.gd").new()
var s:J
var brief:=false
var collect:=false
func _initialize():call_deferred("start")
func check(b:bool,text:String):test.check(b,text)
func choose(id:String):
 shell.menu.select_id(id)
 check(shell.menu.selected()==id,"choose "+id)
 test.key(KEY_ENTER)
func step(n:=1):
 for j in n:
  shell._process(1./30.)
  test.step(2)
func capture(id:String):
 if not collect:return
 if is_instance_valid(shell.ceremony):shell.ceremony.dirty=true
 step(1)
 await test.shot(id)
func viewing(k:String,full:bool):
 var film=shell.ceremony
 check(is_instance_valid(film),"cinema open for "+k)
 if not is_instance_valid(film):return
 film.silent=true
 var clock:=s.local_time
 var state=s.serialize().duplicate(true)
 var disk=shell.vault.read("slot",shell.active_slot)
 var devices=shell.ports.layout.duplicate()
 var cut=film.roll
 var letters=s.story.snapshot()
 check(film.key==k and film.markers.size()==6,"assigned local stage")
 check(film.film.courier.district==k and film.film.resident.key==k,"matched cast")
 check(film.film.own_world_3d and film.film.seal==film.film.get_children().filter(func(o):return o==film.film.seal)[0],"isolated prop")
 check(shell.field.views.all(func(d):return d.vp.render_target_update_mode==SubViewport.UPDATE_DISABLED),"hidden world")
 test.pad(JOY_BUTTON_A)
 step(2)
 check(film.paused and film.present==.0,"pause before roll")
 test.pad(JOY_BUTTON_RIGHT_SHOULDER)
 step()
 check(cut.shot==1,"cut 2")
 film.seek(3.5)
 check(film.film.seal.position.distance_to(Art.REST)<.000005,"rest step")
 var last:Transform3D=film.film.seal.transform
 test.key(KEY_COMMA)
 check(film.present<3.5 and last.is_equal_approx(film.film.seal.transform),"back to giver")
 test.key(KEY_PERIOD)
 check(is_equal_approx(film.present,3.5) and last.is_equal_approx(film.film.seal.transform),"handoff step")
 test.key(KEY_RIGHT)
 test.key(KEY_RIGHT)
 step()
 check(cut.shot==3 and film.paused,"eye closeup")
 var style:int=film.film.hairstyle
 film.seek(236./30.)
 if full:await capture("face"+str(style))
 test.key(KEY_K)
 step()
 check(film.film.hairstyle==1-style and shell.opts.hair==style and film.paused,"hair preview independent of the campaign")
 if full:await capture("face"+str(1-style))
 test.pad(JOY_BUTTON_LEFT_STICK)
 step()
 check(film.film.hairstyle==style,"hair restore")
 test.pad(JOY_BUTTON_DPAD_UP)
 test.stick(9,JOY_AXIS_RIGHT_X,.817)
 step(4)
 test.stick(9,JOY_AXIS_RIGHT_X,.0)
 check(cut.drift.x>.01 and cut.zoom>.04,"right stick orbit and magnify")
 test.pad(JOY_BUTTON_RIGHT_STICK)
 step()
 check(cut.drift.is_zero_approx() and cut.zoom==.0,"camera reset")
 if full:
  test.key(KEY_H)
  test.key(KEY_C)
  check(not film.caption and film.hidden_controls,"clean picture")
  await capture("eye")
  var bar:Vector2=film.anchor+film.ratio*Vector2(1167.,33.)
  test.at(bar,MOUSE_BUTTON_LEFT,true)
  test.at(bar,MOUSE_BUTTON_LEFT,false)
  check(not film.hidden_controls and film.paused,"a tap in the matte wakes the controls")
  test.key(KEY_TAB)
  check(film.hidden_controls,"hide with tab")
  test.key(KEY_H)
  test.pad(JOY_BUTTON_Y)
  test.key(KEY_HOME)
  step(14)
  test.key(KEY_ENTER)
  step()
  await capture("opening")
  var v:Vector2=film.anchor+film.ratio*Vector2(154.+1292.*.323,854.)
  test.at(v,MOUSE_BUTTON_LEFT,true)
  test.at(v,MOUSE_BUTTON_LEFT,false)
  check(absf(film.present-3.553)<.026 and film.paused,"scrub while paused")
  film.seek(113./30.)
  await capture("grip")
  var centre:Vector2=film.anchor+film.ratio*Vector2(781.,496.)
  test.at(centre,MOUSE_BUTTON_LEFT,true)
  test.look(centre+Vector2(22.,-14.),Vector2(22.,-14.))
  test.at(centre,MOUSE_BUTTON_LEFT,false)
  step()
  check(cut.drift.length()>.0,"pointer orbit")
  test.key(KEY_0)
  film.seek(10.942)
  test.key(KEY_SPACE)
  step(4)
  check(film.paused and film.present==11.,"hold last frame")
  await capture("ending")
  test.pad(JOY_BUTTON_START)
  step(4)
  check(not film.paused and film.present>.0 and film.present<.19,"replay")
  film.cancel()
  check(film.paused,"lose focus safely")
 test.pad(JOY_BUTTON_B)
 check(shell.ceremony==null,"dismiss")
 check(clock==s.local_time and letters==s.story.snapshot(),"world and letters unchanged")
 check(devices==shell.ports.layout and shell.field.views.size()==4,"retain four cameras")
 check(disk==shell.vault.read("slot",shell.active_slot),"slot data unchanged")
 var now=s.serialize()
 for item in ["clock","time","heroes","foes","opened","fallen","machinery","chronicle"]:
  check(now[item]==state[item],"untouched "+item)
 for j in 2:await process_frame
func start():
 var args:=OS.get_cmdline_user_args()
 collect=args.size()>0 and DisplayServer.get_name()!="headless"
 test.install(shell,args[0] if collect else "")
 brief="brief" in args
 root.add_child(shell)
 for j in 4:await process_frame
 shell.set_process(false)
 shell.set_physics_process(false)
 s=J.new(4)
 shell.opts.hair=1
 shell.opts.quality=1
 shell._start(s,Seats.duplicate(),0)
 step(7)
 var p=s.players.back()
 check(s.use_chest(p,s.land.landmarks.start),"opening chest")
 s.story.begin(s,p,s.land.landmarks.ling)
 shell.switch("talk")
 shell.open_ceremony("haven")
 check(not shell.ceremony,"not yet learned")
 choose("learn")
 step(8)
 check(s.story.seals.has("haven") and s.story.speaking=="ling" and s.story.seat==3,"fourth player presented")
 await capture("reward")
 choose("ceremony")
 await viewing("haven",true)
 test.screen("talk")
 check(shell.menu.visible and shell.menu.selected()=="ceremony" and s.story.speaking=="ling","resume same dialogue")
 choose("bye")
 test.screen("play")
 for id in Plot.ORDER:s.story.seals[id]=true
 shell._save(0)
 test.key(KEY_F2)
 test.screen("book")
 test.key(KEY_R)
 test.screen("impress")
 var desk=shell.impress
 test.key(KEY_SPACE)
 step(3)
 shell.opts.quality=2
 await capture("box")
 for i in (1 if brief else 7):
  test.key(KEY_1+i as Key)
  step()
  check(desk.view.index==i,"choose earned seal "+str(i))
  if i==0:
   test.key(KEY_ENTER)
   step(39)
   check(desk.phase=="study","holding before visit")
   await capture("held")
  var phase:String=desk.phase
  var pos:Vector3=desk.view.last_pos
  var time:float=desk.elapsed
  if i%2:test.key(KEY_V)
  else:test.pad(JOY_BUTTON_Y)
  await viewing(Plot.ORDER[i],false)
  test.screen("impress")
  check(is_instance_valid(shell.impress) and shell.impress==desk and desk.visible,"return to same case")
  check(desk.phase==phase and desk.view.index==i and desk.elapsed==time and desk.view.last_pos.is_equal_approx(pos),"stamp held at same angle")
  if phase=="study":
   test.key(KEY_ESCAPE)
   step(43)
   check(desk.phase=="tray","put back")
 test.key(KEY_F2)
 test.screen("book")
 test.key(KEY_F2)
 test.screen("play")
 print("CEREMONY ",test.passed," checks, ",test.failed," failures")
 shell.mix.finish()
 test.app=null
 shell.queue_free()
 for j in 6:await process_frame
 for item in DirAccess.get_files_at(test.tmp):DirAccess.remove_absolute(test.tmp+"/"+item)
 DirAccess.remove_absolute(test.tmp)
 quit(1 if test.failed else 0)
