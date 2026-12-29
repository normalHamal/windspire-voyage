## Machinery is simulated once per world regardless of local split view count.
extends RefCounted
const B=preload("res://core/book.gd")
const A=preload("res://core/atlas.gd")
const F=preload("res://core/fighter.gd")
const UP=10.2
const DOWN=1.4
const ROPE_SPEED=3.8
const DURATION=4.64
const STROKE=3.84
const CHAMBERS=["bell","drain","pendulum","forge","climb","choir","lift"]
var solved:Dictionary={}
var lift_goal:=UP
var rolling:=0.
var brake:=0.
var time:=0.
var darts:Array=[]
var delay:Dictionary={}
var serial:=0
func restore(land:A,d:Dictionary):
	solved=d.get("gears",{}).duplicate()
	if not land.lift.is_empty():
		land.lift.h=clampf(d.get("lift",UP),DOWN,UP)
		lift_goal=clampf(d.get("next",UP),DOWN,UP)
	time=d.get("seconds",d.get("clock",.0))
	rolling=fposmod(time,DURATION)
	brake=1. if solved.has("clutch") else .0
func save(land:A)->Dictionary:
	return {"gears":solved.duplicate(),"lift":land.lift.get("h",UP),"next":lift_goal,"seconds":time}
func label(land:A,d:Dictionary)->String:
	match d.k:
		"chain":return d.label
		"call":
			if not solved.has("counter"):return "从钟王上庭解开笼锁"
			if not is_equal_approx(land.lift.h,d.pos.y):return d.label
			return ""
		"ride":
			if not solved.has("counter"):return "升降笼已上锁"
			if not is_equal_approx(land.lift.h,lift_goal):return ""
			return "下行至霜烬台" if lift_goal==UP else "上行至钟王上庭"
		"lever":
			if not solved.has(d.id):return d.label
	return ""
func use(game,p:F,d:Dictionary):
	var land:A=game.land
	match d.k:
		"ride","call":
			if not solved.has("counter"):
				game.notify(p,"锁链连着悬钟堡上庭的绞盘")
				return
			if d.k=="ride":
				if not A.in_rect(p.xy(),land.lift,.01):
					game.notify(p,"先站上升降台")
					return
				lift_goal=DOWN if lift_goal==UP else UP
				p.tip("锁链牵动了另一端的配重")
			else:lift_goal=UP if d.id=="upper_call" else DOWN
		"chain":
			var to:=Vector2(32.69,19.123) if d.id=="rope" else Vector2(57.391,30.536)
			p.pos=land.safe_spawn(B.v3(to,land.height(to)))
			p.last_safe=p.pos
			p.cue("rise",.341)
			p.velocity=Vector2.ZERO
			p.knock=Vector2.ZERO
			p.vy=.0
			p.lock=""
			p.invincible=.97
			p.tip("顺着检修链攀上了回廊")
		"lever":
			if d.id=="diverter" and not game.fallen.has("marshal"):
				game.notify(p,"先击败守着分流轮的司钟长")
				return
			solved[d.id]=true
			var msg:String={"clutch":"三座悬摆已锁止，来路安全了。","diverter":"铁球改道，机簧卸力。堡内的落石和弩阵已停。","counter":"升降笼已经解锁，可直达霜烬台。"}[d.id]
			for q in game.players:q.tip(msg,4.)
			p.cue("swap",.452)
	game.refresh_targets()
	game.signal_at("gate",p.pos,p.id)
	game.save_point()
func swing(d:Dictionary,clock:float)->float:
	if d.has("room"):return lerpf(A.angle_at(d,time),1.343,brake)
	return A.angle_at(d,clock)
func head(d:Dictionary,delta:=.0)->Vector3:
	var angle:=lerpf(A.angle_at(d,time+delta),1.343,brake)
	return d.pos+Vector3(4.15*sin(angle),5.13-4.15*cos(angle),0.).rotated(Vector3.UP,d.angle)
