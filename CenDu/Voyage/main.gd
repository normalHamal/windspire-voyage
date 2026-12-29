## Windspire | the shell owns screens and persistence. The expedition runs at a
## fixed rate and is suspended whenever a shared menu is open.
extends Node
const B=preload("res://core/book.gd")
const Atlas=preload("res://core/atlas.gd")
const Journey=preload("res://core/journey.gd")
const Trial=preload("res://core/trial.gd")
const Lanes=preload("res://fair/lanes.gd")
const Guesthouse=preload("res://core/guesthouse.gd")
const Draft=preload("res://core/draft.gd")
const Ports=preload("res://core/ports.gd")
const Vault=preload("res://core/vault.gd")
const Mixer=preload("res://core/mixer.gd")
const Budget=preload("res://world/rig_budget.gd")
const Field=preload("res://world/playfield.gd")
const Menu=preload("res://ui/menu.gd")
const Editor=preload("res://ui/editor.gd")
var prologue:Control
var aftermath:Control
var impress:Control
var ceremony:Control
var letter_page:=0
var letter_focus:=0
var folio:Control
var photo:Control
var checking
var testing:=false
var vault:=Vault.new()
var opts:Dictionary
var sim:Journey
var mix:=Mixer.new()
var field:=Field.new()
var menu:=Menu.new()
var ports:=Ports.new()
var draft:Draft
var editor:Editor
var screen:=""
var seat:=0
var active_slot:=-1
var intent:=""
var trail:Array=[]
var confirm:Dictionary={}
var lobby:Array=[]
var coop_slot:=-1
var reassign:=false
var shown_victory:=false
var changed_plan:=false
var chosen_plan:=-1
var new_layout:Array=[]
var new_plan:Dictionary={}
var closing:=false
var ready_now:=false
var needs_save:=false
var disconnected:Dictionary={}
var before_plug:=""
var jump_guard:=0.
var game_dt:=0.

func _ready():
	if "--voyage-profile" in OS.get_cmdline_user_args() and not testing:
		set_process(false)
		set_physics_process(false)
		set_process_input(false)
		add_child(field)
		add_child(mix)
		menu.free()
		var probe:=preload("res://core/measure.gd").new()
		add_child(probe)
		probe.start.call_deferred(field,mix,ports)
		return
	if "--windspire-check" in OS.get_cmdline_user_args() and not testing:
		checking=preload("res://core/self_check.gd").new()
		checking.install(self,OS.get_cache_dir()+"/Windspire-review" if "--images" in OS.get_cmdline_user_args() else "")
		checking.start.call_deferred()
	get_tree().auto_accept_quit=false
	get_window().min_size=Vector2i(800,450)
	opts=vault.settings()
	Budget.style=opts.hair
	ports.setup([Ports.KB],opts)
	add_child(mix)
	mix.setup(opts)
	add_child(field)
	field.setup(opts,ports,mix)
	field.title()
	add_child(menu)
	menu.setup(self)
	get_viewport().size_changed.connect(_resize)
	Input.joy_connection_changed.connect(_on_pad)
	ready_now=true
	_fullscreen()
	switch("title")
	if "--cen-du" in OS.get_cmdline_user_args() and not testing and checking==null:
		# The portrait launcher is a session-only fitting. It never changes
		# the selected save or writes a different hairstyle on startup.
		Budget.style=0
		open_menu("folio")
		folio.portrait()
	print("Windspire | ",DisplayServer.get_name()," | pads ",Input.get_connected_joypads()," | ",OS.get_user_data_dir())

func _notification(what:int):
	if not ready_now or closing:return
	if what==NOTIFICATION_WM_CLOSE_REQUEST or what==NOTIFICATION_WM_GO_BACK_REQUEST:
		if what==NOTIFICATION_WM_GO_BACK_REQUEST:back()
		else:_close()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT and not testing:
		ports.reset()
		if screen=="photo" and is_instance_valid(photo):photo.cancel()
		if screen=="folio" and is_instance_valid(folio):folio.cancel()
		if screen=="prologue" and is_instance_valid(prologue):prologue.cancel()
		if screen=="aftermath" and is_instance_valid(aftermath):aftermath.cancel()
		if screen=="impress" and is_instance_valid(impress):impress.cancel()
		if is_instance_valid(ceremony):ceremony.cancel()
		if screen=="play":switch("pause")
		elif screen=="builder":switch("build_pause")
