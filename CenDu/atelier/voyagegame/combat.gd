extends SceneTree
const J=preload("res://core/journey.gd")
const B=J.B
const F=J.Fighter
var failed:=0
var checks:=0
func check(cond:bool,msg:String):
	checks+=1
	if not cond:
		printerr("FAIL ",msg)
		failed+=1
func input_frame(walk:=Vector2.ZERO,hold:=[],tap:=[])->Dictionary:
	var f:=J.EMPTY.duplicate(true)
	f.walk=walk
	for k in hold:f.hold[k]=true
	for k in tap:f.tap[k]=true
	return f
func tick(s:J,n:int,walk:=Vector2.ZERO,hold:=[],tap:=[]):
	var f=input_frame(walk,hold,tap)
	for i in n:
		s.advance(B.STEP,[f])
		f.tap.clear()
		s.events.clear()
func place(s:J,p:F,x:float,z:float):
	p.pos=s.land.position(x,z)
	p.cue("idle")
	p.ground=s.land.material(p.xy())
	p.grounded=true
	p.knock=Vector2.ZERO
	p.velocity=Vector2.ZERO
	p.invincible=0.
	p.vy=0.
	p.hp=p.max_hp
	p.yaw=0.
func motion():
	var s:=J.new()
	var p:F=s.players[0]
	tick(s,21,Vector2.UP,[],["jump"])
	check(not p.grounded and p.pos.y>.93,"jump height")
	tick(s,34)
	check(p.grounded and p.pos.y==0,"grounded after leap")
	var base=p.pos.z
	tick(s,35,Vector2.UP,[],["roll"])
	check(p.pos.z<base-3.88 and p.action=="idle","roll recovery")
	tick(s,5,Vector2.ZERO,["guard"])
	check(p.guarding and p.guard_window>0.,"parry window")
	tick(s,18,Vector2.ZERO,["guard"])
	check(p.guarding and p.guard_window<=0.,"window closes")
	tick(s,4)
	check(not p.guarding,"release")
	p.hp=21.
	tick(s,16,Vector2.ZERO,[],["food"])
	check(p.hp==21. and p.action=="eat","food windup")
	tick(s,39)
	check(p.hp==57. and p.count("apple")==3,"food")
	p.mp=0.
	tick(s,61,Vector2.ZERO,[],["water"])
	check(p.mp>=55 and p.count("water")==2,"water")
	tick(s,7,Vector2.ZERO,[],["skill"])
	check(p.mp<30 and p.move=="wind","casting")
	tick(s,65)
	check(p.action=="idle","recovery")
func impact():
	for power in 3:
		var s:=J.new()
		var p:F=s.players[0]
		var foe:F=s.all.s0
		foe.pos=p.pos+Vector3.FORWARD*2.
		s.strike(foe,p,7.,power,"test")
		check(p.hp==89. and p.force==power and p.duration==B.IMPULSE[power][0],"impact "+str(power))
		foe.pos=foe.spawn
		if power==2:
			check(p.action=="down","knockdown")
			tick(s,78)
			check(p.action=="rise","get up")
		tick(s,79)
		check(p.action=="idle","settle")
		place(s,p,0,27)
		p.guard(false)
		s.strike(foe,p,10,power,"swipe")
		check(p.hp==95. and p.action=="block" and p.duration==B.IMPULSE[power][1],"shield "+str(power))
		place(s,p,0,27)
		p.guard_cool=0.
		p.guard()
		s.strike(foe,p,10,power,"swipe")
		check(p.hp==96 and p.action=="parry" and foe.action=="stagger","perfect guard "+str(power))
	var s:=J.new()
	var p:F=s.players[0]
	var enemy:F=s.all.w2
	enemy.pos=p.pos+Vector3.FORWARD*2.
	enemy.yaw=PI
	enemy.guard()
	check(s.strike(p,enemy,30,1,"cut")=="parry" and p.action=="stagger","enemy parry")
	enemy.invincible=0.
	enemy.guard(false)
	check(s.strike(p,enemy,44,2,"thrust")=="break" and enemy.hp<enemy.max_hp,"guard break")
