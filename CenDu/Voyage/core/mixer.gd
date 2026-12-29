## Stereo mix for one or several listeners sharing the same television.
extends Node
const B=preload("res://core/book.gd")
const SCORES=["horizon","fields","duel","titan"]
const SIMPLE={
	"tick":["tick",-9,1.02],"lock":["click",-5,.85],"gear":["gear",-4,1.04],
	"click":["click",-6,1.],"fail":["tick",-8,.62],"page":["page",-7,.95],
	"raise":["raise",-4,.86],"roll":["roll",-3,1.15],"jump":["dash",-9,.78],
	"draw":["draw",-3,.96],"bow":["bow",-1,1.],"arrow_hit":["bowhit",-4,.86],
	"hit":["impact",0,1.],"parry":["parry",1.5,1.],"break":["break",.8,.95],
	"death":["gates",-1,.67],"revive":["treasure",-.6,.98],"lamp":["treasure",-2,1.2],
	"chest":["chest",1.5,1.],"gate":["gates",-1,1.],"charge":["charge",-4,1.42],
	"wind":["wind",-1,1.14],"bless":["wind",-3,1.29],"heal":["heal",-5,.9],
	"bite":["bite",-5,1.44],"drink":["drink",-3,1.47],"swing":["swing",-3,1.23],
	"burn":["lava1",-3,1.],"poison":["bubbles",-7,.72],"toxic":["gulp",-2,.72],
	"quake":["crash",1.,.86],"victory":["treasure",1.,.77],"notice":["raise",-4,.52],
	"place":["thud",-7,1.37],"erase":["gear",-8,1.3]
}
var streams:Dictionary={}
var pool:Array=[]
var tunes:Dictionary={}
var levels:Dictionary={}
var soundscape:AudioStreamPlayer
var tide:AudioStreamPlayer
var wash_level:=.0
var voices:Dictionary={}
var want:="horizon"
var ambience:=.36
var music:=.62
var split:=0
var sfx:=.78
var quiet:=false
var active:=false
var delay:=0.
var sequence:=0
var last_ui:=0
var booted:=false
var pans:Array=[]
func stream(k:String)->AudioStream:
	if not streams.has(k):
		streams[k]=load("res://audio/"+k+".ogg")
	return streams[k]
func player(bus:StringName)->AudioStreamPlayer:
	var a:=AudioStreamPlayer.new()
	a.bus=bus
	add_child(a)
	return a
func _bus(title:String,pan:float)->String:
	var i:=AudioServer.get_bus_index(title)
	if i>=0:return title
	AudioServer.add_bus()
	i=AudioServer.bus_count-1
	AudioServer.set_bus_name(i,title)
	var fx:=AudioEffectPanner.new()
	fx.pan=pan
	AudioServer.add_bus_effect(i,fx)
	return title
func setup(opts:Dictionary):
	if booted:
		configure(opts)
		return
	for i in 5:pans.append(_bus("Sound "+str(i),(i-2)*.295))
	for i in 24:pool.append(player("Master"))
	if not AudioServer.get_bus_effect_count(0):
		var limiter:=AudioEffectHardLimiter.new()
		limiter.ceiling_db=-1.9
		limiter.pre_gain_db=-.75
		AudioServer.add_bus_effect(0,limiter)
	for k in SCORES:
		var n:=player("Master")
		n.stream=stream(k)
		n.stream.loop=true
		n.volume_db=-80.
		tunes[k]=n
		levels[k]=0.
	soundscape=player("Master")
	soundscape.stream=stream("air")
	soundscape.stream.loop=true
	soundscape.volume_db=-80.
	soundscape.play()
	configure(opts)
	booted=true
func configure(opts:Dictionary):
	sfx=opts.get("effects",.79)
	music=opts.get("music",.63)
	split=int(opts.get("split",0))
