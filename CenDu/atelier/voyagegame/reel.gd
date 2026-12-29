## Camera reel. Staged positions between cuts, fixed-tick gameplay and AI within each take.
## Captures the real render graph and game mixer. No footage or audio is composited in.
extends SceneTree
const Main=preload("res://main.gd")
const J=Main.Journey
const B=Main.B
const F=J.Fighter
const P=Main.Ports
const DT=1.0/60.0
const CUTS=[
	["title",154,"七钟回信"],
	["letters",168,"归汀来信 · 信封上的名字"],
	["visage",180,"拂云 · 眉眼与发式"],
	["sprig",126,"七境草木 · 候潮鸢尾"],
	["orbit",196,"岑渡 · 追随镜头"],
	["arrival",162,"初风台 · 行装箱"],
	["ling",222,"飞信领航人乔翎"],
	["investiture",380,"授印 · 抬眼答礼"],
	["jump",152,"借风 · 二段跳"],
	["sword",184,"霰 · 截潮、挑月、落钟"],
	["bow",122,"过肩瞄准 · 白羽弓"],
	["bag",188,"旅人背包 · 青羽面罩"],
	["book",172,"七地风土志与旧信"],
	["signet",606,"七地印匣 · 蘸泥与落印"],
	["counter",218,"苇舟泽国 · 举盾弹反"],
	["mire",288,"苇舟泽国 · 沼与毒"],
	["hot",120,"霜烬山邦 · 踏烬"],
	["approach",166,"悬钟王领 · 西厅"],
	["press",122,"踏板弩阵"],
	["blades",252,"无栏长梁 · 三重悬摆"],
	["forge",166,"铸钟炉室 · 制动悬摆"],
	["stairs",182,"滚石长阶"],
	["lift",208,"青铜升降笼 · 下行"],
	["knight",186,"苍隼卫境 · 霜誓骑士"],
	["titan",334,"天轮旧都 · 缚风王"],
	["edit",296,"造境工坊 · 搭建与保存"],
	["courtyard",142,"钟庭城堡 · 试游"],
	["lanes",196,"七匠集 · 集市与街坊"],
	["estate",246,"七潮别院 · 访交印厅"],
	["duo",166,"本地双人分屏"],
	["squad",216,"四人分屏"],
	["lanterns",204,"灯火归航"],
	["finale",120,"风归群岛"]
]
var app:=Main.new()
var game:J
var hero:F
var tick:=0
var frame:=0
var mode:=""
var index:=-1
var path:=""
var initialized:=false
var reviewing:=false
var preview:=[]
var clip_seed:=17137
var track:={}
var poses:={}
var tmp:=""
var result:=0
func _initialize():
	tmp=OS.get_cache_dir()+"/wind_movie_"+str(Time.get_ticks_usec())
	app.vault=Main.Vault.new(tmp)
	app.testing=true
	var args:=OS.get_cmdline_user_args()
	if not args.is_empty():
		path=args[0]
		reviewing=path!="" and path!="film"
		preview=args.slice(1)
	root.add_child.call_deferred(app)
func _process(_dt):
	if not app.ready_now or mode=="end":return false
	if not initialized:
		seed(clip_seed)
		print("Native capture ",root.size,"  game viewport ",root.get_visible_rect().size)
		app.set_process(false)
		app.set_physics_process(false)
		app.set_process_input(false)
		app.opts.hints=false
		app.opts.quality=2
		app.opts.hair=0
		Main.Budget.style=app.opts.hair
		app.opts.music=.57
		app.opts.effects=.882
		app.opts.vibration=false
		app.field.t=2.414
		app.field.resize()
		app.mix.configure(app.opts)
		initialized=true
	# Present the last pair of ticks only after Godot has completed its
	# deferred UI draw and skin uploads. This is independent of macOS window
	# occlusion. The encoder discards the first, intentionally empty picture.
	if path=="film" and frame>0:RenderingServer.force_draw(false,DT*2.)
	# Each recorded frame contains exactly two simulation ticks. No game
	# time elapses while the OS writes the frame or prepares a new location.
	for i in 2:
		if index<0 or tick>=CUTS[index][1]:
			if index>=0:
				verify_cut()
				print(mode," events ",track)
				if is_instance_valid(hero):print("  ",hero.pos," ",hero.action," ",hero.region," ",hero.ground," ",hero.stats," ",hero.hp," ",hero.toxins," ",app.screen)
			next()
			if mode=="end":return false
		var inputs:=drive()
		if app.screen=="play":
			var prior:=game.local_time
			game.advance(DT,inputs)
			if hero:poses["crouch" if hero.crouched else hero.action]=true
			app.game_dt=game.local_time-prior
			for e in game.events:
				if e.k=="step":continue
				if not track.has(e.k):track[e.k]=[]
				track[e.k].append(tick)
		app._process(DT)
		tick+=1
		frame+=1
	if reviewing and path!="dry" and (tick%54==22 or tick==int(CUTS[index][1])-2):
		RenderingServer.force_draw(false,DT*2.)
		var name0=mode+"_%03d"%tick
		root.get_texture().get_image().save_png(path+"/reel_"+name0+".png")
	return false

