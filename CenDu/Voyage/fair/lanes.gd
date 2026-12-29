## Seven guilds share the paved walk from the signal mast to the high gate.
## This returns only standard, fully editable two-metre V2 pieces. No story
## objects, private collision proxies, hidden scenery or scripted characters.
extends RefCounted
const Trial=preload("res://core/trial.gd")
const Atlas=preload("res://core/atlas.gd")
const B=preload("res://core/book.gd")
const NAME:="七匠集"

static func _place(p:Dictionary,k:String,x:int,z:int,rot:=0,steps:=0):
	Trial.piece(p,k,x,z,rot)
	if steps>0:p.parts.back().h=steps*.375
	if k in B.Visitors.ORDER:p.parts.back().type="guest"

static func _paving(p:Dictionary):
	# A wood runner changes to pale stone at the crossing. Four work decks
	# rise one ordinary step above it, and a second terrace meets the gate.
	for z in range(-16,15,2):
		for x in range(-14,15,2):
			var a:=absi(x)
			var h:=0
			var tile:="stone"
			if z>=12 and a>4 and not (z==12 and x in [6,8]):continue
			if z==10 and a>8 and x!=-10:continue
			if z in [6,8] and a>10:continue
			if z==4 and a>12:continue
			if z==-16 and a>4:continue
			if a==14 and (z>2 or z<=-8):continue
			if z in [-12,-10] and a>8:continue
			if z==-8 and a>10:continue
			if z<=-10:
				if a<=4:h=2
				elif a<=8 and z==-10:h=1
				if a<=2 and z<=-12:tile="wood"
			elif z<=-6:
				h=1 if a<=8 else 0
				if z==-8 and a<=8:h=2
				if a in [4,6,8]:tile="wood"
			elif absi(z)<=2 and a>=10:
				h=1
				tile="wood" if a!=10 else "stone"
			elif z==0 and a in [4,6]:
				h=1
				tile="wood"
			elif z==6 and a in [6,8]:
				h=1
				tile="wood"
			elif z in [8,10] and a==6:tile="wood"
			elif x==0 and z in [0,2,4,6,8]:tile="wood"
			elif z==-4 and a in [4,6,8,10,12]:tile="wood"
			elif a==4 and z in [10,12]:tile="wood"
			_place(p,tile,x,z,0,h)

static func make()->Dictionary:
	var p:=Atlas.blank(true)
	_paving(p)
	_place(p,"spawn",0,12,2)
	_place(p,"camp",-10,10)
	Trial.piece(p,"chest",8,12,3,"feather")
	# Staggered edges keep a clear north-south aisle for four players.
	for a in [
		["fair_mail",-6,6,0],["ling",-4,8,0],["mu",-8,8,1],
		["fair_goods",6,6,0],["crate",8,6,3],["crate",8,8,0],
		["fair_oath",-4,0,0],["lu",-2,2,0],["yan",-6,2,1],
		["fair_forge",4,0,0],["chi",2,2,0],["bai",6,2,3],
		["fair_mint",-12,0,1],["su",-10,2,1],["po",-10,-2,1],
		["fair_guard",12,0,3],["lou",10,2,3],["nia",10,-2,3],
		["fair_bell",-6,-8,0],["ke",-4,-6,0],["jin",-8,-6,1],
		["fair_star",6,-8,0],["yuan",4,-6,0],["li",8,-6,3]
	]:
		_place(p,a[0],a[1],a[2],a[3])
	# The south edge is open. At the opposite end the gate frames the sky.
	_place(p,"gatehouse",0,-14)
	_place(p,"belfry",-14,-14)
	_place(p,"bastion",14,-14)
	for s in [-1,1]:
		var inward:=1 if s<0 else 3
		for x in [6,8,10,12]:
			_place(p,"fanlight" if x in [6,10] else "standard",s*x,-14)
		_place(p,"lancet",s*12,-6)
		_place(p,"turret",s*16,6)
		for z in [-4,-2,0,2,4]:
			_place(p,"fanlight" if z%4==0 else "rampart",s*16,z,inward)
		for v in [
			["lantern",12,12],["flag",10,6],["shrub",12,6],
			["maple",12,8],["rock",12,10],["fir",16,12],
			["maple",8,14],["shrub",6,14],["rock",10,14],
			["lantern",10,4],["flag",4,-12],["shrub",14,2],
			["shrub",14,-2],["fir",18,-6],["rock",16,-8],
			["maple",10,-10],["shrub",12,-10],["flag",8,-10],
			["lantern",2,-8],["pillar",6,-12],["fir",18,-12],
			["lantern",2,-16]
		]:
			_place(p,v[0],s*v[1],v[2],inward)
	return p

