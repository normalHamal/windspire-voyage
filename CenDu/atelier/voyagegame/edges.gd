## Regression checks for saving, controller seats and edits spanning multiple sessions.
extends SceneTree
const App=preload("res://main.gd")
const J=App.Journey
const A=App.Atlas
const B=App.B
const V=App.Vault
const T=App.Trial
var app:=App.new()
var n:=0
var failures:=0
var tmp:=""
func check(value:bool,what:String):
	n+=1
	if not value:
		failures+=1
		printerr("FAIL ",what)
func _initialize():
	tmp=OS.get_cache_dir()+"/wind_edges_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())
	app.testing=true
	app.vault=V.new(tmp)
	root.add_child.call_deferred(app)
	run.call_deferred()
func pad(device:int,button:JoyButton):
	for state in [true,false]:
		var event:=InputEventJoypadButton.new()
		event.device=device
		event.button_index=button
		event.pressed=state
		root.push_input(event,true)
func motion(device:int,axis:JoyAxis,value:float):
	var event:=InputEventJoypadMotion.new()
	event.device=device
	event.axis=axis
	event.axis_value=value
	root.push_input(event,true)
func combat():
	var plan:=A.blank(true)
	T.piece(plan,"archer",0,6)
	var s:=J.new(1,plan)
	var p=s.players[0]
	var foe=s.foes[0]
	foe.aim=p.center()
	s._shoot(foe)
	for i in 13:s._flight(B.STEP)
	p.guard(true)
	for i in 11:s._flight(B.STEP)
	check(p.action=="parry" and p.hp==p.max_hp,"deflect arrow")
	for i in 10:s._flight(B.STEP)
	check(foe.hp<foe.max_hp and s.arrows.is_empty(),"returned arrow reaches shooter")
	p.invincible=0.
	p.cue("idle")
	p.hp=61
	check(s.consume(p,"apple"),"begin eating")
	s.strike(foe,p,5.,1,"cut")
	for i in 60:
		p.expire(B.STEP)
		s._action(p,B.STEP)
	check(p.count("apple")==4 and p.hp==56.,"interruption before commit")
	p.guard_cool=0.
	p.guard(false)
	p.slots["护盾"]="mirror"
	p.slots["腕具"]="ward"
	s.strike(foe,p,26.,2,"chop")
	check(p.force==1 and p.action=="block" and p.hp==56.,"ward and mirror stack")
func companions():
	var plan:=A.blank(true)
	T.piece(plan,"chest",0,10,0,"heart")
	var s:=J.new(2,plan)
	var a=s.players[0]
	var b=s.players[1]
	s._damage(b,b.hp,"test")
	check(not b.alive(),"fallen companion")
	check(s.use_chest(a,s.land.boxes[0]),"shared heart chest")
	check(b.hp==0 and b.max_hp==108 and a.hp==108,"shared heart keeps companion down")
	s=J.new(2,{},s.serialize())
	a=s.players[0]
	b=s.players[1]
	check(not b.alive() and b.max_hp==108,"fallen seat restored as fallen")
	b.elapsed=1.
	b.pos=a.pos+Vector3.RIGHT*.9
	s.interact(a)
	check(b.alive() and b.action=="rise" and b.hp<b.max_hp,"nearby ally rescue")
	b.hp=40.
	b.poisoned=8.
	b.toxins=100.
	a.cue("sun",.988)
	a.elapsed=.55
	s._action(a,B.STEP)
	check(b.poisoned==0. and b.toxins==0. and b.hp==65. and b.has("wind"),"nearby blessing")
	check(not s.use_chest(a,s.land.boxes[0]),"reload cannot duplicate special heart")