func _close():
	if closing:return
	closing=true
	if needs_save:vault.write("settings",0,opts)
	if sim!=null and active_slot>=0:_save(active_slot)
	if draft!=null and draft.changed:
		draft.finish()
		vault.write("scene",Vault.PLANS,{"plan":draft.plan,"when":Time.get_unix_time_from_system()})
	if not testing:Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	await mix.shutdown()
	get_tree().quit()

func _resize():
	if not ready_now:return
	field.resize()
	menu.reflow()
	if is_instance_valid(folio):folio.reshape()
	if is_instance_valid(prologue):prologue.reshape()
	if is_instance_valid(impress):
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		impress.reshape()
	if is_instance_valid(aftermath):
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		aftermath.reshape()
	if is_instance_valid(photo):
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		photo.reshape()
	if is_instance_valid(editor):editor.relayout()
	if is_instance_valid(ceremony):
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		ceremony.reshape()
func _fullscreen():
	if testing:return
	get_window().mode=Window.MODE_FULLSCREEN if opts.fullscreen else Window.MODE_WINDOWED

func _process(dt:float):
	if closing:return
	if is_instance_valid(ceremony):
		ceremony.tick(minf(dt,.09))
		mix.track(minf(dt,.09),"impress",sim)
		return
	if screen=="prologue" and is_instance_valid(prologue):
		var quiet:bool=prologue.paused
		prologue.tick(minf(dt,.09))
		mix.track(minf(dt,.09),"pause" if quiet else "title",null)
		return
	if screen=="aftermath" and is_instance_valid(aftermath):
		var quiet:bool=aftermath.paused
		aftermath.tick(minf(dt,.09))
		mix.track(minf(dt,.09),"pause" if quiet else "aftermath",sim)
		return
	if screen=="impress" and is_instance_valid(impress):
		impress.tick(minf(dt,.085))
		mix.track(minf(dt,.09),"impress",sim)
		return
	if screen=="photo" and is_instance_valid(photo):
		photo.tick(minf(.063,dt))
		mix.track(minf(dt,.09),"pause",sim)
		return
	if screen=="folio" and is_instance_valid(folio):
		folio.tick(minf(.063,dt))
		mix.track(minf(dt,.09),"title",null)
		return
	field.draw_frame(minf(dt,.09),game_dt)
	game_dt=0.
	menu.tick(dt)
	if screen=="builder":editor.tick(minf(dt,.08))
	elif screen!="play":menu.navigate(ports.repeat_nav())
	mix.track(minf(dt,.09),screen,sim)
	jump_guard=maxf(0.,jump_guard-dt)
func _physics_process(dt:float):
	if closing or screen!="play" or sim==null:return
	var before:=sim.local_time
	sim.advance(dt,ports.frames(dt))
	game_dt+=sim.local_time-before
	if sim.pending_save and active_slot>=0:
		_save(active_slot)
	if sim.story.pending:
		sim.story.pending=false
		seat=sim.story.seat
		switch("talk")
		return
	if sim.victory and not shown_victory and sim.cleared_time>=1.84:
		shown_victory=true
		switch("victory")
