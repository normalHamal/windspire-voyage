extends "res://ui/ink.gd"
const Verge=preload("res://fair/verge.gd")
const Pavilion=preload("res://invest_hall/atrium.gd")
const Street=preload("res://fair/pieces.gd")
const Draft=preload("res://core/draft.gd")
const Story=preload("res://core/chronicle.gd")
const Field=preload("res://world/playfield.gd")
const Puppet=preload("res://world/puppet.gd")
var app
var draft:Draft
var view:Dictionary
var camera:Camera3D
var actor_nodes:Dictionary={}
var phantoms:Node3D
var ghost:Node3D
var last_key:=""
var factor:=1.
var w:=1600.
var h:=900.
var hot:=""
var targets:Dictionary={}
var t:=0.
var revision:=-1
var mouse:=Vector2.ZERO
var stick_cursor:=Vector2.ZERO
var pad:=false
var keyboard_cursor:=false
var pressed:=0
var grab:=false
var offset:=Vector2.ZERO
var logical:=Vector2(1600.,900.)
var palette:Array=[]
var disabled:=false
var last_item:=""
var cursor_before:Vector2
var suppress:=false
var frame_at:=0
func setup(main,data:Draft,field:Field):
	app=main
	draft=data
	field.editing=true
	field.fx.hide()
	field.stage.playing=false
	field._views_clear()
	view=field._view(0,false)
	field.resize()
	camera=view.cam
	# The blueprint camera sits 70 m above the work. A private environment
	# keeps the pieces clear of valley fog at every zoom level.
	var workspace:=Environment.new()
	workspace.background_mode=Environment.BG_COLOR
	workspace.background_color=Color("173a41")
	workspace.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	workspace.ambient_light_color=Color("dae6f1")
	workspace.ambient_light_energy=.763
	workspace.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=workspace
	camera.projection=Camera3D.PROJECTION_ORTHOGONAL
	camera.near=.07
	camera.far=155.
	camera.cull_mask=1
	for id in field.bodies:
		if id.begins_with("b:") or id.begins_with("p"):field.bodies[id].hide()
	for n in field.sky.get_children():
		if n is Node3D and n!=field.sky.sun:n.hide()
	phantoms=field.art.group(field.act,"BlueprintPreview")
	mouse_filter=MOUSE_FILTER_IGNORE
	relayout()
	pad=app.ports.last>=0
	chase()
	stick_cursor=project(B.v3(draft.cursor,draft.preview_y()))
	mouse=stick_cursor
	sync()
func relayout():
	size=get_viewport().get_visible_rect().size
	factor=minf(size.x/1600.,size.y/900.)
	scale=Vector2.ONE*factor
	w=size.x/factor
	h=size.y/factor
	size=Vector2(w,h)
	logical=size
func leave():
	if not is_instance_valid(app.field):return
	for n in app.field.sky.get_children():
		if n is Node3D:n.show()
	actor_nodes.clear()
	if is_instance_valid(phantoms):phantoms.queue_free()
func sync():
	if revision==draft.revision:return
	revision=draft.revision
	app.field.stage.sync_mods(draft.plan)
	var seen:={}
	for q in draft.plan.parts:
		if not B.FOES.has(q.k) and q.type!="guest":continue
		seen[q.id]=true
		var p:=Vector2(q.x,q.z)
		var pos:=B.v3(p,draft.board_y(p))
		if not actor_nodes.has(q.id):
			var f=F.new()
			if q.type=="guest":f.setup_villager(Story.guest(q,pos))
			else:f.setup_enemy({"k":q.k,"id":q.id,"pos":pos,"angle":PI-q.rot*PI*.5},1)
			var n:=Puppet.new()
			phantoms.add_child(n)
			n.build(app.field.art,f)
			if f.villager:
				n.reduced(true)
				if is_instance_valid(n.distant):n.distant.visibility_range_end=0.
				n.shade.hide()
			actor_nodes[q.id]=n
		actor_nodes[q.id].actor.pos=pos
		if q.type=="guest":actor_nodes[q.id].position=pos
	for id in actor_nodes.keys():
		if not seen.has(id):
			actor_nodes[id].queue_free()
			actor_nodes.erase(id)