func ensure(pass0:bool,what:String):
	if pass0:return
	printerr("FAILED cut ",mode," ",what)
	result=1

func verify_cut():
	var required:Dictionary={
		"arrival":["chest"],"jump":["roll"],"sword":["fallen"],"bow":["draw","bow","hit"],
		"counter":["raise","parry","hit","fallen"],"mire":["toxic","poison","drink","heal"],
		"hot":["roll"],"press":["roll","bow"],"forge":["gate"],"knight":["parry","wind","hit"],
		"titan":["bow","gear","wind","quake","raise"],"duo":["block","wind"],"squad":["jump","parry","bow"]
	}
	for k in required.get(mode,[]):ensure(track.has(k),"absent event "+k)
	match mode:
		"letters":ensure(app.screen=="prologue" and is_instance_valid(app.prologue) and absf(app.prologue.present-22.921)<.01,"prologue time")
		"visage":ensure(app.screen=="folio" and app.folio.exhibit.code=="hero" and app.folio.exhibit.mode==3 and Main.Budget.style==0 and app.folio.exhibit.actor.courier.budget.applied==0 and app.folio.exhibit.hair_label()=="发式 · 拂云","Fuyun portrait")
		"sprig":ensure(app.screen=="folio" and app.folio.exhibit.code=="herb_haven" and app.folio.exhibit.mode==1 and app.folio.exhibit.botany.time>1.9,"live plant")
		"lanes":ensure(game.land.custom and game.land.plans.parts.size()==275 and hero.pos.z<3.5 and app.screen=="play","walking the guilds")
		"orbit":ensure(poses.has("crouch") and not hero.crouched,"crouch and stand")
		"ling":ensure(game.story.seals.has("haven"),"first regional lesson")
		"jump":ensure(track.get("jump",[]).size()==2,"air jump")
		"sword":ensure(track.get("swish",[]).size()==3 and hero.stats.hits==3,"linked sword attacks")
		"bag":ensure(app.screen=="pause" and hero.has("jade") and app.menu.bust.actor.actor.has("jade") and app.menu.bust.actor.courier.outfit and bool(app.menu.bust.actor.courier.outfit.worn&1),"live change of mask")
		"investiture":
			ensure(is_instance_valid(app.ceremony) and app.ceremony.key=="haven" and absf(app.ceremony.present-283./30.)<.001,"continuous handover")
		"signet":
			ensure(app.screen=="impress" and app.impress.phase=="read" and app.impress.view.index==0,"open letter")
			ensure(app.impress.view.entries.size()==7 and app.impress.view.paper.stamped,"impression")
		"lift":ensure(is_equal_approx(game.land.lift.h,J.Clockwork.DOWN) and hero.hp==hero.max_hp,"completed descent")
		"estate":ensure(game.land.custom and game.land.plans.parts.size()==357 and hero.pos.x< -9.42,"enter hall on foot")
		"book":ensure(app.menu.page==1 and game.story.met.size()==10,"opened correspondence")
		"mire":ensure(hero.poisoned<=.0,"cure")
		"hot":ensure(hero.has("ember") and hero.hp==hero.max_hp,"roll protects against fire")
		"blades":ensure(hero.pos.x>57.9 and hero.hp==hero.max_hp,"clear the three swings")
		"titan":ensure(poses.has("down") and poses.has("rise") and hero.stats.hits>=3,"recover from quake and counterstrike")
		"edit":ensure(not creation.is_empty() and creation==app.vault.read("scene",0).plan,"saved courtyard")
		"courtyard":ensure(game.land.custom and (creation.is_empty() or game.land.plans==creation),"play saved creation")
		"duo","squad":ensure(app.field.views.size()==(2 if mode=="duo" else 4),"view count")
		"lanterns":ensure(game.story.ending=="voices","ending")
		"title","finale":ensure(app.screen=="title","title page")
	print("VOYAGE_CUT ",JSON.stringify({"id":mode,"title":CUTS[index][2],"first_frame":int((frame-tick)/2),"frames":int(tick/2),"events":track}))

