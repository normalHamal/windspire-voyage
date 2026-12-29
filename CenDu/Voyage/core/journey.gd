## Fixed-step adventure. No dependency on a viewport, an input device or real wall time.
extends RefCounted
const B=preload("res://core/book.gd")
const A=preload("res://core/arsenal.gd")
const Chronicle=preload("res://core/chronicle.gd")
const Clockwork=preload("res://core/clockwork.gd")
const Atlas=preload("res://core/atlas.gd")
const Fighter=preload("res://core/fighter.gd")
const EMPTY={"walk":Vector2.ZERO,"look":Vector2.ZERO,"hold":{},"tap":{}}
const SPAWNS=[Vector2.ZERO,Vector2(1.42,0),Vector2(-1.42,0),Vector2(0,1.41)]
var land:Atlas
var gears:=Clockwork.new()
var story:=Chronicle.new()
var players:Array=[]
var foes:Array=[]
var all:Dictionary={}
var arrows:Array=[]
var events:Array=[]
var elapsed:=0.
var local_time:=0.
var id_counter:=0
var opened:Dictionary={}
var fallen:Dictionary={}
var lamps:Dictionary={}
var stash:Dictionary={}
var reserves:Array=[]
var victory:=false
var pending_save:=false
var since_save:=0.
var combat:=0
var intensity:=0.
var limit:=1
var first_visit:=true
var help:=true
var lost:=false
var targets:Dictionary={}
var rain:=0.
var notes_seen:Dictionary={}
var cleared_time:=0.
var hitstop:=0.
var active_time:=0.

func _init(n:int=1,plans:Dictionary={},save:Dictionary={}):
	limit=clampi(n,1,4)
	land=Atlas.new(save.get("plan",plans))
	gears.restore(land,save.get("machinery",{}))
	story.populate(land,save.get("chronicle",{}))
	if land.landmarks.has("cage"):land.landmarks.cage.pos.y=land.lift.h
	if not save.is_empty():
		opened=save.opened.duplicate()
		fallen=save.fallen.duplicate()
		lamps=save.lamps.duplicate()
		stash=save.stash.duplicate()
		reserves=save.heroes.duplicate(true)
		elapsed=save.time
		local_time=save.clock
		victory=save.victory
		notes_seen=save.get("notes",{}).duplicate()
		first_visit=false
	land.unlocked=int(stash.get("sigil",0))
	land.elite_done=fallen.has("knight")
	for i in limit:
		var p:Fighter=Fighter.new().setup(i,land.safe_spawn(land.spawn,SPAWNS[i]),land.spawn_angle)
		if i<reserves.size():
			p.restore(reserves[i])
			if p.alive() and (land.blocked(p.xy(),p.pos.y,p.radius) or land.height(p.xy())<=Atlas.VOID or p.pos.y<land.height(p.xy())-.4):
				p.pos=spawn_for(p)
			p.grounded=absf(p.pos.y-land.height(p.xy()))<.12
			p.invincible=1.
		else:
			for k in stash:p.give(k,stash[k])
			if not players.is_empty() and not lamps.is_empty():
				p.checkpoint=players[0].checkpoint
				p.pos=spawn_for(p)
		p.ground=land.material(p.xy())
		all[p.id]=p
		players.append(p)
	for e in land.enemies:
		if fallen.has(e.id):continue
		var f:Fighter=Fighter.new().setup_enemy(e,limit)
		if f.id=="marshal":f.label="司钟长 · 沃铎"
		if save.get("foes",{}).has(f.id):
			var info=save.foes[f.id]
			f.hp=ceilf(f.max_hp*float(info.ratio))
			f.damage_trail=f.hp
			var at:=B.unserial(info.pos)
			var h:=land.height(B.flat(at))
			if h>Atlas.VOID and not land.blocked(B.flat(at),h,f.radius):f.pos=B.v3(B.flat(at),h)
			f.yaw=info.yaw
			f.pattern=int(info.pattern)
			f.enraged=info.enraged
		all[f.id]=f
		foes.append(f)
	refresh_targets()

func serialize()->Dictionary:
	var heroes:=reserves.duplicate(true)
	for i in players.size():
		if i>=heroes.size():heroes.append(players[i].snapshot())
		else:heroes[i]=players[i].snapshot()
	var alive:={}
	for f in foes:
		if f.alive():alive[f.id]={"ratio":f.hp/f.max_hp,"pos":B.serial(f.pos),"yaw":f.yaw,"pattern":f.pattern,"enraged":f.enraged}
	return {"plan":land.plans.duplicate(true),"heroes":heroes,"foes":alive,"time":elapsed,"clock":local_time,
		"opened":opened.duplicate(),"fallen":fallen.duplicate(),"lamps":lamps.duplicate(),"stash":stash.duplicate(),
		"victory":victory,"notes":notes_seen.duplicate(),"players":limit,"when":Time.get_unix_time_from_system(),
		"chronicle":story.snapshot(),"machinery":gears.save(land),"area":Atlas.NAMES.get(land.region(players[0].xy()),"云海")}
func signal_at(k:String,pos:Vector3,id:="",extra:Dictionary={}):
	events.append({"k":k,"p":pos,"id":id,"data":extra})
func notify(p:Fighter,t:String,sound:="fail"):
	p.tip(t,1.74)
	if not sound.is_empty():signal_at(sound,p.pos,p.id)
func save_point():
	pending_save=true
	since_save=0.

func refresh_targets():
	targets.clear()
	if land.custom:
		for c in land.boxes:
			if not opened.has(c.id):targets[c.id]={"p":c.pos,"name":"宝箱"}
		return
	story.advance_route(self)
	if story.tracked!="" and land.landmarks.has(story.tracked):
		var objective_id:=story.tracked
		var place:Dictionary=land.landmarks[objective_id]
		var target_name:String=place.get("name",place.get("label","回信线索"))
		var point:Vector3=place.pos
		if all.has(objective_id):
			point=all[objective_id].pos
			target_name=all[objective_id].label
			if objective_id in ["w2","e2"]:target_name=("沉翠" if objective_id=="w2" else "霜烬")+"风印守卫"
			elif story.route=="court":
				var n:=1
				for id in ["s0","s1","s2"]:
					if fallen.has(id):n+=1
				target_name+="   %d / 3"%n
		elif objective_id=="start":target_name="初风台行装箱"
		elif objective_id=="west":target_name="沉翠风印"
		elif objective_id=="east":target_name="霜烬风印"
		targets[objective_id]={"p":point,"name":target_name}
		return
	if not opened.has("start") and not opened.has("west") and not opened.has("east") and elapsed<95.:
		targets["start"]={"p":land.landmarks.start.pos,"name":"取出行装"}
	else:
		for k in ["west","east"]:
			if not opened.has(k):targets[k]={"p":land.landmarks[k].pos,"name":"沉翠风印" if k=="west" else "霜烬风印"}
	if not targets.is_empty():return
	if not land.elite_done:targets["knight"]={"p":land.landmarks.knight.pos,"name":"霜誓骑士"}
	elif not victory:targets["titan"]={"p":land.landmarks.titan.pos,"name":"缚风王"}

