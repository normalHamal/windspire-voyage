## A compact state machine for a player or a guardian. Visuals only read this state.
extends RefCounted
const B=preload("res://core/book.gd")
const A=preload("res://core/arsenal.gd")
var id:=""
var kind:="hero"
var index:=-1
var label:=""
var hero:=false
var villager:=false
var air_jump:=false
var air_step:=false
var reborn:=false
var wake:=0.
var body_yaw:=0.
var radius:=.33
var tall:=1.839
var spawn:=Vector3.ZERO
var pos:=Vector3.ZERO
var xyz:=Vector3.ZERO
var velocity:=Vector2.ZERO
var knock:=Vector2.ZERO
var vy:=0.
var yaw:=0.
var pitch:=-.056
var grounded:=true
var ground:="grass"
var region:=""
var last_safe:=Vector3.ZERO
var last_safe_time:=0.
var step:=0.
var step_side:=false
var walked:=0.
var lean:=0.
var hp:=96.
var max_hp:=96.
var mp:=100.
var toxins:=0.
var poisoned:=0.
var poison_tick:=0.
var shield_time:=0.
var skill_time:=0.
var cooldown:=0.
var invincible:=0.
var tags:Dictionary={}
var bag:Dictionary={}
var slots:Dictionary={}
var weapon:="sword"
var crouched:=false
var stance:=0.
var foot_phase:=.0
var sprinting:=false
var repeating:=false
var queued:=0
var target_yaw:=.0
var previous_time:=0.
var action_serial:=0
var start_hit:=0.
var stop_hit:=0.
var airborne:=0.
var swing_target:=""
var quick:="apple"
var action:="idle"
var move:=""
var elapsed:=0.
var rise_entry:=1.12
var duration:=0.
var hit_ids:Dictionary={}
var connected:=false
var item:=""
var combo:=0
var combo_time:=0.
var readied:=""
var buffer:=0.
var force:=0
var hit_from:=Vector2.ZERO
var tumble_dir:=Vector2.ZERO
var guarding:=false
var last_guard:=false
var guard_window:=0.
var guard_cool:=0.
var guard_pose:=0.
var lock:=""
var target:=""
var pattern:=0
var aggro:=0.
var enraged:=false
var wait:=0.
var homing:=false
var aim:=Vector3.ZERO
const PULL_TIME=31./30.
const QUICK_LOOSE=.317
const NOCK=Vector3(.101,1.612,-.125)
const BACK=[Vector3(.010504,1.009342,.071938),Vector3(.013947,1.08431,.064112),Vector3(.004313,1.147125,.070265)]
const TURN=[.41,.37,.22]
var loose_after:=-1.
var charge:=0.
var frozen:=0.
var danger:=0.
var flash:=0.
var damage_trail:=96.
var trail_delay:=0.
var recoil:=0.
var land:=0.
var death_reason:=""
var checkpoint:=""
var used:Dictionary={}
var warning:=""
var note:=""
var note_time:=0.
var pickup:Array=[]
var pickup_time:=0.
var zone_time:=0.
var interact:Dictionary={}
var anim_seed:=0.
var stats:={"kills":0,"parries":0,"deaths":0,"hits":0,"blocks":0}
var ability_elapsed:=0.
var revive_progress:=0.

func setup(n:int,point:Vector3,angle:float):
	index=n
	id="p"+str(n)
	hero=true
	A.load_clips()
	tall=A.HEIGHT
	label="岑渡" if n==0 else ("巡剑人 "+str(n+1))
	pos=point
	yaw=angle
	body_yaw=angle
	spawn=pos
	last_safe=pos
	bag={"sword":1,"stick":1,"spear":1,"bow":1,"buckler":1,"apple":4,"water":3,"cure":2,"arrow":24,"tonic":1,"ember":1}
	slots={"护盾":"buckler","足具":"","护符":"","腕具":""}
	anim_seed=n*1.421
	return self
