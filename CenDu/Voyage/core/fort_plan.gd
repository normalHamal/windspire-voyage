## Stonework and moving parts share one layout. The same records drive collision, maps and scenery.
extends RefCounted
const B=preload("res://core/book.gd")
var a
func piece(k:String,x:float,y:float,z:float,angle:=0.,s:=1.):
	var p:=Vector3(x,y,z)
	a.castles.append({"k":k,"pos":p,"angle":angle,"s":s})
	match k:
		"turret","needle","bastion","belfry":
			var r:float={"turret":2.74,"needle":2.92,"bastion":3.06,"belfry":3.66}[k]*s
			a.wall(x,z,r*2.,r*2.,19.7*s,"keep",y-2.,.0 if k=="belfry" else r*.79)
		"gatehouse","lancet":
			var turn:=absf(sin(angle))>.71
			var w:=4.33 if k=="gatehouse" else 1.067
			var h:=2.83 if k=="gatehouse" else 1.623
			var edge:=4.96 if k=="gatehouse" else 2.948
			for sign in [-1.,1.]:
				var q:Vector3=p+Vector3.RIGHT.rotated(Vector3.UP,angle)*sign*edge*s
				a.wall(q.x,q.z,h*s if turn else w*s,w*s if turn else h*s,11.4*s,k,y)
			a.roof(p+Vector3.UP*8.43*s,Vector3(h if turn else 8.22,4.46,8.22 if turn else h)*s)
			for sign in [-1.,1.]:
				var q:Vector3=p+Vector3.RIGHT.rotated(Vector3.UP,angle)*sign*2.25*s
				a.roof(q+Vector3.UP*5.73*s,Vector3(h if turn else 1.32,2.61,1.32 if turn else h)*s)
func wall(x:float,y:float,z:float,w:float,d:float,h:float,style:="wall"):
	a.castles.append({"k":style,"pos":Vector3(x,y,z),"size":Vector3(w,h,d)})
	if style=="roof":
		a.roof(Vector3(x,y+h*.5,z),Vector3(w,h,d))
	elif style!="base":a.wall(x,z,w,d,h+.54,style,y)
func light(x:float,y:float,z:float):
	a.castles.append({"k":"fire","pos":Vector3(x,y,z)})
func lever(id:String,k:String,title:String,x:float,z:float,angle:=0.,height:=-100.):
	var p:Vector3=a.position(x,z)
	if height> -80.:p.y=height
	var d:={"id":id,"k":k,"pos":p,"label":title,"angle":angle}
	a.fixtures.append(d)
	a.landmarks[id]=d
	if k in ["lever","chain"]:a.wall(x,z,.73,.76,1.206,"lever",p.y,.22)
func plate(id:String,x:float,z:float,start:Vector3,dir:Vector3):
	a.machines.append({"id":id,"k":"plate","pos":a.position(x,z),"start":start,"dir":dir})
func plan(map):
	a=map
	# The city wall and royal stronghold on the old pilgrimage road.
	piece("gatehouse",0,1.38,-8.85,0.,.929)
	for s in [-1.,1.]:
		piece("turret",s*8.06,1.26,-9.28,0.,.942)
		piece("bastion",s*14.48,.66,-9.56,0.,.751)
		wall(11.31*s,.99,-9.41,5.02,1.61,6.31)
		piece("needle",s*9.72,3.03,-28.93,0.,1.24)
		wall(6.21*s,3.02,-29.27,5.13,1.64,8.73)
		piece("gonfalon",5.574*s,5.21,-28.31,0.,1.09)
		piece("turret",11.341*s,3.06,-47.,0.,1.147)
		wall(s*11.116,3.,-37.82,1.289,15.81,9.82,"gallery")
		wall(s*6.91,3.,-46.978,5.773,1.4,8.94)
		piece("bastion",7.63*s,1.13,-20.065,0.,.773)
		piece("turret",s*11.238,5.32,-57.22,0.,1.123)
		piece("needle",s*13.98,5.312,-79.76,0.,1.422)
		wall(s*15.172,5.42,-69.31,1.84,19.4,12.62,"gallery")
		wall(s*7.24,5.42,-82.73,11.17,1.91,12.41,"gallery")
		wall(s*7.188,5.33,-57.46,5.82,1.83,9.551)
		piece("belfry",s*7.032,5.11,-86.04,0.,1.02)
		for i in 3:
			light(s*12.887,7.462,-63.52-6.5*i)
			light(s*9.872,5.18,-32.-6.24*i)
	piece("gatehouse",0,3.08,-29.278,0.,.972)
	piece("gatehouse",0,3.08,-46.978,PI,1.036)
	# Suspend the clock over the open portal.
	a.castles.append({"k":"belfry","pos":Vector3(0,13.182,-29.31),"angle":0.,"s":.763})
	piece("lancet",0,3.12,-37.917,0.,1.843)
	wall(0,15.923,-38.01,21.854,17.162,1.051,"roof")
	piece("gatehouse",0,5.4,-57.36,0.,1.366)
	piece("glass",0,8.49,-81.52,0.,1.83)
	for s in [-1.,1.]:
		piece("gonfalon",5.73*s,8.157,-81.516,0.,1.712)
	# The subsidiary castle can be visited before collecting either seal.
	_fort()
	a=null