func _input(e:InputEvent):
	if not ready_now or closing:return
	var dev:=ports.feed(e)
	if e is InputEventKey and e.pressed and not e.echo and e.keycode==KEY_F11:
		adjust(Menu.setting("fullscreen"),1)
		_flush_opts()
		return
	if is_instance_valid(ceremony):
		ceremony.handle(e)
		return
	if screen=="prologue":
		if is_instance_valid(prologue):prologue.handle(e)
		return
	if screen=="impress":
		if is_instance_valid(impress):impress.handle(e)
		return
	if screen=="aftermath":
		if is_instance_valid(aftermath):aftermath.handle(e)
		return
	if screen=="photo":
		if is_instance_valid(photo):photo.handle(e)
		return
	if screen in ["play","pause"] and e is InputEventKey and e.pressed and not e.echo and (e.keycode==KEY_F3 or e.physical_keycode==KEY_F3):
		command("photo")
		return
	if screen=="folio":
		if is_instance_valid(folio):folio.handle(e)
		return
	if screen=="play":
		if e is InputEventKey and e.echo:return
		if not (e is InputEventKey or e is InputEventJoypadButton) or not e.pressed:return
		var i:=ports.slot(dev)
		var code:Key=KEY_NONE
		if e is InputEventKey:code=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
		if i<0 and dev==Ports.KB and code in [KEY_ESCAPE,KEY_F5,KEY_F9,KEY_F1,KEY_F2,KEY_B,KEY_M]:i=0
		if i<0:return
		var key:String=Ports.PAD.get(e.button_index,"") if e is InputEventJoypadButton else (Ports.SECOND.get(code,"") if dev==Ports.KEYS else Ports.KEYMAP.get(code,""))
		if key in ["pause","build","bag","map","guide","book","save","slots"]:
			seat=i
			mix.ui("page")
			match key:
				"pause":switch("pause")
				"build":command("builder")
				"bag":open_menu("inventory")
				"book":command("book")
				"map","guide":open_menu(key)
				"save":_save(active_slot,true)
				"slots":command("load")
		return
	if screen=="builder":
		editor.handle(e)
		return
	if screen=="map" and menu.chart_input(e):return
	if e is InputEventMouseMotion:
		if jump_guard<=0.:menu.hover(e.position)
		return
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:menu.click(e.position)
			MOUSE_BUTTON_RIGHT:back()
			MOUSE_BUTTON_WHEEL_DOWN:menu.navigate("down")
			MOUSE_BUTTON_WHEEL_UP:menu.navigate("up")
		return
	if e is InputEventKey and e.pressed and not e.echo:
		var key:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
		if screen=="book" and key==KEY_R:
			menu.activate("impress")
			return
		if screen=="talk" and key in [KEY_E,KEY_COMMA]:
			menu.activate(menu.selected())
			return
		if (screen=="book" and key==KEY_F2) or (screen=="inventory" and key in [KEY_I,KEY_APOSTROPHE]) or (screen=="map" and key==KEY_M) or (screen=="guide" and key==KEY_F1):
			back()
			return
	if screen=="lobby" and _lobby_event(e,dev):return
	menu.navigate(ports.nav(e))

func switch(next:String,prefer:=""):
	if is_instance_valid(ceremony):close_ceremony()
	if sim!=null and screen in ["talk","ending","letter"] and next=="play":sim.story.finish(sim)
	if screen=="builder" and draft!=null:
		draft.finish()
		if is_instance_valid(editor):
			editor.pressed=0
			editor.grab=false
	if screen in ["settings","folio"]:_flush_opts()
	if screen=="prologue" and is_instance_valid(prologue):
		prologue.depart()
		prologue=null
	var from_desk:=screen=="impress"
	if from_desk and is_instance_valid(impress):
		impress.depart()
		impress=null
	if screen=="aftermath" and is_instance_valid(aftermath):
		aftermath.depart()
		aftermath=null
	if screen=="photo" and is_instance_valid(photo):
		photo.depart()
		photo=null
	if screen=="folio" and is_instance_valid(folio):
		folio.depart()
		folio=null
	if next in ["play","title","builder","pause","build_pause","victory"]:trail.clear()
	screen=next
	if sim!=null:seat=clampi(seat,0,sim.limit-1)
	else:seat=0
	if is_instance_valid(editor):editor.visible=next=="builder"
	if next=="play" and sim!=null:sim.help=opts.hints
	menu.msg_time=0.
	menu.prepare(next,prefer)
	field.set_screen(next)
	if from_desk and next=="book":menu.page=letter_page
	if next=="impress":
		menu.visible=false
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		impress=preload("res://desk/desk.gd").new()
		add_child(impress)
		impress.setup(self,letter_focus)
	if next=="prologue":
		menu.visible=false
		prologue=preload("res://prologue/prologue.gd").new()
		add_child(prologue)
		prologue.setup(self)
	if next=="aftermath":
		menu.visible=false
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		aftermath=preload("res://ui/aftermath.gd").new()
		add_child(aftermath)
		aftermath.setup(self)
	if next=="photo":
		menu.visible=false
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		photo=preload("res://photo/shutter.gd").new()
		add_child(photo)
		photo.setup(self)
	if next=="folio":
		menu.visible=false
		for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		folio=preload("res://folio/folio.gd").new()
		add_child(folio)
		folio.setup(self)
	ports.reset()
	jump_guard=.12
	if not testing:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if next=="play" else Input.MOUSE_MODE_VISIBLE
	if next=="play" and not disconnected.is_empty():_unplug()