func objective(p:Fighter)->String:
	if land.custom:return "自由探索  ·  "+str(remaining())+" 名守卫"
	if story.tracked!="" and targets.has(story.tracked):
		var verb:="寻访" if Chronicle.CAST.has(story.tracked) else "追踪"
		return verb+"  ·  "+targets[story.tracked].name
	if p.region in Clockwork.CHAMBERS:
		if not fallen.has("marshal"):
			if p.region=="drain":return "沿南坡或检修链回到上层"
			if p.region=="bell":return "向东穿过三摆悬廊"
			if p.region=="forge":return "寻找北侧的滚石长阶"
			if p.region=="climb":return "沿阶梯两侧躲开滚石"
			return "登上钟王上庭，击败司钟长"
		if not gears.solved.has("diverter"):return "转动上庭西北的分流轮"
		if not gears.solved.has("counter"):return "去西侧解开升降笼"
		return "悬钟堡捷径已通"
	if victory:
		if not story.ending.is_empty():return Chronicle.EPILOGUES[story.ending].title+"  ·  自由探索"
		return "找守谱人黎昼回信" if story.can_choose() else "收集七地印信    %d / 7" % story.seals.size()
	if targets.has("start"):return "打开初风台的行装箱"
	if land.unlocked<2:return "收集两翼风印    %d / 2" % land.unlocked
	if not land.elite_done:
		if p.pos.z> -11.:return "穿过断风桥"
		if p.pos.z> -28.:return "避开摆斧与摆锤"
		return "击败霜誓骑士"
	return "前往圣所，击败缚风王"
func remaining()->int:
	var n:=0
	for f in foes:
		if f.alive():n+=1
	return n

func require_hint(p:Fighter,key:String,msg:String):
	var k:=p.id+key
	if help and not notes_seen.has(k):
		notes_seen[k]=true
		p.tip(msg,4.2)
func next_item(p:Fighter,step:int):
	var at:=B.QUICK.find(p.quick)
	for n in B.QUICK.size():
		at=posmod(at+step,B.QUICK.size())
		if p.count(B.QUICK[at])>0:
			p.quick=B.QUICK[at]
			p.tip("快捷补给  ·  "+B.label(p.quick)+"  ×"+str(p.count(p.quick)),1.33)
			signal_at("tick",p.pos,p.id)
			return
	notify(p,"补给已用完")
func equip(p:Fighter,key:String)->bool:
	if not p.can_act() or not p.alive():
		notify(p,"请回到战斗，等当前动作结束")
		return false
	if p.count(key)<=0:
		notify(p,"背包里没有"+B.label(key))
		return false
	var group:String=B.ITEMS[key][1]
	if group=="武器":
		p.weapon=key
		p.cue("swap",.29)
		p.combo=0
	elif p.slots.has(group):
		if group in B.REMOVABLE and p.slots[group]==key:
			p.slots[group]=""
			p.cue("swap",.23)
			notify(p,"已卸下  ·  "+B.label(key),"gear")
			return true
		p.slots[group]=key
		if group=="护盾" and p.weapon=="bow":
			p.weapon="spear"
		p.cue("swap",.23)
	elif group=="补给":
		return consume(p,key)
	else:
		notify(p,"随身携带时自动生效","tick")
		return false
	notify(p,"已装备  ·  "+B.label(key),"gear")
	return true
func consume(p:Fighter,key:String)->bool:
	if not p.can_act() or not p.alive() or not B.TIMERS.has(key):return false
	if p.count(key)<=0:
		notify(p,B.label(key)+"已用完")
		return false
	if (key=="water" and p.mp>=B.MANA-.1 and not _can_purify(p)) or (key=="apple" and p.hp>=p.max_hp-.1):
		notify(p,"灵力已满" if key=="water" else "生命已满","tick")
		return false
	p.item=key
	p.cue("eat" if key=="apple" else "drink",B.TIMERS[key][1])
	return true
func _can_purify(p:Fighter)->bool:
	return story.seals.has("fen") and (p.toxins>.0 or p.poisoned>.0)
func _consume(p:Fighter):
	var key:=p.item
	p.take(key)
	match key:
		"apple":p.hp=minf(p.max_hp,p.hp+36.)
		"water":
			p.mp=minf(B.MANA,p.mp+55.)
			if _can_purify(p):
				p.hp=minf(p.max_hp,p.hp+24.)
				p.toxins=.0
				p.poisoned=.0
				p.tags.cure=2.48
				signal_at("bless",p.pos,p.id)
		"cure":
			p.poisoned=0.
			p.toxins=0.
			p.tags.cure=18.
		"tonic":p.tags.tonic=20.
		"ember":p.tags.ember=25.
	signal_at("bite" if key=="apple" else "drink",p.eye(),p.id)
	signal_at("heal",p.pos,p.id,{"name":B.label(key)})
	p.tip("使用  ·  "+B.label(key),1.6)

func _share(key:String,n:int):
	stash[key]=int(stash.get(key,0))+n
	for q in players:q.give(key,n)
	for i in range(limit,reserves.size()):
		var q=Fighter.new().setup(i,land.spawn,0.)
		q.restore(reserves[i])
		q.give(key,n)
		reserves[i]=q.snapshot()
func use_chest(p:Fighter,d:Dictionary)->bool:
	if opened.has(d.id):
		notify(p,"宝箱已经开启","tick")
		return false
	if d.guard!="" and not fallen.has(d.guard):
		notify(p,"先击败守箱的"+all[d.guard].label)
		return false
	var prizes:Dictionary=B.PRIZES.get(d.prize,{d.prize:1})
	opened[d.id]=true
	for k in prizes:_share(k,prizes[k])
	land.unlocked=int(stash.get("sigil",0))
	for q in players:
		q.pickup=[]
		q.pickup_time=5.4
		for k in prizes:q.pickup.append([k,prizes[k]])
		if d.id=="start":q.tip("背包里可切换长靴与护符",3.7)
		if prizes.has("sigil"):
			q.tip("断风桥的封印解除了" if land.unlocked>=2 else "找到了一枚风印",4.)
	if land.unlocked>=2 and prizes.has("sigil"):
		signal_at("gate",land.position(0,-9.5),p.id)
	signal_at("chest",d.pos,d.id)
	save_point()
	refresh_targets()
	return true
