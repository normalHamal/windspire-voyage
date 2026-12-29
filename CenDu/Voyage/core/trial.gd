## An editable training route. Every piece uses the ordinary workshop format.
extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const B=preload("res://core/book.gd")
static func make()->Dictionary:
	var out:=Atlas.blank(true)
	# Five side-by-side courses. Leave a safe path around the outside,
	# and only one tile of spikes so that a running jump will clear them.
	for z in [14,12,10,8,-4,-6,-8,-10,-12,-14,-16,-18]:
		var edge:=14 if z in [10,8,-4,-6] else 2
		for x in range(-edge,edge+1,2):piece(out,"stone",x,z)
	for i in 5:
		var lane:int=(i-2)*6
		var ground:String=["mud","poison","ice","lava","spike"][i]
		for x in range(lane-2,lane+3,2):
			for z in [6,4,2,0,-2]:
				piece(out,ground if ground!="spike" or z==2 else "wood",x,z)
		piece(out,"chest",lane+(-2 if not lane else 0),12,0,["reed","jade","cleats","cinder","feather"][i])
	piece(out,"camp",4,14)
	piece(out,"spawn",0,14,2)
	for side in [-1,1]:
		for z in [-12,10,0]:piece(out,"fir" if z==0 else "maple",side*18,z)
		for z in [-14,-8,8]:piece(out,"lantern",side*16,z)
		for z in [-14,-10]:
			piece(out,"wall",side*10,z,1)
		piece(out,"flag",side*4,-16)
		piece(out,"rock",side*14,-12)
		piece(out,"pillar",side*6,-14)
		piece(out,"shrub",side*14,14)
	piece(out,"scout",-4,-6)
	piece(out,"guard",6,-8)
	piece(out,"camp",-6,-10)
	piece(out,"chest",6,-12,2,"mirror")
	piece(out,"arch",0,-16)
	for z in range(-20,-37,-2):piece(out,"bridge",0,z)
	piece(out,"axe",0,-22)
	piece(out,"hammer",0,-30)
	for z in range(-38,-55,-2):
		for x in range(-8,9,2):piece(out,"stone",x,z)
	for side in [-1,1]:
		for z in range(-38,-55,-2):
			piece(out,"wall" if z%6 else "pillar",side*8,z,1)
		piece(out,"flag",side*4,-40)
		piece(out,"lantern",side*6,-50)
		piece(out,"crate",side*6,-54)
	for x in range(-4,5,2):piece(out,"wall",x,-54)
	piece(out,"elite",0,-48)
	piece(out,"chest",0,-52,0,"heart")
	return out
static func piece(plan:Dictionary,key:String,x:int,z:int,rot:=0,loot:="supplies"):
	plan.nonce+=1
	var tile:=B.FLOORS.has(key) or key=="bridge"
	var d={"id":"b:"+str(plan.nonce),"k":key,"type":"floor" if tile else "object","x":x,"z":z,"rot":rot}
	if tile:d.h=0.
	if key=="chest":d.loot=loot
	plan.parts.append(d)

## An alternate start: a rammed-earth approach, an axe gallery and a cloister.
## All nine gothic pieces use their normal sizes and can be removed or rearranged.
static func courtyard()->Dictionary:
	var out:=Atlas.blank(true)
	for z in range(-16,17,2):
		var edge:=12 if z<=6 else 2
		for x in range(-edge,edge+1,2):
			var material:="stone"
			if z in [2,0,-2]:
				if x in [-2,2,0]:material="wood"
				elif x<0:material="ice" if x<=-8 else "spike"
				else:material="mud" if x>=8 else "lava"
			if abs(x)==10 and z in [-6,-8,-10]:material="poison"
			piece(out,material,x,z)
	for s in [-1,1]:
		for v in [["turret",6,6],["bastion",14,6],["needle",14,-14],["maple",10,10],["fir",16,0],["maple",16,-10],["lantern",4,10],["lantern",4,-12],["flag",6,-6],["flag",8,10],["shrub",8,12]]:
			piece(out,v[0],s*v[1],v[2])
		for x in [8,10,12]:
			piece(out,"standard" if x==10 else "rampart",s*x,6)
		for x in [2,4,6,8,10,12]:
			piece(out,"fanlight" if x%4 else "standard",s*x,-16)
		for z in range(-12,5,2):
			piece(out,"fanlight" if z%4==0 else "rampart",s*14,z,1 if s<0 else 3)
		piece(out,"lancet",s*8,-4)
	piece(out,"gatehouse",0,6)
	piece(out,"belfry",0,-16)
	piece(out,"spawn",0,16,2)
	piece(out,"camp",-4,12)
	piece(out,"chest",4,12,0,"cleats")
	piece(out,"axe",0,2)
	piece(out,"hammer",0,-2)
	piece(out,"scout",-4,-8)
	piece(out,"archer",6,-10)
	piece(out,"elite",0,-10)
	piece(out,"chest",0,-12,0,"mirror")
	piece(out,"chest",10,-12,0,"heart")
	return out