func open_menu(next:String,prefer:=""):
	if next==screen:return
	trail.append([screen,menu.selected()])
	switch(next,prefer)
func pop_menu():
	if trail.is_empty():
		switch("play" if sim!=null else "title")
		return
	var row:Array=trail.pop_back()
	switch(row[0],row[1])
func back():
	mix.ui("page")
	if is_instance_valid(ceremony):
		close_ceremony()
		return
	match screen:
		"title":command("quit")
		"play":switch("pause")
		"pause","victory","talk","ending":switch("play")
		"letter":switch("talk")
		"builder":switch("build_pause")
		"build_pause":switch("builder")
		"unplug":command("rebind")
		"confirm":
			confirm.clear()
			pop_menu()
		_:pop_menu()
func ask(title:String,body:String,yes:String,call:Callable,safe:=true):
	confirm={"title":title,"text":body,"yes":yes,"action":call,"safe":safe}
	open_menu("confirm")
func accept():
	var call:Callable=confirm.action
	confirm.clear()
	pop_menu()
	if call.is_valid():call.call()
func error(t:String):
	mix.ui("fail")
	if screen=="play" and sim!=null:sim.players[seat].tip(t)
	elif screen=="builder" and draft!=null:draft.say(t)
	else:menu.notify(t,true)
func adjust(row:Array,dir:int):
	var k:String=row[0]
	var value=opts[k]
	if typeof(value)==TYPE_BOOL:opts[k]=not value
	elif typeof(value)==TYPE_INT:opts[k]=wrapi(value+dir,int(row[2]),int(row[3])+1)
	else:opts[k]=clampf(value+dir*row[4],row[2],row[3])
	needs_save=true
	_configure(k)
	mix.ui("tick")
func _configure(k:=""):
	mix.configure(opts)
	if k in ["","fullscreen"]:_fullscreen()
	if k in ["","hair"]:Budget.style=opts.hair
	if k in ["","split","quality","hair","fov","distance","shoulder","shake","bob","hud","hints"]:_resize()
	if sim!=null:sim.help=opts.hints
func _flush_opts():
	if not needs_save:return
	needs_save=not vault.write("settings",0,opts)
	if needs_save:error(vault.issue)
func cycle_owner(step:int):
	if sim==null or sim.limit==1:return
	seat=posmod(seat+step,sim.limit)
	menu.prepare("map" if screen=="map" else "inventory",menu.selected())
	mix.ui("page")
func _use_item(k:String):
	var p=sim.players[seat]
	if sim.equip(p,k):
		switch("play")
	else:menu.notify(p.note,true)
func _warp(id:String):
	var reason:=sim.warp(sim.players[seat],id)
	if reason!="":error(reason)
	else:switch("play")

func _save(slot:int,report:=false)->bool:
	if sim==null or slot<0:return false
	sim.pending_save=false
	if not vault.write("slot",slot,sim.serialize()):
		error(vault.issue)
		return false
	active_slot=slot
	sim.since_save=0.
	if report:
		mix.ui("gear")
		if screen=="play":sim.players[seat].tip("旅程 %02d 已保存" % (slot+1))
		else:menu.notify("旅程 %02d 已保存" % (slot+1))
	return true
func _title():
	if sim!=null and not _save(active_slot):return
	_drop_editor()
	active_slot=-1
	sim=null
	disconnected.clear()
	reassign=false
	ports.setup([Ports.KB],opts)
	field.title()
	switch("title")
func _single()->Array:
	return [ports.last if ports.last>=0 else Ports.KB]
func _start(s:Journey,layout:Array,slot:int):
	_drop_editor()
	sim=s
	seat=0
	active_slot=slot
	reassign=false
	disconnected.clear()
	ports.setup(layout,opts)
	sim.help=opts.hints
	shown_victory=sim.victory
	field.start(s)
	game_dt=0.
	switch("play")
func _load(slot:int,layout:Array):
	var saved:=vault.read("slot",slot)
	if saved.is_empty():
		error("此处还没有旅程" if vault.issue=="" else vault.issue)
		return
	var note:=vault.issue
	if sim!=null and slot!=active_slot and not _save(active_slot):return
	_start(Journey.new(layout.size(),{},saved),layout,slot)
	sim.players[0].tip(note if note!="" else "继续旅程   %02d" % (slot+1))