func nearby(p:Fighter)->Dictionary:
	if not p.alive():return {}
	var best:={}
	var dist:=3.24
	for group in [players,land.boxes,land.markers,land.fixtures,land.townsfolk]:
		for o in group:
			var kind:="camp"
			var name:="点亮风灯"
			if o is Fighter:
				if o==p or o.alive() or o.elapsed<.75:continue
				kind="ally"
				name="救起 "+o.label
			elif o.has("name"):
				kind="npc"
				name="交谈  ·  "+o.name
			elif o.has("label"):
				kind="device"
				name=gears.label(land,o)
				if name=="":continue
			elif o.has("prize"):
				kind="chest"
				if opened.has(o.id):continue
				name="开启宝箱"
				if o.guard!="" and not fallen.has(o.guard):name="宝箱被封印"
			elif lamps.has(o.id):name="休整与存档"
			var delta:Vector3=o.pos-p.pos
			var r:=delta.length()
			if r>3.02 or absf(delta.y)>1.7:continue
			var dot:=p.front().dot(B.flat(delta).normalized())
			if dot<.1 and r>1.38:continue
			if r-dot*.37<dist:
				dist=r-dot*.37
				best={"k":kind,"obj":o,"label":name}
	return best
func interact(p:Fighter):
	var q:=nearby(p)
	if q.is_empty():
		notify(p,"靠近并面向风灯、宝箱或倒下的同伴","")
		return
	var d=q.obj
	match q.k:
		"npc":story.begin(self,p,d)
		"device":gears.use(self,p,d)
		"chest":use_chest(p,d)
		"camp":
			if combat>0 and _closest_foe(p,6.)!=null:
				notify(p,"附近还有敌人")
				return
			light(d,p)
		"ally":
			respawn(d,p.pos)
			p.tip("已救起 "+d.label)
func light(d:Dictionary,p:Fighter):
	var first:=not lamps.has(d.id)
	lamps[d.id]=true
	for q in players:
		if q==p or first:q.checkpoint=d.id
		if q.pos.distance_to(d.pos)<5.5 and q.alive():
			q.reborn=false
			q.hp=q.max_hp
			q.mp=B.MANA
			q.poisoned=0.
			q.toxins=0.
			q.bag.water=maxi(3,q.count("water"))
			q.bag.arrow=maxi(24,q.count("arrow"))
			q.bag.apple=maxi(2,q.count("apple"))
			q.tip("已休整  ·  风灯记录了你的足迹",3.1)
			signal_at("heal",q.pos,q.id)
	signal_at("lamp",d.pos,d.id)
	save_point()
func spawn_for(p:Fighter)->Vector3:
	var origin:=land.spawn
	if lamps.has(p.checkpoint) and land.landmarks.has(p.checkpoint):
		origin=land.landmarks[p.checkpoint].pos+Vector3(1.55,0,.41)
	return land.safe_spawn(origin,SPAWNS[p.index])
func warp(p:Fighter,id:String)->String:
	if not (lamps.has(id) and land.landmarks.has(id)):return "尚未点亮这处风灯"
	if combat>0:return "战斗中无法传送"
	if not p.alive() or not p.can_act():return "现在还不能传送"
	p.checkpoint=id
	p.pos=spawn_for(p)
	p.last_safe=p.pos
	p.velocity=Vector2.ZERO
	p.knock=Vector2.ZERO
	p.vy=0.
	p.grounded=true
	p.lock=""
	p.cue("idle")
	p.pitch=-.09
	p.invincible=1.5
	p.zone_time=2.3
	p.tip("抵达风灯")
	signal_at("revive",p.pos,p.id)
	save_point()
	p.region=land.region(p.xy())
	return ""
func respawn(p:Fighter,at=null):
	p.pos=spawn_for(p) if at==null else land.safe_spawn(at,Vector2(1.,.64))
	p.hp=p.max_hp if at==null else p.max_hp*.57
	p.max_hp=maxf(p.hp,p.max_hp)
	p.damage_trail=p.hp
	p.mp=100.
	p.poisoned=0.
	p.toxins=0.
	p.cue("rise",.64)
	# A rescue in the field does not replenish the once-per-camp seal.
	if at==null:p.reborn=false
	p.air_jump=false
	p.air_step=false
	p.invincible=2.35
	p.knock=Vector2.ZERO
	p.velocity=Vector2.ZERO
	p.vy=0.
	p.lock=""
	p.grounded=true
	p.last_safe=p.pos
	p.yaw=land.spawn_angle
	p.body_yaw=p.yaw
	p.pitch=-.08
	p.bag.water=maxi(1,p.count("water"))
	p.bag.arrow=maxi(12,p.count("arrow"))
	p.zone_time=2.2
	p.interact={}
	p.tip("回到风灯" if at==null and p.checkpoint!="" else "重新出发",1.9)
	lost=false
	signal_at("revive",p.pos,p.id)
	save_point()


func advance(dt:float,frames:Array):
	elapsed+=dt
	since_save+=dt
	if targets.has("start") and elapsed>95.:refresh_targets()
	if hitstop>0.:
		hitstop=maxf(0.,hitstop-dt)
		dt*=.12
	local_time+=dt
	active_time+=dt
	gears.tick(self,dt)
	var living:=0
	for i in players.size():
		var p:Fighter=players[i]
		var frame:Dictionary=frames[i] if i<frames.size() else EMPTY
		p.expire(dt)
		if p.alive():_play(p,dt,frame)
		elif p.elapsed>1.24 and ("interact" in frame.tap or "jump" in frame.tap or "attack" in frame.tap):
			respawn(p)
		if p.alive():living+=1
	combat=0
	for f in foes:
		f.expire(dt)
		if f.alive():_think(f,dt)
	for f in all.values():
		if not f.alive():continue
		_action(f,dt)
		if f.alive():_travel(f,dt)
	for f in all.values():
		if f.alive() and f.hit_ready():_connect(f)
	_flight(dt)
	_separate()
	# Keep a moving guardian in sync with the compass and the sheet map.
	if not land.custom:
		for id in targets:
			if all.has(id):targets[id].p=all[id].pos
	for p in players:
		if p.alive():
			_hazards(p,dt)
			p.interact=nearby(p)
			if p.ground=="void" and p.pos.y< -6.:_fatal(p,"坠入云海")
		else:p.interact={}
	lost=living==0
	intensity=move_toward(intensity,1. if combat>0 else 0.,dt*(.43 if combat>0 else .15))
	if victory:cleared_time+=dt
	if since_save>65. and combat==0 and not lost:
		save_point()
func _closest_foe(p:Fighter,r:float,aimed:=false):
	var best=null
	var dist:=r
	for e in foes:
		if not e.alive():continue
		var dv:Vector3=e.pos-p.pos
		var a:=dv.length()
		if a>r or absf(dv.y)>5.:continue
		var angle:=p.front().dot(B.flat(dv).normalized())
		if aimed and angle<.04:continue
		var value:=a+(1.-angle)*(6. if aimed else 0.)
		if value<dist and (not aimed or land.clear(p.eye(),e.center())):
			dist=value
			best=e
	return best
