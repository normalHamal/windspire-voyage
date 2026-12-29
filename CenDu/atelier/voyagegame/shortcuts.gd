## Exercise the two hit boxes for commands that occur both in a panel and
## in its footer. The clicked positions come from the menu's own draw pass.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const Ports=App.Ports
var app:=App.new()
var c:=Check.new()
var visits:=0

func _initialize():
 c.install(app)
 run.call_deferred()

func frame():
 if app.screen=="builder":app.editor.tick(.025)
 else:
  app.menu.tick(.025)
  app.menu.queue_redraw()
 for idx in 3:await process_frame
 app.jump_guard=0.

func click(id:String):
 await frame()
 var panel=app.menu
 c.check(panel.targets.has(id),"visible control "+id)
 if not panel.targets.has(id):return
 var aim:Vector2=panel.origin+panel.targets[id].get_center()*panel.factor
 c.check(panel.pick(aim)==id.trim_prefix("shortcut/"),"target under pointer "+id)
 c.look(aim,Vector2(31.,41.))
 c.at(aim,MOUSE_BUTTON_LEFT,true)
 c.at(aim,MOUSE_BUTTON_LEFT,false)
 visits+=1

func party():
 c.go("lobby")
 c.screen("lobby")
 c.key(KEY_SPACE)
 c.key(KEY_ENTER)
 c.check(app.lobby==[Ports.KB,Ports.KEYS],"two keyboard seats")
 c.pad(JOY_BUTTON_A,3)
 c.check(app.lobby==[Ports.KB,Ports.KEYS,3],"added controller")
 await click("shortcut/seat:2")
 c.check(app.lobby==[Ports.KB,Ports.KEYS],"footer leaves the correct seat")
 c.pad(JOY_BUTTON_A,4)
 await click("shortcut/remove")
 c.check(app.lobby==[Ports.KB,Ports.KEYS],"remove last from footer")
 await click("coop")
 c.screen("play")
 if app.screen!="play":return
 c.check(app.sim.limit==2,"pointer launches local split")
 for how in ["back","footer","F","Menu"]:
  c.key(KEY_ESCAPE)
  c.go("rebind")
  c.screen("lobby")
  c.check(app.menu.items.size()==3,"no inert journey change during reassignment")
  for item in app.menu.items:c.check(item[0]!="cycle","fixed journey")
  if how=="back":
   c.pad(JOY_BUTTON_A,3)
   c.pad(JOY_BUTTON_B,3)
   c.check(app.lobby==[Ports.KB,Ports.KEYS] and app.screen=="lobby","B unseats only")
   c.pad(JOY_BUTTON_B,3)
   c.screen("pause")
   c.key(KEY_ESCAPE)
  elif how=="footer":await click("shortcut/coop")
  elif how=="F":
   c.key(KEY_DOWN)
   c.key(KEY_F)
  else:
   c.key(KEY_DOWN)
   c.pad(JOY_BUTTON_START,3)
  c.screen("play")
  c.check(app.active_slot==0 and app.sim.limit==2,"same journey and party")
 c.step(2)

func bag():
 var p=app.sim.players[0]
 p.give("apple",2)
 p.give("water",2)
 c.key(KEY_I)
 c.screen("inventory")
 app.menu.select_id("apple")
 await click("assign")
 c.check(p.quick=="apple" and app.menu.msg_time>0.,"button assigns fruit")
 app.menu.select_id("water")
 await click("shortcut/assign")
 c.check(p.quick=="water","footer assigns water")
 app.sim.players[1].bag.erase("tonic")
 c.key(KEY_E)
 c.check(app.seat==1,"next bag")
 app.menu.select_id("tonic")
 await frame()
 c.check(not app.menu.targets.has("assign"),"no quick-use action for missing item")
 c.key(KEY_ESCAPE)
 c.screen("play")

func book():
 c.key(KEY_ESCAPE)
 c.screen("pause")
 for method in ["mail","Tab","View","F2"]:
  if method=="mail":await click("read_mail")
  elif method=="View":c.pad(JOY_BUTTON_BACK)
  else:c.key(KEY_TAB if method=="Tab" else KEY_F2)
  c.screen("book")
  c.check(app.menu.page==(0 if method=="F2" else 1),"pause opens correct leaf with "+method)
  c.key(KEY_ESCAPE)
  c.screen("pause")
 c.key(KEY_ESCAPE)
 c.key(KEY_F2)
 c.screen("book")
 await click("region/bell")
 c.check(app.menu.selected()=="region/bell" and app.screen=="book","click selects without tracking")
 await click("mail")
 c.check(app.menu.page==1,"letter unfolds")
 await click("next_mail")
 c.check(app.menu.selected()=="region/keep","next letter")
 await click("previous_mail")
 c.check(app.menu.selected()=="region/bell","previous letter")
 c.pad(JOY_BUTTON_LEFT_SHOULDER)
 c.check(app.menu.selected()=="region/kiln","controller previous letter")
 c.key(KEY_E)
 c.check(app.menu.selected()=="region/bell","keyboard next letter")
 await click("track_region")
 c.screen("play")
 c.check(app.sim.story.route=="bell","set a route from the letter")
 c.key(KEY_F2)
 await click("region/bell")
 await click("track_region")
 c.check(app.sim.story.route=="" and app.sim.story.tracked=="","clear a route")
 c.screen("play")
 for key in ["bye","shortcut/bye"]:
  app.sim.story.begin(app.sim,app.sim.players[0],app.sim.land.landmarks.ling)
  c.step()
  c.screen("talk")
  await click(key)
  c.screen("play")
  c.check(app.sim.story.speaking=="","dialogue closed")
 c.key(KEY_F1)
 c.screen("guide")
 await click("prev_guide")
 c.check(app.menu.focus==app.menu.PAGES.size()-1,"handbook wraps back")
 await click("next_guide")
 c.check(app.menu.focus==0,"handbook wraps forward")
 c.key(KEY_ESCAPE)
 c.key(KEY_ESCAPE)
 c.go("home")
 c.screen("title")

