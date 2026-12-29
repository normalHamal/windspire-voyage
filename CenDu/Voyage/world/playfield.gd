## One World3D, one independent camera, third-person rig and HUD for each player.
extends Node
const B=preload("res://core/book.gd")
const Art=preload("res://world/brush.gd")
const Alpine=preload("res://world/range.gd")
const Vista=preload("res://world/vista.gd")
const Garden=preload("res://world/garden.gd")
const Airlight=preload("res://world/airlight.gd")
const Rig=preload("res://world/third_person.gd")
const Budget=preload("res://world/rig_budget.gd")
const Puppet=preload("res://world/puppet.gd")
const J=preload("res://core/journey.gd")
const HUD=preload("res://ui/hud.gd")
const Fx=preload("res://world/fx.gd")
const Chart=preload("res://ui/chart.gd")
const Ports=preload("res://core/ports.gd")
const Sound=preload("res://core/mixer.gd")
const Lens=preload("res://shaders/lens.gdshader")
var people:Dictionary={}
var invited:Array=[]
var nearby_invited:Dictionary={}
var next_roster:=-1.
var art:=Art.new()
var sky:=Alpine.new()
var visa:Vista
var stage:Garden
var game:J
var chart:Chart
var fx:Fx
var devices:Ports
var bodies:Dictionary={}
var views:Array=[]
var views_root:Control
var backing:ColorRect
var mix:Sound
var options:Dictionary={}
var running:=false
var editing:=false
var size:=Vector2(1600,900)
var t:=0.
var screen:=""
var slow:=false
var paused:=false
var recording:=false
var build_preview=null
var focus:int=0
var act:Node3D
var sep:=false
func setup(settings:Dictionary,input:Ports,audio:Sound):
	options=settings
	devices=input
	mix=audio
	add_child(sky)
	sky.build(art,int(options.quality))
	backing=ColorRect.new()
	backing.color=Color("0c252c")
	backing.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(backing)
	views_root=Control.new()
	views_root.mouse_filter=Control.MOUSE_FILTER_IGNORE
	add_child(views_root)
func _views_clear():
	for d in views:
		d.tex.texture=null
		d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
		d.vp.queue_free()
		d.tex.queue_free()
		d.tex.hide()
		if d.hud:
			d.hud.hide()
			d.hud.queue_free()
	views.clear()
func _view(idx:int,play:bool)->Dictionary:
	var vp:=SubViewport.new()
	vp.name="Field"+str(idx)
	vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	vp.handle_input_locally=false
	vp.disable_3d=false
	vp.use_occlusion_culling=play and game!=null and not game.land.custom and game.limit<=2
	vp.world_3d=get_viewport().world_3d
	add_child(vp)
	var cam:=Camera3D.new()
	vp.add_child(cam)
	cam.current=true
	cam.far=290.
	var tex:=TextureRect.new()
	tex.mouse_filter=Control.MOUSE_FILTER_IGNORE
	tex.texture=vp.get_texture()
	tex.stretch_mode=TextureRect.STRETCH_SCALE
	tex.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	var lens:=ShaderMaterial.new()
	lens.shader=Lens
	tex.material=lens
	views_root.add_child(tex)
	var rig:Rig
	var air:Airlight
	var hud:HUD
	if play:
		rig=Rig.new()
		air=Airlight.new()
		air.setup(cam,sky.environment.environment)
		cam.add_child(rig)
		rig.build(art,game.players[idx],cam,game)
		rig.configure(options)
		hud=HUD.new()
		views_root.add_child(hud)
		hud.build(game,rig,devices,chart)
	var view={"vp":vp,"cam":cam,"tex":tex,"lens":lens,"rig":rig,"air":air,"hud":hud,"rect":Rect2()}
	views.append(view)
	return view
func clear():
	_views_clear()
	if is_instance_valid(visa):
		visa.hide()
		visa.queue_free()
		visa=null
	if is_instance_valid(act):
		act.hide()
		act.queue_free()
		act=null
	chart=null
	stage=null
	fx=null
	running=false
	editing=false
	bodies.clear()
	people.clear()
	invited.clear()
	nearby_invited.clear()
	next_roster=-1.
	game=null
func title():
	clear()
	sky.concord("title")
	visa=Vista.new()
	add_child(visa)
	visa.build(art)
	_view(0,false)
	resize()
	visa.aim(views[0].cam,t)
	visa.tick(t)