func _play(p:Fighter,dt:float,inp:Dictionary):
	var tap:Dictionary=inp.tap
	var hold:Dictionary=inp.hold
	var walk:Vector2=inp.walk
	var look:Vector2=inp.look
	if "jump" in tap and p.action=="down" and p.elapsed>=.18 and story.seals.has("keep"):
		p.cue("rise",.212)
		p.invincible=maxf(.56,p.invincible)
		p.knock*=.13
		p.tip("卸势",1.13)
		signal_at("raise",p.pos,p.id)
		return
	if "lock" in tap:
		if not p.lock.is_empty():p.lock=""
		else:
			var e=_closest_foe(p,22.,true)
			if e!=null:
				p.lock=e.id
				signal_at("lock",e.center(),p.id)
			else:notify(p,"视野内没有可锁定的敌人","")
	var locked=all.get(p.lock)
	if locked!=null and (not locked.alive() or p.pos.distance_to(locked.pos)>25.):
		p.lock=""
		locked=null
	if locked!=null:
		var v:Vector3=locked.center()-p.eye()+Vector3.UP*(locked.tall*.106)
		p.yaw=lerp_angle(p.yaw,B.bearing(B.flat(v)),1.-exp(-dt*14.))
		p.pitch=lerpf(p.pitch,atan2(v.y,B.flat(v).length()),1.-exp(-dt*12.))
	else:
		var mult:=.57 if p.action=="draw" else 1.
		p.yaw=wrapf(p.yaw+look.x*mult,-PI,PI)
		p.pitch=clampf(p.pitch+look.y*mult,-1.46,1.415)
	var wish:Vector2=(p.right()*walk.x-p.front()*walk.y).limit_length()
	var held:bool="guard" in hold
	p.repeating="attack" in hold and not held and p.weapon!="bow"
	if "crouch" in tap and p.grounded and p.can_act():
		p.crouched=not p.crouched
	elif "sprint" in hold and walk.length_squared()>.06:
		p.crouched=false
	if p.action=="recover" and p.elapsed>=.177 and (held or not tap.is_empty()):
		p.cue("idle")
	if p.weapon=="bow" and p.action=="draw" and ("roll" in tap or "guard" in tap):
		p.charge=0.
		p.cue("idle")
	if p.action=="guard" and not held:p.cue("idle")
	if held and p.can_guard() and p.action=="idle":
		p.guard(not p.last_guard)
		if not p.last_guard:signal_at("raise",p.eye(),p.id)
	p.last_guard=held
	# A short input queue keeps a late button press during recovery.
	for cmd in ["attack","heavy","roll","skill","heal","jump","use","water","food","cure","interact","next","prev","stick","spear","bow","sword"]:
		if cmd in tap:
			if cmd=="attack" and p.action=="attack" and A.LINKS.has(p.move) and not held:
				p.queued=mini(p.queued+1,2 if p.combo==1 else 1)
				p.buffer=0.
				break
			p.buffer=.251
			p.readied=cmd
			break
	if "quick" in tap:next_item(p,1)
	if "quick_prev" in tap:next_item(p,-1)
	if p.buffer>0. and (p.can_act() or (p.readied=="roll" and p.action=="attack" and p.ratio()>.78)):
		var cmd:=p.readied
		p.buffer=0.
		match cmd:
			"attack","heavy":
				if p.weapon=="bow":
					if p.count("arrow")>0:
						p.charge=0.
						p.cue("draw")
						signal_at("draw",p.eye(),p.id)
					else:notify(p,"羽箭用尽，前往风灯补充")
				elif cmd=="heavy" or held:_start_strike(p,A.HEAVY[p.weapon])
				else:_start_strike(p,A.CHAINS[p.weapon][p.combo])
			"roll":
				if p.grounded:
					p.tumble_dir=wish.normalized() if wish.length()>.11 else p.front()
					p.cue("roll",.535)
					if story.seals.has("kiln"):p.tags.ember=maxf(2.5,p.tags.get("ember",.0))
					signal_at("roll",p.pos,p.id)
				elif story.seals.has("bell") and not p.air_step:
					if p.mp>=16.:
						p.mp-=16.
						p.air_step=true
						p.tumble_dir=wish.normalized() if wish.length()>.11 else p.front()
						p.cue("glide",.353)
						p.invincible=maxf(.229,p.invincible)
						signal_at("wind",p.center(),p.id)
					else:notify(p,"折空需要 16 点灵力")
			"jump":
				if p.grounded:
					p.crouched=false
					p.vy=7.33
					p.grounded=false
					signal_at("jump",p.pos,p.id)
				elif story.seals.has("haven") and not p.air_jump:
					if p.mp>=12.:
						p.mp-=12.
						p.vy=7.23
						p.air_jump=true
						signal_at("jump",p.pos,p.id)
						signal_at("heal",p.pos,p.id)
					else:notify(p,"借风需要 12 点灵力")
			"skill":
				if p.mp>=30. and p.skill_time<=0.:
					p.attack("wind")
					p.mp-=30.
					p.skill_time=2.18
					signal_at("charge",p.pos,p.id)
				else:notify(p,"灵力不足，喝水补充" if p.mp<30. else "裂风正在冷却")
			"heal":
				if p.mp>=40. and p.shield_time<=0.:
					p.cue("sun",1.)
					p.mp-=40.
					p.shield_time=6.2
					signal_at("charge",p.pos,p.id)
				else:notify(p,"灵力不足，喝水补充" if p.mp<40. else "风佑正在冷却")
			"interact":interact(p)
			"food":consume(p,"apple")
			"water":consume(p,"water")
			"cure":consume(p,"cure")
			"use":consume(p,p.quick)
			"next","prev":equip(p,B.WEAPONS[posmod(B.WEAPONS.find(p.weapon)+(1 if cmd=="next" else -1),B.WEAPONS.size())])
			"stick","spear","bow","sword":equip(p,cmd)
	if p.action=="draw":
		if p.loose_after<0.:
			p.charge=clampf(p.elapsed/Fighter.PULL_TIME,0.,1.)
			if not "attack" in hold and not "heavy" in hold:
				p.loose_after=p.elapsed+maxf(0.,Fighter.PULL_TIME-p.elapsed)*Fighter.QUICK_LOOSE
		if p.loose_after>=0. and p.elapsed+1.e-7>=p.loose_after:p.attack("release")
	if p.action not in ["attack","sun"] and p.skill_time<=0.:
		p.mp=minf(B.MANA,p.mp+dt*2.24)
	p.sprinting="sprint" in hold and not p.crouched
	var speed:=6.12 if p.sprinting else lerpf(2.324,1.097,p.stance)
	if p.action=="guard":speed=lerpf(2.04,1.09,p.stance)
	elif p.action=="draw":speed=2.16
	elif p.action in ["eat","drink","sun"]:speed=1.1
	elif p.action=="attack":speed=.79 if p.move in A.CLIP else 1.48
	elif p.action=="recover":speed=1.46
	elif p.action in ["hurt","down","rise","stagger","break","block","parry","roll","glide"]:speed=0.
	if p.grounded and p.ground=="mud" and not (p.has("reed") or p.has("tonic")):speed*=.36
	var accel:=39. if p.grounded else 13.2
	if p.grounded and p.ground=="ice" and p.has("cleats"):
		accel=53.
	elif p.grounded and p.ground=="ice":
		accel=clampf(p.velocity.length()*1.47,2.55,6.28) if wish.length()<.11 else 13.25
	p.velocity=p.velocity.move_toward(wish*speed,dt*accel)
	p.lean=lerpf(p.lean,walk.x,1.-exp(-dt*7.))
	# The camera is free to orbit. A lock, shield or weapon aligns the torso to the sight line.
	var heading:=p.body_yaw
	var turn_rate:=14.5
	if p.action in ["roll","glide"]:
		heading=B.bearing(p.tumble_dir)
		turn_rate=37.
	elif p.action in ["attack","guard","draw","parry","block","sun"] or locked!=null:
		heading=p.yaw
		if p.action=="attack" and not locked and p.move in A.CLIP and not p.swing_target.is_empty():
			var foe:Fighter=all.get(p.swing_target)
			if foe!=null and foe.alive() and p.move not in ["wind","release"]:
				var diff:=angle_difference(p.yaw,B.bearing(foe.xy()-p.xy()))
				heading+=clampf(diff,-.625,.625)*(1.-smoothstep(.51,1.14,absf(diff)))
		turn_rate=29. if p.action=="attack" else 19.
	elif wish.length_squared()>.01 and p.action not in ["down","stagger","break","rise","hurt"]:
		heading=B.bearing(wish)
	p.body_yaw=wrapf(lerp_angle(p.body_yaw,heading,1.-exp(-dt*turn_rate)),-PI,PI)