func _fort():
	a.island("bell",29.,27.,14.,24.,1.2,1.33,"stone")
	a.island("drain",46.,20.13,20.,7.74,-2.66,.12,"stone")
	a.island("drain",46.,30.25,20.,7.5,-2.66,.02,"stone")
	a.island("drain",40.,36.5,8.,5.,-2.66,.02,"stone")
	a.island("forge",65.,27.5,18.,23.,3.2,.476,"stone")
	a.island("choir",62.,-14.,24.,18.,10.2,.881,"stone")
	# A narrow catwalk between pans. On a fall both lower paths remain playable.
	a.span("bell",Vector3(12.5,0.,25.25),Vector3(22.,1.2,25.25),4.51,"stone",2)
	a.span("pendulum",Vector3(36,1.2,25.25),Vector3(56,3.2,25.25),2.5,"wood",0)
	a.span("drain",Vector3(44.,-2.66,36.5),Vector3(56.,3.2,36.5),5.,"stone",0)
	a.span("climb",Vector3(65.,3.2,16.),Vector3(65.,10.2,-5.),9.36,"stone",0)
	# The brass cage at the west of the choir links the high gallery to the frost quay.
	a.span("choir",Vector3(47.,10.2,-8.),Vector3(50.,10.2,-8.),4.,"wood",0)
	a.span("kiln",Vector3(43.,1.4,-8.),Vector3(44.,1.4,-8.),4.,"stone",0)
	a.island("lift",45.5,-8.,3.,4.,10.2,.0,"wood")
	a.lift=a.islands.back()
	a.zone("stone",8.29,25.25,8.4,3.5)
	a.zone("mud",28.1,31.64,6.23,4.515,.822)
	a.zone("ice",31.531,24.53,5.436,7.11,.527)
	a.zone("poison",43.54,19.041,10.017,4.477,.526)
	a.zone("spike",51.28,22.321,3.654,2.446,.07)
	a.zone("mud",40.67,20.63,6.855,4.147,.72)
	a.zone("mud",48.44,32.076,13.11,2.66,.387)
	a.zone("poison",45.29,29.619,8.432,3.18,.674)
	a.zone("spike",38.825,30.722,2.937,2.153,.08)
	a.zone("ice",60.149,25.578,7.087,6.812,1.126)
	a.zone("lava",66.491,30.85,10.604,4.551,.331)
	a.zone("lava",70.946,23.436,2.031,8.16,.334)
	a.zone("spike",66.42,27.994,5.042,1.126,.037)
	a.zone("spike",59.572,19.183,3.819,2.407,.096)
	a.zone("lava",66.208,19.361,2.12,5.866,.629)
	a.zone("ice",57.461,-16.318,6.422,7.753,1.812)
	a.zone("spike",71.61,-16.341,1.813,7.183,.05)
	a.zone("lava",64.011,-21.02,10.229,1.592,.162)
	a.camp("bell_lamp",26.816,19.771)
	a.camp("forge_lamp",57.286,32.966)
	a.camp("summit",52.322,-11.64)
	a.chest("brine",49.597,18.972,"cache",-.61)
	a.chest("sewer",38.391,36.475,"jade",1.121)
	a.chest("anvil",70.99,36.027,"ward",-.65,"fort_hound")
	a.chest("hour",63.491,-19.189,"relic",0.,"marshal")
	a.enemy("scout","fort_knife",30.95,33.96,0.)
	a.enemy("scout","fort_rat",50.886,28.626,-1.57)
	a.enemy("guard","fort_hound",67.72,35.151,-1.91)
	a.enemy("archer","fort_bow",70.78,18.108,-2.13)
	a.enemy("guard","fort_shield",57.712,-8.753,1.481)
	a.enemy("elite","marshal",64.178,-14.386,PI)
	for j in 3:
		a.trap("hammer" if j==1 else "axe",39.739+j*6.32,25.25,[.0,1.641,2.886][j],PI*.5)
		a.hazards.back().room="pendulum"
	lever("diverter","lever","转动分流轮",56.734,-18.374)
	lever("counter","lever","解开升降笼",52.647,-7.646,.756)
	lever("clutch","lever","制动悬摆",70.502,25.683,-1.57)
	lever("rope","chain","攀回西厅",37.05,18.272,1.57)
	lever("sewer_gate","chain","攀上炉室",54.903,31.596,-1.57)
	lever("cage","ride","乘坐升降笼",45.5,-8.)
	lever("upper_call","call","召回升降笼",48.97,-6.669)
	lever("lower_call","call","召回升降笼",42.188,-6.579,0.,1.4)
	plate("west_darts",30.516,25.269,Vector3(30.516,2.238,16.94),Vector3.BACK)
	plate("east_darts",63.941,23.653,Vector3(73.1,4.212,23.653),Vector3.LEFT)
	plate("last_darts",58.611,-11.881,Vector3(58.611,11.211,-22.19),Vector3.BACK)
	a.machines.append({"id":"stone","k":"roller","pos":Vector3(65.,10.2,-5.)})
	_shell()