func _begin(layout:Array,plan:Dictionary={}):
	if sim!=null and not _save(active_slot):return
	new_layout=layout.duplicate()
	new_plan=plan.duplicate(true)
	intent="new"
	var states:=vault.info("slot")
	for i in states.size():
		if states[i].empty and states[i].issue=="":
			_new_slot(i)
			return
	open_menu("slots")
	menu.notify("存档位已满，请选择要覆盖的旅程")
func _new_slot(i:int):
	var s:=Journey.new(new_layout.size(),new_plan)
	if not vault.write("slot",i,s.serialize()):
		error(vault.issue)
		return
	_start(s,new_layout,i)
	if sim.land.custom:sim.players[0].tip("造境浮岛  ·  自由探索",3.2)
func _pick_slot(i:int):
	var writing:=intent in ["new","save","save_plan"]
	var bad:bool=menu.state[i].issue!=""
	if not writing and menu.state[i].empty:
		if intent=="load" and not bad and sim==null and screen=="slots":
			new_plan={}
			new_layout=_single()
			_new_slot(i)
			return
		error(menu.state[i].issue if bad else "这是一个空白位置")
		return
	var confirm_overwrite:bool=writing and (not menu.state[i].empty or bad)
	if confirm_overwrite and (intent!="save" or i!=active_slot):
		var kind:="蓝图" if screen=="plans" else "旅程"
		ask("覆盖%s %02d" % [kind,i+1],"这个位置原有的记录会被替换。","确定覆盖",_take_slot.bind(i))
		return
	if intent=="load" and i==active_slot:
		ask("重新读取当前旅程","上次保存后的进度将丢失。","重新读取",_take_slot.bind(i))
		return
	if intent=="load_plan" and draft!=null and draft.changed:
		ask("读取蓝图","当前未保存的蓝图修改会丢失。","读取",_take_slot.bind(i))
		return
	_take_slot(i)
func _take_slot(i:int):
	match intent:
		"new":_new_slot(i)
		"load":_load(i,ports.layout if sim!=null else _single())
		"save":
			if _save(i):
				pop_menu()
				if screen=="play":sim.players[seat].tip("旅程 %02d 已保存" % (i+1))
				else:menu.notify("旅程 %02d 已保存" % (i+1))
		"save_plan":
			if vault.write("scene",i,{"plan":draft.plan,"when":Time.get_unix_time_from_system()}):
				draft.changed=false
				chosen_plan=i
				pop_menu()
				draft.say("已保存蓝图 %02d" % (i+1))
				menu.notify("已保存蓝图 %02d" % (i+1))
				mix.ui("gear")
			else:error(vault.issue)
		"load_plan":
			var data:=vault.read("scene",i)
			if data.is_empty():
				error(vault.issue)
				return
			_edit(data.plan,true,i)
func _drop_editor():
	if is_instance_valid(editor):
		editor.leave()
		editor.hide()
		editor.queue_free()
	editor=null
	draft=null
	chosen_plan=-1
func _edit(plan:Dictionary,standalone:bool,id:=-1):
	_drop_editor()
	changed_plan=standalone
	chosen_plan=id
	var preview=Journey.new(1,plan) if standalone else sim
	if standalone:field.start(preview)
	draft=Draft.new(plan,B.flat(preview.land.spawn) if standalone else preview.players[seat].xy())
	if standalone and preview.land.custom:draft.focus=Vector2.ZERO
	editor=Editor.new()
	add_child(editor)
	editor.setup(self,draft,field)
	switch("builder")
	if id==Vault.PLANS:
		draft.changed=true
		draft.say("已找回上次关闭时的场景草稿，请另存蓝图")
func _discard():
	_drop_editor()
	if sim==null:
		field.title()
		switch("title","workshop")
	else:
		field.start(sim)
		switch("play")