func project(pos:Vector3)->Vector2:
	return camera.unproject_position(pos)*logical/Vector2(view.vp.size)
func unproject(point:Vector2,level:float)->Vector3:
	var scaled:=point/logical*Vector2(view.vp.size)
	var pos:=camera.project_ray_origin(scaled)
	var ray:=camera.project_ray_normal(scaled)
	return pos+ray*((level-pos.y)/ray.y)
func grid_under(point:Vector2)->Vector2:
	var h0:=0.
	var p:=Vector2.ZERO
	for i in 4:
		p=B.flat(unproject(point,h0))
		var hh:=draft.y_at(Atlas.snap(p))
		if hh==Atlas.VOID:hh=0.
		if absf(h0-hh)<.056:break
		h0=hh
	return p
func _rail_button(index:int)->Rect2:
	return Rect2(w-81.,h-299.+58.*index,52.,48.)
func _rail()->Rect2:
	return _rail_button(0).merge(_rail_button(2)).grow(7.)
func can_point(pos:Vector2)->bool:
	# Exclude the floating controls from erase and continuous paint strokes
	# even while the button hit list is being rebuilt for a new frame.
	return pos.x>358. and pos.y>82. and pos.y<h-92. and not _rail().has_point(pos)
func chase():
	camera.size=draft.size
	var p:=B.v3(draft.focus,0.)
	p.x-=draft.size*173./h
	camera.position=p+Vector3(0,66.,26.)
	camera.look_at(p,Vector3.UP)
func sync_ghost():
	var k:=draft.key()
	var height:=draft.preview_y()
	var token:=k+draft.trim() if draft.is_hall() else k
	if last_key!=token:
		if is_instance_valid(ghost):ghost.queue_free()
		ghost=null
		last_key=token
		if draft.page>0 and k!="spawn":
			if draft.is_hall():
				var house:=Pavilion.new()
				phantoms.add_child(house)
				house.setup(draft.trim())
				house.builder(true)
				house.cutaway(true)
				ghost=house
			elif k in Verge.KIND:
				ghost=Verge.preview(app.field.stage.woods.grove,k)
				phantoms.add_child(ghost)
			elif draft.is_stall():
				ghost=Street.object(k)
				ghost.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				phantoms.add_child(ghost)
			elif draft.is_guest():
				ghost=app.field.art.group(phantoms,"VisitorPreview")
				ghost.scale=Vector3.ONE*float(Story.CAST[k].h)/1.859
				var guest=Puppet.Byways.place(ghost,k)
				if guest:
					guest.visibility_range_end=0.
					guest.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			else:ghost=app.field.art.model(phantoms,k,Vector3.ZERO,B.scale_of(k),0.,null,false)
			for child in ghost.find_children("*","MeshInstance3D",true,false):
				if child is MeshInstance3D:child.material_override=app.field.art.solid(Color(.494,1.,.838,.32),false)
	if is_instance_valid(ghost):
		if draft.page!=0:height+=B.Hall.RISE if draft.is_hall() else B.Hall.deck_height(draft.halls,draft.cursor)
		ghost.position=B.v3(draft.cursor,height+(5.13 if draft.page==2 else .072))
		ghost.rotation.y=draft.angle*PI*.5
		ghost.visible=draft.allowed(draft.cursor)=="" and pressed==0 and (pad or can_point(mouse))
		if draft.is_stall() and ghost.visible:
			var here:Dictionary=draft.cells.get(Atlas.cell(draft.cursor),{})
			ghost.visible=not here.has("object")
func paint(erase:=false):
	if draft.paint(erase):
		app.mix.ui("erase" if erase else "place")
		sync()
	elif draft.life>0.:app.mix.ui("fail")
func hot_at(v:Vector2)->String:
	for id in targets:
		if targets[id].has_point(v):return id
	return ""