func next():
	index+=1
	while index<CUTS.size() and not preview.is_empty() and not preview.has(CUTS[index][0]):index+=1
	tick=0
	track.clear()
	poses.clear()
	if index>=CUTS.size():
		mode="end"
		app.closing=true
		app.mix.finish()
		for item in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp+"/"+item)
		DirAccess.remove_absolute(tmp)
		print("Recorded ",frame," physics ticks / ",frame/2," movie frames")
		if reviewing:
			# MovieWriter drains synchronized audio. In still-review mode the
			# dummy audio driver uses wall time and must release its voices.
			OS.delay_msec(167)
			create_timer(.4).timeout.connect(func():quit(result))
		else:quit(result)
		return
	mode=CUTS[index][0]
	print("Cut ",mode," ",frame," ",float(frame)/60.)
	match mode:
		"title":return
		"letters":
			app.switch("prologue")
			app.prologue.seek(20.121)
			app.prologue.hidden_controls=true
			return
		"visage","sprig":
			if app.screen=="prologue":app.switch("title")
			if app.screen!="folio":app.switch("folio")
			var gallery=app.folio
			var lens=gallery.exhibit
			if mode=="sprig":
				gallery.change(6,0,true)
				lens.frame(0,true)
				lens.orbit=true
			else:
				lens.frame(2,true)
				lens.express(1)
				lens.orbit=false
			app.mix.ui("page")
			return
		"lanes":
			game=J.new(1,Main.Lanes.make())
			hero=game.players[0]
			position(0,.1,12.16,-.27,-.063,"sword")
			app._start(game,[P.KB],-1)
			return
		"finale":
			app.sim=null
			app.field.title()
			app.switch("title")
			return
		"estate":
			game=J.new(1,Main.Guesthouse.make())
			hero=game.players[0]
			position(0,-.45,12.,-1.308,-.122,"sword")
			app._start(game,[P.KB],-1)
			return
		"ling","investiture":
			session(1)
			game.story.begin(game,hero,game.land.landmarks.ling)
			game.story.pending=false
			app.switch("talk")
			if mode=="investiture":
				app.command("learn")
				app.command("ceremony")
				if not is_instance_valid(app.ceremony):
					ensure(false,"ceremony session")
					return
				app.ceremony.seek(93./30.)
				app.ceremony.hidden_controls=true
				return
			app.mix.ui("page")
			return
		"signet":
			session(1)
			app.command("book")
			app.menu.select_id("region/haven")
			app.command("impress")
			return
		"book":
			session(1)
			app.command("book")
			app.menu.select_id("region/fen")
			app.mix.ui("page")
			return
		"bag":
			session(1)
			app.switch("play")
			app.command("inventory")
			app.menu.select_id("reed")
			app.mix.ui("page")
			return
		"edit":
			app._edit(Main.Trial.courtyard(),true)
			game=app.field.game
			hero=game.players[0]
			edit_start()
			return
		"duo":session(2)
		"squad":session(4)
		_:session(1)