func _apply():
	draft.finish()
	if changed_plan:
		_begin(ports.layout if sim!=null else _single(),draft.plan)
		return
	var save:=sim.serialize()
	var plan:Dictionary=draft.plan.duplicate(true)
	save.plan=plan
	var here:=Atlas.new(plan)
	for bag in [save.foes,save.opened,save.lamps,save.fallen]:
		for id in bag.keys():
			if not str(id).begins_with("b:"):continue
			if not here.landmarks.has(id):bag.erase(id)
	for i in save.heroes.size():
		var h:Dictionary=save.heroes[i]
		var xy:=B.flat(B.unserial(h.pos))
		if not (here.spawn.is_equal_approx(sim.land.spawn) and is_equal_approx(here.spawn_angle,sim.land.spawn_angle)) or (here.material(xy) in ["lava","spike","void"] and sim.land.material(xy)!=here.material(xy)):
			h.pos=B.serial(here.safe_spawn(here.spawn,Journey.SPAWNS[i]))
			h.safe=h.pos
			h.checkpoint=""
			h.yaw=here.spawn_angle
			h.body_yaw=h.yaw
			h.pitch=-.12
		elif h.checkpoint!="" and not save.lamps.has(h.checkpoint):h.checkpoint=""
	var updated:=Journey.new(sim.limit,{},save)
	if not vault.write("slot",active_slot,updated.serialize()):
		error(vault.issue)
		return
	_start(updated,ports.layout,active_slot)
	sim.players[0].tip("场景已应用并保存")

func _join(dev:int):
	if lobby.has(dev) or dev==Ports.NONE:return
	if lobby.size()>=4:
		error("队伍已满")
		return
	lobby.append(dev)
	mix.ui("gear")
func _lobby_event(e:InputEvent,dev:int)->bool:
	if e is InputEventJoypadButton and e.pressed:
		if e.button_index==JOY_BUTTON_A and not lobby.has(dev):
			_join(dev)
			return true
		if e.button_index==JOY_BUTTON_B and lobby.has(dev):
			lobby.erase(dev)
			mix.ui("page")
			return true
	if e is InputEventKey and e.pressed and not e.echo:
		var k:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
		if k==KEY_F:
			menu.activate("coop")
			return true
		if k in [KEY_ENTER,KEY_SPACE] and not lobby.has(dev):
			ports.last=dev
			_join(dev)
			return true
	return false
func _lobby(again:=false):
	reassign=again
	coop_slot=-1
	lobby.clear()
	if again:
		for i in ports.layout.size():
			var d:=ports.device_for(i)
			if not disconnected.has(d) and (testing or d<0 or d in Input.get_connected_joypads()):lobby.append(d)
	else:
		menu.list_journeys(vault.info("slot"),vault.info("scene"))
		if ports.last>=0:lobby.append(ports.last)
	open_menu("lobby")
func _seat(i:int):
	if i<lobby.size():
		lobby.remove_at(i)
		return
	var pool:=[Ports.KB]
	pool.append_array(Input.get_connected_joypads())
	pool.append(Ports.KEYS)
	for dev in pool:
		if not lobby.has(dev):
			_join(dev)
			return
	error("请连接手柄，按 A 加入")
func lobby_change(id:String,dir:int):
	if id=="split":
		adjust(Menu.setting("split"),dir)
		_flush_opts()
	elif id=="cycle" and not reassign:
		var choices:=menu.journeys.keys()
		coop_slot=choices[posmod(choices.find(coop_slot)+dir,choices.size())]
		mix.ui("tick")
func _coop():
	if lobby.is_empty() or (lobby.size()<2 and not reassign):
		error("先让每位旅人按键加入队伍")
		return
	if reassign:
		if lobby.size()==sim.limit:
			disconnected.clear()
			reassign=false
			ports.setup(lobby,opts)
			switch("play")
		else:
			_start(Journey.new(lobby.size(),{},sim.serialize()),lobby,active_slot)
		sim.players[0].tip("队伍已调整  ·  %d 位旅人" % sim.limit)
		sim.save_point()
	elif coop_slot==-2:_begin(lobby,Trial.make())
	elif coop_slot==-3:_begin(lobby,Trial.courtyard())
	elif coop_slot==-4:_begin(lobby,Lanes.make())
	elif coop_slot==-5:_begin(lobby,Guesthouse.make())
	elif coop_slot>=Vault.COUNT:
		var scene:=vault.read("scene",coop_slot-Vault.COUNT)
		if scene.is_empty():error("没有找到这份蓝图")
		else:_begin(lobby,scene.plan)
	elif coop_slot<0:_begin(lobby)
	else:_load(coop_slot,lobby)