func edits():
	var design:=A.blank()
	T.piece(design,"stone",4,22)
	design.parts[0].h=1.5
	var land:=A.new(design)
	check(is_equal_approx(land.landmarks.start.pos.y,1.5),"raised ground supports chest")
	var d:=App.Draft.new(A.blank(true),Vector2.ZERO)
	d.pick(5)
	d.paint()
	d.page=3
	d.tool=d.tab().find("spawn")
	check(not d.paint(),"spawn on poison denied")
	d.set_cursor(Vector2(2,0))
	check(d.paint(),"safe spawn accepted")
	d.page=0
	d.tool=d.tab().find("lava")
	check(not d.paint(),"no lava under live spawn")
	app.command("new")
	var s=app.sim
	check(s.use_chest(s.players[0],s.land.landmarks.start),"open story chest")
	s._damage(s.all.s0,s.all.s0.hp,"test",s.players[0])
	app.command("builder")
	d=app.draft
	var stage=app.field.stage
	var spike_visual=stage.fixed_spikes.multimesh
	var before:int=spike_visual.visible_instance_count
	d.set_cursor(Vector2(-8,-40))
	check(d.paint(),"overlay on spike floor")
	app.editor.sync()
	check(spike_visual.visible_instance_count<before,"underlying spikes hidden")
	d.undo()
	app.editor.sync()
	check(spike_visual.visible_instance_count==before,"undo restores underlying spikes")
	d.undo(true)
	app.editor.sync()
	app.command("apply")
	check(app.screen=="play" and app.sim.land.material(Vector2(-8,-40))=="grass","covered spikes harmless after apply")
	check(app.sim.opened.has("start") and app.sim.fallen.has("s0"),"progress retained through editing")
	app.command("builder")
	d=app.draft
	d.set_cursor(Vector2(0,24))
	d.paint()
	app.command("discard")
	check(app.screen=="confirm" and app.menu.selected()=="back","discard requires deliberate confirmation")
	app.command("yes")
	check(app.screen=="play" and app.sim.land.plans.parts.size()==1,"discard leaves live scene intact")
	app.command("home")
	app.command("continue")
	check(app.sim.opened.has("start") and app.sim.fallen.has("s0") and app.sim.land.plans.parts.size()==1,"fresh read of edited world")
	app.command("home")
func slots():
	for i in V.COUNT:
		var s:=J.new()
		s.players[0].hp=71.+i
		check(app.vault.write("slot",i,s.serialize()),"fill slot "+str(i))
	app.command("new")
	check(app.screen=="slots","all slots full prompts selection")
	app.command("slot2")
	check(app.screen=="confirm" and app.menu.selected()=="back","overwrite prompt defaults to cancel")
	app.back()
	check(app.vault.read("slot",2).heroes[0].hp==73.,"cancel keeps save")
	app.command("slot2")
	app.command("yes")
	check(app.screen=="play" and app.active_slot==2 and app.sim.players[0].hp==96.,"confirmed replacement")
	check(app.vault.read("slot",1).heroes[0].hp==72. and app.vault.read("slot",3).heroes[0].hp==74.,"neighbour slots independent")
	app.command("home")
func controllers():
	app.command("lobby")
	for i in 4:pad(i,JOY_BUTTON_A)
	check(app.lobby==[0,1,2,3],"four gamepads through viewport")
	if app.lobby.size()!=4:return
	app.coop_slot=1
	pad(0,JOY_BUTTON_START)
	check(app.screen=="play" and app.sim.limit==4 and app.field.views.size()==4,"four-way resume")
	motion(0,JOY_AXIS_LEFT_Y,-1.)
	motion(1,JOY_AXIS_TRIGGER_LEFT,1.)
	pad(2,JOY_BUTTON_X)
	motion(3,JOY_AXIS_TRIGGER_RIGHT,1.)
	app._physics_process(B.STEP)
	var p=app.sim.players
	check(p[0].velocity.y<0. and p[0].action=="idle","pad 1 walking")
	check(p[1].guarding and p[1].velocity.is_zero_approx(),"pad 2 guarding")
	check(not p[2].grounded and p[2].vy>0.,"pad 3 jumping")
	check(p[3].action=="attack" and p[3].move=="tide","pad 4 trigger attack")
	app._on_pad(2,false)
	check(app.screen=="unplug","pause on loss")
	app.command("rebind")
	pad(7,JOY_BUTTON_A)
	pad(7,JOY_BUTTON_START)
	check(app.screen=="play" and app.ports.layout==[0,1,3,7],"different replacement pad ID")
	for seat in p:seat.give("heart",14)
	if not OS.get_cmdline_user_args().is_empty() and DisplayServer.get_name()!="headless":
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0]+"/ui_hearts.png")
func run():
	await process_frame
	combat()
	companions()
	edits()
	slots()
	await controllers()
	app.closing=true
	app.mix.finish()
	# Many worlds are constructed in one frame. Its large time delta can
	# expire a scene timer instantly, before the audio thread drains.
	var until:=Time.get_ticks_msec()+310
	while Time.get_ticks_msec()<until:await process_frame
	for f in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp+"/"+f)
	DirAccess.remove_absolute(tmp)
	print("Edge suite ",n," checks / ",failures," failures")
	quit(1 if failures>0 else 0)