func _start_strike(p:Fighter,move:String):
	p.attack(move)
	p.swing_target=""
	if p.lock!="":return
	var target=_closest_foe(p,4.82 if p.weapon=="spear" else 3.74,true)
	if target!=null:p.swing_target=target.id

func _think(f:Fighter,dt:float):
	var enemy=null
	var dist:=1000.
	var spec:Array=B.FOES[f.kind]
	for q in players:
		if not q.alive() or (q.pos.y<land.height(f.xy())-4.):continue
		if absf(q.pos.y-f.pos.y)>3.31 and (q.region=="drain" or (f.pos.x>35. and land.region(f.xy())=="drain")):continue
		var delta:float=q.pos.distance_to(f.pos)
		if delta<dist:
			enemy=q
			dist=delta
	var leash:float=spec[5]+(4.7 if f.aggro>0. else 0.)
	if f.kind in ["elite","boss"] and not land.custom and absf(f.spawn.z-(enemy.pos.z if enemy!=null else 99.))>spec[5]-.6:enemy=null
	if enemy==null or dist>leash or enemy.pos.distance_to(f.spawn)>leash*1.53:
		f.aggro=maxf(0.,f.aggro-dt*2.)
		if f.can_act() and f.action!="guard":
			var home:=f.spawn-f.pos
			if home.length()>.37:
				f.yaw=lerp_angle(f.yaw,B.bearing(B.flat(home)),1.-exp(-dt*5.))
				f.velocity=f.front()*1.86
			else:
				f.velocity=Vector2.ZERO
				f.yaw+=sin(local_time*.89+f.anim_seed)*dt*.157
		return
	var goal:Vector3=enemy.pos
	var v:=B.flat(goal-f.pos)
	var angle:=B.bearing(v)
	var ready:=f.can_act()
	var windup:bool=f.action=="attack" and f.elapsed<B.MOVES[f.move][0]*.61
	if ready or windup:
		f.yaw=lerp_angle(f.yaw,angle,1.-exp(-dt*(8.4 if ready else 4.8)))
	if f.aggro<=0. and not land.clear(f.center(),enemy.center()):return
	if f.aggro<=0.:
		signal_at("notice",f.pos,f.id)
		f.wait=.31
	f.aggro=3.6
	f.target=enemy.id
	combat=maxi(combat,3 if f.kind=="boss" else (2 if f.kind=="elite" else 1))
	f.wait=maxf(0.,f.wait-dt)
	if f.kind=="boss" and f.hp<=f.max_hp*.49 and not f.enraged and ready:
		f.enraged=true
		f.cue("roar",1.3)
		f.velocity=Vector2.ZERO
		f.invincible=.74
		signal_at("quake",f.pos,f.id,{"radius":4.})
		return
	if not ready or f.wait>0. or f.action=="guard":
		f.velocity=Vector2.ZERO
		return
	var reach:float=spec[6]
	var k:String=f.kind
	var action:String
	match k:
		"scout":action=["swipe","swipe","chop"][f.pattern%3]
		"guard":action=["cut","guard","bash","cleave","guard"][f.pattern%5]
		"archer":action="bolt"
		"elite":action=["guard","dash","cut","whirl","guard","cleave","bash"][f.pattern%7]
		"boss":
			var sequence:=["swing","smite","guard","rush","quake"] if not f.enraged else ["rush","swing","quake","guard","smite","swing","quake"]
			action=sequence[f.pattern%sequence.size()]
	if action=="dash":reach=5.25
	if action=="rush":reach=8.41
	if action=="quake":reach=6.34
	if action=="guard":reach=4.84
	if action=="guard" and f.kind=="elite" and f.pattern==0 and dist>=4.84:action="dash";reach=5.25
	var facing:=absf(angle_difference(f.yaw,angle))<.54
	if dist<=reach and f.cooldown<=0. and facing and land.clear(f.center(),enemy.center()):
		f.pattern+=1
		if action=="guard":
			f.guard(true)
			f.duration=1.18 if f.kind!="boss" else 1.46
			signal_at("raise",f.center(),f.id)
		else:
			f.attack(action)
			f.aim=enemy.center()
			signal_at("tell",f.center(),f.id,{"attack":action})
		f.velocity=Vector2.ZERO
		return
	var pace:float=spec[3]*(1.26 if f.enraged else 1.)
	if dist>reach*.93:
		var dir:=v.normalized()
		if k!="archer" or dist>reach or not land.clear(f.center(),enemy.center()):
			f.velocity=dir*pace
		else:f.velocity=Vector2.ZERO
	elif dist<5.9 and k=="archer":f.velocity=-v.normalized()*pace*.72
	elif f.cooldown>.12 and dist<reach and k!="boss":f.velocity=f.right()*sin(local_time*2.+f.anim_seed)*1.18
	else:f.velocity=Vector2.ZERO
	if f.velocity.length_squared()>.06:
		var desired:=f.velocity.normalized()
		var lead:=f.pos.y
		for offset in [0.,.62,-.62,1.17,-1.17,1.59,-1.59]:
			var dir:=desired.rotated(offset)
			if land.passable(f.xy()+dir*(f.radius+.24),lead,f.radius*.67,true):
				f.velocity=dir*f.velocity.length()
				return
		f.velocity=Vector2.ZERO