func building():
 c.go("workshop")
 c.go("island")
 c.screen("builder")
 c.key(KEY_1)
 await frame()
 c.check(app.editor.targets.has("size") and not app.editor.targets.has("turn"),"terrain actions")
 c.key(KEY_RIGHT)
 var tile=app.draft.cursor
 c.key(KEY_SPACE)
 await frame()
 c.check(app.editor.keyboard_cursor and tile==app.draft.cursor,"keyboard paint keeps its own cursor")
 c.key(KEY_Q)
 await frame()
 c.check(app.draft.key()=="bridge" and app.editor.targets.has("turn"),"bridge can turn")
 c.key(KEY_2)
 await frame()
 c.check(not app.editor.targets.has("size") and not app.editor.targets.has("low"),"no terrain tools on props")
 c.key(KEY_Q)
 c.key(KEY_BRACKETRIGHT)
 await frame()
 c.check(app.draft.key()=="chest" and app.draft.loot==1 and app.editor.targets.has("raise"),"select a chest prize")
 c.key(KEY_6)
 c.key(KEY_SPACE)
 c.key(KEY_F)
 c.check(app.draft.guests.has("ling") and app.draft.focus==tile,"placed and located guest")
 c.key(KEY_F5)
 c.screen("plans")
 c.go("slot4")
 c.screen("builder")
 var row=app.vault.info("scene")[4]
 c.check(row.get("guests")==1 and row.get("foes")==0,"distinguish guests and guards in plan summary")

func floating_controls():
 await frame()
 var editor=app.editor
 var draft=app.draft
 # Place known floor cells under all three buttons. Neither a right click
 # nor a left-button drag from the usable canvas may alter those cells.
 for key in ["zoom_in","zoom_out","home"]:
  var at=editor.targets[key].get_center()
  var tile=App.Atlas.snap(editor.grid_under(at))
  c.place(int(tile.x),int(tile.y),"stone")
  var count=draft.plan.parts.size()
  c.at(at*editor.factor,MOUSE_BUTTON_RIGHT,true)
  c.at(at*editor.factor,MOUSE_BUTTON_RIGHT,false)
  c.check(draft.plan.parts.size()==count and draft.surface(tile)=="stone","ignore erase behind "+key)
  c.key(KEY_1)
  c.key(KEY_E)
  c.key(KEY_E)
  var start=at-Vector2(218.,0.)
  c.at(start*editor.factor,MOUSE_BUTTON_LEFT,true)
  c.look(at*editor.factor,(at-start)*editor.factor)
  c.at(at*editor.factor,MOUSE_BUTTON_LEFT,false)
  c.check(draft.surface(tile)=="stone","ignore drag behind "+key)
  c.stick(3,JOY_AXIS_RIGHT_X,.78)
  editor.stick_cursor=at
  editor.tick(.016)
  c.check(editor.can_point(editor.stick_cursor),"joystick remains outside "+key)
  c.stick(3,JOY_AXIS_RIGHT_X,0.)
 var before=draft.size
 for key in ["zoom_in","zoom_out","home"]:
  var at=editor.targets[key].get_center()*editor.factor
  c.at(at,MOUSE_BUTTON_LEFT,true)
  c.at(at,MOUSE_BUTTON_LEFT,false)
  if key=="zoom_in":c.check(draft.size<before,"zoom closer")
  if key=="zoom_out":c.check(is_equal_approx(draft.size,before),"restore field size")
  if key=="home":c.check(draft.focus==draft.spawn_point(),"return to spawn")

func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=0
 app._configure("quality")
 await process_frame
 await process_frame
 app.set_process(false)
 await party()
 if c.failed==0:await bag()
 if c.failed==0:await book()
 if c.failed==0:await building()
 if c.failed==0:await floating_controls()
 app.closing=true
 await app.mix.shutdown()
 if is_instance_valid(app.editor):app._drop_editor()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(c.tmp):DirAccess.remove_absolute(c.tmp.path_join(item))
 DirAccess.remove_absolute(c.tmp)
 print("SHORTCUTS ",c.passed," checks passed, ",c.failed," failures, ",visits," clicks")
 quit(int(c.failed>0))