func start(session:J):
	clear()
	game=session
	chart=Chart.new(game)
	act=Art.group(self,"Expedition")
	stage=Garden.new()
	act.add_child(stage)
	stage.build(art,game,int(options.quality))
	fx=Fx.new()
	act.add_child(fx)
	fx.build(art,game,int(options.quality))
	for f in game.all.values():
		var model:=Puppet.new()
		act.add_child(model)
		model.build(art,f,false,Budget.grade(int(options.quality),game.limit))
		model.floor_at=game.land
		bodies[f.id]=model
	for d in game.land.townsfolk:
		var npc=J.Fighter.new().setup_villager(d)
		var m:=Puppet.new()
		act.add_child(m)
		if d.has("role"):invited.append(d)
		m.layer=((1<<game.limit)-1)<<1 if game.land.townsfolk.size()>14 else Rig.visitor_layer(people.size())
		m.build(art,npc)
		m.floor_at=game.land
		people[d.id]=m
	for i in game.limit:_view(i,true)
	sky.concord(game.story.ending)
	running=true
	resize()
	draw_frame(.0,0.)
func _boxes(n:int)->Array:
	var rects:=[]
	var vertical:bool=int(options.split)==0
	if n==1:rects.append(Rect2(Vector2.ZERO,size))
	elif n==2:
		if vertical:
			rects=[Rect2(0,0,size.x*.5-1.5,size.y),Rect2(size.x*.5+1.5,0,size.x*.5-1.5,size.y)]
		else:rects=[Rect2(0,0,size.x,size.y*.5-1.5),Rect2(0,size.y*.5+1.5,size.x,size.y*.5-1.5)]
	else:
		for i in n:
			var point:=Vector2(i%2,int(i/2))*(size*.5+Vector2(1.5,1.5))
			rects.append(Rect2(point,Vector2(size.x if n==3 and i==2 else size.x*.5-1.5,size.y*.5-1.5)))
	return rects
func resize():
	size=get_viewport().get_visible_rect().size
	backing.size=size
	views_root.size=size
	sky.quality_level(int(options.quality) if not (views.size()>=3 and options.quality==1) else 0,views.size())
	if game!=null and running:
		for p in game.players:
			if bodies.has(p.id):bodies[p.id].courier.budget.install(Budget.grade(int(options.quality),game.limit))
	var layout:=_boxes(views.size())
	var physical:=Vector2(get_window().size)
	if physical.x<100:physical=size
	var max_height:float=[646.,900.,1440.][int(options.quality)]
	if views.size()>=2:max_height=minf(max_height,1080.)
	var factor:=minf(physical.x/size.x,physical.y/size.y)
	factor=minf(factor,max_height/size.y)
	for i in views.size():
		var d:Dictionary=views[i]
		var r:Rect2=layout[i]
		d.rect=r
		d.tex.position=r.position
		d.tex.size=r.size
		d.vp.size=Vector2i((r.size*factor).round().max(Vector2(2,2)))
		d.vp.mesh_lod_threshold=[2.7,1.81,1.24][int(options.quality)]*(1. if views.size()==1 else (1.49 if views.size()==2 else 2.46))
		d.vp.msaa_3d=Viewport.MSAA_DISABLED if options.quality==0 or views.size()>=3 else (Viewport.MSAA_4X if options.quality>=2 and views.size()==1 else Viewport.MSAA_2X)
		if d.hud:d.hud.layout(r)
		if d.rig:d.rig.configure(options)
		if running and paused and not editing:d.vp.render_target_update_mode=SubViewport.UPDATE_ONCE
func set_screen(mode:String):
	screen=mode
	paused=mode!="play"
	for d in views:
		if d.hud:d.hud.visible=not paused
		var no_blur:=mode in ["play","builder","title"]
		var shade:=.0 if no_blur else (.14 if mode in ["pause","lobby"] else .41)
		d.lens.set_shader_parameter("dusk",shade)
		d.lens.set_shader_parameter("soft",0. if no_blur else (1.3 if mode in ["pause","lobby"] else 3.))
		# The world beneath a menu is stationary. Keep the actual last frame
		# for blur and render only the live character in the portrait viewport.
		d.vp.render_target_update_mode=SubViewport.UPDATE_ONCE if running and paused and not editing else SubViewport.UPDATE_ALWAYS
func deliver():
	if not running:return
	for e in game.events:
		mix.handle(e,game)
		fx.handle(e)
		for d in views:
			if d.hud:d.hud.event(e)
		if e.k in ["hit","parry","block","break"]:
			var f=game.all.get(e.id)
			var a=game.all.get(e.data.by)
			if f!=null and f.hero:devices.rumble(f.index,.72,.414+.271*e.data.force,.184)
			if a!=null and a.hero:devices.rumble(a.index,.28,.168+.129*e.data.force,.095)
	game.events.clear()