func perform(id:String):
	draft.finish()
	pressed=0
	if id=="":return
	app.mix.ui("tick")
	if id.begins_with("page"):
		draft.page=int(id.trim_prefix("page"))
		draft.tool=0
	elif id.begins_with("tool"):draft.tool=int(id.trim_prefix("tool"))
	else:
		match id:
			"turn":draft.turn()
			"undo":draft.undo()
			"redo":draft.undo(true)
			"zoom_in":draft.zoom(-3.)
			"zoom_out":draft.zoom(3.)
			"size":
				if draft.is_guest():
					if draft.guests.has(draft.key()):
						var visitor:Dictionary=draft.guests[draft.key()]
						draft.set_cursor(Vector2(visitor.x,visitor.z))
						draft.angle=int(visitor.rot)
						draft.snap_focus()
						chase()
						stick_cursor=project(B.v3(draft.cursor,draft.preview_y()))
					else:draft.say("先在安全的地表放置这名访客")
				else:draft.brush_size()
			"low":draft.extra(-1)
			"raise":draft.extra(1)
			"save":app.command("save_plan")
			"play":app.command("apply")
			"menu":app.switch("build_pause")
			"guide":app.command("guide")
			"home":draft.focus=draft.spawn_point()
	sync()
func handle(e:InputEvent):
	if e is InputEventMouse:
		keyboard_cursor=false
		pad=false
		mouse=e.position/factor
		hot=hot_at(mouse)
		if e is InputEventMouseMotion:
			if grab:draft.pan(-e.relative/factor*draft.size/h*Vector2(1.,1.074))
			if can_point(mouse):
				draft.set_cursor(grid_under(mouse))
				if pressed!=0 and not grab:paint(pressed==2)
		elif e is InputEventMouseButton:
			if e.button_index==MOUSE_BUTTON_MIDDLE:grab=e.pressed
			if e.pressed:
				if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN,MOUSE_BUTTON_WHEEL_UP]:
					var dir:=1 if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1
					if mouse.x<358.:draft.pick(dir)
					else:draft.zoom(dir*2.4)
				elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
					if hot!="" and e.button_index==MOUSE_BUTTON_LEFT:
						perform(hot)
						return
					if can_point(mouse):
						draft.set_cursor(grid_under(mouse))
						pressed=e.button_index
						draft.begin()
						paint(pressed==2)
			elif e.button_index in [MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT]:
				draft.finish()
				pressed=0
	elif e is InputEventKey and e.pressed:
		pad=keyboard_cursor
		var code:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
		if e.echo and code not in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN]:return
		if code>=KEY_1 and code<KEY_1+B.TOOLS.size():perform("page"+str(code-KEY_1))
		match code:
			KEY_ESCAPE,KEY_B:perform("menu")
			KEY_F1:perform("guide")
			KEY_F5:perform("save")
			KEY_ENTER:perform("play")
			KEY_Q:draft.pick(-1)
			KEY_E:draft.pick(1)
			KEY_R:perform("turn")
			KEY_F:perform("size")
			KEY_Z:
				if e.ctrl_pressed or e.meta_pressed:perform("redo" if e.shift_pressed else "undo")
			KEY_Y:
				if e.ctrl_pressed or e.meta_pressed:perform("redo")
			KEY_S:
				if e.ctrl_pressed or e.meta_pressed:perform("save")
			KEY_BRACKETLEFT:perform("low")
			KEY_BRACKETRIGHT:perform("raise")
			KEY_HOME:perform("home")
			KEY_TAB:draft.category(1)
			KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN:
				var delta:Vector2={KEY_LEFT:Vector2.LEFT,KEY_RIGHT:Vector2.RIGHT,KEY_UP:Vector2.UP,KEY_DOWN:Vector2.DOWN}[code]
				draft.set_cursor(draft.cursor+delta*2.)
				draft.focus=draft.cursor
				stick_cursor=Vector2(w*.5+173.,h*.5)
				keyboard_cursor=true
				pad=true
			KEY_SPACE:paint()
			KEY_BACKSPACE,KEY_DELETE:paint(true)
	elif e is InputEventJoypadButton and e.pressed:
		keyboard_cursor=false
		if not pad:
			pad=true
			stick_cursor=Vector2(w*.5+173.,h*.5)
		match e.button_index:
			JOY_BUTTON_A:paint()
			JOY_BUTTON_X:paint(true)
			JOY_BUTTON_B,JOY_BUTTON_START:perform("menu")
			JOY_BUTTON_Y:perform("turn")
			JOY_BUTTON_DPAD_UP:perform("raise")
			JOY_BUTTON_DPAD_DOWN:perform("low")
			JOY_BUTTON_DPAD_LEFT:draft.pick(-1)
			JOY_BUTTON_DPAD_RIGHT:draft.pick(1)
			JOY_BUTTON_LEFT_SHOULDER:draft.category(-1)
			JOY_BUTTON_RIGHT_SHOULDER:draft.category(1)
			JOY_BUTTON_BACK:perform("undo")
			JOY_BUTTON_LEFT_STICK:perform("size")
			JOY_BUTTON_RIGHT_STICK:perform("home")
	elif e is InputEventJoypadMotion and absf(e.axis_value)>.38 and (not pad or keyboard_cursor):
		keyboard_cursor=false
		pad=true
		stick_cursor=Vector2(w*.5+173.,h*.5)