func _unplug():
	if screen=="unplug":return
	before_plug=screen
	open_menu("unplug")
func _on_pad(device:int,connected:bool):
	if not connected and is_instance_valid(ceremony):ceremony.cancel()
	if not connected and screen=="aftermath" and is_instance_valid(aftermath):aftermath.cancel()
	if not connected and screen=="impress" and is_instance_valid(impress):impress.cancel()
	if not connected and screen=="photo" and is_instance_valid(photo):photo.cancel()
	if not connected and screen=="folio" and is_instance_valid(folio):folio.cancel()
	if not ready_now or closing:return
	if not connected and screen=="lobby":lobby.erase(device)
	if sim==null:return
	if not connected:
		if sim.limit==1 and ports.auto_device!=device:return
		if sim.limit>1 and not ports.layout.has(device):return
		disconnected[device]=true
		ports.reset()
		if screen=="play":_unplug()
	elif disconnected.has(device):
		disconnected.erase(device)
		if disconnected.is_empty() and screen=="unplug":pop_menu()


func open_ceremony(region:String):
	if ceremony!=null or sim==null or sim.land.custom:return
	if screen not in ["impress","talk"] or not sim.story.seals.has(region):return
	if screen=="talk":
		if sim.story.visit!="" or sim.story.speaking!=Journey.Chronicle.AREAS[region].folk[0]:return
		menu.bust.render_target_update_mode=SubViewport.UPDATE_DISABLED
		menu.hide()
	else:
		if not is_instance_valid(impress) or impress.phase not in ["tray","study"]:return
		impress.cancel()
		impress.view.render_target_update_mode=SubViewport.UPDATE_DISABLED
		impress.hide()
	for d in field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
	ports.reset()
	ceremony=preload("res://invest/memory.gd").new()
	add_child(ceremony)
	ceremony.setup(self,region)
func close_ceremony():
	if not is_instance_valid(ceremony):return
	ceremony.depart()
	ceremony=null
	if screen=="impress" and is_instance_valid(impress):
		impress.show()
		impress.reshape()
	elif screen=="talk":
		menu.show()
		menu.bust.render_target_update_mode=SubViewport.UPDATE_ALWAYS
		field.set_screen(screen)
		menu.queue_redraw()
	ports.reset()
