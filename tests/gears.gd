extends SceneTree
const J=preload("res://core/journey.gd")
const C=J.Clockwork
const B=J.B
const Rig=preload("res://world/third_person.gd")
var n:=0
var misses:=0
var observed:={}
func check(v:bool,label:String):
	n+=1
	if not v:
		misses+=1
		if misses<26:printerr("FAIL ",label)
func room(x:float,z:float,size:=1)->J:
	var s:=J.new(size)
	for f in s.foes:
		s.all.erase(f.id)
	s.foes.clear()
	for i in size:
		var p=s.players[i]
		p.pos=s.land.position(x,z+i*.978)
		p.last_safe=p.pos
		p.region=s.land.region(p.xy())
	observed.clear()
	return s
func tick(s:J,k:int,key:=""):
	for j in k:
		var inp=J.EMPTY.duplicate(true)
		if key!="":inp.hold[key]=true
		s.advance(1./60.,[inp])
		for e in s.events:observed[e.k]=observed.get(e.k,0)+1
		s.events.clear()
func traps():
	for id in ["west_darts","east_darts","last_darts"]:
		var a=J.new().land
		var plate:Dictionary
		for d in a.machines:
			if d.id==id:plate=d
		var s:=room(plate.pos.x,plate.pos.z)
		var p=s.players[0]
		var hp:float=p.hp
		tick(s,15)
		check(s.gears.delay.has(id) and s.gears.darts.is_empty() and p.hp==hp,id+" audio lead")
		tick(s,10)
		check(s.gears.darts.size()==3,id+" triple bolts")
		tick(s,44)
		check(p.hp==hp-14. and observed.has("hit"),id+" single damage: "+str(p.hp))
		s=room(plate.pos.x,plate.pos.z)
		p=s.players[0]
		p.yaw=B.bearing(-B.flat(plate.dir))
		tick(s,67,"guard")
		check(observed.has("block") and p.hp>hp-4.,id+" guard")
		s=room(plate.pos.x,plate.pos.z)
		s.gears.solved.diverter=true
		tick(s,150)
		check(s.gears.delay.is_empty() and s.players[0].hp==hp,id+" stopped")
	var a:=room(65.,6.)
	var p=a.players[0]
	var hp:float=p.hp
	tick(a,177)
	check(observed.has("hit") and p.hp<=hp-38.,"boulder impact")
	check(p.action in ["down","rise","hurt","idle"],"boulder recovery "+p.action)
	a=room(67.59,6.)
	tick(a,319)
	check(a.players[0].hp==hp,"safe lane")
	a=room(65.,6.)
	a.gears.use(a,a.players[0],a.land.landmarks.diverter)
	check(not a.gears.solved.has("diverter"),"locked brake")
	a.fallen.marshal=true
	a.gears.use(a,a.players[0],a.land.landmarks.diverter)
	tick(a,310)
	check(a.players[0].hp==hp and not observed.has("hit"),"stone diverted")
	a=room(39.739,25.25)
	tick(a,4)
	check(observed.has("hit") and a.players[0].hp<hp,"pendulum impact")
	a=room(35.,25.25)
	a.gears.use(a,a.players[0],a.land.landmarks.clutch)
	tick(a,80)
	check(a.gears.brake==1.,"clutch animation")
	for i in range(2,5):
		var t:Dictionary=a.land.hazards[i]
		var pos:=a.gears.head(t)
		tick(a,47)
		check(pos.distance_to(a.gears.head(t))<.001 and pos.y>t.pos.y+3.,"stopped head")
		a.players[0].pos=t.pos
		tick(a,82)
		check(a.players[0].hp==hp,"stopped hazard "+str(i))
	a=room(37.,18.371)
	a.gears.use(a,a.players[0],a.land.landmarks.rope)
	tick(a,24)
	check(a.players[0].region=="bell" and a.players[0].action=="idle","sewer west")
	a=room(54.635,31.452)
	a.gears.use(a,a.players[0],a.land.landmarks.sewer_gate)
	tick(a,24)
	check(a.players[0].region=="forge","sewer east")
	var r=J.new()
	r.players[0].pos=r.land.position(50.,25.25)
	tick(r,59)
	check(r.all.fort_rat.aggro==0.,"sewer separation")
