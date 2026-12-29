extends SceneTree
const J=preload("res://core/journey.gd")
const F=J.Fighter
const C=J.Chronicle
const B=J.B
const A=J.Atlas
var failed:=0
var checks:=0
func ok(v:bool,msg:String):
	checks+=1
	if not v:
		printerr("FAIL ",msg)
		failed+=1
func tick(sim:J,steps:int,command:=""):
	for i in steps:
		var frame:=J.EMPTY.duplicate(true)
		if i==0 and command!="":frame.tap[command]=true
		sim.advance(1./60.,[frame])
		sim.events.clear()
func _init():
	var s=J.new(4)
	var p:F=s.players[0]
	var lore:C=s.story
	ok(s.land.townsfolk.size()==14,"cast")
	for region in C.ORDER:
		ok(not lore.done(s,region),"not complete "+region)
		ok(not lore.learn(s,C.AREAS[region].folk[0]),"unearned "+region)
	for d in s.land.townsfolk:
		var at:=B.flat(d.pos)
		ok(s.land.height(at)>A.VOID and absf(s.land.height(at)-d.pos.y)<.2,"floor "+d.name)
		ok(not s.land.blocked(at,d.pos.y,.21),"embedded "+d.name+"  "+str(at))
		ok(s.land.material(at) not in ["spike","lava","poison","void"],"hazard "+d.name)
		var reachable:=false
		for j in 16:
			var facing=Vector2.from_angle(j*PI/8)
			var pt:Vector2=at-facing*1.784
			var h:float=s.land.height(pt)
			if absf(h-d.pos.y)>.9 or s.land.blocked(pt,h,.341) or not B.safe(s.land.material(pt)):continue
			p.pos=B.v3(pt,h)
			p.yaw=B.bearing(facing)
			var act=s.nearby(p)
			if not act.is_empty() and act.k=="npc" and act.obj.id==d.id:
				s.interact(p)
				reachable=true
				break
		ok(reachable and lore.speaking==d.id,"speak "+d.name+" at "+str(d.pos))
		ok(lore.line().length()>6,"line "+d.id)
		if C.CAST[d.id].has("item"):
			var item=C.CAST[d.id].item
			var before:=p.count(item)
			ok(lore.give(s,d.id) and p.count(item)>=before,"receive "+d.id)
			ok(not lore.give(s,d.id),"one time "+d.id)
		lore.finish(s)
	for id in ["s0","s1","s2","w2","e2","knight","marshal","titan"]:
		s._damage(s.all[id],999999.,"test",p)
	for key in ["start","west","east"]:s.use_chest(p,s.land.landmarks[key])
	s.gears.use(s,p,s.land.landmarks.diverter)
	for k in C.ORDER:
		var id=C.AREAS[k].folk[0]
		lore.begin(s,p,s.land.landmarks[id])
		ok(lore.can_learn(s,id) and lore.learn(s,id),"unlock "+k)
		ok(not lore.learn(s,id),"no double "+k)
		lore.finish(s)
	var saved=s.serialize()
	for ending in ["moor","voices"]:
		var q=J.new(2,{},saved)
		ok(q.story.met.size()==14 and q.story.presents.size()==7 and q.story.seals.size()==7,"party records")
		ok(not q.story.decide(q,ending),"need steward")
		q.story.begin(q,q.players[0],q.land.landmarks.li)
		ok(q.story.decide(q,ending),"letter "+ending)
		ok(not q.story.decide(q,"voices"),"one choice")
		var loaded=J.new(1,{},q.serialize())
		ok(loaded.story.ending==ending and loaded.gears.solved.has("diverter"),"end restored")
		for npc in loaded.land.townsfolk:
			loaded.story.begin(loaded,loaded.players[0],npc)
			var quote:String=loaded.story.line()
			ok(quote==C.HOMECOMING[npc.id][0 if ending=="moor" else 1] and quote.length()>=9,"ending voice "+npc.name)
			ok(C.HOMECOMING[npc.id][0]!=C.HOMECOMING[npc.id][1] and not loaded.story.can_give(npc.id),"different reactions "+npc.name)
			loaded.story.finish(loaded)
	var session=J.new()
	session.story.seals=s.story.seals.duplicate()
	p=session.players[0]
	p.mp=100.
	tick(session,13,"jump")
	tick(session,3,"jump")
	ok(p.air_jump and p.mp<=89 and p.vy>5.41,"double jump")
	tick(session,3,"jump")
	ok(p.mp>87,"no free infinite jumps")
	tick(session,4,"roll")
	ok(p.air_step and p.invincible>0. and p.action=="glide","dash")
	tick(session,86)
	ok(p.grounded and not p.air_step and not p.air_jump,"landing")
	tick(session,4,"roll")
	ok(p.tags.get("ember",0.)>2.3,"burn")
	tick(session,45)
	p.poisoned=9.
	p.poison_tick=1.
	p.toxins=100.
	p.hp=55.
	p.mp=100.
	tick(session,71,"water")
	ok(p.hp==79. and p.toxins==.0 and p.poisoned==.0,"purify on full focus")
	p.cue("down",1.12)
	tick(session,14)
	tick(session,1,"jump")
	ok(p.action=="rise" and p.invincible>=.5,"ukemi")
	tick(session,80)
	var f:F=session.all.s0
	var guard:F=session.all.s1
	f.pos=p.pos+Vector3.FORWARD*2.
	guard.pos=f.pos+Vector3.RIGHT
	p.yaw=.0
	p.guard()
	var start:=guard.hp
	var reaction:=session.strike(f,p,11.,1,"swipe")
	ok(reaction=="parry" and guard.hp==start-18. and f.action=="stagger","echo")
	session._damage(p,99999.,"fall")
	ok(p.alive() and p.reborn and p.hp==ceilf(p.max_hp*.4),"one life")
	session._damage(p,99999.,"fall")
	ok(not p.alive(),"life depleted")
	session.respawn(p)
	p.pos=session.land.landmarks.base.pos+Vector3.RIGHT
	p.reborn=true
	session.light(session.land.landmarks.base,p)
	ok(not p.reborn,"camp")
	var old:=session.serialize()
	old.erase("chronicle")
	old.erase("machinery")
	old.heroes[0].erase("body_yaw")
	var old_game:=J.new(1,{},old)
	ok(old_game.story.met.is_empty() and old_game.players[0].body_yaw==old_game.players[0].yaw,"legacy slot")
	print("Seven Bells  ",checks," checks, ",failed," failures")
	quit(1 if failed else 0)