func track(dt:float,screen:String,game=null):
	if not booted:return
	quiet=screen in ["pause","book","impress","inventory","settings","map","slots","plans","guide","confirm","build_pause","unplug"]
	delay=maxf(delay-dt,0.)
	if screen in ["title","lobby","victory"] or game==null:
		want="horizon"
		delay=0.
	elif screen=="aftermath":
		want="horizon" if game.story.ending=="voices" else "fields"
		delay=0.
	elif screen in ["builder","blueprints"] and game!=null:
		want="fields"
		delay=0.
	elif game.combat>=1:
		want="titan" if game.combat==3 else "duel"
		delay=4.18
	elif delay<=0.:want="fields"
	for k in tunes:
		var target:=0.
		var n:AudioStreamPlayer=tunes[k]
		if k==want:
			target=(.454 if quiet else 1.)*(.86 if k in ["titan","duel"] else 1.)
			if not n.playing:n.play()
		levels[k]=move_toward(levels[k],target,dt*(1.15 if k in ["titan","duel"] else .717))
		n.volume_db=linear_to_db(maxf(.0001,levels[k]*music))
		if levels[k]<.001 and target==0. and n.playing:n.stop()
	ambience=move_toward(ambience,.16 if quiet else (.52 if want=="fields" else .27),dt*.58)
	soundscape.volume_db=linear_to_db(maxf(.0001,sfx*ambience))
	var near_sea:=screen=="aftermath"
	if near_sea and not is_instance_valid(tide):
		tide=player("Master")
		tide.stream=stream("guiting")
		tide.stream.loop=true
		tide.volume_db=-80.
	if is_instance_valid(tide):
		var amount:=.247 if near_sea and want=="horizon" else .427
		wash_level=move_toward(wash_level,amount if near_sea else .0,dt*(.44 if near_sea else 1.08))
		if near_sea and not tide.playing:tide.play()
		tide.volume_db=linear_to_db(maxf(.0001,sfx*wash_level))
		if wash_level<=.0 and tide.playing:tide.stop()
	for actor in voices.keys():
		voices[actor]-=dt
		if voices[actor]<=.0:voices.erase(actor)
func play(key:String,db:=0.,rate:=1.,pan:=0.):
	if sfx<.006 or not booted:return
	var a:AudioStreamPlayer
	for slot in pool:
		if not slot.playing:
			a=slot
			break
	if a==null:
		a=pool[sequence%pool.size()]
		sequence+=1
		a.stop()
	a.bus=pans[clampi(roundi(pan*2)+2,0,4)]
	a.stream=stream(key)
	a.pitch_scale=rate
	a.volume_db=db+linear_to_db(sfx)
	a.play()
func ui(k:String):
	if not SIMPLE.has(k):return
	if k=="tick" and Time.get_ticks_msec()-last_ui<63:return
	last_ui=Time.get_ticks_msec()
	var spec:Array=SIMPLE[k]
	play(spec[0],spec[1],spec[2])
func handle(ev:Dictionary,s):
	var key:String=ev.k
	var p=s.all.get(ev.id)
	var near:=100.
	var stereo:=0.
	var distance_db:=0.
	for ear in s.players:
		var offset:Vector2=B.flat(ev.p-ear.pos)
		if offset.length()<near:
			near=offset.length()
			stereo=offset.normalized().dot(ear.right())*.78
			if (s.players.size()==2 and split==0) or (s.players.size()==3 and ear.index<2) or s.players.size()==4:
				var sign:=1. if ear.index%2==1 else -1.
				stereo=stereo*.415+sign*.585
	if near>23. and not key in ["gate","victory","revive"]:return
	if key not in ["gate","victory","revive"]:distance_db=-clampf(near-1.5,0.,24.)*.991
	var fx:Array=SIMPLE.get(key,[])
	var level:int=int(ev.data.get("force",0))
	match key:
		"step":
			var mat:String=ev.data.mat
			if mat=="void":return
			var foot:bool=ev.data.get("side",false)
			var use:="1" if foot else "2"
			var db:float=(-3. if ev.data.get("land",false) else -8.5)-(4. if p!=null and not p.hero else 0.)
			var speed:=randf_range(.899,1.147)
			if p!=null and p.tall>2.4:speed*=.78
			fx=[mat+use,db,speed]
		"block":fx=["block",level*1.32,1.189-.221*level]
		"swish":fx=[["dash","swish","swipe"][level],-4.+1.21*level,randf_range(.86,1.14)]
		"hit":fx=["heavy" if level==2 else ("impact" if level==1 else "woodhit"),1. if level>0 else -.34,randf_range(.916,1.12)]
		"fallen":fx=["deep" if ev.data.large else "fall",0.,.81]
		"tell":fx=["crank" if p!=null and p.tall>2.4 else "gear",-5.,.816]
	# One breath per effort. Overlapping players keep their usual stereo seats.
	if p!=null and p.hero and near<11.:
		if key=="swish" and level>0 and not voices.has(ev.id):
			play("effort" if level==2 else "lunge",(-11. if level==2 else -14.)+distance_db,randf_range(.944,1.069),stereo)
			voices[ev.id]=1.18
		elif key=="roll":play("leather",-10.+distance_db,randf_range(.927,1.065),stereo)
	if fx.is_empty():return
	play(fx[0],fx[1]+distance_db,fx[2],stereo)


func finish():
	booted=false
	for n in get_children():
		if n is AudioStreamPlayer:
			n.stop()
			n.stream=null
	streams.clear()

# The driver consumes pending Ogg buffers on its own clock. A game timer can
# expire in one stalled frame, or too early when running with --fixed-fps.
# Keep the player nodes alive through the final mix before freeing the tree.
func shutdown():
	finish()
	if not is_inside_tree():return
	var tree:=get_tree()
	var until:=Time.get_ticks_msec()+380
	while Time.get_ticks_msec()<until:
		await tree.process_frame