func session(n:int):
	if app.screen=="folio" or app.screen=="prologue":app.switch("title")
	if mode=="courtyard":
		game=J.new(n,creation if not creation.is_empty() else Main.Trial.courtyard())
		hero=game.players[0]
		position(0,0.,15.67,0.,.26,"spear")
		app._start(game,[P.KB],-1)
		return
	var record:=J.new(n).serialize()
	if mode not in ["orbit","arrival"]:
		record.opened.start=true
		record.time=88.
		if mode not in ["ling","investiture"]:record.chronicle.seals.haven=true
	if mode in ["bridge","knight","titan","duo","squad"]:
		for key in ["west","east"]:record.opened[key]=true
		record.stash.sigil=2
	if mode=="titan":
		record.fallen.knight=true
		record.chronicle.seals.keep=true
	if mode in ["book","bag","counter","mire","hot","marshal","lift","knight","titan"]:
		for key in ["s0","s1","s2"]:record.fallen[key]=true
		record.chronicle.seals.court=true
	if mode in ["book","lift","knight","titan"]:
		record.opened.west=true
		record.opened.east=true
		record.stash.sigil=2
		for id in ["fen","kiln","bell"]:record.chronicle.seals[id]=true
		record.machinery.gears={"clutch":true,"diverter":true,"counter":true}
		for id in ["marshal","fort_bow","fort_rat","fort_hound","fort_shield","fort_knife","e1","e2","e3"]:record.fallen[id]=true
	if mode in ["press","blades","drain","forge","stairs","marshal"]:
		record.fallen.fort_knife=true
	if mode in ["forge","stairs","marshal"]:
		for k in ["fort_bow","fort_hound"]:record.fallen[k]=true
	if mode=="marshal":record.fallen.fort_shield=true
	if mode=="mire":
		for key in ["w1","w2","w3"]:record.fallen[key]=true
	if mode=="hot":
		for key in ["e1","e2","e3"]:record.fallen[key]=true
		record.chronicle.seals.kiln=true
	if mode in ["bow","squad"]:record.fallen.s0=true
	if mode in ["lanterns","signet"]:
		record.victory=mode=="lanterns"
		record.stash.sigil=2
		record.stash.sun=1
		for realm in J.Chronicle.ORDER:record.chronicle.seals[realm]=true
		if mode=="lanterns":record.chronicle.ending="voices"
		for k in ["west","east"]:record.opened[k]=true
		for k in ["s0","s1","s2","e1","e2","e3","w1","w2","w3","knight","titan","marshal"]:record.fallen[k]=true
	for region in record.chronicle.seals:
		record.chronicle.regions[region]=true
		for resident in J.Chronicle.AREAS[region].folk:record.chronicle.met[resident]=true
	game=J.new(n,{},record)
	hero=game.players[0]
	game.local_time=1.31
	match mode:
		"lanterns":
			position(0,-.984,24.774,.153,-.063,"spear")
			game.local_time=19.487
		"orbit":
			position(0,0.,27.76,PI-.448,.027,"sword")
			hero.body_yaw=0.
		"arrival":position(0,0.,27.24,0.,-.093,"sword")
		"ling","investiture":position(0,-1.037,25.846,-.719,-.093,"sword")
		"jump":position(0,0.,22.162,0.,-.088,"sword")
		"book","bag":
			position(0,-26.2,1.904,-.421,-.093,"spear")
			for k in ["cleats","reed","cinder","heart","jade","ward"]:hero.give(k)
		"approach":position(0,8.741,25.34,1.49,.107,"sword")
		"press":position(0,26.267,25.23,1.57,-.193,"spear")
		"blades":
			position(0,35.483,25.25,1.5708,-.04,"spear")
			game.gears.time=17.84
		"drain":position(0,44.309,28.021,1.52,-.093,"spear","fort_rat")
		"forge":position(0,58.031,25.381,1.57,-.237,"spear")
		"stairs":
			position(0,67.732,17.506,-.235,.085,"spear")
			game.gears.time=.62
		"marshal":
			position(0,65.226,-7.877,-.175,-.099,"spear","marshal")
			hero.give("cleats")
		"lift":position(0,45.341,-7.609,-2.125,-.54,"spear")
		"sword":position(0,.417,6.53,.0,-.13,"sword","s0")
		"counter":
			position(0,-22.08,.62,-1.644,-.16,"stick","w1")
			hero.mp=37.
			hero.give("reed")
		"bow":
			position(0,-1.8,5.3,1.04,-.093,"bow","s1")
		"mire":
			position(0,-31.57,3.85,-.035,-.29,"sword")
			hero.quick="cure"
		"hot":
			position(0,23.,.2,1.564,-.236,"spear")
			hero.tags.erase("ember")
			hero.give("cinder")
		"bridge":
			position(0,-.09,-10.8,0.,-.116,"spear")
			game.local_time=1.262
		"knight":
			position(0,.285,-31.71,0.,-.057,"spear","knight")
			hero.give("cleats")
			hero.give("ward")
		"titan":
			position(0,.61,-62.43,0.,.079,"bow","titan")
			game.all.titan.pattern=4
		"duo":
			position(0,.54,7.91,0.,-.116,"spear","s0")
			position(1,0.,-33.47,0.,-.092,"stick","knight")
		"squad":
			position(0,0.,23.54,0.,-.04,"sword")
			position(1,1.58,-62.762,0.,.08,"bow","titan")
			position(2,-23.1,-1.,-1.46,-.12,"stick","w1")
			position(3,-.14,-10.79,0.,-.082,"spear")
			game.local_time=1.262
	for p in game.players:
		p.region=game.land.region(p.xy())
		p.interact=game.nearby(p)
		p.ground=game.land.material(p.xy())
		p.invincible=0.
	app._start(game,[P.KB,1,3,4].slice(0,n),-1)
	if mode=="orbit":app.field.views[0].rig.user_distance=.967
	if mode=="blades":app.field.views[0].rig.user_distance=1.19
	if mode in ["orbit","approach"]:app.field.views[0].hud.hide()
	if mode=="lanterns":app.field.views[0].hud.hide()
	if n==1:app.ports.last=P.KB