func draw_frame(dt:float,play_dt:float):
	if not running or editing:
		t+=dt
		sky.tick(t)
		art.tick(t)
		if visa!=null:
			visa.aim(views[0].cam,t)
			visa.tick(t)
		return
	if paused and play_dt<=0. and not views.is_empty() and views[0].vp.render_target_update_mode==SubViewport.UPDATE_DISABLED:
		deliver()
		return
	t=game.local_time
	sky.tick(t)
	art.tick(t)
	stage.tick(t,play_dt)
	for k in bodies:
		var m:Puppet=bodies[k]
		if m.actor.hero:
			var view=views[m.actor.index]
			m.courier.attention.update(m.actor,game,view.cam if view.rig.ready_to_follow else null,play_dt)
			m.tick(play_dt,t)
			continue
		var dist2:=1e7
		for p in game.players:dist2=minf(dist2,p.pos.distance_squared_to(m.actor.pos))
		if dist2>pow(65. if m.actor.kind in ["boss","elite"] else 43.,2.):
			if m.visible:m.hide()
			continue
		if m.reduced(dist2>286. and m.actor.action=="idle" and m.actor.velocity.length_squared()<.04 and m.actor.aggro<=0. and m.actor.alive()):continue
		if not m.visible and m.actor.alive():m.show()
		m.motion_t+=play_dt
		if dist2<244. or m.motion_t>.095 or play_dt<=0. or m.position.distance_squared_to(m.actor.pos)>1.:
			m.tick(m.motion_t,t)
			m.motion_t=.0
	if not invited.is_empty() and t>=next_roster:_invite_neighbours()
	for id in people:
		var pawn:Puppet=people[id]
		var person:=pawn.actor
		var best:=1e9
		var guest:J.Fighter
		for p in game.players:
			var gap:float=person.pos.distance_squared_to(p.pos)
			if gap<best:
				guest=p
				best=gap
		if best>1163.:
			if pawn.visible:pawn.hide()
			continue
		var grade=Budget.grade(int(options.quality),game.limit)
		var detail:float=[302.,248.,164.][grade]
		if person.kind!=person.id:
			detail=([97.,77.,60.][grade] if nearby_invited.has(id) else -.5)
			if best>15.:grade=maxi(grade,1)
			if best>detail:
				# A quiet guest still turns to greet a nearby traveller. Match
				# headings before the full rig takes over to avoid a visible pop.
				var bearing:float=game.land.landmarks[id].angle
				if best>0.015 and best<24.58:bearing=B.bearing(guest.xy()-person.xy())
				person.yaw=lerp_angle(person.yaw,bearing,1.-exp(-play_dt*5.))
		if pawn.reduced(best>detail,best,grade):continue
		pawn.motion_t+=play_dt
		# A speaking face and a nearby greeting update in full. Hidden fingers
		# on a twelve-metre silhouette do not need a complete GPU skin each tick.
		var interval:=.0 if best<15.62 else (.061 if best<41.81 else (.107 if best<96. else .164))
		if game.limit>1 and best>16.:interval*=1.38
		if pawn.motion_t>=interval or not pawn.visible:
			var duration:=pawn.motion_t
			pawn.motion_t=0.
			var q:float=game.land.landmarks[id].angle
			if best>0.015 and best<24.58:q=B.bearing(guest.xy()-person.xy())
			var turn:=1.-exp(-duration*5.)
			person.yaw=lerp_angle(person.yaw,q,turn)
			pawn.face_yaw=clampf(angle_difference(q,person.yaw),-.527,.527)
			pawn.face_tilt=lerpf(pawn.face_tilt,-.048 if best>12. else -.115,turn)
			pawn.gesture=lerpf(pawn.gesture,.64+.28*sin(t*2.376) if best<10. else .0,turn)
			pawn.tick(duration,t)
	for d in views:
		d.air.approach(d.rig.actor,play_dt,game.story.ending)
		d.rig.tick(play_dt,t,d.rect.size.aspect())
		d.hud.tick(play_dt,t)
	if game.land.townsfolk.size()>14:
		for id in people:
			var mask:=0
			for i in views.size():
				if not views[i].rig.occluded.has(id):mask|=1<<(i+1)
			guest_layers(id,mask)
	fx.tick(play_dt)
	deliver()

func guest_layers(id:String,mask:int):
	var pawn:Puppet=people[id]
	if pawn.layer==mask:return
	pawn.layer=mask
	pawn._layers(pawn.base,mask)
	pawn.shade.layers=mask

func _invite_neighbours():
	# Keep the closest guest of every traveller animated, then fill the
	# remaining budget by distance. A little hysteresis avoids flicker.
	next_roster=t+.16
	var selected:={}
	var choices:=[]
	var distances:={}
	for p in game.players:
		var closest:=""
		var best:=120.
		for d in invited:
			var r:float=d.pos.distance_squared_to(p.pos)
			if r>111.:continue
			if nearby_invited.has(d.id):r*=.85
			if r<best:
				closest=d.id
				best=r
			if not distances.has(d.id):choices.append(d.id)
			distances[d.id]=minf(distances.get(d.id,INF),r)
		if closest!="":selected[closest]=true
	choices.sort_custom(func(a,b):return distances[a]<distances[b])
	var cap:int=4 if game.limit>1 else (6 if options.quality==2 else 5)
	for id in choices:
		if selected.size()>=cap:break
		selected[id]=true
	nearby_invited=selected