func setup_villager(d:Dictionary):
	villager=true
	id=d.id
	kind=d.get("role",id)
	label=d.name
	pos=d.pos
	spawn=pos
	tall=d.height
	yaw=d.angle
	body_yaw=yaw
	anim_seed=fposmod(hash(id)*.001,TAU)
	weapon=""
	return self
func setup_enemy(info:Dictionary,count:int):
	id=info.id
	kind=info.k
	var info_row:Array=B.FOES[kind]
	label=info_row[0]
	hp=ceilf(info_row[1]*(1.+(.48 if kind in ["boss","elite"] else .29)*(count-1)))
	max_hp=hp
	damage_trail=hp
	tall=info_row[2]
	radius=info_row[4]
	pos=info.pos
	spawn=pos
	last_safe=pos
	yaw=info.angle
	anim_seed=fposmod(hash(id)*.001,TAU)
	cooldown=.5+anim_seed*.05
	weapon="bow" if kind=="archer" else ("stick" if kind=="scout" else "spear")
	return self
func front()->Vector2:return B.front(yaw)
func right()->Vector2:return Vector2(cos(yaw),sin(yaw))
func xy()->Vector2:return Vector2(pos.x,pos.z)
func eye()->Vector3:
	return pos+Vector3.UP*(tall*.927-.408*stance)
func center()->Vector3:
	return pos+Vector3.UP*(tall*.53-.258*stance)
# A tap finishes the remaining pull at increased speed, preserving the chosen
# shot power. The loose animation always starts from a fully seated arrow.
func draw_tick()->float:
	if loose_after<0. or loose_after>=PULL_TIME:return clampf(elapsed*30.,0.,31.)
	return clampf(31.-(loose_after-elapsed)*(30./QUICK_LOOSE),0.,31.)
func nock()->Vector3:
	# The three spine pivots of Bow_Loose, sampled at the release frame. Collision
	# and the sight can use the same hand socket without depending on a renderer.
	var v:=NOCK
	for i in [2,1,0]:
		var hinge:Vector3=BACK[i]
		v=hinge+(v-hinge).rotated(Vector3.RIGHT,clampf(pitch,-1.09,1.04)*TURN[i])
	return pos+v.rotated(Vector3.UP,-body_yaw)
func facing()->Vector3:
	var f:=front()
	return Vector3(f.x*cos(pitch),sin(pitch),f.y*cos(pitch))
func ratio()->float:return clampf(elapsed/maxf(duration,.001),0.,1.)
func hit_ready()->bool:
	return action=="attack" and elapsed+1.e-7>=start_hit and previous_time<stop_hit-1.e-7
func alive()->bool:return hp>0 and action!="dead"
func can_act()->bool:return action in ["idle","guard"]
func can_guard()->bool:return kind in ["guard","elite","boss"] or (hero and weapon!="bow")
func has(k:String)->bool:return slots.values().has(k) or tags.has(k)
func count(k:String)->int:return int(bag.get(k,0))
func take(k:String,n:=1)->void:bag[k]=maxi(0,count(k)-n)
func give(k:String,n:=1)->void:
	if k=="heart":
		max_hp+=12*n
		if alive():
			hp=max_hp
			damage_trail=hp
	var cap:=99 if k in B.QUICK or k in ["heart","arrow","sigil"] else 1
	bag[k]=mini(cap,count(k)+n)
	if B.ITEMS[k][1] in slots and slots[B.ITEMS[k][1]]=="":slots[B.ITEMS[k][1]]=k
func tip(t:String,life:=2.2):
	note=t
	note_time=life
func cue(next:String,length:=0.,mode:=""):
	if next=="rise":rise_entry=elapsed if action=="down" else 1.12
	action=next
	action_serial+=1
	loose_after=-1.
	move=mode
	previous_time=0.
	if next!="attack":queued=0
	if next not in ["idle","swap","drink","eat","guard"]:crouched=false
	duration=length
	elapsed=0.
	hit_ids.clear()
	connected=false
	guarding=next in ["guard","block","parry"]
	if next in ["dead","hurt","stagger","down","rise","break"]:
		buffer=0.
		readied=""
		combo_time=0.
		charge=0.
		guard_window=0.
		revive_progress=0.
	if next=="dead":
		lock=""
		velocity=Vector2.ZERO
