## Optional package acceptance pass. Tests are sandboxed in a new, ephemeral
## vault, including when run from a desktop release via -- --windspire-check.
extends RefCounted
const Vault=preload("res://core/vault.gd")
const B=preload("res://core/book.gd")
var app
var shots:=false
var passed:=0
var failed:=0
var tmp:=""
var path:=""
func install(main,output:=""):
	app=main
	shots=not output.is_empty() and DisplayServer.get_name()!="headless"
	path=output
	if shots:DirAccess.make_dir_recursive_absolute(path)
	tmp=OS.get_cache_dir()+"/windspire_checks_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
	app.vault=Vault.new(tmp)
	app.testing=true
func check(value:bool,why:String):
	if not value:
		printerr("FAILED ",why," screen ",app.screen," focus ",app.menu.selected())
		failed+=1
	else:passed+=1
func screen(mode:String):
	check(app.screen==mode,"expected "+mode)
func key(k:Key,ctrl:=false):
	for down in [true,false]:
		var e:=InputEventKey.new()
		e.physical_keycode=k
		e.keycode=k
		e.pressed=down
		e.ctrl_pressed=ctrl
		app._input(e)
func pad(k:JoyButton,d:=3):
	for down in [true,false]:
		var e:=InputEventJoypadButton.new()
		e.button_index=k
		e.device=d
		e.pressed=down
		app._input(e)
func press(k:Key,down:bool):
	var e:=InputEventKey.new()
	e.physical_keycode=k
	e.keycode=k
	e.pressed=down
	app._input(e)
func at(pos:Vector2,button:MouseButton,down:bool):
	var e:=InputEventMouseButton.new()
	e.position=pos
	e.button_index=button
	e.pressed=down
	app._input(e)
func look(pos:Vector2,delta:Vector2):
	var e:=InputEventMouseMotion.new()
	e.position=pos
	e.relative=delta
	app._input(e)
func stick(dev:int,axis:JoyAxis,value:float):
	var e:=InputEventJoypadMotion.new()
	e.device=dev
	e.axis=axis
	e.axis_value=value
	app._input(e)
func step(n:=1):
	for i in n:app._physics_process(1./60.)
func shot(label:String):
	for n in (6 if shots else 2):await app.get_tree().process_frame
	if shots:
		await RenderingServer.frame_post_draw
		app.get_viewport().get_texture().get_image().save_png(path+"/ui_"+label+".png")
	print("UI ",label,"  ",app.screen)
func go(id:String):
	app.menu.select_id(id)
	app.menu.activate(id)
func place(x:int,z:int,k:String):
	var d=app.draft
	for i in B.TOOLS.size():
		if k in B.TOOLS[i][1]:
			d.page=i
			d.tool=d.tab().find(k)
			d.set_cursor(Vector2(x,z))
			check(d.paint(),"place "+k+" "+d.message)
			return
func correspondence():
	var p=app.sim.players[0]
	var old:Vector3=p.pos
	var yaw:float=p.yaw
	p.pos=Vector3(2.95,.0,22.87)
	p.yaw=0.
	p.velocity=Vector2.ZERO
	key(KEY_E)
	step(4)
	check(app.sim.opened.has("start"),"E opens initial coffer")
	p.pos=Vector3(-1.53,.0,26.23)
	p.yaw=-.142
	step(28)
	key(KEY_E)
	step()
	screen("talk")
	if app.screen!="talk":return
	check(app.menu.selected()=="learn" and app.sim.story.subject=="ready","reply ready")
	await shot("talk")
	key(KEY_E)
	check(app.sim.story.seals.has("haven") and app.menu.selected()=="bye","letter and ability")
	pad(JOY_BUTTON_A)
	screen("play")
	key(KEY_F2)
	screen("book")
	await shot("atlas")
	key(KEY_TAB)
	check(app.menu.page==1,"unfold incoming mail")
	await shot("paper")
	pad(JOY_BUTTON_DPAD_DOWN)
	check(app.menu.selected()=="region/court","pad selects a letter")
	pad(JOY_BUTTON_BACK)
	check(app.menu.page==0,"pad returns to region")
	pad(JOY_BUTTON_X)
	check(app.sim.story.tracked=="lu","pin a teacher")
	screen("play")
	key(KEY_F2)
	key(KEY_DOWN)
	key(KEY_X)
	check(app.sim.story.tracked=="","cancel teacher")
	p.pos=old
	p.yaw=yaw
	p.body_yaw=yaw
	p.note_time=0.
	p.pickup_time=0.
	step(8)
	app.adjust(app.menu.setting("distance"),1)
	app.adjust(app.menu.setting("shoulder"),1)
	check(is_equal_approx(app.field.views[0].rig.user_distance,1.05) and app.field.views[0].rig.side==0.,"camera settings")
	app.adjust(app.menu.setting("distance"),-1)
	app.adjust(app.menu.setting("shoulder"),-1)
	check(app.vault.read("slot",0).chronicle.seals.has("haven"),"auto save postmark")