func position(i:int,x:float,z:float,yaw:float,pitch:float,weapon:String,lock:=""):
	var p:F=game.players[i]
	p.pos=game.land.position(x,z)
	p.yaw=yaw
	p.body_yaw=yaw
	p.pitch=pitch
	p.weapon=weapon
	p.lock=lock
	p.last_safe=p.pos
func input(move:=Vector2.ZERO,look:=Vector2.ZERO,key:="",hold:="")->Dictionary:
	var f:={"walk":move,"look":look,"tap":{},"hold":{}}
	if key!="":f.tap[key]=true
	if hold!="":f.hold[hold]=true
	return f
func aim(yaw:float,pitch:float,amount:=1.)->Vector2:
	return Vector2(angle_difference(hero.yaw,yaw),pitch-hero.pitch)*amount
func forward(pos:Vector2,f:F=null)->Vector2:
	if f==null:f=hero
	var goal:=pos-f.xy()
	return Vector2(f.right().dot(goal),-f.front().dot(goal)).limit_length()
func face(target:Vector3,amount:=.12)->Vector2:
	var v:=target-hero.eye()
	return aim(B.bearing(B.flat(v)),atan2(v.y,B.flat(v).length()),amount)


func counter(f:F,victim:String)->Dictionary:
	var e:F=game.all[victim]
	var d:=f.pos.distance_to(e.pos)
	var march:=Vector2.UP if d>2.1 and e.alive() else Vector2.ZERO
	if f.stats.parries==0:
		if e.action=="attack" and e.elapsed>B.MOVES[e.move][0]-.13:return input(Vector2.ZERO,Vector2.ZERO,"","guard")
		return input(Vector2.UP*.42 if d>2.51 else Vector2.ZERO)
	if not f.can_act():return input(march)
	var action:="attack" if f.stats.hits<2 or f.mp<30 or f.skill_time>0. else "skill"
	if not e.alive():return input(Vector2.UP*.34)
	return input(march,Vector2.ZERO,action)
func duel(f:F,id:String)->Dictionary:
	var e:F=game.all[id]
	var d:=f.pos.distance_to(e.pos)
	if tick<44:return input(Vector2(.16,-.31))
	if e.action=="attack" and e.elapsed>B.MOVES[e.move][0]-.12 and e.elapsed<B.MOVES[e.move][0]+.15:
		return input(Vector2.ZERO,Vector2.ZERO,"","guard")
	if tick>121 and f.skill_time<=0:return input(Vector2.UP*.21,Vector2.ZERO,"skill")
	if f.can_act() and d<5.1 and f.stats.parries>0:return input(Vector2.UP,Vector2.ZERO,"heavy")
	return input(Vector2(.27,-.15))
func bridge(f:F)->Dictionary:
	var adjust:=clampf(-f.pos.x*.81,-.27,.27)
	var move:=Vector2(adjust,-1.)
	if tick<28 or tick in range(103,129):move=Vector2.ZERO
	var pitch:=lerpf(-.102,-.273,sin(tick*.0121))
	return input(move,Vector2(0.,(pitch-f.pitch)*.046),"","sprint")
func archery(p:F)->Dictionary:
	var t:=tick
	if p.action=="draw" and p.charge>=.98:return input()
	var draw:=t>18 and t<103
	if t==19:return input(Vector2.ZERO,Vector2.ZERO,"attack","attack")
	return input(Vector2(.236 if t<86 else -.343,0.),Vector2.ZERO,"","attack" if draw else "")