func tick(dt:float):
	t+=dt
	draft.life=maxf(0.,draft.life-dt)
	var dev:int=app.ports.last if pad and not keyboard_cursor else Ports.KB
	var moving:Vector2=app.ports.move(dev)
	if moving.length()>.01:draft.pan(moving*dt*draft.size*.716)
	if pad and dev>=0:
		var look:Vector2=app.ports.stick(dev,JOY_AXIS_RIGHT_X)
		stick_cursor=(stick_cursor+look*dt*557.).clamp(Vector2(398.,122.),Vector2(w-54.,h-147.))
		var controls:=_rail().grow(11.)
		if controls.has_point(stick_cursor):stick_cursor.x=controls.position.x-1.
		var dz:float=app.ports.axis(dev,JOY_AXIS_TRIGGER_LEFT)-app.ports.axis(dev,JOY_AXIS_TRIGGER_RIGHT)
		if absf(dz)>.02:draft.zoom(dz*dt*22.)
	chase()
	if pad and dev>=0:draft.set_cursor(grid_under(stick_cursor))
	elif not pad and can_point(mouse):
		draft.set_cursor(grid_under(mouse))
		if pressed!=0 and not grab:paint(pressed==2)
	sync()
	sync_ghost()
	app.field.stage.tick(t,dt)
	for f in actor_nodes.values():
		if not f.actor.villager:f.tick(dt,t)
	queue_redraw()

