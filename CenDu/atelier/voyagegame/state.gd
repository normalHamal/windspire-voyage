extends SceneTree
const V=preload("res://core/vault.gd")
const B=preload("res://core/book.gd")
const P=preload("res://core/ports.gd")
const Draft=preload("res://core/draft.gd")
const J=preload("res://core/journey.gd")
const Sound=preload("res://core/mixer.gd")
const Atlas=J.Atlas
var failures:=0
var n:=0
var root_path=OS.get_cache_dir()+"/wind_test_"+str(OS.get_process_id())+"/"
var v=V.new(root_path)
func ok(b:bool,why:String):
	n+=1
	if not b:
		failures+=1
		printerr("FAIL ",why)
func _initialize():
	check_all.call_deferred()
func check_all():
	var d:=Draft.new(Atlas.blank(true),Vector2.ZERO)
	d.pick(5)
	ok(d.key()=="poison","palette")
	d.paint()
	d.category(1)
	d.pick(d.tab().find("chest"))
	d.extra(1)
	d.set_cursor(Vector2(4,1))
	d.paint()
	d.category(1)
	d.set_cursor(Vector2(-4,2))
	d.paint()
	d.category(1)
	for i in 5:
		d.set_cursor(Vector2(4*i-8,-8))
		d.paint()
		d.pick(1)
	ok(d.enemies==5,"all enemies")
	d.set_cursor(Vector2(0,4))
	d.angle=2
	d.paint()
	d.paint(true)
	ok(d.plan.parts.size()==8,"erase")
	d.undo()
	ok(d.plan.parts.size()==9,"undo")
	d.undo(true)
	d.undo()
	var sim=J.new(2,d.plan)
	ok(sim.land.spawn==Vector3(0,0,4),"spawn assignment")
	ok(sim.land.material(Vector2.ZERO)=="poison","surface assignment")
	ok(sim.land.boxes[0].prize=="reed" and sim.land.hazards[0].k=="axe","custom traps, treasure")
	sim.use_chest(sim.players[0],sim.land.boxes[0])
	var plot={"plan":d.plan,"when":Time.get_unix_time_from_system()}
	ok(v.write("scene",0,plot),"scene write")
	var restored=v.read("scene",0)
	ok(restored.plan.parts.size()==9,"scene read")
	var w=J.new(3,restored.plan)
	ok(w.foes.size()==5 and w.land.hazards.size()==1,"instantiate")
	ok(v.write("slot",0,sim.serialize()),"slot 1")
	var original=J.new(4)
	original.players[0].hp=59.
	ok(v.write("slot",1,original.serialize()),"slot 2")
	ok(v.read("slot",0).heroes.size()==2 and v.read("slot",1).heroes.size()==4,"independent")
	var a=J.new(4,{},v.read("slot",0))
	ok(a.opened.size()==1 and a.players[3].count("reed")==1,"loot shared on later join")
	original.players[0].hp=77.
	ok(v.write("slot",1,original.serialize()),"second write")
	var f=FileAccess.open(v.path("slot",1),FileAccess.WRITE)
	f.store_string("bad data simulated")
	f.close()
	ok(v.read("slot",1).heroes[0].hp==59. and not v.issue.is_empty(),"recover corrupt data")
	ok(v.write("settings",0,V.DEFAULTS),"settings")
	# Voyage defaults to Balanced and must restore every explicitly selected level.
	ok(v.settings().quality==1,"read balanced default")
	for chosen in [2,0,1]:
		var ui=V.DEFAULTS.duplicate()
		ui.quality=chosen
		ok(v.write("settings",0,ui),"write quality "+str(chosen))
		ok(v.settings().quality==chosen,"read quality "+str(chosen))
	ok(v.info("slot").size()==V.COUNT and v.info("scene")[0].foes==5,"summary")
	var controller=P.new()
	controller.setup([18,37,P.KB,P.KEYS],V.DEFAULTS)
	var e:=InputEventJoypadMotion.new()
	e.device=37
	e.axis=JOY_AXIS_LEFT_X
	e.axis_value=1.
	controller.feed(e)
	var evt:=InputEventJoypadButton.new()
	evt.device=18
	evt.pressed=true
	evt.button_index=JOY_BUTTON_A
	controller.feed(evt)
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_W
	key.pressed=true
	controller.feed(key)
	key.physical_keycode=KEY_UP
	controller.feed(key)
	var frames=controller.frames(B.STEP)
	ok(frames[1].walk==Vector2.RIGHT and frames[0].walk==Vector2.ZERO,"isolated analog movement")
	ok("interact" in frames[0].tap and frames[1].tap.is_empty(),"isolated buttons")
	ok(frames[2].walk==Vector2.UP and frames[3].walk==Vector2.UP,"both keyboards")
	ok(controller.frames(B.STEP)[0].tap.is_empty(),"consume edges")
	e.axis=JOY_AXIS_TRIGGER_LEFT
	controller.feed(e)
	frames=controller.frames(B.STEP)
	ok("guard" in frames[1].hold and "guard" not in frames[0].hold,"triggers")
	controller.reset()
	ok(controller.frames(B.STEP)[1].hold.is_empty(),"unplug")
	var mix=Sound.new()
	root.add_child(mix)
	mix.setup(V.DEFAULTS)
	for k in Sound.SIMPLE:mix.ui(k)
	for k in Sound.SCORES:ok(mix.stream(k).get_length()>55.,"soundtrack "+k)
	for k in B.FLOORS:
		if k!="void":
			for i in ["1","2"]:ok(mix.stream(k+i).get_length()>.15,"footstep "+k+i)
	await create_timer(.16).timeout
	mix.finish()
	await create_timer(.27).timeout
	for file in DirAccess.get_files_at(root_path):DirAccess.remove_absolute(root_path+file)
	DirAccess.remove_absolute(root_path)
	print("State suite  ",n," checks / ",failures," failures")
	quit(1 if failures>0 else 0)