func boulder()->Vector3:
	var t:=clampf(rolling/STROKE,0.,1.)
	var z:=lerpf(-5.,16.615,.571*t+.429*t*t)
	var fall:=B.smooth((rolling-STROKE)/.61)
	return Vector3(65.,maxf(3.23,10.2-(z+5.)/3.)+1.294-3.677*fall,z)
func _cage(game,dt:float):
	var land:A=game.land
	if land.lift.is_empty():return
	var now:float=land.lift.h
	var delta:=move_toward(now,lift_goal,ROPE_SPEED*dt)-now
	if not is_zero_approx(delta):
		for p in game.players:
			if p.grounded and absf(now-p.pos.y)<.16 and A.in_rect(p.xy(),land.lift):
				p.pos.y+=delta
				p.velocity*=.823
		land.lift.h+=delta
		land.landmarks.cage.pos.y=land.lift.h
		if is_equal_approx(land.lift.h,lift_goal):
			game.signal_at("raise",land.landmarks.cage.pos)
			game.save_point()
func tick(game,dt:float):
	var land:A=game.land
	if land.custom:return
	_cage(game,dt)
	time+=dt
	brake=move_toward(brake,1. if solved.has("clutch") else 0.,dt*1.232)
	if solved.has("diverter"):
		if not darts.is_empty():darts.clear()
		return
	var act:=false
	for p in game.players:
		if p.pos.x>16. and p.pos.z> -33.:
			act=true
			break
	if not act:return
	var last:=rolling
	rolling=fposmod(time,DURATION)
	var stone:=boulder()
	if rolling<last:game.signal_at("swing",stone,"stone")
	if last<STROKE and rolling>=STROKE:game.signal_at("arrow_hit",stone,"stone")
	var targets:Array=game.players+game.foes
	for f in targets:
		if not f.alive() or absf(f.pos.x-65.)>2.1:continue
		if stone.distance_squared_to(f.center())<pow(1.37+f.radius,2.) and game._due(f,"boulder",1.123):
			game.strike(null,f,38,2,"roller",false,stone+Vector3.FORWARD*.423)
	for d in land.machines:
		if d.k!="plate":continue
		var v:float=delay.get(d.id,0.)
		if v>0.:
			delay[d.id]-=dt
			if v>=2.18 and delay[d.id]<2.18:
				game.signal_at("bow",d.start,d.id)
				for j in [-1,0,1]:
					var origin:Vector3=d.start+d.dir*.397+d.dir.cross(Vector3.UP)*.584*j
					serial+=1
					darts.append({"id":serial,"p":origin,"v":d.dir,"life":.82})
			continue
		for f in targets:
			if not f.alive() or not f.grounded:continue
			var r:Vector3=f.pos-d.pos
			if absf(r.x)<1.071 and absf(r.z)<1.021 and absf(r.y)<.384:
				delay[d.id]=2.52
				game.signal_at("raise",d.pos,d.id)
				if f.hero:game.require_hint(f,"iron","地砖下沉！侧移、跳跃或举盾避开弩箭。")
				break
	for j in range(darts.size()-1,-1,-1):
		var bolt:Dictionary=darts[j]
		var previous:Vector3=bolt.p
		bolt.p+=bolt.v*25.2*dt
		bolt.life-=dt
		if not land.clear(previous,bolt.p):
			game.signal_at("arrow_hit",previous,"dart")
			darts.remove_at(j)
			continue
		for f in targets:
			if not f.alive():continue
			var r:Vector3=bolt.p-f.pos
			if r.y>f.tall+.04 or r.y<-.032 or B.flat(r).length()>f.radius+.17:continue
			if game._due(f,"darts",.48):
				game.strike(null,f,14,1,"dart",false,bolt.p-bolt.v*.66)
			bolt.life=-1.
			break
		if bolt.life<=0.:
			game.signal_at("arrow_hit",bolt.p,"dart")
			darts.remove_at(j)