func terrain():
	var s:=J.new()
	var p:F=s.players[0]
	for e in s.foes:e.hp=0.
	place(s,p,-24.5,1.)
	tick(s,32,Vector2.UP,["sprint"])
	check(absf(p.velocity.length()-6.12*.36)<.002,"mud")
	p.give("reed")
	tick(s,20,Vector2.UP,["sprint"])
	check(p.velocity.length()>6.11,"mud counter")
	place(s,p,25.5,2.)
	tick(s,36,Vector2.UP,["sprint"])
	var slide=p.pos.z
	tick(s,30)
	check(p.pos.z<slide-1.11,"ice inertia")
	place(s,p,25.5,2.)
	p.give("cleats")
	s.equip(p,"cleats")
	tick(s,36,Vector2.UP,["sprint"])
	slide=p.pos.z
	tick(s,30)
	check(p.pos.z>slide-.4,"ice counter")
	place(s,p,33.7,-3.6)
	tick(s,60)
	check(absf(p.hp-69.)<.1,"lava")
	p.give("cinder")
	tick(s,60)
	check(absf(p.hp-66.3)<.1,"lava gear")
	place(s,p,-31.8,-2.5)
	tick(s,240)
	check(p.poisoned>0. and p.hp<96.,"poison")
	tick(s,60,Vector2.ZERO,[],["cure"])
	check(p.poisoned==0 and p.toxins==0.,"cure")
	place(s,p,31.3,3.36)
	tick(s,1)
	check(p.action=="dead" and p.hp==0.,"spikes")
	tick(s,79)
	tick(s,1,Vector2.ZERO,[],["interact"])
	check(p.alive() and p.action=="rise","respawn")
	place(s,p,31.3,3.36)
	p.give("feather")
	tick(s,1)
	check(p.count("feather")==0 and p.alive() and p.pos.z>0.,"safety feather")
	for trap in s.land.hazards:
		place(s,p,trap.pos.x,trap.pos.z)
		tick(s,112)
		check(p.hp<96.,trap.k+" swing impacts")
	place(s,p,11.,20.)
	tick(s,101,Vector2.RIGHT)
	check(p.hp<=0,"void death")
func attacks():
	var s:=J.new()
	var p:F=s.players[0]
	var target:F=s.all.s0
	p.weapon="spear"
	target.pos=p.pos+Vector3.FORWARD*2.2
	target.spawn=target.pos
	target.wait=10.
	tick(s,6,Vector2.ZERO,[],["attack"])
	check(p.move=="jab" and target.hp==target.max_hp,"spear start")
	tick(s,10)
	check(target.hp==target.max_hp-20. and p.action=="attack","active")
	tick(s,24)
	check(p.action=="idle","jab recover")
	place(s,target,0.,21.)
	target.spawn=target.pos
	target.wait=9.
	target.aggro=5.
	p.weapon="bow"
	p.lock=target.id
	tick(s,68,Vector2.ZERO,["attack"],["attack"])
	check(p.action=="draw" and p.charge>.99,"bow draw")
	tick(s,20)
	check(p.count("arrow")==23 and target.hp<target.max_hp,"arrow released")
	tick(s,16)
	p.weapon="stick"
	place(s,target,0.,26.)
	target.spawn=target.pos
	target.wait=9.
	tick(s,13,Vector2.ZERO,[],["attack"])
	check(p.move=="sweep" and target.hp<=target.max_hp-16.,"stick sweep")
func save_test():
	var s:=J.new(4)
	var p:F=s.players[0]
	var d=s.land.landmarks.start
	check(s.use_chest(p,d),"initial chest")
	check(not s.use_chest(p,d) and p.count("reed")==1,"single-use chest")
	check(s.players[2].count("cleats")==1,"sharing")
	check(not s.use_chest(p,s.land.landmarks.west),"locked chest")
	s.light(s.land.markers[0],p)
	p.hp=35.
	p.mp=24.
	var next=J.new(2,{},JSON.parse_string(JSON.stringify(s.serialize())))
	check(next.players[0].hp==35 and next.players[0].mp==24 and next.opened.has("start"),"save/load")
	check(next.players[1].checkpoint=="base","shared checkpoint")
	for i in 220:
		next.advance(B.STEP,[input_frame(Vector2.UP),input_frame(Vector2.DOWN)])
	check(next.players[0].pos!=next.players[1].pos,"independent controls")
func _init():
	motion()
	impact()
	terrain()
	attacks()
	save_test()
	print("Combat suite  ",checks," checks / ",failed," failures")
	quit(1 if failed>0 else 0)