func elevators():
	var a:=room(45.5,-8.49,2)
	a.gears.use(a,a.players[0],a.land.landmarks.cage)
	tick(a,25)
	check(a.land.lift.h==C.UP,"locked")
	a.gears.use(a,a.players[0],a.land.landmarks.counter)
	a.gears.use(a,a.players[0],a.land.landmarks.cage)
	tick(a,65)
	check(a.land.lift.h>4. and a.land.lift.h<7.,"halfway")
	var height:float=a.land.lift.h
	a=J.new(2,{},a.serialize())
	check(absf(a.land.lift.h-height)<.001,"save mid-flight")
	tick(a,104)
	for i in 2:check(absf(a.players[i].pos.y-C.DOWN)<.004 and a.players[i].alive(),"return "+str(i))
	a.gears.use(a,a.players[0],a.land.landmarks.upper_call)
	tick(a,164)
	check(absf(a.land.lift.h-C.UP)<.001,"summon")
	for i in 2:check(absf(a.players[i].pos.y-C.UP)<.004 and a.players[i].alive(),"up "+str(i))
func camera():
	var s:=J.new()
	var cam:=Camera3D.new()
	var g:=Rig.new()
	var p=s.players[0]
	g.build(null,p,cam,s)
	for a in [[0,28],[30,25],[32.9,25.55],[26.,18.],[46.,25.25],[43.,21.],[60.,31.07],[67.,10.58],[66.,-19.14],[0.,-30.64],[.28,-71.48],[40.,-1.]]:
		p.pos=s.land.position(a[0],a[1])
		for v in [0,1,2]:
			g.configure({"shoulder":v,"distance":[1.,.8,1.35][v]})
			for j in 16:
				p.yaw=j*TAU/16.
				p.pitch=[-.833,-.211,.271][j%3]
				g.reset()
				g.tick(.016,12.,1.78)
				check(cam.position.is_finite() and g.boom>0. and g.boom<=1.,"camera range")
				check(cam.position.y>s.land.height(B.flat(cam.position))+.03,"buried "+str(a)+" "+str(cam.position))
				check(not s.land.blocked(B.flat(cam.position),cam.position.y,.01,true),"wall "+str(a)+" "+str(cam.position))
	p.pos=s.land.spawn
	p.pitch=-.079
	p.yaw=0.
	p.body_yaw=0.
	p.cue("idle")
	g.tick(.016,1.)
	var d:=g.camera.position.distance_to(p.eye())
	p.weapon="bow"
	p.cue("draw")
	for j in 45:g.tick(1./60.,1.)
	check(g.camera.position.distance_to(p.eye())<d*.76,"draw pushes in")
	check(g.gaze.is_finite() and g.zoom>.96,"ballistic aim")
	# Combat alongside the foot of a cistern arch. Keep the shoulder clear after the target falls.
	p.cue("idle")
	p.weapon="spear"
	p.pos=Vector3(46.31,-2.66,29.76)
	p.lock="fort_rat"
	p.yaw=1.06
	p.pitch=-.073
	g.configure({"shoulder":0,"distance":1.})
	g.reset()
	for i in 80:
		if i==55:p.lock=""
		g.tick(1./60.,i/60.,1.778)
		check(g.camera.position.distance_to(p.eye())>1.7,"pillar shoulder "+str(i))
		check(not s.land.blocked(B.flat(cam.position),cam.position.y,.011,true),"shoulder in arch")
	cam.free()
	g.free()
func _init():
	traps()
	elevators()
	camera()
	print("Clockwork and cameras  ",n," checks, ",misses," failures")
	quit(1 if misses else 0)
