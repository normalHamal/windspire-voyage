## Unobstructed in-engine landscape plates for the field guide. No replacement geometry.
extends SceneTree
const Play=preload("res://world/playfield.gd")
const Budget=preload("res://world/rig_budget.gd")
const Vault=preload("res://core/vault.gd")
const J=Play.J
const C=J.Chronicle
const U=Vector3.UP
const R=PI/2.
var host:=Node.new()
var game:=J.new()
var field:=Play.new()
var sound:=Play.Sound.new()
var index:=0
var frame:=0
var dest:=""
var pages:Array=[]
var cases:=[
["hillclock",Vector3(-13.158,8.273,34.864),Vector3(-21.416,4.791,42.541),55.],
["leaves",Vector3(-9.935,1.882,38.864),Vector3(-15.418,-1.113,39.748),53.],
["dock",Vector3(-10.745,1.267,28.891),Vector3(-17.517,-.316,37.03),45.],
["fish",Vector3(-46.53,4.487,.467),Vector3(-58.625,1.881,4.131),56.],
["towercourt",Vector3(-9.204,4.329,-9.203),Vector3(-12.234,2.946,-18.636),53.],
["bigcourt",Vector3(-6.174,11.732,-8.655),Vector3(-11.829,1.846,-19.014),52.],
["othercourt",Vector3(3.155,7.915,-6.033),Vector3(12.416,1.039,-19.37),56.],
["kilnside",Vector3(19.744,5.144,-11.744),Vector3(28.046,5.57,-19.795),52.],
["library",Vector3(18.156,17.952,-68.444),Vector3(29.126,17.1,-82.331),59.],
["redhill",Vector3(70.155,10.48,-18.366),Vector3(83.112,11.246,-26.719),61.],
["east",Vector3(-7.816,8.244,-34.647),Vector3(-25.17,8.11,-42.531),49.],
["cinderbed",Vector3(31.923,3.712,1.211),Vector3(33.418,1.455,-1.517),51.],
["ore",Vector3(30.73,2.716,1.266),Vector3(33.413,1.402,-2.041),46.],
["mud",Vector3(-22.81,3.193,2.79),Vector3(-25.446,1.403,1.27),50.],
["mire",Vector3(-28.2,3.144,.447),Vector3(-31.06,1.459,-1.06),45.],
["iceclose",Vector3(27.88,3.221,1.211),Vector3(25.62,1.419,-1.817),51.],
["icehaze",Vector3(29.21,2.611,-6.21),Vector3(24.991,1.42,-3.609),47.],
["march",Vector3(-21.747,2.493,1.078),Vector3(-26.763,1.646,-1.527),41.],
["glacier",Vector3(.901,4.831,-34.121),Vector3(-.618,3.231,-38.41),43.],
["orchid",Vector3(-32.075,2.731,3.973),Vector3(-30.816,1.551,.531),46.],
["woods",Vector3(-37.138,2.497,-3.617),Vector3(-31.737,1.796,-1.821),43.],
["island",Vector3(-6.66,3.74,27.673),Vector3(-19.969,1.311,39.955),39.],
["millfront",Vector3(-11.896,3.309,33.496),Vector3(-20.289,.911,40.123),50.],
["roof",Vector3(-14.093,2.407,36.058),Vector3(-17.68,-.615,39.614),55.],
["chimneys",Vector3(28.164,4.1,-7.991),Vector3(29.41,3.991,-19.419),54.],
# key, eye, focal point, vertical FoV, courier's x z and heading (optional), reward
["cloudsea",Vector3(-18.3,22.522,66.79),Vector3(5.74,6.141,-7.86),44.],
["opening",Vector3(-5.681,19.81,57.93),Vector3(13.321,5.414,4.571),51.],
["outer",Vector3(3.62,8.731,31.344),Vector3(25.78,8.211,25.57),51.],
["turrets",Vector3(6.522,6.349,19.916),Vector3(24.771,7.361,25.544),52.],
["couriers",Vector3(2.377,1.95,27.92),Vector3(-3.629,1.414,21.546),44.],
["homeward",Vector3(-6.79,2.151,28.688),Vector3(-18.931,2.86,39.901),51.],
["marketday",Vector3(1.454,4.208,4.719),Vector3(6.234,3.066,-1.351),46.],
["newmarket",Vector3(8.484,5.312,8.6),Vector3(4.692,3.671,-.894),48.],
["marsh",Vector3(-24.027,4.789,2.238),Vector3(-31.788,2.393,-1.326),47.],
["tea",Vector3(-29.597,2.841,2.074),Vector3(-27.79,2.44,-.906),40.],
["stilts",Vector3(-40.533,4.939,4.162),Vector3(-57.96,1.631,4.377),38.],
["foundry",Vector3(28.776,4.347,.179),Vector3(32.864,4.342,-13.561),49.],
["smith",Vector3(37.273,2.996,.689),Vector3(38.886,2.564,-2.593),38.],
["spire_wall",Vector3(-7.233,14.626,-52.932),Vector3(1.392,11.776,-72.66),51.],
["altar",Vector3(.477,6.649,-47.966),Vector3(0.,12.712,-57.874),51.],
["belfry",Vector3(2.719,26.321,13.237),Vector3(39.117,7.781,21.787),53.],
["postfleet",Vector3(2.39,1.155,28.261),Vector3(-7.594,3.014,38.11),54.,[-.241,30.34,PI+.724],"moor"],
["landfall",Vector3(2.18,1.351,19.617),Vector3(-1.701,4.423,37.784),51.,[.106,25.014,PI+.112],"moor"],
["cover",Vector3(-2.21,2.09,24.8),Vector3(.5,2.73,7.43),57.,[.5,21.39,.328]],
["start",Vector3(1.92,2.26,30.521),Vector3(-1.118,1.47,23.02),53.,[.0,26.443,-.451]],
["home",Vector3(-4.451,2.512,26.833),Vector3(-.235,1.464,21.772),52.],
["firststeps",Vector3(1.714,2.448,25.402),Vector3(-.718,1.492,16.996),45.,[-.608,22.621,PI]],
["haven",Vector3(3.71,2.903,19.093),Vector3(-4.53,1.12,25.127),44.],
["postal",Vector3(1.882,1.654,27.29),Vector3(-1.926,1.133,24.62),39.],
["mu",Vector3(1.892,1.57,23.668),Vector3(5.,1.12,19.7),37.],
["mills",Vector3(-10.727,1.74,27.673),Vector3(-18.803,1.633,38.73),43.],
["sails",Vector3(1.73,1.818,31.762),Vector3(-1.633,1.838,38.79),57.],
["court",Vector3(1.923,4.048,12.28),Vector3(-.758,6.713,-6.871),56.],
["ramparts",Vector3(-7.739,4.053,8.98),Vector3(1.563,6.203,-7.268),52.],
["market",Vector3(.19,3.742,5.673),Vector3(-6.432,2.784,1.746),47.],
["lu",Vector3(1.669,2.661,-2.572),Vector3(4.491,2.437,-4.776),42.],
["law",Vector3(-13.911,4.406,-6.541),Vector3(-11.888,3.377,-19.597),46.],
["fen",Vector3(-25.063,5.241,5.831),Vector3(-32.546,2.009,-.441),49.],
["herbs",Vector3(-24.46,3.213,2.696),Vector3(-28.192,2.631,-.693),40.],
["boat",Vector3(-35.221,3.137,.808),Vector3(-40.166,2.693,-3.633),42.],
["piers",Vector3(-40.952,3.548,.156),Vector3(-58.875,2.327,5.114),43.],
["fenwest",Vector3(-30.583,3.948,-4.36),Vector3(-40.486,2.343,-.916),42.],
["kiln",Vector3(27.506,5.496,5.721),Vector3(34.624,2.863,-2.655),49.],
["slag",Vector3(30.198,4.693,4.628),Vector3(35.86,3.386,-6.715),51.],
["snow",Vector3(30.695,3.021,-2.163),Vector3(28.172,2.517,-5.605),44.],
["anvil",Vector3(35.791,2.74,-.271),Vector3(39.312,2.551,-3.072),42.],
["furnace",Vector3(25.926,5.312,-7.241),Vector3(29.123,5.908,-19.604),47.],
["bell",Vector3(9.281,2.762,26.122),Vector3(23.098,6.496,25.086),55.],
["exterior",Vector3(1.301,8.592,43.74),Vector3(32.28,5.822,26.614),44.],
["clocks",Vector3(28.618,2.892,24.727),Vector3(25.913,2.308,22.279),42.],
["gears",Vector3(34.288,3.219,25.47),Vector3(49.391,3.688,25.178),58.],
["blades",Vector3(37.411,3.156,25.03),Vector3(46.47,3.721,25.29),61.],
["well",Vector3(48.234,6.553,30.87),Vector3(46.66,1.102,25.62),58.],
["cistern",Vector3(44.368,-.247,28.338),Vector3(51.52,-1.547,29.121),52.],
["lava",Vector3(57.035,5.763,24.013),Vector3(66.21,4.167,27.391),57.],
["stair",Vector3(65.467,5.227,17.732),Vector3(64.991,8.191,6.219),52.],
["jin",Vector3(58.789,11.876,-12.444),Vector3(54.289,11.231,-13.136),42.],
["cage",Vector3(41.437,4.486,-7.695),Vector3(46.119,7.269,-8.139),61.],
["marshal",Vector3(66.404,11.658,-8.447),Vector3(63.026,11.83,-14.46),46.],
["keep",Vector3(.058,5.321,-30.668),Vector3(0,6.852,-41.886),58.],
["ice",Vector3(-3.844,5.118,-34.063),Vector3(.65,4.53,-40.551),51.],
["fort",Vector3(-6.513,7.716,-19.324),Vector3(-.985,8.123,-32.581),55.],
["passing",Vector3(.164,4.151,-11.459),Vector3(-.213,4.793,-23.514),56.],
["helms",Vector3(.793,4.722,-34.293),Vector3(4.962,4.206,-33.079),38.],
["rider",Vector3(-.682,4.627,-41.221),Vector3(-4.363,4.231,-42.414),45.],
["spire",Vector3(.314,7.197,-57.112),Vector3(1.477,12.721,-78.269),54.],
["king",Vector3(2.263,6.937,-64.881),Vector3(-.66,8.131,-72.543),51.],
["observatory",Vector3(-4.738,7.391,-71.276),Vector3(-8.348,6.751,-76.288),43.],
["keeper",Vector3(2.715,6.97,-62.861),Vector3(7.317,6.578,-61.791),45.],
["spires",Vector3(6.53,13.637,-47.44),Vector3(0,17.693,-77.843),46.],
["moor",Vector3(.206,2.918,29.562),Vector3(-4.027,2.804,40.48),55.,[-.131,25.376,PI-.4],"moor"],
["harbor",Vector3(5.544,2.093,32.918),Vector3(12.357,3.911,41.09),45.,[],"moor"],
["return",Vector3(-9.168,1.471,26.921),Vector3(-17.903,3.619,38.012),47.,[],"moor"],
["lights",Vector3(.496,1.376,25.946),Vector3(1.276,7.349,-.333),56.,[-.133,20.393,.0],"voices"],
["sky",Vector3(-.198,2.147,18.284),Vector3(0,9.182,-.358),55.,[],"voices"],
["choir",Vector3(-2.063,6.977,-59.469),Vector3(.194,12.44,-78.179),61.,[.532,-65.33,.0],"voices"],
["isles",Vector3(-27.,19.,71.146),Vector3(-3.,2.,-1.),46.],
["archipelago",Vector3(-51.,42.,59.341),Vector3(1.,2.711,-12.829),51.],
["fortress",Vector3(4.48,30.,44.774),Vector3(47.,6.529,12.667),46.]]
func _initialize():
	var a:=OS.get_cmdline_user_args()
	dest=a[0]
	for q in cases:
		if a.size()==1 or a.has(q[0]):pages.append(q)
	var manifest:=FileAccess.open(dest+"/folio_world.json",FileAccess.WRITE)
	manifest.store_string(JSON.stringify({"order":C.ORDER,"ages":C.AGES,"prologue":C.PROLOGUE,"purpose":C.PURPOSE,"areas":C.AREAS,"letters":C.LETTERS,"actors":C.CAST,"ending":C.EPILOGUES,"home":C.HOMECOMING,"items":J.B.ITEMS}, "\t"))
	manifest.close()
	root.add_child.call_deferred(host)