func _shell():
	piece("gatehouse",22.521,1.196,25.25,-PI*.5,1.031)
	piece("gatehouse",35.861,1.19,25.25,-PI*.5,.796)
	for sign in [-1.,1.]:
		piece("turret",22.87,1.137,25.25+sign*9.1,-PI*.5,1.134)
		piece("bastion",36.063,.84,25.25+sign*8.739,-PI*.5,.899)
		piece("gonfalon",34.683,3.17,25.25+sign*4.855,-PI*.5,.93)
	for z in [15.794,38.718]:
		wall(29.,1.16,z,14.297,1.404,9.074,"gallery")
		if z>30.:wall(65.,3.15,z,19.064,1.212,11.84,"gallery")
		else:wall(58.282,3.2,16.242,4.447,1.302,10.03)
	for z in [30.24,21.76]:
		light(24.061,3.622,z)
		light(34.186,3.817,z)
	wall(28.94,11.564,27.,13.111,23.479,.811,"roof")
	wall(22.719,1.16,35.236,1.404,5.413,8.173)
	wall(35.796,1.16,35.412,1.34,5.732,8.24)
	wall(46.,-2.68,16.18,20.,1.147,14.21,"gallery")
	wall(46.,-2.68,39.,20.,1.1,14.21,"gallery")
	wall(46.,12.759,27.,20.002,23.764,.876,"roof")
	for j in 3:
		var x:=39.739+j*6.32
		piece("lancet",x,-2.66,25.25,PI*.5,2.154)
		light(x,.029,17.22)
		light(x,.344,33.884)
	piece("lancet",55.974,3.187,25.25,-PI*.5,1.04)
	piece("belfry",56.726,2.874,17.304,-PI*.5,1.216)
	piece("needle",73.731,3.184,38.443,0.,1.177)
	piece("turret",73.741,3.18,16.857,.0,.93)
	wall(73.886,3.2,27.,1.396,22.125,11.731,"gallery")
	wall(65.,15.007,27.,18.22,22.891,.782,"roof")
	for z in [20.717,32.83]:
		piece("lancet",65.,3.22,z,0.,1.564)
		light(62.347,5.301,z)
		light(67.653,5.301,z)
	wall(60.136,2.74,5.27,.827,21.18,6.86,"gallery")
	wall(69.858,2.74,5.27,.827,21.18,6.86,"gallery")
	for j in 4:
		var z:=14.741-5.977*j
		var y:=3.2+(16.-z)/3.
		for side in [-1.,1.]:
			light(65.+3.784*side,y+1.638,z)
			wall(65.+4.661*side,y-.563,z,1.12,1.32,6.53)
		piece("lancet",65.,y,z,0.,1.464)
	for side in [-1.,1.]:
		piece("needle",62.+side*11.642,10.186,-22.671,0.,1.27)
		if side<0.:wall(55.934,10.18,-5.219,11.836,1.263,5.86)
		else:wall(71.081,10.18,-5.219,5.885,1.263,5.86)
	piece("belfry",63.651,9.983,-24.97,0.,1.132)
	piece("gatehouse",65.,10.184,-5.31,PI,1.083)
	wall(62.,10.1,-22.787,24.017,1.311,9.81,"gallery")
	wall(73.874,10.066,-13.93,1.211,17.71,6.81)
	wall(49.978,10.103,-17.167,1.146,12.477,7.183)
	for j in 3:
		light(51.039,12.223,-13.49-j*2.612)
		light(72.594,12.183,-13.49-j*2.612)