func guard(perfect:bool=true):
	cue("guard")
	guard_window=(.265 if has("mirror") else .181) if perfect and guard_cool<=0. else 0.
	if not hero:guard_window=.25 if perfect else 0.
	guard_cool=.415
func attack(k:String):
	var m:Array=A.timing(k,B.MOVES[k]) if hero else B.MOVES[k]
	cue("attack",m[0]+m[1]+m[2],k)
	start_hit=m[0]
	stop_hit=m[0]+m[1]
	if hero:
		combo_time=duration+.58
		combo=(A.CHAINS[weapon].find(k)+1)%3 if weapon in A.CHAINS else 0
func expire(dt:float):
	previous_time=elapsed
	elapsed+=dt
	stance=move_toward(stance,1. if crouched else .0,dt/.60)
	airborne=.0 if grounded else airborne+dt
	cooldown=maxf(0.,cooldown-dt)
	skill_time=maxf(0.,skill_time-dt)
	shield_time=maxf(0.,shield_time-dt)
	invincible=maxf(0.,invincible-dt)
	buffer=maxf(0.,buffer-dt)
	combo_time=maxf(0.,combo_time-dt)
	if combo_time<=0.:combo=0
	guard_cool=maxf(0.,guard_cool-dt)
	guard_window=maxf(0.,guard_window-dt)
	guard_pose=move_toward(guard_pose,1. if guarding else 0.,dt*10.7)
	flash=maxf(0.,flash-dt)
	danger=maxf(0.,danger-dt)
	land=maxf(0.,land-dt)
	recoil=maxf(0.,recoil-dt)
	note_time=maxf(0.,note_time-dt)
	pickup_time=maxf(0.,pickup_time-dt)
	zone_time=maxf(0.,zone_time-dt)
	trail_delay=maxf(0.,trail_delay-dt)
	if trail_delay<=0.:damage_trail=move_toward(damage_trail,hp,max_hp*.95*dt)
	for k in tags.keys():
		tags[k]-=dt
		if tags[k]<=0.:tags.erase(k)
func snapshot()->Dictionary:
	return {"pos":B.serial(pos),"hp":hp,"max":max_hp,"mp":mp,"poisoned":poisoned,"toxins":toxins,
		"tags":tags.duplicate(),"yaw":yaw,"body_yaw":body_yaw,"pitch":pitch,"bag":bag.duplicate(),"slots":slots.duplicate(),
		"crouched":crouched,"quick":quick,"weapon":weapon,"stats":stats.duplicate(),"checkpoint":checkpoint,"safe":B.serial(last_safe),"reborn":reborn,"air_jump":air_jump,"air_step":air_step,
		"skill_time":skill_time,"shield_time":shield_time,"death":death_reason}
func restore(d:Dictionary):
	pos=B.unserial(d.pos)
	hp=d.hp
	max_hp=d.max
	mp=d.mp
	poisoned=d.poisoned
	toxins=d.toxins
	tags=d.tags.duplicate()
	yaw=d.yaw
	body_yaw=d.get("body_yaw",yaw)
	pitch=d.pitch
	reborn=d.get("reborn",false)
	air_jump=d.get("air_jump",false)
	air_step=d.get("air_step",false)
	bag=d.bag.duplicate()
	bag.sword=1
	crouched=d.get("crouched",false)
	stance=1. if crouched else 0.
	slots=d.slots.duplicate()
	quick=d.quick
	weapon=d.weapon
	stats=d.stats.duplicate()
	checkpoint=d.checkpoint
	last_safe=B.unserial(d.safe)
	skill_time=d.skill_time
	shield_time=d.shield_time
	damage_trail=hp
	death_reason=d.death
	if hp<=0.:cue("dead")