func _action(a:Fighter,dt:float):
	if a.action=="attack":
		var m:Array=B.MOVES[a.move]
		if a.elapsed+1.e-7>=a.start_hit and not a.connected:
			a.connected=true
			a.knock+=(B.front(a.body_yaw) if a.hero else a.front())*m[7]*3.32
			if a.move=="release" or a.move=="bolt":
				_shoot(a)
			elif a.move=="quake":
				signal_at("quake",a.pos,a.id,{"radius":m[5]})
			elif a.move=="wind":
				signal_at("wind",a.center(),a.id)
			else:
				signal_at("swish",a.center(),a.id,{"force":m[4],"angle":a.yaw,"move":a.move})
		if not a.hero and a.move=="bolt" and a.elapsed<m[0]*.8 and all.has(a.target):a.aim=all[a.target].center()
	elif a.action in ["eat","drink"] and not a.connected and a.elapsed>B.TIMERS[a.item][0]:
		a.connected=true
		_consume(a)
	elif a.action=="sun" and not a.connected and a.elapsed>.53:
		a.connected=true
		for p in players:
			if p.alive() and p.pos.distance_to(a.pos)<=7.25:
				p.hp=minf(p.max_hp,p.hp+25.)
				p.toxins=0.
				p.poisoned=0.
				p.tags.wind=5.
				signal_at("heal",p.pos,p.id)
		signal_at("bless",a.pos,a.id)
	if a.duration>0. and a.elapsed+1.e-7>=a.duration:
		if a.hero and a.action=="attack":
			var carry:=maxf(.0,a.elapsed-a.duration)
			var linked:=A.LINKS.has(a.move)
			if linked and (a.queued>0 or a.repeating) and a.buffer<=0.:
				a.queued=maxi(0,a.queued-1)
				_start_strike(a,A.LINKS[a.move])
				a.elapsed=carry
				return
			if a.move in A.RECOVER:
				a.combo=0
				a.cue("recover",19./30.,A.RECOVER[a.move])
				a.elapsed=carry
				return
			if a.repeating and a.move in ["bellfall","crush","lance"] and a.buffer<=0.:
				_start_strike(a,A.CHAINS[a.weapon][0])
				a.elapsed=carry
				return
		match a.action:
			"down":
				a.cue("rise",22./30 if a.hero else .76)
				a.invincible=maxf(a.invincible,.33)
			"roll":
				a.velocity*=.18
				a.cue("idle")
			_:
				if not a.hero:
					if a.action=="attack":a.cooldown=.34 if a.enraged else (.85 if a.kind=="archer" else .62)
					if a.action=="guard":a.cooldown=.07
					if a.action=="parry":a.cooldown=0.
				a.cue("idle")
func _travel(a:Fighter,dt:float):
	var at:=a.xy()
	var motion:=a.velocity+a.knock
	if a.action=="glide":
		a.vy=0.
		motion=a.tumble_dir*(10.46+3.44*sin(a.ratio()*PI))
	if a.action=="roll":
		motion=a.tumble_dir*(4.71+5.84*sin(a.ratio()*PI))
		if a.ground=="mud" and not (a.has("reed") or a.has("tonic")):motion*=.57
	a.knock=a.knock.move_toward(Vector2.ZERO,maxf(4.,a.knock.length()*8.8)*dt)
	var old:=a.pos
	var amount:=motion*dt
	var radius:=a.radius*.87
	for axis in 2:
		if absf(amount[axis])<.00001:continue
		var attempt:=at
		attempt[axis]+=amount[axis]
		if land.passable(attempt,a.pos.y,radius,not a.hero):
			at=attempt
		else:
			a.velocity[axis]=0.
			a.knock[axis]=0.
	a.pos.x=at.x
	a.pos.z=at.y
	var floor_y:=land.height(at)
	var was:=a.grounded
	a.vy-=19.72*dt
	a.pos.y+=a.vy*dt
	if not land.galleries.is_empty() and a.vy>.0:
		var cap:=land.clearance(at,old.y,a.tall)
		if a.pos.y>cap:
			a.pos.y=cap
			a.vy=.0
	if floor_y>Atlas.VOID and (a.pos.y<=floor_y or (was and a.pos.y-floor_y<.39)):
		if not was and a.vy< -3.:
			a.land=.264
			signal_at("step",a.pos,a.id,{"mat":land.material(at),"land":true})
		a.pos.y=floor_y
		a.vy=0.
		a.grounded=true
		a.air_jump=false
		a.air_step=false
	else:a.grounded=false
	if not a.hero and a.pos.y< -4.:
		a.pos=a.spawn
		a.vy=0.
	a.ground=land.material(at)
	var walked:=B.flat(a.pos-old).length()
	if a.grounded:
		a.walked+=walked
		a.step+=walked
		var stride:=1.84 if a.tall>2.5 else 1.61
		if a.hero:
			stride=.492 if a.crouched else (1.428 if a.velocity.length()>3.15 else .7245)
			if a.action in ["idle","guard","draw","swap","eat","drink"]:
				a.foot_phase=fposmod(a.foot_phase+walked/(stride*2.),1.)
		if a.step>=stride and a.action in ["guard","idle","draw","attack","swap","eat","drink"]:
			a.step=fposmod(a.step,stride)
			a.step_side=not a.step_side
			signal_at("step",a.pos,a.id,{"mat":a.ground,"land":false,"side":a.step_side})
	if a.hero:
		var id:=land.region(at)
		if a.region!=id and id!="wild":
			a.zone_time=2.8 if not a.region.is_empty() else 0.
			a.region=id
			if not land.custom:story.regions[Chronicle.realm(id)]=true
		if a.grounded and B.safe(a.ground) and a.action!="down" and a.knock.length()<.69:
			a.last_safe_time+=dt
			if a.last_safe_time>.55 and land.height(at+a.front()*.52)>Atlas.VOID and land.height(at-a.front()*.52)>Atlas.VOID:
				a.last_safe=a.pos
				a.last_safe_time=0.
		else:a.last_safe_time=0.
func _separate():
	var units:=all.values()
	for i in units.size():
		var a:Fighter=units[i]
		if not a.alive() or a.action=="roll":continue
		for j in range(i):
			var b:Fighter=units[j]
			if not b.alive() or b.action=="roll" or (a.hero and b.hero):continue
			var d:=a.xy()-b.xy()
			var min_d:=a.radius+b.radius
			if d.length_squared()>=min_d*min_d or absf(a.pos.y-b.pos.y)>1.21:continue
			var dir:=(d.normalized() if d.length()>.005 else Vector2.RIGHT)*(min_d-d.length())
			for actor in [a,b]:
				var who:Fighter=actor
				var v:=who.xy()+dir*(.52 if who==a else -.52)
				if land.passable(v,who.pos.y,who.radius*.9,true):
					who.pos.x=v.x
					who.pos.z=v.y


