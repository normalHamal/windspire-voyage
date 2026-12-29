## Headless playthrough using only movement, look, equipment, attacks and interactions.
## No position changes, stat overrides, AI changes or direct hit calls.
extends SceneTree
const J=preload("res://core/journey.gd")
const Vault=preload("res://core/vault.gd")
const F=J.Fighter
const B=J.B
const DT=1./60.
var game:J
var party:=1
var focus:F
var p:F
var count:=0
var trace:={}
var fail:=false
var frame:=0
var last:=0.
var last_goal:=""
var first_cost:=0
func _initialize():
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():party=clampi(int(args[0]),1,4)
	game=J.new(party)
	first_cost=Time.get_ticks_msec()
	p=game.players[0]
	for x in [
		["open","start"],["light","base"],["go",0,15],["go",.23,7],["duel","s0"],
		["duel","s1"],["duel","s2"],["light","cross"],
		["go",-10,0],["go",-20,0],["duel","w1"],["duel","w3"],["go",-27,.5],
		["duel","w2"],["open","west"],["go",-23,0],["go",-9,0],["light","cross"],
		["go",11,0],["go",20,0],["duel","e3"],["duel","e1"],["go",28,0],
		["heat"],["duel","e2"],["open","east"],["go",26,0],["go",15,0],
		["go",0,0],["light","cross"],["go",0,-6],["go",0,-12],["swing",0,-18.7],["swing",1,-26.2],
		["go",0,-30],["duel","knight"],["open","loot"],["light","altar"],["go",0,-45],
		["go",0,-58.5],["duel","titan"]]:
		if fail:break
		last_goal=str(x)
		last=game.elapsed
		match x[0]:
			"go":go(Vector2(x[1],x[2]))
			"open","light":touch(x[1])
			"duel":duel(x[1])
			"swing":bridge(x[1],x[2])
			"heat":
				rest()
				for i in 6:
					if p.quick=="ember":break
					step(p.front(),Vector2.ZERO,"quick")
				step(p.front(),Vector2.ZERO,"use")
		if fail:break
		count+=1
		print("OK %02d  %5.1fs  %s  hp %.0f mp %.0f  %s" % [count,game.elapsed,str(p.xy().snapped(Vector2(.1,.1))),p.hp,p.mp,x])
	print("events ",trace)
	print("Run ",count," stages, ",frame," ticks, ",p.stats," elapsed ",game.elapsed," cost ",Time.get_ticks_msec()-first_cost," ms")
	if not game.victory or p.count("sun")!=1 or game.land.unlocked!=2 or not game.land.elite_done:fail=true
	if not fail:
		var tmp:=OS.get_cache_dir()+"/wind_ending_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec())+"/"
		var vault:=Vault.new(tmp)
		if not vault.write("slot",party-1,game.serialize()):fault("writing victory slot")
		var saved:=vault.read("slot",party-1)
		if saved.is_empty():fault("reading victory slot")
		for file in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp+file)
		DirAccess.remove_absolute(tmp)
		var again:=J.new(party,{},saved)
		if not again.victory or again.players[0].count("sun")!=1:fail=true
		# The optional bell fortress is independent of the eleven Royal Road opponents.
		if again.foes.size()!=6 or again.fallen.size()!=11:fault("unexpected garrison")
		for f in again.foes:
			if not (f.id.begins_with("fort_") or f.id=="marshal"):fault("unrestored royal road")
		for teammate in again.players:
			print("P",teammate.index+1,"  ",teammate.stats,"  ",teammate.pos)
			if teammate.count("sun")!=1 or teammate.count("sigil")!=2 or teammate.pos.z> -54 or not teammate.alive() or teammate.stats.hits<1:fault("party completion")
	if not fail:print("Party ",party," completed all ",count," stages and restored victory")
	quit(1 if fail else 0)
func fault(why:String):
	if not fail:
		printerr("FAIL ",why," for ",last_goal,"  t ",game.elapsed," point ",p.pos," action ",p.action," ground ",p.ground," health ",p.hp," cause ",p.death_reason," note ",p.note)
		for member in game.players:print(member.id," ",member.pos," ",member.action," ",member.hp," ",member.stats)
		for f in game.foes:
			if f.alive() and p.pos.distance_to(f.pos)<21.:printerr("near ",f.id," ",f.pos," ",f.action," ",f.hp)
	fail=true
func as_input(hero:F,aim:Vector2,walk:Vector2,tap:String,held:String,extra:Dictionary)->Dictionary:
	var turn:=clampf(angle_difference(hero.yaw,B.bearing(aim)),-.109,.109) if aim.length()>.0001 else 0.
	var facing:=B.front(hero.yaw+turn)
	var local:=Vector2(walk.dot(Vector2(-facing.y,facing.x)),-walk.dot(facing))
	var cmd:={"tap":extra.duplicate(),"hold":{},"walk":local,"look":Vector2(turn,0.)}
	if held!="":cmd.hold[held]=true
	if tap!="":cmd.tap[tap]=true
	return cmd
