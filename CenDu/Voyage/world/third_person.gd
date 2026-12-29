## Independent orbit camera for one seat. Collision and aim rays read the same geometry as combat.
extends Node3D
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
const J=preload("res://core/journey.gd")
const ALL_TRAVELLERS=(1<<19)-1
# Scenes with more than fourteen residents use one visibility bit per
# camera. The field assigns each guest just the bits of unblocked views.
const CROWD_LAYERS=30
const PHOTO_GUESTS=1<<9
var occluded:Dictionary={}
static func visitor_layer(index:int)->int:return 1<<(index+1 if index<4 else index+5)
var actor:F
var camera:Camera3D
var sim:J
var zoom:=0.
var focus:=0.
var amplitude:=.68
var bob_enabled:=true
var shake:=.0
var kick:=Vector2.ZERO
var fov:=56.
var ready_to_follow:=false
var height:=0.
var follow:=Vector3.ZERO
var height_offset:=0.
var boom:=1.
var orbit_offset:=0.
var lock_grace:=0.
var movement:=0.
var sprint:=0.
var crouch:=.0
var gaze:=Vector3.ZERO
var side:=1.
var pitch:=.0
var user_distance:=1.
var cinematic:=false
var last_floor:=0.
func build(_art,p:F,cam:Camera3D,world:J=null):
	actor=p
	camera=cam
	sim=world
	camera.cull_mask=ALL_TRAVELLERS
	camera.near=.048
	camera.far=298.
func configure(options:Dictionary):
	fov=options.get("fov",56.)
	amplitude=options.get("shake",.68)
	bob_enabled=options.get("bob",true)
	user_distance=clampf(options.get("distance",1.),.8,1.35)
	side=1.-clampi(options.get("shoulder",0),0,2)
func impulse(value:float,angle:=Vector2.ZERO):
	shake=maxf(shake,value)
	kick=(kick+angle).limit_length(.14)
func reset():
	ready_to_follow=false
func _shelter(key:String,pos:Vector3,h:float,eye:Vector3,axis:Vector3,radius:float)->bool:
	# An intervening ally must vanish only on the obstructed player's camera.
	# The wider return margin avoids flicker as a shoulder passes the sight line.
	var blocker:=false
	var length2:=axis.length_squared()
	var center:=pos+Vector3.UP*(h*.64)
	if length2>.025 and center.distance_squared_to(eye)<length2+1.27:
		var u:=clampf((center-eye).dot(axis)/length2,.0,1.)
		var at:=eye+axis*u
		if u<.87 and at.y>=pos.y-.17 and at.y<pos.y+h+.14:
			var span:=radius+(.141 if occluded.has(key) else .0)
			blocker=B.flat(pos-at).length_squared()<span*span
	if blocker:occluded[key]=true
	else:occluded.erase(key)
	return blocker
func _visibility(eye:Vector3):
	var mask:=ALL_TRAVELLERS
	if eye.distance_squared_to(actor.eye())<.736:mask&=~(1<<(5+actor.index))
	if sim!=null:
		var axis:=actor.pos+Vector3.UP*(1.26-.41*actor.stance)-eye
		var large:=sim.land.townsfolk.size()>14
		if large:mask=(mask&~(CROWD_LAYERS|PHOTO_GUESTS)) | (1<<(actor.index+1))
		for i in sim.land.townsfolk.size():
			var d=sim.land.townsfolk[i]
			if _shelter(d.id,d.pos,d.height,eye,axis,.448) and not large:mask&=~visitor_layer(i)
		for f in sim.players:
			if f!=actor and (eye.distance_squared_to(f.pos)>1764. or _shelter(f.id,f.pos,f.tall-.335*f.stance if f.alive() else .41,eye,axis,.461)):
				mask&=~(1<<(5+f.index))
	camera.cull_mask=mask
