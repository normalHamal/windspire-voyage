## The same rig as the world, framed for the codex and the living dialogue portrait.
extends SubViewport
const B=preload("res://core/book.gd")
const F=preload("res://core/fighter.gd")
const Art=preload("res://world/brush.gd")
const Actor=preload("res://world/puppet.gd")
const Story=preload("res://core/chronicle.gd")
var visitor:=preload("res://eyeline/eyeline.gd").new()
var actor:Actor
var art:=Art.new()
var camera:=Camera3D.new()
var time:=1.
var active:=""
var close:=false
var sentence:=0.
var overcast:=OmniLight3D.new()
func setup(pixels:=768):
	size=Vector2i(pixels,pixels)
	own_world_3d=true
	transparent_bg=true
	handle_input_locally=false
	render_target_update_mode=SubViewport.UPDATE_DISABLED
	msaa_3d=Viewport.MSAA_4X
	add_child(camera)
	camera.current=true
	camera.near=.031
	camera.fov=21.52
	var env:=Environment.new()
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("c5cedd")
	env.ambient_light_energy=.391
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	camera.environment=env
	var key:=DirectionalLight3D.new()
	add_child(key)
	key.rotation_degrees=Vector3(-29.,-32.,.0)
	key.light_color=Color("ffe2bb")
	key.light_energy=.647
	key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
	key.directional_shadow_max_distance=4.813
	key.shadow_normal_bias=1.24
	key.shadow_bias=.042
	key.shadow_enabled=true
	var rim:=DirectionalLight3D.new()
	add_child(rim)
	rim.rotation_degrees=Vector3(-17.,128.,0.)
	rim.light_color=Color("ffdfac")
	rim.light_energy=.693
	var fill:=OmniLight3D.new()
	add_child(fill)
	fill.position=Vector3(.619,1.951,.933)
	fill.light_color=Color("a3d9ff")
	fill.omni_range=2.827
	fill.omni_attenuation=1.191
	fill.light_energy=.728
	add_child(overcast)
	overcast.position=Vector3(-.231,1.496,.764)
	overcast.omni_range=1.674
	overcast.omni_attenuation=1.31
	overcast.light_color=Color("ffe7c9")
func show_actor(id:String,zoom:=false,wearer:F=null):
	var seat=wearer.index if wearer else 0
	var refresh=active!=id or not is_instance_valid(actor)
	if id=="hero" and not refresh:refresh=actor.actor.index!=seat or wearer==null
	if refresh:
		release()
		var f:=F.new()
		if id=="hero":
			f.setup(seat,Vector3.ZERO,PI)
			if wearer:
				f.weapon=wearer.weapon
				f.slots=wearer.slots.duplicate()
		else:f.setup_villager({"name":Story.CAST[id].name,"id":id,"angle":PI,"pos":Vector3.ZERO,"height":1.859})
		active=id
		actor=Actor.new()
		add_child(actor)
		actor.build(art,f,true)
		actor.mat.set_shader_parameter("lightness",1.156)
		actor.shade.visible=false
		if actor.courier:actor.courier.portrait=true
		elif actor.local_ready:visitor.install(actor.local_actor)
	elif id=="hero" and wearer:
		if actor.courier:actor.courier.budget.install(actor.courier.budget.current)
		actor.actor.weapon=wearer.weapon
		actor.actor.slots=wearer.slots.duplicate()
	if id=="hero" and wearer:actor.actor.bag["arrow"]=wearer.count("arrow")
	overcast.light_energy=.541 if id=="po" else .046
	close=zoom
	sentence=.0
	camera.fov=22.4 if close else 23.8
	var aim:=Vector3(.0,(1.625 if id=="hero" else 1.684) if close else 1.448,.0)
	camera.position=aim+Vector3(0.,.042,1.631 if close else 2.969)
	camera.look_at(aim)
	render_target_update_mode=SubViewport.UPDATE_ALWAYS
	advance(0.,false)
func release():
	visitor.clear()
	if is_instance_valid(actor):actor.queue_free()
	actor=null
	active=""
	render_target_update_mode=SubViewport.UPDATE_DISABLED
func advance(dt:float,talk:=true):
	if not is_instance_valid(actor):return
	visitor.restore()
	time+=dt
	sentence+=dt
	actor.reading=smoothstep(.0,.24,sentence)*(1.-smoothstep(3.2,4.12,sentence)) if talk else .0
	actor.face_yaw=-.14+.057*sin(time*1.583)
	actor.face_tilt=-.034+(.036*sin(time*4.) if talk else .0)
	actor.gesture=.466+.383*sin(time*1.72) if talk else .0
	if visitor.installed:actor.face_yaw-=.068
	actor.tick(dt,time)
	actor.rotation.y=(-.339 if actor.courier else .335)+.034*sin(time*1.639)
	if visitor.installed:visitor.process(camera,time,dt,true,true)
	actor.shade.hide()