func follow(hero:F,command:String,held:String)->Dictionary:
	if not hero.alive():return as_input(hero,hero.front(),Vector2.ZERO,"interact","",{})
	# Cross bridges and gateways before turning toward a target on the far side.
	var waypoint:=Vector2.INF
	if hero.pos.z>14.5 and p.pos.z>9.:
		waypoint=Vector2(J.SPAWNS[hero.index].x*.37,p.pos.z+.38)
	elif p.pos.z<8. and hero.pos.z>8.6:
		waypoint=Vector2(0.,7.5)
	elif p.pos.z< -45. and game.land.elite_done and hero.pos.z> -55.:
		waypoint=Vector2(0.,-43.5) if absf(hero.pos.x)>1.62 else Vector2(0.,-57.5)
	if waypoint!=Vector2.INF:
		var dir:=waypoint-hero.xy()
		return as_input(hero,dir,dir.normalized()*minf(1.,dir.length()),"","sprint",{})
	if focus!=null and focus.alive():
		var data:=combat_choice(hero,focus)
		return as_input(hero,data[0],data[1],data[2],data[3],{})
	var goal:=p.xy()+p.velocity*.15+Vector2([0.,.32,-.16,.12][hero.index],.08*hero.index)
	var delta:=goal-hero.xy()
	var move:Vector2=delta.normalized()*minf(1.,delta.length()*1.41)
	var speed:="sprint" if held=="sprint" or delta.length()>1.36 else ""
	return as_input(hero,delta,move,command if command in ["quick","use"] else "",speed,{})
func step(aim:Vector2,walk:=Vector2.ZERO,tap:="",held:="",extra:Dictionary={}):
	if fail:return
	var frames:=[as_input(p,aim,walk,tap,held,extra)]
	for i in range(1,party):frames.append(follow(game.players[i],tap,held))
	game.advance(DT,frames)
	for ev in game.events:
		if ev.k=="death":print("Death ",last_goal," ",ev.id," ",ev.p," ",game.all[ev.id].death_reason)
		trace[ev.k]=trace.get(ev.k,0)+1
	game.events.clear()
	frame+=1
	if not p.alive():fault("death")
	if game.elapsed-last>(95. if party>1 and focus and focus.kind=="boss" else 62.):fault("limit")
func rest():
	while not p.can_act() and not fail:step(p.front())
func go(at:Vector2,dist:=.32,run:=true):
	var initial:=game.elapsed
	var d0:=p.xy().distance_to(at)
	while not fail and p.xy().distance_to(at)>dist:
		if game.elapsed-initial>6.+d0*.53:
			fault("cannot reach "+str(at))
			break
		var v:=at-p.xy()
		var speed:=minf(1.,v.length()*.96)
		step(v,v.normalized()*speed,"","sprint" if run and v.length()>1.78 else "")
	var limit:=0
	while not fail and p.velocity.length()>.24 and limit<59:
		step(at-p.xy())
		limit+=1
func touch(id:String):
	var goal:Vector2=B.flat(game.land.landmarks[id].pos)
	go(goal,2.12)
	rest()
	for i in 32:step(goal-p.xy())
	step(goal-p.xy(),Vector2.ZERO,"interact")
	if id not in game.lamps and id not in game.opened:fault("interaction blocked")
func combat_choice(hero:F,f:F)->Array:
	var v:=f.xy()-hero.xy()
	var dist:=v.length()
	var aim:=absf(angle_difference(hero.yaw,B.bearing(v)))<.17
	var imminent:float=(B.MOVES[f.move][0]-f.elapsed) if f.action=="attack" else 2.
	var cmd:=""
	var hold:=""
	var reach:=1.47+f.radius if hero.weapon!="spear" else 2.25+f.radius
	var walk:=v.normalized() if dist>reach else Vector2.ZERO
	var defend:=imminent<.15 and imminent>-.21
	if defend and dist<7. and f.move!="quake" and aim:
		hold="guard"
	elif hero.can_act() and aim:
		if f.move=="quake" and imminent<=.24:cmd="jump"
		elif hero.hp<=55. and hero.mp>=40 and hero.shield_time<=0.:cmd="heal"
		elif hero.hp<=42. and hero.count("apple")>0:cmd="food"
		elif dist<7.9 and hero.skill_time<=0. and hero.mp>40. and not (f.guarding and f.guard_window>.01):cmd="skill"
		elif dist<reach+.32 and (f.guarding or f.action in ["down","stagger","break"]):cmd="heavy"
		elif dist<reach+.21 and (imminent>.51 or imminent<-.1):cmd="attack"
	elif hero.action=="attack" and dist<reach+.31 and imminent>.58:hold="attack"
	return [v,walk,cmd,hold]
func duel(id:String):
	var f:F=game.all[id]
	focus=f
	while not fail and f.alive():
		var data:=combat_choice(p,f)
		step(data[0],data[1],data[2],data[3])
	focus=null
	rest()
func bridge(i:int,z:float):
	var trap=game.land.hazards[i]
	for frame_idx in 180:
		var head:=J.Atlas.head_at(trap,game.local_time)
		if absf(head.x)<.24:break
		step(Vector2.UP)
	go(Vector2(0,z))