func titan(p:F)->Dictionary:
	var f:F=game.all.titan
	var cmd:=""
	var hold:=""
	var walk:=Vector2(-.33,-.151)
	if tick<96:
		if tick==16:cmd="attack"
		if tick>=16 and tick<83:hold="attack"
	if tick in [115,116]:cmd="spear"
	if f.move=="quake" and f.elapsed>1.161 and f.elapsed<1.239:cmd="jump"
	if tick>143 and tick<172 and p.skill_time<=0. and p.can_act():cmd="skill"
	if tick>238:
		walk=Vector2.UP
		if p.pos.distance_to(f.pos)>2.558:hold="sprint"
		elif p.can_act():cmd="attack"
	if p.action=="down" and p.elapsed>.326:cmd="jump"
	return input(walk,Vector2.ZERO,cmd,hold)
func drive()->Array:
	var t:=tick
	match mode:
		"title","letters","investiture":return []
		"signet":
			if t in [120,264]:app.impress.act("go")
			if t in [205,519]:app.impress.act("flip")
			return []
		"estate":
			var angle:=lerpf(-1.308,-1.57,B.smooth(t/88.))-.449*B.smooth((t-181.)/53.)
			var pitch:=.038-.172*B.smooth(t/132.)
			var goal:=Vector2(-11.61,11.89)
			var go:=forward(goal) if t>9 and hero.xy().distance_squared_to(goal)>.13 else Vector2.ZERO
			return [input(go,aim(angle,pitch,.1),"","sprint" if t>21 and t<92 else "")]
		"visage","sprig":
			if t==(91 if mode=="visage" else 53):app.folio.perform("view")
			return []
		"lanes":
			var look:=aim(-.27+.52*B.smooth(t/154.),-.063-.1*B.smooth(t/140.),.051)
			return [input(forward(Vector2(.0,-3.8)) if t<185 else Vector2.ZERO,look,"","sprint" if t>30 and t<163 else "")]
		"finale":
			if t>=65:app.mix.music=.57*B.smooth((118.-t)/53.)
			return []
		"lanterns":
			return [input(forward(Vector2(.0,15.62))*.669 if t<173 else Vector2.ZERO,aim(-.038+.209*(1.-B.smooth(t/172.)),-.061+.41*B.smooth(t/185.),.053))]
		"orbit":
			var phase:=B.smooth((t-21.)/162.)
			var angle:=lerpf(PI-.448,0.,phase)
			app.field.views[0].rig.user_distance=.967-.128*sin(PI*phase)+.033*phase
			return [input(Vector2.ZERO,aim(angle,.027+.018*phase),"crouch" if t in [89,143] else "")]
		"ling":
			if t==113:app.command("learn")
			return []
		"book":
			if t==79:
				app.menu.select_id("region/bell")
				app.mix.ui("tick")
			if t==122:app.menu.navigate("select")
			return []
		"jump":
			return [input(Vector2.UP,aim(0.,-.024-.226*sin(t*.023),.05),"jump" if t in [34,61] else ("roll" if t==114 else ""),"sprint")]
		"approach":
			return [input(forward(Vector2(25.01,25.25)),aim(PI*.5,.201-.202*B.smooth(t/157.),.056),"","sprint")]
		"press":
			return [input(Vector2.UP if t<79 else Vector2.ZERO,aim(PI*.5,-.244+.184*B.smooth(t/108.),.07),"roll" if t==54 else "")]
		"blades":return [crossing()]
		"drain":return [duel(hero,"fort_rat")]
		"forge":
			return [input(forward(Vector2(69.34,25.53)),aim(1.567,-.271+.208*B.smooth(t/120.),.054),"interact" if t==135 else "","sprint")]
		"stairs":
			var dest:=Vector2(67.63,13.12 if t<37 else -5.43)
			return [input(forward(dest),aim(-.063-.257*sin(.0145*t),.157-.132*B.smooth(t/223.),.08),"","sprint" if t>92 else "")]
		"marshal":return [duel(hero,"marshal")]
		"lift":
			var travel:=B.smooth((J.Clockwork.UP-float(game.land.lift.h))/(J.Clockwork.UP-J.Clockwork.DOWN))
			var look:=aim(lerpf(-2.125,-1.584,travel),lerpf(-.54,-.122,travel),.27)
			return [input(forward(Vector2(40.363,-8.05)) if t>=172 else Vector2.ZERO,look,"interact" if t==21 else "","sprint")]
		"courtyard":
			return [input(Vector2.UP,aim(.0,.259-.377*B.smooth(t/131.),.08),"","sprint" if t>78 else "")]
		"arrival":
			var goal:=Vector2(2.57,22.527)
			var wish:=forward(goal) if t>=9 and t<101 else Vector2.ZERO
			var v:=aim(.613,-.304,.052)
			if t>163:v=aim(0.,-.053,.071)
			return [input(wish,v,"interact" if t==108 else "","sprint" if t<49 else "")]
		"bag":
			if t in [27,56]:
				app.menu.select_id("cinder" if t==27 else "jade")
				app.mix.ui("tick")
			if t==106:
				app.command("jade")
				app.switch("pause")
			return []
		"sword":
			var walk:=Vector2.UP*.51 if t<17 else Vector2.ZERO
			return [input(walk,Vector2.ZERO,"attack" if t in [4,28,58] else "")]
		"counter":return [counter(hero,"w1")]
		"bow":return [archery(hero)]
		"mire":
			var v:=Vector2.UP*.553 if t<176 else Vector2.ZERO
			return [input(v,aim(.31*sin(t*.021),-.391+.176*B.smooth(t/190.),.073),"use" if t==218 else "")]
		"hot":
			return [input(forward(Vector2(37.,0.)) if t<154 else Vector2.ZERO,aim(1.545+sin(t*.021)*.237,-.33+.11*cos(t*.034),.049),"roll" if t==35 else "","sprint")]
		"bridge":return [bridge(hero)]
		"knight":return [duel(hero,"knight")]
		"titan":return [titan(hero)]
		"edit":
			paint(t)
			return []
		"duo":
			var first=input(Vector2.UP*.415 if t<37 else Vector2.ZERO,Vector2.ZERO,"attack" if t in [107,134] else "","guard" if t>=24 and t<97 else "")
			return [first,duel(game.players[1],"knight")]
		"squad":
			var kb:=input(Vector2.UP,Vector2(0.,-.00039),"jump" if t==90 else ("roll" if t==132 else ""))
			var peer:Dictionary=counter(game.players[2],"w1")
			return [kb,titan(game.players[1]),peer,bridge(game.players[3])]
	return []