func _draw():
	if draft==null or not is_instance_valid(camera):return
	targets.clear()
	var c:=draft.cursor
	var y:=draft.preview_y()+.098
	var tiles:=mini(24,ceili(draft.size*.721))
	var center:=Atlas.snap(draft.focus)
	var plane:=maxf(0.,draft.y_at(center))+.082
	var span:=tiles*2.
	for i in range(-tiles,tiles+1):
		var x:=center.x+i*2.+1.
		var z:=center.y+i*2.+1.
		var grid:=Color(.85,1.,.973,.22 if i%5==0 else .118)
		draw_line(project(Vector3(x,plane,center.y-span)),project(Vector3(x,plane,center.y+span)),grid,1.,true)
		draw_line(project(Vector3(center.x-span,plane,z)),project(Vector3(center.x+span,plane,z)),grid,1.,true)
	if pad or can_point(mouse):
		var r:=1.+draft.radius*2. if draft.page==0 else (3.89 if draft.is_hall() else 1.)
		var pts:=PackedVector2Array()
		for v in [Vector2(-r,-r),Vector2(-r,r),Vector2(r,r),Vector2(r,-r)]:pts.append(project(B.v3(c+v,y)))
		var good:=draft.allowed(c)==""
		var col:=MINT if good else ROSE
		draw_colored_polygon(pts,a(col,.234))
		pts.append(pts[0])
		draw_polyline(pts,col,2.8,true)
		var point:=project(B.v3(c,y))
		var orientation:=B.v3(Vector2(sin(draft.angle*PI*.5),cos(draft.angle*PI*.5)))
		if draft.is_hall():orientation=B.v3(B.Hall.axis(draft.angle*PI*.5))
		var tip:=project(B.v3(c,y)+orientation*r*.83)
		draw_line(point,tip,col,2.,true)
		diamond(tip.x,tip.y,5.,col)
		if draft.is_hall() and good:
			var gate:=project(B.v3(c,y)+orientation*4.58)
			band(gate.x-32.,gate.y-14.,64.,28.,a(INK,.921))
			txt("入口",gate.x,gate.y,16,LIGHT,0.)
		if draft.life<=0. and not good:
			var reason:=draft.allowed(c)
			var width:=clampf(text_width(reason,17)+46.,248.,w-512.)
			var x:=clampf(point.x,376.+width*.5,w-103.-width*.5)
			var yy:=clampf(point.y+(59. if point.y<h-178. else -51.),112.,h-118.)
			band(x-width*.5,yy-20.,width,40.,a(INK,.918))
			txt(reason,x,yy,17,ROSE,0.,false,width-26.)
	var start:=draft.spawn_point()
	var pt:=project(B.v3(start,maxf(0.,draft.y_at(start))+.164))
	diamond(pt.x,pt.y,19.,a(INK,.79))
	glyph("camp",pt.x,pt.y,14.,MINT)
	for d in draft.plan.parts:
		if B.FOES.has(d.k):
			var xy:=Vector2(d.x,d.z)
			var p:=project(B.v3(xy,draft.y_at(xy)+B.FOES[d.k][2]))
			diamond(p.x,p.y,6.,ROSE)
		elif d.type=="guest":
			var xy:=Vector2(d.x,d.z)
			var p:=project(B.v3(xy,draft.y_at(xy)+2.3))
			var accent:=Color(Story.AREAS[Story.homeland(d.k)].tint)
			var chosen:bool=draft.is_guest() and draft.key()==d.k
			var radius:=19. if chosen else (11. if draft.size>41. or not draft.is_guest() else 15.)
			p.y-=radius+4.
			disk(p.x,p.y,radius,INK)
			circle(p.x,p.y,radius,accent,2.1 if chosen else 1.2)
			if radius>11.:
				icon("face_"+d.k,p.x,p.y,radius*1.66,1.,false)
			else:diamond(p.x,p.y,4.,accent)
			diamond(p.x,p.y+radius+3.,3.,accent)
	# Tool palette.
	rect(0.,0.,354.,h,a(BG,.958))
	line(354.,0.,354.,h,a(GOLD,.66),1.62)
	rect(354.,0.,w-354.,82.,a(BG,.91))
	glyph("build",47.,40.,18.,LIGHT)
	spaced("造境工坊",82.,41.,28,3.2,PAPER,false)
	txt("%d / %d 件" % [draft.plan.parts.size(),Draft.MAX_PIECES],389.,41.,18,MUTED)
	if draft.is_guest() or draft.is_stall():txt("访客  %d / 14"%draft.guests.size(),554.,41.,18,MINT)
	else:txt("守卫  %d / %d" % [draft.enemies,Draft.MAX_ENEMIES],554.,41.,18,MUTED)
	for i in B.TOOLS.size():
		var x:=9.+48.*i
		var id:="page"+str(i)
		var r:=Rect2(x,96.,48.,52.)
		targets[id]=r
		if i==draft.page:
			rect(x,96.,48.,52.,a(GOLD,.143))
			line(x,147.,x+48.,147.,GOLD,2.31)
		txt(B.TOOLS[i][0],x+24.,122.,18,LIGHT if i==draft.page or hot==id else MUTED,0.)
	var choices:=draft.tab()
	for i in choices.size():
		var id:="tool"+str(i)
		var key:String=choices[i]
		if draft.is_guest():
			_guest_card(key,id,i)
			continue
		if draft.is_stall():
			_market_card(key,id,i)
			continue
		var x:=18.+107.*(i%3)
		var yy:=174.+104.*int(i/3)
		var r:=Rect2(x,yy,97.,94.)
		targets[id]=r
		var on:=i==draft.tool
		boxcut(r,a(GOLD,.191 if on else (.134 if hot==id else .046)),6.,LIGHT if on else a(MUTED,.216),2. if on else 1.)
		if B.FLOORS.has(key) or key=="bridge":
			var c0:=Color(B.FLOORS["wood" if key=="bridge" else key][1])
			var xx:=x+48.
			diamond(xx,yy+36.,31.,c0.darkened(.34),.517)
			diamond(xx,yy+29.,31.,c0,.517)
			if key=="spike":
				for k in 3:poly([xx-16+k*11,yy+28,xx-11+k*11,yy+11,xx-6+k*11,yy+28],PAPER)
			elif key in ["bridge","stone","wood"]:
				for k in 3:line(xx-23.+k*7,yy+25.-k*3.5,xx+6.+k*7,yy+40.-k*3.5,a(INK,.48),1.8)
			else:diamond(xx-7.,yy+27.,7.,a(WHITE,.457),.5)
		elif key==B.Hall.KEY:_hall_icon(x+48.,yy+33.,Color(Story.AREAS[draft.trim()].tint))
		elif key=="spawn":crest(x+48.,yy+34.,31.,MINT,PAPER)
		elif key in Verge.KIND:icon("garden_"+key,x+48.,yy+33.,67.)
		else:icon(key,x+48.,yy+33.,56.)
		txt(B.label(key),x+48.,yy+76.,16,LIGHT if on else PAPER,0.)
	line(24.,617.,325.,617.,a(GOLD,.387))
	txt(draft.label(),26.,653.,24,LIGHT)
	txt(draft.selection(),26.,698.,17,PAPER)
	if draft.is_guest():
		_button("turn",Rect2(23.,732.,137.,43.),"旋转朝向")
		_button("size",Rect2(172.,732.,157.,43.),"定位访客")
	elif draft.page==0:
		_button("low",Rect2(23.,732.,67.,43.),"降低")
		_button("raise",Rect2(102.,732.,67.,43.),"升高")
		if draft.key()=="bridge":
			_button("turn",Rect2(181.,732.,65.,43.),"旋转")
			_button("size",Rect2(259.,732.,70.,43.),"笔刷")
		else:_button("size",Rect2(181.,732.,148.,43.),"切换笔刷")
	elif draft.is_hall():
		_button("low",Rect2(23.,732.,95.,43.),"上种纹饰")
		_button("raise",Rect2(128.,732.,95.,43.),"下种纹饰")
		_button("turn",Rect2(233.,732.,96.,43.),"转入口")
	elif draft.key()=="chest":
		_button("low",Rect2(23.,732.,95.,43.),"上一种")
		_button("raise",Rect2(128.,732.,95.,43.),"下一种")
		_button("turn",Rect2(233.,732.,96.,43.),"旋转")
	else:_button("turn",Rect2(23.,732.,306.,43.),"旋转朝向")
	txt("X  %d     Z  %d" % [c.x,c.y],26.,h-79.,17,MUTED)
	txt("所在格    "+draft.info(c),26.,h-41.,18,PAPER)
	_button("undo",Rect2(w-816.,18.,85.,47.),"撤销")
	_button("redo",Rect2(w-720.,18.,85.,47.),"重做")
	_button("guide",Rect2(w-615.,18.,92.,47.),"手册")
	_button("save",Rect2(w-503.,18.,136.,47.),"保存蓝图")
	_button("play",Rect2(w-346.,18.,174.,47.),"应用并试玩",true)
	_button("menu",Rect2(w-149.,18.,121.,47.),"菜单")
	_button("zoom_in",_rail_button(0),"＋")
	_button("zoom_out",_rail_button(1),"－")
	_button("home",_rail_button(2),"归位")
	rect(354.,h-92.,w-354.,92.,a(BG,.924))
	# Arrow-key editing and the controller share a virtual cursor, but the
	# shortcuts belong to different devices. List only actions for this tool.
	var joystick:bool=pad and not keyboard_cursor and app.ports.last>=0
	var text:="A 放置    X 移除    LB / RB 分类    十字键左右选物" if joystick else "左键放置    右键移除    1 至 7 分类    Q / E 选物"
	if pad and not joystick:text="方向键选格    空格放置    退格移除    Q / E 选物"
	if draft.page!=0 or draft.key()=="bridge":text+="    Y 旋转" if joystick else "    R 旋转"
	if draft.is_guest():
		text+=("    LS 定位" if joystick else "    F 定位")+"     ·     再次放置可移动访客，闲谈不影响剧情"
	else:
		if draft.page==0:text+="    十字键上下调高低    LS 笔刷" if joystick else "    [ ] 调高低    F 笔刷"
		elif draft.is_hall():text+="    十字键上下换纹饰" if joystick else "    [ ] 换纹饰"
		elif draft.key()=="chest":text+="    十字键上下换宝物" if joystick else "    [ ] 换宝物"
		else:text+="    左摇杆平移    右摇杆选格" if joystick else "    WASD 平移    滚轮缩放"
		text+="    Menu 菜单" if joystick else "    F5 保存蓝图"
	txt(text,(w+354.)*.5,h-47.,19,PAPER,0.,false,w-442.)
	if draft.life>0.:
		band((w+354.)*.5-231.,h-171.,462.,49.,a(INK,.93))
		txt(draft.message,(w+354.)*.5,h-146.,20,LIGHT,0.,false,424.)