func command(id:String):
	if is_instance_valid(ceremony):return
	if screen=="talk" and sim.story.visit!="":
		if id=="bye":
			switch("play")
		elif id in ["guest_home","guest_again","guest_day"]:
			sim.story.subject=id
			menu.prepare("talk",{"guest_day":"guest_home","guest_home":"guest_again","guest_again":"bye"}[id])
		return
	if id.begins_with("region/") and screen=="book":
		var r:=id.trim_prefix("region/")
		var marker:=sim.story.waypoint(sim,r)
		_track(marker,r)
		return
	if id.begins_with("pin/") and screen=="book":
		_track(id.trim_prefix("pin/"))
		return
	if id.begins_with("slot") and id.length()==5:
		_pick_slot(int(id.substr(4)))
		return
	if id.begins_with("port:"):
		_warp(id.substr(5))
		return
	if id.begins_with("seat:"):
		_seat(int(id.substr(5)))
		return
	if screen=="inventory" and B.ITEMS.has(id):
		menu.select_id(id)
		_use_item(id)
		return
	match id:
		"photo":
			if sim!=null and screen in ["play","pause"]:
				if screen=="play" and game_dt>0.:
					field.draw_frame(0.,game_dt)
					game_dt=.0
				open_menu("photo")
		"prologue":
			if screen=="title" and sim==null:open_menu("prologue")
		"folio":
			if screen=="title":open_menu("folio")
		"quit":ask("退出游戏","旅程会在风里等你。","退出",_close)
		"yes":accept()
		"continue":_load(menu.last_slot,_single())
		"home":_title()
		"new":_begin(_single())
		"impress":
			if screen=="book" and sim!=null and not sim.land.custom:
				if sim.story.seals.is_empty():
					menu.notify("收下第一枚印信，就能在这里开匣回信。")
					return
				letter_page=menu.page
				letter_focus=menu.focus
				open_menu("impress")
		"book","read_mail":
			if sim!=null and not sim.land.custom:
				open_menu("book","region/"+Journey.Chronicle.realm(sim.players[seat].region))
				if id=="read_mail":menu.page=1
			else:error("风土志在群岛冒险中开放")
		"ceremony":
			if screen=="talk" and sim.story.speaking!="":open_ceremony(Journey.Chronicle.homeland(sim.story.speaking))
		"story","task","present","learn":
			if screen=="talk":
				_dialogue(id)
			elif id=="story":_edit(Atlas.blank(false),true)
		"choice":switch("letter")
		"recall":switch("ending")
		"aftermath":
			if screen=="ending" and sim!=null and sim.story.ending in ["moor","voices"]:
				open_menu("aftermath")
		"moor","voices":
			if sim.story.decide(sim,id):
				field.sky.concord(id)
				if active_slot>=0:_save(active_slot)
				switch("ending")
		"resume","explore","bye":switch("play")
		"inventory","map","settings","workshop":open_menu(id)
		"guide":open_menu("guide","guide3" if draft!=null else "")
		"load","save":
			intent=id
			open_menu("slots")
		"switch_slot_mode":
			if intent=="new":return
			intent="save" if intent=="load" else "load"
			menu.prepare("slots",menu.selected())
		"owner":cycle_owner(1)
		"assign":
			var k:=menu.selected()
			if k in B.QUICK and sim.players[seat].count(k)>0:
				sim.players[seat].quick=k
				mix.ui("gear")
				menu.notify("快捷补给  ·  "+B.label(k))
			else:error("选择背包里可用的补给")
		"use_item":_use_item(menu.selected())
		"lobby":_lobby()
		"rebind":_lobby(true)
		"coop":_coop()
		"cycle","split":lobby_change(id,1)
		"remove":
			if not lobby.is_empty():lobby.pop_back()
		"builder":
			if sim!=null:_edit(sim.land.plans,false)
		"editor":switch("builder")
		"island":_edit(Atlas.blank(true),true)
		"retreat":
			_edit(Guesthouse.make(),true)
			draft.focus=Vector2(0.,-1.)
			draft.page=4
			draft.tool=B.KEEP.find(B.Hall.KEY)
			draft.size=42.
			editor.chase()
			draft.say("七潮别院  ·  点选厅心可换纹饰与朝向")
		"lanes":
			_edit(Lanes.make(),true)
			draft.focus=Vector2(0.,-2.)
			draft.page=6
			draft.tool=0
			draft.size=42.
			editor.chase()
			draft.say("七匠集  ·  八座摊铺与十四位访客，可逐件调整")
		"courtyard":
			_edit(Trial.courtyard(),true)
			draft.focus=Vector2.ZERO
			draft.page=4
			draft.tool=B.KEEP.find("gatehouse")
			draft.size=43.
			editor.chase()
		"trial":
			_edit(Trial.make(),true)
			draft.focus=Vector2(0,-1.)
			draft.size=45.
			editor.chase()
			draft.say("五种地表  ·  穿过机关桥，挑战霜誓骑士")
		"apply":_apply()
		"discard":
			if draft.changed:ask("放弃修改","未保存的蓝图修改会丢失。","放弃修改",_discard)
			else:_discard()
		"save_plan","load_plan","blueprints":
			if draft!=null:draft.finish()
			intent="load_plan" if id=="blueprints" else id
			open_menu("plans","slot"+str(chosen_plan) if chosen_plan>=0 else "")
		"recover":_edit(vault.read("scene",Vault.PLANS).plan,true,Vault.PLANS)
		"defaults":
			for k in Vault.DEFAULTS:opts[k]=Vault.DEFAULTS[k]
			needs_save=true
			_configure()
			menu.notify("已恢复默认设置")


func _track(marker:String,region:=""):
	if sim==null or not sim.story.pin(sim,marker,region):return
	sim.players[seat].tip("已取消追踪" if sim.story.tracked=="" else "已在罗盘上标出目的地",2.4)
	switch("play")
func _dialogue(id:String):
	var notes=sim.story
	var k:String=notes.speaking
	if k=="":return
	notes.last_receipt=""
	match id:
		"learn":
			if notes.learn(sim,k):notes.subject="offer"
		"present":
			if notes.give(sim,k):notes.subject="offer"
		"task","story":notes.subject=id
	if sim.pending_save and active_slot>=0:_save(active_slot)
	menu.prepare("talk","bye" if id in ["present","learn"] else "story")