var placed:=[]
var creation:Dictionary={}
func crossing()->Dictionary:
	# Enter just after the first axe passes. All three swings remain active.
	var v:=aim(PI*.5,-.166+.089*cos(tick*.024),.084)
	return input(Vector2.UP if tick>=26 else Vector2.ZERO,v,"","sprint" if tick>=26 else "")

func edit_start():
	var d=app.draft
	d.focus=Vector2(0,-.1)
	d.size=45.
	placed=[["turret",-6,6],["turret",6,6],["gatehouse",0,6],["belfry",0,-16],["hammer",0,-2],["axe",0,2],["scout",-4,-8],["archer",6,-10],["elite",0,-10]]
	for piece in d.plan.parts.duplicate():
		if piece.k in ["scout","archer","elite","turret","gatehouse","belfry","hammer","axe"]:d._discard(piece)
	d.index()
	d.revision+=1
	d.page=4
	d.tool=0
	d.cursor=Vector2(-6,6)
	app.editor.chase()
	app.editor.pad=true
	app.ports.last=P.KB
	app.editor.mouse=Vector2.ZERO
	app.editor.sync()
func draw_piece(d,k:String,x:int,z:int,apply:bool):
	for i in B.TOOLS.size():
		if k in B.TOOLS[i][1]:
			d.page=i
			d.tool=d.tab().find(k)
			break
	d.set_cursor(Vector2(x,z))
	if apply:
		if not d.paint():
			printerr("FAILED placement ",k," ",d.message)
			result=1
		app.mix.ui("place")
		print("  built ",k," ",d.plan.parts.size())
	app.editor.sync()
	app.editor.pad=false
	app.editor.mouse=app.editor.project(B.v3(d.cursor,d.preview_y()))
func paint(t:int):
	var d=app.draft
	if app.screen=="builder":
		if t%22 in [4,18] and t<198:
			var a:Array=placed[t/22]
			draw_piece(d,a[0],a[1],a[2],t%22==18)
		if t==218:
			app.command("save_plan")
			app.mix.ui("page")
	elif t==267:
		app.command("slot0")
		creation=app.vault.read("scene",0).plan