func _hall_icon(x:float,y:float,tint:Color):
	for s in [-1.,1.]:
		line(x+18.*s,y-5.,x+18.*s,y+18.,GOLD,3.3)
		line(x+9.*s,y+5.,x+9.*s,y+18.,PAPER,2.4)
		path([x,y-22.,x+12.*s,y-13.,x+26.*s,y-9.,x+30.*s,y-12.],LIGHT,2.5)
		line(x+24.*s,y-7.,x+24.*s,y+4.,GOLD)
		diamond(x+24.*s,y+4.,4.,tint)
	boxcut(Rect2(x-19.,y-6.,38.,9.),a(tint,.845),2.1)
	diamond(x,y-2.,6.,INK)
	diamond(x,y-2.,3.,LIGHT)
	line(x-24.,y+19.,x+24.,y+19.,PAPER,2.67)
	line(x-12.,y+24.,x+12.,y+24.,GOLD,1.7)
func _market_card(key:String,id:String,i:int):
	var x:=14.+166.*(i%2)
	var y:=166.+111.*int(i/2)
	var selected:=i==draft.tool
	var region:String=B.Market.REGION[key]
	var accent:=GOLD if region.is_empty() else Color(Story.AREAS[region].tint)
	var caption:String="七地通用" if region.is_empty() else Story.AREAS[region].place
	var shape:=Rect2(x,y,159.,101.)
	targets[id]=shape
	boxcut(shape,a(accent,.176 if selected else (.127 if hot==id else .04)),6.,LIGHT if selected else a(accent,.34),2. if selected else 1.)
	icon(key,x+39.,y+49.,95.)
	txt(B.label(key),x+78.,y+36.,17,LIGHT if selected else PAPER,-1.,false,77.)
	txt(caption,x+78.,y+63.,15,accent)
	if selected:diamond(x+148.,y+89.,4.,LIGHT)
func _guest_card(key:String,id:String,i:int):
	var x:=14.+166.*(i%2)
	var y:=166.+64.*int(i/2)
	var captured:=draft.guests.has(key)
	var on:=i==draft.tool
	var area:Dictionary=Story.AREAS[Story.homeland(key)]
	var accent:=Color(area.tint)
	var shape:=Rect2(x,y,159.,57.)
	targets[id]=shape
	boxcut(shape,a(accent,.176 if on else (.127 if hot==id else .045)),6.,LIGHT if on else a(accent,.34),2. if on else 1.)
	icon("face_"+key,x+29.,y+28.,52.,1.,false)
	txt(Story.CAST[key].name,x+62.,y+18.,18,LIGHT if on else PAPER)
	txt(area.place,x+62.,y+40.,14,accent)
	if captured:glyph("check",x+142.,y+18.,7.,MINT)

func _button(id:String,r:Rect2,caption:String,accent:=false):
	targets[id]=r
	var c:=LIGHT if hot==id or accent else PAPER
	boxcut(r,a(Color("294342") if hot!=id and not accent else Color("86673d"),.886),5.,a(c,.734))
	txt(caption,r.get_center().x,r.get_center().y,18,c,0.)

