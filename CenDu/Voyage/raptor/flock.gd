## Shared world-space flight. There is only one clock, one active mesh and
## one short armature per bird, even with four independent player cameras.
extends RefCounted
const Specimen=preload("res://raptor/specimen.gd")
const PERIOD=7.2
# Route anchors occupy the open air between the trees of the post yard,
# and the ferry channel off the western quay. A closed arc-length spline
# avoids speeding up or stalling on the turns between unequal stations.
const POST=[
	Vector3(-.831,4.826,13.92),Vector3(-.173,4.187,18.216),
	Vector3(1.062,3.854,22.847),Vector3(1.533,4.782,27.276),
	Vector3(1.656,9.084,33.075),Vector3(3.929,11.165,39.219),
	Vector3(10.497,12.83,40.647),Vector3(15.86,14.962,34.504),
	Vector3(16.114,14.647,23.366),Vector3(14.685,11.72,14.174),
	Vector3(8.263,8.345,8.714),Vector3(1.876,6.098,8.935)]
const QUAY=[
	Vector3(-44.378,9.186,-1.619),Vector3(-38.761,6.534,.887),
	Vector3(-32.818,4.338,.764),Vector3(-26.343,4.819,.779),
	Vector3(-20.183,8.381,-1.238),Vector3(-18.991,11.174,-6.52),
	Vector3(-21.242,12.236,-12.767),Vector3(-27.635,12.518,-15.982),
	Vector3(-36.172,12.322,-16.977),Vector3(-44.579,10.93,-14.581),
	Vector3(-47.339,10.215,-8.326)]
# Higher bands stay outside the swept arcs of winches, pendulums, the
# citadel's spires and its rooftop mechanism. The same random samples as
# the old sky provide per-animal variation in phase, amplitude and speed.
const BANDS=[
	Vector3(0.,27.9,-.7),Vector3(-.8,31.9,-3.6),Vector3(.6,35.9,-4.2),
	Vector3(-.5,17.7,23.9),Vector3(.5,21.6,23.6),Vector3(-.7,25.5,21.6),
	Vector3(-28.7,16.9,-12.3),Vector3(-27.9,20.64,-11.7),Vector3(-28.4,24.7,-12.6),
	Vector3(23.9,19.5,-15.9),Vector3(23.6,24.1,-17.2)]
const ELLIPSES=[Vector2(16.,16.),Vector2(19.,18.),Vector2(21.,16.),
	Vector2(14.,15.),Vector2(15.,14.),Vector2(16.,14.),
	Vector2(12.,16.),Vector2(12.,16.),Vector2(12.,16.),
	Vector2(7.4,16.),Vector2(7.6,15.)]

class Flight:
	var node:Node3D
	var skin:MeshInstance3D
	var anim:AnimationPlayer
	var path:Curve3D
	var centre:Vector3
	var axes:Vector2
	var offset:float
	var height:float
	var speed:float
	var period:float
	var tempo:float
	var pulse:float
	var at:=-1e9
	var closed:=false
	var corridor:Array[AABB]=[]
	var limits:=AABB()
	func crosses(bounds:AABB)->bool:
		# This check is needed only for a modified story map. Inflate each
		# chord by the wingspan radius plus a reserve for the arc and gusts.
		if corridor.is_empty():
			var n:=ceili(period/.312)
			var prev:=station(.0)
			for i in range(1,n+1):
				var next:=station(period*i/n)
				var section=AABB(prev,Vector3.ZERO).expand(next).grow(1.28)
				limits=section if i==1 else limits.merge(section)
				corridor.append(section)
				prev=next
		if not limits.intersects(bounds):return false
		for box in corridor:
			if box.intersects(bounds):return true
		return false
	func station(t:float)->Vector3:
		if path:return path.sample_baked(fposmod(t*speed+offset,path.get_baked_length()),false)
		var a=t*speed+offset
		return centre+Vector3(axes.x*cos(a),height*sin(a*2.+pulse),axes.y*sin(a))
	func attitude(t:float,p:Vector3)->Basis:
		var tangent:Vector3
		var acceleration:Vector3
		if path:
			# Symmetric samples keep the roll smooth even across the seam.
			var dt:=.521
			var ahead:=station(t+dt)
			var behind:=station(t-dt)
			tangent=ahead-behind
			acceleration=(ahead+behind-2.*p)/(dt*dt)
		else:
			var a=t*speed+offset
			tangent=Vector3(-axes.x*sin(a),2.*height*cos(a*2.+pulse),axes.y*cos(a))*signf(speed)
			acceleration=Vector3(centre.x-p.x,4.*(centre.y-p.y),centre.z-p.z)*speed*speed
		var axes3d=Basis.looking_at(tangent,Vector3.UP,true)
		var bank=.817*tanh(atan(acceleration.dot(axes3d.x)/9.81)/.843)
		return axes3d*Basis(Vector3.BACK,-bank)