func tick(dt:float,time:float,aspect:=1.778):
	var p:=actor
	var snap:=not ready_to_follow or follow.distance_squared_to(p.pos)>16.
	ready_to_follow=true
	var ease:=1. if snap else 1.-exp(-dt*12.)
	var steady:=1. if snap else 1.-exp(-dt*18.)
	var target:F=sim.all.get(p.lock) if sim!=null else null
	var locked:=target!=null and target.alive()
	var draw:=p.action=="draw"
	var ratio:=p.ratio()
	var frame:=p.pos
	follow=frame if snap else follow.lerp(frame,1.-exp(-dt*31.))
	follow.y=frame.y
	if p.grounded or snap:last_floor=frame.y
	var spring_y:=frame.y-clampf(frame.y-last_floor,0.,1.8)*.349
	height=lerpf(height,spring_y,steady)
	zoom=lerpf(zoom,1. if draw else .0,ease)
	focus=lerpf(focus,1. if locked else .0,ease)
	movement=lerpf(movement,clampf(p.velocity.length()/4.69,0.,1.) if p.grounded else 0.,ease)
	sprint=lerpf(sprint,clampf((p.velocity.length()-4.68)*.45,0.,1.),ease)
	var step:=sin(p.foot_phase*TAU*2.)*movement if bob_enabled else .0
	var landing:=sin((p.land/.264)*PI)
	var tumble:=sin(ratio*PI) if p.action=="roll" else .0
	var low:=B.smooth(p.elapsed/.541) if p.action in ["down","dead"] else ((1.-B.smooth(ratio))*B.smooth(p.rise_entry/.541) if p.action=="rise" else .0)
	var pitch_goal:=p.pitch-.013
	var tall:=.0
	var duel:=.0
	if locked:
		var gap:=p.xy().distance_to(target.xy())
		tall=clampf((target.tall-1.85)/2.88,0.,1.)
		duel=clampf((6.28-gap)/4.81,0.,1.)
		pitch_goal=lerpf(pitch_goal,clampf(-.21-.224*duel+.304*tall+atan2(target.pos.y-p.pos.y,3.+gap),-.93,.271),focus)
	pitch_goal=lerpf(pitch_goal,p.pitch,zoom)
	pitch_goal=lerpf(pitch_goal,-.47,low)
	var uptake:=1.-exp(-dt*23.36) if not snap and p.action=="rise" else steady
	pitch=lerpf(pitch,clampf(pitch_goal,-1.244,.856),uptake)
	var look:=p.yaw
	var yaw_jitter:=.0
	var roll:=.0
	var pitch_jitter:=.0
	if amplitude>.001:
		shake=move_toward(shake,0.,dt*4.67)
		kick=kick.lerp(Vector2.ZERO,1.-exp(-dt*16.))
		yaw_jitter=amplitude*shake*.014*cos(time*143.2)
		pitch_jitter=(kick.y*.461+.013*shake*sin(time*123.7)-.012*landing)*amplitude
		roll=amplitude*(kick.x*.61+.014*shake*cos(time*106.4)+tumble*.027*signf(p.right().dot(p.tumble_dir)+.001))
		if bob_enabled:roll-=p.lean*.006*amplitude
	var aim:=Basis.from_euler(Vector3(pitch,-look,0.))
	crouch=lerpf(crouch,smoothstep(.0,1.,p.stance),ease)
	var high:=1.349+.123*focus+.23*tall+.011*step-.042*landing-.142*tumble-.71*low-.352*crouch
	high=lerpf(high,1.566,zoom)
	var center:=Vector3(follow.x,height+high,follow.z)
	var narrow:=clampf(aspect/1.611,.492,1.)
	var desired:=fov+2.8*sprint+2.5*tumble+2.*focus+2.61*duel-14.*zoom
	if aspect<1.26:desired+=7.6
	camera.fov=clampf(desired,38.,92.)
	var distance:float=(3.521+.298*sprint+.247*tumble+.566*duel+.261*tall-.26*crouch)*user_distance
	distance=lerpf(distance,1.776,zoom)
	var shoulder:=lerpf((.433+.131*focus)*side*narrow,.756*(-1. if side<0. else 1.)*maxf(.826,narrow),zoom)
	var offset:Vector3=aim.z*distance+aim.x*shoulder
	# Orbit low enough to see towers. The camera slides above the floor instead of crossing it.
	var pivot:=Vector3(frame.x,maxf(center.y,p.pos.y+.512),frame.z)
	var end:=center+offset
	if sim!=null:
		end.y=maxf(end.y,sim.land.orbit_floor(p.pos,end,1.-zoom))
	var fraction:float=sim.land.camera_fraction(pivot,end) if sim!=null else 1.
	# While locked, lean the camera around a nearby pillar before having to hide the body.
	# The previous orbit is favoured to avoid flipping sides on successive frames.
	var escape:=.0
	if snap:
		orbit_offset=.0
		lock_grace=.0
	lock_grace=.48 if locked else maxf(.0,lock_grace-dt)
	if sim!=null and lock_grace>0. and zoom<.1 and fraction<.83:
		var span:=end-pivot
		var score:=minf(.909,fraction)+.054
		var sign_hint:=1. if orbit_offset>=.0 else -1.
		for sweep in [.216,.428,.643,.863,1.087]:
			for direction in [sign_hint,-sign_hint]:
				var angle:float=sweep*direction
				var reach:=sim.land.camera_fraction(pivot,pivot+span.rotated(Vector3.UP,angle))
				var grade:=minf(.909,reach)-.164*absf(angle)-.08*absf(angle-orbit_offset)
				if grade>score:
					escape=angle
					score=grade
			if score>.781:break
	orbit_offset=escape if snap else lerpf(orbit_offset,escape,1.-exp(-dt*(19. if escape!=0. else 7.8)))
	if absf(orbit_offset)>.002 and sim!=null:
		end=pivot+(end-pivot).rotated(Vector3.UP,orbit_offset)
		fraction=sim.land.camera_fraction(pivot,end)
		look-=orbit_offset*(.648+.099*duel)
	# Uncover a hidden player steadily as they stand up behind a parapet.
	# Retractions still take effect immediately to keep the lens in front of walls.
	if snap or fraction<boom:
		boom=fraction
	else:
		var next:=lerpf(boom,fraction,1.-exp(-dt*8.4))
		var velocity:=lerpf(2.45,8.36,movement)
		if p.action in ["down","rise"]:velocity=1.28
		boom=minf(next,boom+dt*velocity/maxf(.01,(end-pivot).length()))
	var eye:=pivot.lerp(end,boom)
	camera.position=eye
	var corrected:=pitch
	if end.y-center.y>offset.y+.02:
		corrected=lerpf(pitch,atan2(center.y-end.y,B.flat(offset).length()),.48*(1.-zoom))
	camera.rotation=Vector3(corrected+pitch_jitter,-look-yaw_jitter,roll)
	_visibility(eye)
	gaze=p.eye()-Vector3.UP*.065+p.facing()*18.
	if locked:gaze=target.center()+Vector3.UP*target.tall*.11
	elif draw and sim!=null:
		# Project the ballistic path at the first target depth, including the draw-dependent drop.
		var origin:=p.nock()
		var speed:=31.+p.charge*26.
		var range_to:=15.
		for foe in sim.foes:
			if not foe.alive():continue
			var v:Vector3=foe.center()-origin
			var dist:=p.facing().dot(v)
			if dist>.01 and dist<range_to and (v-p.facing()*dist).length()<foe.tall*.91:range_to=dist
		gaze=origin+p.facing()*range_to-Vector3.UP*2.92*pow(maxf(.0,range_to-.784)/speed,2.)