func start():
	screen("title")
	print("Windspire check build, temporary state in ",tmp)
	if shots:print("Screens at ",path)
	await shot("title")
	key(KEY_F1)
	screen("guide")
	await shot("guide")
	for i in app.menu.PAGES.size()-1:
		key(KEY_E)
		check(app.menu.selected()=="guide"+str(i+1),"manual tab "+str(i+1))
		await shot("page"+str(i))
	check(app.menu.selected()=="guide5" and app.menu.items[4][1]=="七钟回信" and app.menu.items[5][1]=="授印与留影","letters and impressions help")
	app.menu.activate("next_guide")
	check(app.menu.selected()=="guide0","cycle guide")
	key(KEY_ESCAPE)
	go("settings")
	key(KEY_RIGHT)
	await shot("settings")
	key(KEY_UP)
	await shot("settings2")
	key(KEY_ESCAPE)
	check(app.vault.settings().music>Vault.DEFAULTS.music,"save settings")
	check(app.menu.setting("fullscreen")[0]=="fullscreen","full screen key")
	app.lobby_change("split",1)
	check(app.opts.split==1 and app.opts.vibration and not app.opts.inverse,"toggle split independently")
	app.lobby_change("split",1)
	go("new")
	screen("play")
	await shot("start")
	check(app.active_slot==0 and app.vault.latest()==0,"new slot")
	press(KEY_W,true)
	look(Vector2(612,339),Vector2(88.,14.))
	step(34)
	press(KEY_W,false)
	step(10)
	check(app.sim.players[0].pos.z<27. and app.sim.players[0].yaw>.15,"keyboard and mouse bound")
	at(Vector2.ZERO,MOUSE_BUTTON_RIGHT,true)
	step(2)
	check(app.sim.players[0].guard_window>0.,"mouse shield edge")
	at(Vector2.ZERO,MOUSE_BUTTON_RIGHT,false)
	step(2)
	at(Vector2.ZERO,MOUSE_BUTTON_LEFT,true)
	step()
	at(Vector2.ZERO,MOUSE_BUTTON_LEFT,false)
	check(app.sim.players[0].action=="attack","mouse attack")
	step(57)
	await correspondence()
	key(KEY_I)
	screen("inventory")
	await shot("bag")
	var p=app.sim.players[0]
	for k in B.ORDER:
		if p.count(k)==0:p.give(k)
	app.menu.prepare("inventory","mirror")
	await shot("bagfull")
	go("mirror")
	screen("play")
	check(p.slots["护盾"]=="mirror","equip shield")
	key(KEY_ESCAPE)
	await shot("pause")
	go("map")
	await shot("map")
	key(KEY_ESCAPE)
	screen("pause")
	go("save")
	screen("slots")
	await shot("slots")
	go("slot1")
	screen("pause")
	check(app.active_slot==1,"save as")
	key(KEY_ESCAPE)
	key(KEY_B)
	screen("builder")
	await shot("edit_story")
	var view=app.editor
	view.perform("page1")
	view.perform("tool2")
	var pos:Vector2=view.project(Vector3(0.,0.,24.))*view.factor
	look(pos,Vector2.ONE)
	at(pos,MOUSE_BUTTON_LEFT,true)
	at(pos,MOUSE_BUTTON_LEFT,false)
	check(app.draft.plan.parts.size()==1 and app.draft.plan.parts[0].k=="arch","mouse place on snapped cell")
	at(pos,MOUSE_BUTTON_RIGHT,true)
	at(pos,MOUSE_BUTTON_RIGHT,false)
	check(app.draft.plan.parts.is_empty(),"right button erase")
	app.draft.changed=false
	key(KEY_ESCAPE)
	await shot("edit_pause")
	go("discard")
	screen("play")
	key(KEY_ESCAPE)
	go("home")
	screen("title")
	await shot("recent")
	go("workshop")
	await shot("workshop")
	go("lanes")
	screen("builder")
	check(app.draft.page==6 and app.draft.guests.size()==14,"market and guests")
	await shot("fair")
	key(KEY_ESCAPE)
	go("discard")
	screen("title")
	go("workshop")
	go("courtyard")
	screen("builder")
	check(app.draft.page==4,"castle tools")
	await shot("castle")
	key(KEY_1)
	check(app.draft.page==0,"terrain page")
	key(KEY_5)
	check(app.draft.page==4,"fifth tab")
	key(KEY_ESCAPE)
	go("discard")
	screen("title")
	go("workshop")
	go("island")
	screen("builder")
	await shot("empty")
	if app.draft==null:
		app.get_tree().quit(1)
		return
	for x in range(-4,5,2):
		for z in range(-10,9,2):place(x,z,"stone")
	for k in ["lava","ice","mud","poison","spike"]:
		var n:int=["lava","ice","mud","poison","spike"].find(k)
		for z in [-2,0,2,4]:place((n-2)*2,z,k)
	place(0,-8,"arch")
	place(-8,-8,"maple")
	place(-8,-2,"fir")
	place(8,-8,"fir")
	place(8,-4,"chest")
	place(-8,4,"axe")
	place(0,6,"hammer")
	place(8,2,"guard")
	place(-2,6,"scout")
	key(KEY_Z,true)
	check(app.draft.enemies==1,"undo")
	key(KEY_Y,true)
	check(app.draft.enemies==2,"redo")
	app.draft.set_cursor(Vector2(4,6))
	app.editor.pad=true
	app.ports.last=-1
	await shot("build")
	key(KEY_F5)
	screen("plans")
	go("slot2")
	screen("builder")
	check(not app.vault.read("scene",2).is_empty(),"save blueprint")
	key(KEY_B)
	go("load_plan")
	screen("plans")
	await shot("plans")
	go("slot2")
	screen("builder")
	key(KEY_ENTER)
	screen("play")
	check(app.active_slot==2 and app.sim.foes.size()==2,"try build")
	await shot("playtest")
	key(KEY_ESCAPE)
	go("home")
	go("lobby")
	screen("lobby")
	key(KEY_SPACE)
	key(KEY_ENTER)
	pad(JOY_BUTTON_A,5)
	pad(JOY_BUTTON_A,6)
	check(app.lobby==[-1,-2,5,6],"distinct joins")
	go("cycle")
	check(app.coop_slot==-2,"lobby practice template")
	go("cycle")
	check(app.coop_slot==-3,"lobby courtyard template")
	await shot("lobby_castle")
	go("cycle")
	check(app.coop_slot==-4,"lobby market template")
	await shot("lobby_fair")
	app.lobby_change("cycle",-1)
	app.lobby_change("cycle",-1)
	app.lobby_change("cycle",-1)
	check(app.coop_slot==-1,"lobby restore adventure")
	await shot("lobby")
	pad(JOY_BUTTON_START,6)
	screen("play")
	check(app.field.views.size()==4,"4-player launch")
	await shot("quad")
	stick(5,JOY_AXIS_LEFT_X,.92)
	stick(6,JOY_AXIS_RIGHT_X,.79)
	stick(6,JOY_AXIS_TRIGGER_LEFT,.98)
	press(KEY_UP,true)
	step(14)
	check(app.sim.players[2].velocity.x>2. and app.sim.players[0].velocity.is_zero_approx(),"pad 1 isolated")
	check(app.sim.players[3].yaw>.2 and app.sim.players[3].guarding,"pad 2 look and guard")
	check(app.sim.players[1].velocity.y< -2.29,"second keyboard moves")
	press(KEY_UP,false)
	stick(5,JOY_AXIS_LEFT_X,0.)
	stick(6,JOY_AXIS_RIGHT_X,0.)
	stick(6,JOY_AXIS_TRIGGER_LEFT,0.)
	step(14)
	pad(JOY_BUTTON_BACK,5)
	check(app.seat==2 and app.screen=="inventory","device bag")
	pad(JOY_BUTTON_RIGHT_SHOULDER,5)
	check(app.seat==3,"next owner")
	pad(JOY_BUTTON_B,5)
	screen("play")
	app._on_pad(5,false)
	screen("unplug")
	await shot("unplug")
	app._on_pad(5,true)
	screen("play")
	app.sim.players[3].give("ward")
	key(KEY_ESCAPE)
	go("rebind")
	screen("lobby")
	go("remove")
	go("coop")
	check(app.sim.limit==3 and app.field.views.size()==3 and app.ports.layout==[-1,-2,5],"drop fourth seat")
	await shot("trio")
	key(KEY_ESCAPE)
	go("rebind")
	pad(JOY_BUTTON_A,6)
	go("coop")
	check(app.sim.limit==4 and app.sim.players[3].count("ward")==1,"returning seat restored")
	key(KEY_ESCAPE)
	go("home")
	go("load")
	go("slot1")
	check(app.sim.players[0].slots["护盾"]=="mirror" and app.sim.limit==1,"load mirror")
	key(KEY_ESCAPE)
	go("save")
	go("slot0")
	screen("confirm")
	await shot("confirm")
	key(KEY_ESCAPE)
	screen("slots")
	key(KEY_ESCAPE)
	key(KEY_ESCAPE)
	app.sim.victory=true
	app.sim.cleared_time=2.
	await app.get_tree().physics_frame
	await app.get_tree().physics_frame
	await shot("victory")
	screen("victory")
	go("explore")
	screen("play")
	app.closing=true
	await app.mix.shutdown()
	print("UI ",passed," checks passed, ",failed," failures")
	for item in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp+"/"+item)
	DirAccess.remove_absolute(tmp)
	app.get_tree().quit(1 if failed else 0)