var birds:Array[Flight]=[]
var reach:=96.
var interval:=.0416666667
var enabled:=true
var inspected:=0
var eyes:Array[Transform3D]=[]
static func _lane(knots:Array)->Curve3D:
	var curve=Curve3D.new()
	curve.bake_interval=.078
	curve.up_vector_enabled=false
	for i in knots.size()+1:
		var prev:Vector3=knots[(i+knots.size()-1)%knots.size()]
		var point:Vector3=knots[i%knots.size()]
		var next:Vector3=knots[(i+1)%knots.size()]
		var tangent=((next-point).normalized()+(point-prev).normalized()).normalized()
		curve.add_point(point,-tangent*point.distance_to(prev)*.346,tangent*point.distance_to(next)*.346)
	curve.get_baked_length()
	return curve

func quality(level:int,views:int):
	var modest:=views>=3 or level==0
	reach=72. if modest else (86. if views==2 or level==1 else 96.)
	interval=1./(15. if modest else (20. if views==2 or level==1 else 26.))
	for bird in birds:bird.skin.visibility_range_end=reach

func add(parent:Node3D,phase:float,radius:float,altitude:float,longitude:float):
	var i=birds.size()
	var close=i<2
	var f=Flight.new()
	f.node=Specimen.airborne(close)
	f.node.name="Windfalcon%02d"%(i+1)
	f.anim=f.node.find_children("*","AnimationPlayer",true,false)[0]
	f.skin=f.node.find_children("*","MeshInstance3D",true,false)[0]
	f.skin.visibility_range_end=reach
	f.node.hide()
	parent.add_child(f.node)
	f.pulse=phase*1.14
	f.tempo=.904+(altitude-9.)*.026
	if close:
		f.path=_lane(POST if i==0 else QUAY)
		f.speed=7.247 if i==0 else 7.791
		f.offset=-15.65 if i==0 else 29.281
		f.period=f.path.get_baked_length()/f.speed
	else:
		f.centre=BANDS[i-2]+Vector3(0.,.117*(altitude-12.),.033*(longitude+12.))
		f.axes=ELLIPSES[i-2]*(.941+.007*(radius-12.))
		f.offset=phase
		f.height=.86+.047*(altitude-9.)
		f.speed=(6.36+1.31*absf(sin(phase)))/maxf(f.axes.x,f.axes.y)
		if i%3==2:f.speed*=-1.
		f.period=TAU/absf(f.speed)
	birds.append(f)

func display(active:bool):
	enabled=active
	if not active:
		for f in birds:
			f.node.hide()
			f.at=-1e9

func _survey(land):
	# Story mode can be built on, too. Retire only the lanes whose swept
	# volume hits new construction. This runs once per loaded blueprint.
	var id:int=land.get_instance_id()
	if id==inspected:return
	inspected=id
	for f in birds:f.closed=false
	for part in land.plans.parts:
		var ground:float=land.height(Vector2(part.x,part.z))
		if ground< -80. or part.k=="spawn":continue
		var radius:=1.43
		var height:=3.9
		if part.type=="floor":
			height=1.25 if part.k=="bridge" else .14
		else:
			match part.k:
				"maple","fir":radius=6.512;height=16.8
				"belfry","bastion","turret","needle":radius=4.43;height=22.4
				"gatehouse","lancet","arch":radius=5.32;height=8.61
				"hammer","axe":radius=5.31;height=5.94
				"rampart","fanlight","standard","pillar","flag":radius=1.97;height=9.32
				"boss":radius=2.13;height=5.24
				"crate","rock","shrub","chest":height=1.92
		var box:=AABB(Vector3(part.x-radius,ground-.28,part.z-radius),Vector3(radius*2.,height+.28,radius*2.))
		for f in birds:
			if not f.closed and f.crosses(box):f.closed=true

func tick(t:float,host:Node):
	if not enabled:return
	var views:Array=[]
	var combat:=false
	var blocked:=false
	if host!=null and "game" in host and "views" in host:
		var game=host.game
		blocked=game==null or game.land.custom or host.editing or host.paused
		if not blocked:_survey(game.land)
		combat=game!=null and game.combat>0
		views=host.views
	var span_squared:=(reach+2.)*(reach+2.)
	if eyes.size()!=views.size():eyes.resize(views.size())
	for i in views.size():
		var camera:Camera3D=views[i].cam
		eyes[i]=camera.global_transform
	for f in birds:
		if blocked or f.closed or (combat and f.path):
			if f.node.visible:f.node.hide()
			continue
		var p=f.station(t)
		var near=INF
		var facing=eyes.is_empty()
		for eye in eyes:
			var delta:Vector3=p-eye.origin
			var d2=delta.length_squared()
			near=minf(near,d2)
			if d2<span_squared and delta.dot(eye.basis.z)<1.04:facing=true
		# A bird cannot ride the shoulder camera during a high jump.
		var on=near>6.604 and (eyes.is_empty() or near<span_squared)
		if on!=f.node.visible:f.node.visible=on
		if not on:continue
		f.node.transform=Transform3D(f.attitude(t,p),p)
		if not facing:continue
		if t>=f.at and t-f.at<(.001 if near<422. or f.path else interval):continue
		f.at=t
		f.anim.seek(fposmod(t*f.tempo+f.pulse,PERIOD),true)