func _process(_delta):
	if frame==0:
		seed(10983)
		var opt=Vault.DEFAULTS.duplicate()
		opt.hints=false
		opt.quality=2
		Budget.style=opt.hair
		host.add_child(sound)
		sound.setup(opt)
		var pad=Play.Ports.new()
		pad.setup([-1],opt)
		host.add_child(field)
		field.setup(opt,pad,sound)
		field.start(game)
		if field.views.is_empty() or pages.is_empty():
			quit(1)
			return true
		field.set_screen("play")
		for d in field.views:
			d.hud.hide()
			if OS.get_environment("PLATE_SIZE")!="":
				var width:=int(OS.get_environment("PLATE_SIZE"))
				d.vp.size=Vector2i(width,roundi(width*.5625))
	if index>=pages.size():return false
	var q:Array=pages[index]
	var p:J.Fighter=game.players[0]
	var view:Dictionary=field.views[0]
	var show_hero:bool=q.size()>4 and not q[4].is_empty()
	if frame%6==0:
		var end:String=q[5] if q.size()>5 else ""
		game.story.ending=end
		field.sky.concord(end)
		var aim:Vector3=q[2]
		p.pos=game.land.position(q[4][0],q[4][1]) if show_hero else aim
		p.body_yaw=q[4][2] if show_hero else PI
		p.yaw=p.body_yaw
		p.pitch=0.
		p.weapon="sword"
		p.cue("idle")
		game.gears.time=2.213
		game.gears.rolling=2.346
		game.local_time=2.536 if end=="" else 20.311
		for pawn in field.people.values():
			pawn.actor.yaw=game.land.landmarks[pawn.actor.id].angle
		view.rig.reset()
	field.draw_frame(.018,.018)
	var cam:Camera3D=view.cam
	cam.h_offset=.0
	cam.v_offset=.0
	cam.cull_mask=Play.Rig.ALL_TRAVELLERS if show_hero else Play.Rig.ALL_TRAVELLERS & ~32
	cam.fov=q[3]
	cam.position=q[1]
	cam.look_at(q[2])
	cam.force_update_transform()
	cam.reset_physics_interpolation()
	for f in game.foes:
		if game.story.ending!="":field.bodies[f.id].hide()
	if frame%6==5:
		# Capture an explicit redraw even if the OS occludes this tool behind another window.
		RenderingServer.force_draw(false)
		var im=view.vp.get_texture().get_image()
		im.save_png(dest+"/folio_"+q[0]+".png")
		print("Plate ",q[0]," ",im.get_size())
		index+=1
		if index==pages.size():
			sound.finish()
			create_timer(.38).timeout.connect(quit)
	frame+=1
	return false