func _connect(a:Fighter):
	var m:Array=B.MOVES[a.move]
	if a.move in ["release","bolt"]:return
	for victim in (foes if a.hero else players):
		var b:Fighter=victim
		if not b.alive() or a.hit_ids.has(b.id):continue
		var v:=b.xy()-a.xy()
		var dist:=v.length()
		if dist>m[5]+b.radius:continue
		if a.move=="quake":
			if b.pos.y>a.pos.y+.56:continue
		elif absf(b.pos.y-a.pos.y)>1.39:continue
		var point:=Vector3.INF
		if a.hero and a.move in A.edges:
			point=A.contact(a,b,a.previous_time)
			if not point.is_finite():continue
		else:
			if a.front().dot(v.normalized())<cos(deg_to_rad(m[6]))-b.radius/maxf(dist,1.)*.65:continue
			if a.hero and absf(a.pitch)>.97 and a.move!="wind" and dist>1.55 and b.tall<2.7:continue
		if not land.clear(a.center(),b.center()):continue
		a.hit_ids[b.id]=true
		var source:=a.move
		strike(a,b,m[3],m[4],source,false,Vector3.ZERO,point)
		if a.action!="attack":break
func _shoot(a:Fighter):
	id_counter+=1
	var p:=a.nock() if a.hero else a.eye()-Vector3.UP*.065
	var speed:=31.+a.charge*26. if a.hero else 17.5
	var aim:=a.facing()
	if not a.hero:
		var r:=a.aim-p
		r.y+=2.92*pow(r.length()/speed,2.)
		aim=r.normalized()
	elif a.lock!="" and all.has(a.lock):
		var r:Vector3=all[a.lock].center()-p
		r.y+=2.92*pow(r.length()/speed,2.)+all[a.lock].tall*.11
		aim=r.normalized()
	if a.hero:a.take("arrow")
	var bolt={"id":"arrow"+str(id_counter),"from":a.id,"pos":p,"v":aim*speed,"power":a.charge,"life":3.1}
	if a.hero:bolt.launch=maxf(.0,a.elapsed-a.start_hit)
	arrows.append(bolt)
	signal_at("bow",p,a.id)
func _flight(dt:float):
	for i in range(arrows.size()-1,-1,-1):
		var d:Dictionary=arrows[i]
		var a:Fighter=all[d.from]
		var point:Vector3=d.pos
		var fly:=dt
		var start:=point
		if d.has("launch"):
			# Sweep the seated shaft before integrating the projectile, so even a
			# target hugging a wall cannot be hit through it by a point-blank shot.
			start+=d.v.normalized()*.784
			fly=minf(dt,d.launch)
			d.erase("launch")
		var end:Vector3=start+d.v*fly-Vector3.UP*2.92*fly*fly
		d.v.y-=5.84*fly
		var len2:=maxf(.00001,(end-point).length_squared())
		d.life-=fly
		if not land.clear(point,end) or land.height(B.flat(end))>=end.y:
			d.life=0.
			signal_at("arrow_hit",end,a.id)
		if d.life>0.:
			for enemy in (foes if a.hero else players):
				var b:Fighter=enemy
				if not b.alive():continue
				var along:=clampf((b.center()-point).dot(end-point)/len2,0.,1.)
				var center:=point.lerp(end,along)
				if B.flat(center-b.pos).length()>b.radius+.138 or center.y<b.pos.y-.03 or center.y>b.pos.y+b.tall+.125:continue
				var crit:=a.hero and center.y>b.pos.y+b.tall*.79
				var value:float=roundf((14.+26.*d.power)*(1.57 if crit else 1.)) if a.hero else 12.
				var result:=strike(a,b,value,1 if d.power>.82 else 0,"arrow",crit)
				if result=="parry" and a.alive():
					d.from=b.id
					d.v=(a.center()-center).normalized()*39.
					d.power=1.
					d.life=1.8
				else:d.life=0.
				break
		d.pos=end
		if d.life<=0.:arrows.remove_at(i)

func contact_at(a:Fighter,b:Fighter)->Vector3:
	var p:=b.center()
	if a!=null:
		p.y+=clampf(a.center().y-p.y,-.14,.52)
		p+=B.v3((a.xy()-b.xy()).normalized()*b.radius*.77)
	return p
func strike(a:Fighter,b:Fighter,harm:float,power:int,source:String,critical:=false,origin:=Vector3.ZERO,impact_point:=Vector3.INF)->String:
	if not b.alive() or b.invincible>0. or (b.action=="roll" and b.elapsed>.074 and b.elapsed<.407):return "miss"
	var place:=impact_point if impact_point.is_finite() else contact_at(a,b)
	var from:=B.flat((a.pos if a!=null else origin)-b.pos).normalized()
	if from.length_squared()<.02:from=b.front()
	var front:=b.front().dot(from)>.07
	var melee:=not source in ["arrow","axe","hammer","quake","wind"]
	var defend:=b.guarding and front and b.can_guard() and source!="quake"
	var att_id:=a.id if a!=null else source
	var result:={"force":power,"by":att_id,"crit":critical,"dir":from,"source":source}
	b.hit_from=from
	b.force=power
	if defend and b.guard_window>0. and a!=null and source!="wind":
		b.cue("parry",.345)
		b.guard_window=0.
		b.invincible=.34
		b.stats.parries+=1
		b.mp=minf(B.MANA,b.mp+12.)
		if melee and a.alive():
			a.force=2
			a.hit_from=-from
			a.cue("stagger",1.33 if a.hero else 1.87)
			a.knock=from*(4.5 if a.kind=="boss" else 7.)
			a.flash=.15
			a.velocity=Vector2.ZERO
			a.recoil=.61
		if b.hero and story.seals.has("court"):
			signal_at("wind",place,b.id)
			for enemy in foes:
				if enemy.alive() and enemy.pos.distance_to(b.pos)<=4.5 and land.clear(b.center(),enemy.center()):
					enemy.flash=.16
					signal_at("hit",enemy.center(),enemy.id,{"by":b.id,"force":1,"crit":false,"dir":b.front(),"source":"echo","damage":18})
					_damage(enemy,18.,"回响",b)
		signal_at("parry",place,b.id,result)
		hitstop=.12
		return "parry"
	var cracked:=defend and not b.hero and (power==2 or source=="wind")
	if defend and not cracked:
		var force:=maxi(0,power-int(b.has("ward")))
		b.force=force
		var force_info:Array=B.IMPULSE[force]
		b.cue("block",force_info[1])
		b.guard_window=0.
		b.knock=-from*force_info[2]*.46
		b.stats.blocks+=1
		b.recoil=force_info[1]
		b.invincible=minf(.22,force_info[1])
		result.force=force
		var chip:=ceilf(harm*.10) if b.hero and not b.has("mirror") else 0.
		if chip>0.:_damage(b,chip,"格挡消耗",a)
		if a!=null and melee:a.knock=from*(1.16+power*.6)
		signal_at("block",place,b.id,result)
		hitstop=force_info[5]*.79
		return "block"
	if a!=null:
		a.stats.hits+=1
		if a.hero and source!="wind":a.mp=minf(B.MANA,a.mp+3.)
	var force_level:=power
	var poise:=b.kind=="boss" and not cracked and b.action=="attack" and b.move in ["quake","smite","rush"]
	if not b.hero:
		b.aggro=6.
		if b.kind=="boss" and not cracked:force_level=maxi(0,power-1)
	if b.has("wind"):harm*=.48
	if cracked:harm*=.78
	if b.action=="stagger":harm*=1.32
	var value:=maxf(1.,roundf(harm))
	result.damage=value
	b.flash=.139
	b.danger=.32
	b.force=force_level
	var impact:Array=B.IMPULSE[force_level]
	b.recoil=impact[0]
	hitstop=impact[5]
	signal_at("break" if cracked else "hit",place,b.id,result)
	if _damage(b,value,a.label if a!=null else {"axe":"断风摆斧","hammer":"坠星摆锤","roller":"铸铁滚石","dart":"连发弩箭"}.get(source,"机关"),a):return "dead"
	if b.hero:b.invincible=.35 if power==0 else (.55 if power==1 else 1.18)
	elif b.kind in ["elite","boss"]:b.invincible=.105
	if not poise:
		b.velocity=Vector2.ZERO
		b.knock=-from*impact[2]*(.4 if b.kind in ["boss","elite"] else 1.)
		if cracked:b.cue("break",1.19)
		elif force_level==2:
			b.cue("down",impact[0])
			b.vy=2.19
			b.grounded=false
		else:b.cue("hurt",impact[0])
	return "break" if cracked else "hit"

func _damage(p:Fighter,n:float,reason:String,slayer:Fighter=null)->bool:
	if not p.alive():return true
	p.hp=maxf(0.,p.hp-n)
	p.trail_delay=.3
	if p.hp>0.:return false
	if p.hero and story.seals.has("spire") and not p.reborn:
		p.reborn=true
		p.hp=ceilf(p.max_hp*.4)
		p.damage_trail=p.hp
		p.poisoned=.0
		p.toxins=.0
		p.pos=land.safe_spawn(p.last_safe)
		if land.height(p.xy())<=Atlas.VOID or not B.safe(land.material(p.xy())):p.pos=spawn_for(p)
		p.grounded=true
		p.knock=Vector2.ZERO
		p.velocity=Vector2.ZERO
		p.vy=.0
		p.lock=""
		p.cue("rise",.451)
		p.invincible=2.03
		p.tip("归航  ·  风灯接住了你",3.)
		signal_at("revive",p.pos,p.id)
		return true
	p.cue("dead")
	p.guarding=false
	p.stats.deaths+=1
	p.death_reason=reason
	p.velocity=Vector2.ZERO
	p.knock=Vector2.ZERO
	if p.hero:
		signal_at("death",p.pos,p.id)
	else:
		fallen[p.id]=true
		if slayer!=null:slayer.stats.kills+=1
		for a in players:
			if a.lock==p.id:a.lock=""
			a.give("arrow",4 if p.kind=="archer" else 2)
			if p.kind in ["elite","guard"]:a.give("apple",1)
		if p.id=="knight":
			land.elite_done=true
			signal_at("gate",land.position(0,-48.),p.id)
			for a in players:a.tip("圣所已开启  ·  取走骑士的宝箱",4.1)
		if p.id=="titan" and not victory:
			victory=true
			_share("sun",1)
			signal_at("victory",p.pos,p.id)
		signal_at("fallen",p.center(),p.id,{"large":p.kind in ["elite","boss"]})
		refresh_targets()
		save_point()
	return true
func _fatal(p:Fighter,reason:String):
	if p.count("feather")>0:
		p.take("feather")
		p.pos=land.safe_spawn(p.last_safe)
		if land.height(p.xy())==Atlas.VOID or not B.safe(land.material(p.xy())):p.pos=spawn_for(p)
		p.grounded=true
		p.velocity=Vector2.ZERO
		p.knock=Vector2.ZERO
		p.vy=0.
		p.invincible=1.3
		p.cue("rise",.37)
		p.tip("不落之羽替你挡下一劫",3.2)
		signal_at("revive",p.pos,p.id)
	else:_damage(p,p.hp,reason)
func _hazards(p:Fighter,dt:float):
	if p.grounded:
		match p.ground:
			"spike":
				if not p.has("tonic"):
					_fatal(p,"致命钉刺")
					return
			"lava":
				if not p.has("ember"):
					if _damage(p,dt*(2.7 if p.has("cinder") else 27.),"熔岩灼烧"):return
					p.danger=.15
					if _due(p,"lava",.36):signal_at("burn",p.pos,p.id)
			"poison":
				if not (p.has("jade") or p.has("cure")) and p.poisoned<=0.:
					p.toxins=minf(100.,p.toxins+dt*29.)
					if p.toxins>=99.99:
						p.poisoned=13.
						p.poison_tick=.4
						p.tip("中毒了！使用解毒露",3.6)
						signal_at("toxic",p.pos,p.id)
	if p.poisoned>0.:
		p.poisoned=maxf(0.,p.poisoned-dt)
		p.poison_tick-=dt
		if p.poison_tick<=0.:
			p.poison_tick=1.
			if _damage(p,4.,"毒素侵蚀"):return
			p.danger=.16
			signal_at("poison",p.pos,p.id)
		if p.poisoned<=0.:p.toxins=0.
	elif p.ground!="poison" or p.has("jade") or p.has("cure"):
		p.toxins=maxf(0.,p.toxins-dt*(45. if p.has("jade") else 12.))
	for d in land.hazards:
		if d.pos.distance_to(p.pos)>6.5:continue
		var head:=gears.head(d) if d.has("room") else Atlas.head_at(d,local_time)
		var delta:Vector3=(head-p.pos).rotated(Vector3.UP,-d.angle)
		var hammer:bool=d.k=="hammer"
		if absf(delta.x)>(1.04 if hammer else .79) or absf(delta.z)>(.92 if hammer else 1.02):continue
		if delta.y<-.61 or delta.y>p.tall+.41:continue
		if _due(p,d.id,.94):
			var dir:=(gears.head(d,-.064) if d.has("room") else Atlas.head_at(d,local_time-.064))-head
			var from:=p.pos+B.v3(B.flat(dir).normalized())+Vector3(0,1,0)
			strike(null,p,34 if hammer else 24,2 if hammer else 1,d.k,false,from)
func _due(p:Fighter,k:String,delay:float)->bool:
	if p.used.get(k,0.)>local_time:return false
	p.used[k]=local_time+delay
	return true

