## Authoritative surface, collision and encounter layout, shared with rendering, map and editor.
extends RefCounted
const B = preload("res://core/book.gd")
const FortPlan=preload("res://core/fort_plan.gd")
const VOID := -38.
const GRID := 2.0
# Offset along local +Z. The pivot, head path and damage stay on the placed tile.
const TRAP_DEPTH:=1.23
const BOUNDS := Rect2(-60.,-96.,150.,148.)
const NAMES := {"haven":"初风台","court":"回声庭","fen":"沉翠沼","kiln":"霜烬台","bridge":"断风桥",
	"bell":"悬钟堡 · 西厅","drain":"浸钟暗渠","forge":"铸钟炉室","pendulum":"三摆悬廊","climb":"滚石长阶",
	"choir":"钟王上庭","lift":"青铜升降笼","keep":"风铸回廊","spire":"天轮圣所","wild":"云海","studio":"造境浮岛"}
var castles:Array=[]
var machines:Array=[]
var townsfolk:Array=[]
var fixtures:Array=[]
var lift:Dictionary={}
var islands:Array=[]
var spans:Array=[]
var zones:Array=[]
var props:Array=[]
var hazards:Array=[]
var boxes:Array=[]
var markers:Array=[]
var enemies:Array=[]
const BIN:=9.
const EMPTY_LIST:=[]
var wall_index:Dictionary={}
var ground_index:Dictionary={}
var cover_index:Dictionary={}
var walls:Array=[]
var barrier:Array=[]
var floor_cells:Dictionary={}
var galleries:Dictionary={}
# Ground, footstep material and the lowest cross-beam are queried on the
# same grid as the walls. A raised wooden stage replaces natural ground
# only inside the footprint; the underlying paint is never destroyed.
func _gallery(d:Dictionary):
	var p:=B.Hall.centre(d)
	var y:=height(p)
	if y<=VOID:return
	var deck:={"p":p,"half":Vector2.ONE*B.Hall.BOARDS,"r":.0,"face":B.Hall.axis(d.rot*PI*.5),"h":y+B.Hall.RISE}
	_register(galleries,deck,.713)
func flooring(p:Vector2)->float:
	for deck in galleries.get(bin_at(p),EMPTY_LIST):
		if in_rect(p,deck):return deck.h
	return VOID
func clearance(p:Vector2,foot:float,tall:float)->float:
	var limit:=INF
	for deck in galleries.get(bin_at(p),EMPTY_LIST):
		if foot>deck.h+B.Hall.INNER+.02 or not in_rect(p,deck,-.302):continue
		var local:Vector2=p-deck.p
		var door:Vector2=deck.face
		var lintel:=local.dot(door)>2.824 and absf(local.cross(door))<1.426
		var edge:=maxf(absf(local.x),absf(local.y))
		var cap:float=B.Hall.GATE if lintel else (B.Hall.INNER if edge<=2.56 else B.Hall.BEAM)
		limit=minf(limit,deck.h+maxf(.0,cap-(tall+.054)))
	return limit
var landmarks:Dictionary={}
var spawn:=Vector3(0,0,28)
var spawn_angle:=0.
var custom:=false
var plans:Dictionary={}
var unlocked:=0
var elite_done:=false
var uid:=0

static func blank(studio:bool=false)->Dictionary:
	return {"mode":"island" if studio else "story","parts":[],"nonce":0}

func _init(blueprint:Dictionary={}):
	plans=blueprint.duplicate(true) if not blueprint.is_empty() else blank()
	custom=plans.mode=="island"
	# Fixed camps, chests and guardians follow the elevation of painted cells.
	for part in plans.parts:
		if part.type=="floor":floor_cells[cell(Vector2(part.x,part.z))]=part
	if custom:
		island("studio",0,0,40,36,0,2.6,"grass")
		spawn=Vector3(0,0,12)
	else:
		_adventure()
		FortPlan.new().plan(self)
		# Fill the narrow gap at the rounded west landing without changing
		# the span list, terrain generator or the order of earlier surfaces.
		_register(ground_index,{"id":"kiln","p":Vector2(42.6875,-9.0625),
			"half":Vector2(.3125,.9375),"h":1.4,"r":0.,"k":"stone"})
		_villages()
	for part in plans.parts:
		if part.k==B.Hall.KEY:_gallery(part)
	for d in plans.parts:
		if d.type=="floor":
			if d.k=="bridge":
				var angle:=float(d.rot)*PI*.5
				var edge:=Vector2(d.x,d.z)+Vector2(-cos(angle),sin(angle))*.9
				var sideways:=int(d.rot)%2==1
				wall(edge.x,edge.y,2. if sideways else .125,.125 if sideways else 2.,.94,"railing",d.h)
	for d in plans.parts:
		if d.type=="object":
			_place(d)

static func cell(p:Vector2)->Vector2i:
	return Vector2i((p/GRID+Vector2.ONE*.5).floor())
static func snap(p:Vector2)->Vector2:
	return Vector2(cell(p))*GRID
static func in_rect(p:Vector2,r:Dictionary,m:float=0.)->bool:
	var x:float=absf(p.x-r.p.x)-r.half.x+m
	var y:float=absf(p.y-r.p.y)-r.half.y+m
	if x>0 or y>0:return false
	var radius:=maxf(0.,r.r-m)
	if radius==0. or x < -radius or y < -radius:return true
	return (x+radius)*(x+radius)+(y+radius)*(y+radius)<=radius*radius
static func bin_at(p:Vector2)->Vector2i:return Vector2i((p/BIN).floor())
func _register(table:Dictionary,d:Dictionary,reach:=.01):
	var first:=bin_at(d.p-d.half-Vector2.ONE*reach)
	var last:=bin_at(d.p+d.half+Vector2.ONE*reach)
	for i in range(first.x,last.x+1):
		for j in range(first.y,last.y+1):
			var key:=Vector2i(i,j)
			if not table.has(key):table[key]=[]
			table[key].append(d)
func island(id:String,x:float,z:float,w:float,d:float,h:float,r:float,k:String):
	islands.append({"id":id,"p":Vector2(x,z),"half":Vector2(w,d)*.5,"h":h,"r":r,"k":k})
	_register(ground_index,islands.back())
func span(id:String,a:Vector3,b:Vector3,w:float,k:String,rail:int):
	var along:=B.flat(a).direction_to(B.flat(b))
	var dist:=B.flat(a).distance_to(B.flat(b))
	spans.append({"p":B.flat((a+b)*.5),"id":id,"half":Vector2(w,dist)*.5 if absf(along.y)>.5 else Vector2(dist,w)*.5,
		"a":a,"b":b,"w":w,"r":0.,"k":k,"rail":rail,"length":dist,"axis":along})
	_register(ground_index,spans.back())
func zone(k:String,x:float,z:float,w:float,d:float,r:float=.26):
	zones.append({"k":k,"p":Vector2(x,z),"half":Vector2(w,d)*.5,"h":base_height(Vector2(x,z)),"r":r})
	_register(cover_index,zones.back())
func base_height(p:Vector2)->float:
	for s in ground_index.get(bin_at(p),EMPTY_LIST):
		if in_rect(p,s):
			if s.has("h"):return s.h
			return lerpf(s.a.y,s.b.y,(p-B.flat(s.a)).dot(s.axis)/s.length)
	return VOID
func height(p:Vector2)->float:
	if not galleries.is_empty():
		var deck:=flooring(p)
		if deck>VOID:return deck
	if not floor_cells.is_empty():
		var d=floor_cells.get(cell(p))
		if d!=null:return float(d.h)
	return base_height(p)
func material(p:Vector2)->String:
	if not galleries.is_empty() and flooring(p)>VOID:return "wood"
	if not floor_cells.is_empty():
		var d=floor_cells.get(cell(p))
		if d!=null:return "wood" if d.k=="bridge" else d.k
	var bin:=bin_at(p)
	var surfaces:Array=cover_index.get(bin,EMPTY_LIST)
	for j in range(surfaces.size()-1,-1,-1):
		if in_rect(p,surfaces[j]):return surfaces[j].k
	for s in ground_index.get(bin,EMPTY_LIST):
		if in_rect(p,s):return s.k
	return "void"
func region(p:Vector2)->String:
	for s in ground_index.get(bin_at(p),EMPTY_LIST):
		if in_rect(p,s):return s.id
	return "studio" if custom else "wild"
func position(x:float,z:float)->Vector3:
	return Vector3(x,height(Vector2(x,z)),z)

func wall(x:float,z:float,w:float,d:float,top:float,kind:String="solid",h:float=-100.,rad:float=0.)->void:
	if h < -80.:h=height(Vector2(x,z))
	var bounds={"p":Vector2(x,z),"half":Vector2(w,d)*.5,"top":h+top,"base":h,"r":rad,"k":kind}
	if kind in ["seal","knight"]:barrier.append(bounds)
	else:
		walls.append(bounds)
		_register(wall_index,bounds,6.57)
func blocked(p:Vector2,foot:float,r:float=.3,projection:bool=false)->bool:
	for b in barrier:
		if b.k=="seal" and unlocked>=2:continue
		if b.k=="knight" and elite_done:continue
		if absf(p.y-b.p.y)<b.half.y+r and absf(p.x-b.p.x)<b.half.x+r and foot<b.top:return true
	for o in (wall_index.get(bin_at(p),EMPTY_LIST) if r<6.5 else walls):
		if absf(p.x-o.p.x)>=o.half.x+r or absf(p.y-o.p.y)>=o.half.y+r:continue
		if foot+.03>=o.top or foot+(0. if projection else 1.63)<o.base-.16:continue
		if o.r>0 and not in_rect(p,o,-r):continue
		return true
	return false
func clear(a:Vector3,b:Vector3)->bool:
	# Sight lines across different storeys must not pass through a ledge or a bridge deck.
	if absf(a.y-b.y)>1.47:
		var n:=clampi(ceili(a.distance_to(b)*1.82),3,54)
		for i in range(1,n):
			var pt:=a.lerp(b,float(i)/n)
			if height(B.flat(pt))>pt.y+.03:return false
	# Segment vs. obstacle footprints, including the two seal doors.
	var group:Array=wall_index.get(bin_at(B.flat(a)),EMPTY_LIST) if a.distance_squared_to(b)<42.2 else walls
	for i in 2:
		for o in (barrier if i==0 else group):
			if i==0 and ((o.k=="seal" and unlocked>=2) or (o.k=="knight" and elite_done)):continue
			if maxf(a.y,b.y)<o.base-.2 or minf(a.y,b.y)>o.top:continue
			if maxf(a.x,b.x)<o.p.x-o.half.x or minf(a.x,b.x)>o.p.x+o.half.x:continue
			if maxf(a.z,b.z)<o.p.y-o.half.y or minf(a.z,b.z)>o.p.y+o.half.y:continue
			var size:=Vector3(o.half.x*2.,o.top-o.base+.2,o.half.y*2.)
			var lower:=Vector3(o.p.x-o.half.x,o.base-.2,o.p.y-o.half.y)
			if AABB(lower,size).intersects_segment(a,b)!=null:return false
	return true
func passable(p:Vector2,here:float,r:float=.30,safe:bool=false)->bool:
	var h:=height(p)
	if h>here+.43:return false
	if safe and (h<here-1.2 or material(p) in ["spike","lava","void"]):return false
	return not blocked(p,maxf(h,here),r)
func safe_spawn(pos:Vector3,offset:Vector2=Vector2.ZERO)->Vector3:
	for i in range(85):
		var t:=Vector2.from_angle(i*2.4)*sqrt(i)*.49
		var p:=B.flat(pos)+offset+t
		var h:=height(p)
		if h>VOID and B.safe(material(p)) and not blocked(p,h,.38):
			return B.v3(p,h)
	return pos

# Modular fortifications use the same openings and widths in simulation, previews and construction.
static func masonry(k:String,p:Vector2,yaw:float)->Array:
	if k==B.Hall.KEY:return B.Hall.masonry(p,yaw)
	var result:=[]
	var scale:=B.scale_of(k)
	var axis:=Vector2(cos(yaw),-sin(yaw))
	var column:=absf(axis.y)>.7
	var pieces:=[]
	if k in B.Market.BODY:
		var body:Vector3=B.Market.BODY[k]
		pieces=[[.0,body.x,body.z,body.y,.064]]
	match k:
		"gatehouse":pieces=[[-5.25,3.85,2.94,10.5,.09],[5.25,3.85,2.94,10.5,.09]]
		"lancet":pieces=[[-2.91,.89,1.45,5.52,.082],[2.91,.89,1.45,5.52,.082]]
		"rampart","fanlight","standard":pieces=[[.0,2.,1.03,6.51,.0]]
		"turret","needle","bastion":
			var w:=5.82 if k=="bastion" else 5.58
			pieces=[[.0,w,w,10.7 if k=="bastion" else 19.,2.15]]
		"belfry":pieces=[[.0,6.96,6.5,26.,.481]]
	for item in pieces:
		var size:=Vector2(item[1],item[2])*scale
		if column:size=Vector2(size.y,size.x)
		result.append({"p":p+axis*item[0]*scale,"half":size*.5,"top":item[3]*scale,"r":item[4]*scale})
	return result
func prop(k:String,x:float,z:float,yaw:float=0.,s:float=1.,h:float=-100.,collide:=true):
	if h< -80.:h=height(Vector2(x,z))
	props.append({"k":k,"pos":Vector3(x,h,z),"angle":yaw,"size":s})
	if not collide:return
	var turn:=absf(sin(yaw))>.7
	if k in B.KEEP or k in B.Market.BODY:
		for pier in masonry(k,Vector2(x,z),yaw):
			wall(pier.p.x,pier.p.y,pier.half.x*2.,pier.half.y*2.,pier.top,k,h,pier.r)
		if k==B.Hall.KEY:
			var gate:=Vector2(x,z)+B.Hall.axis(yaw)*3.412
			wall(gate.x,gate.y,2.386 if turn else .594,.594 if turn else 2.386,1.629,"lintel",h+B.Hall.GATE)
			roof(Vector3(x,h+B.Hall.INNER+1.17,z),Vector3(7.777,2.34,7.777))
			for side in [-3.268,3.268]:
				roof(Vector3(x+side,h+B.Hall.BEAM+.263,z),Vector3(1.24,.526,7.777))
				roof(Vector3(x,h+B.Hall.BEAM+.263,z+side),Vector3(7.777,.526,1.24))
		if k in ["gatehouse","lancet"]:
			var span:=Vector3(14.,2.92,2.83) if k=="gatehouse" else Vector3(6.51,1.37,1.44)
			roof(Vector3(x,h+(7.433 if k=="gatehouse" else 6.711)*s,z),Vector3(span.z,span.y,span.x)*s if turn else span*s)
		return
	match k:
		"maple","fir","pine","willow","cedar":
			wall(x,z,.88*s,.88*s,5.*s,k,h,.44*s)
		"rock":wall(x,z,1.53*s,1.41*s,1.55*s,k,h,.64*s)
		"pillar","obelisk","broken":wall(x,z,1.29*s,1.29*s,(2.42 if k=="broken" else 6.)*s,k,h,.12)
		"lamp","lantern","flag","post":wall(x,z,.56*s,.56*s,3.5*s,k,h,.2)
		"wall":wall(x,z,(.74 if turn else 2.)*s,(2. if turn else .74)*s,2.25*s,k,h)
		"crate":wall(x,z,1.04*s,1.04*s,1.12*s,k,h)
		"arch":
			roof(Vector3(x,h+5.43*s,z),Vector3(1.67 if turn else 8.94,1.54,8.94 if turn else 1.67)*s)
			for sign in [-1.,1.]:
				var at:Vector2=Vector2(x,z)+Vector2(cos(yaw),-sin(yaw))*sign*3.25*s
				wall(at.x,at.y,1.52*s,1.52*s,6.*s,k,h,.13)
func chest(id:String,x:float,z:float,prize:String,angle:float=0.,guard:String=""):
	var d={"id":id,"pos":position(x,z),"prize":prize,"angle":angle,"guard":guard}
	boxes.append(d)
	landmarks[id]=d
	wall(x,z,1.13,1.03,.93,"chest",d.pos.y,.28)
func camp(id:String,x:float,z:float):
	var d={"id":id,"pos":position(x,z)}
	markers.append(d)
	landmarks[id]=d
	wall(x,z,.8,.8,2.9,"camp",d.pos.y,.4)
func enemy(k:String,id:String,x:float,z:float,angle:=PI):
	var d={"k":k,"id":id,"pos":position(x,z),"angle":angle}
	enemies.append(d)
	landmarks[id]=d
func trap(k:String,x:float,z:float,shift:float=0.,angle:=0.):
	hazards.append({"k":k,"pos":position(x,z),"shift":shift,"angle":angle,"id":"swing"+str(hazards.size())})
	var turn:=absf(sin(angle))>.7
	var axis:=Vector2(cos(angle),-sin(angle))
	var mount:=Vector2(x,z)+Vector2(sin(angle),cos(angle))*TRAP_DEPTH
	var floor_y:=height(Vector2(x,z))
	roof(Vector3(mount.x,floor_y+5.39,mount.y),Vector3(.66 if turn else 8.38,.56,8.38 if turn else .66))
	for dir in [-1.,1.]:
		var p:Vector2=mount+axis*3.98*dir
		wall(p.x,p.y,.55,.55,5.3,k,floor_y)
static func angle_at(d:Dictionary,t:float)->float:
	return sin(t*(1.88 if d.k=="hammer" else 2.19)+d.shift)*.99
static func head_at(d:Dictionary,t:float)->Vector3:
	var a:=angle_at(d,t)
	return d.pos+Vector3(4.15*sin(a),5.13-4.15*cos(a),0).rotated(Vector3.UP,d.angle)
func _place(d:Dictionary):
	var a:float=float(d.rot)*PI*.5
	var p:=position(d.x,d.z)
	if p.y==VOID:return
	if d.k=="spawn":
		spawn=p
		spawn_angle=PI-a
	elif d.k=="chest":chest(d.id,d.x,d.z,d.get("loot","supplies"),a)
	elif d.k=="camp":camp(d.id,d.x,d.z)
	elif d.k in ["axe","hammer"]:trap(d.k,d.x,d.z,0.,a)
	elif B.FOES.has(d.k):enemy(d.k,d.id,d.x,d.z,PI-a)
	else:prop(d.k,d.x,d.z,a,B.scale_of(d.k))

# Dimensions are the solid part at ground level. Masts, shop awnings and instruments are taller.
func _villages():
	for v in [
		["letterbox",-3.651,24.423,.14,1.,.64,.62,1.557],["letterbox",5.361,18.569,-.64,.825,.64,.62,1.557],
		["scrivener",-6.911,3.962,PI,.851,3.24,1.251,3.07],["scrivener",7.489,7.463,PI,.922,3.24,1.251,3.07],
		["apothecary",-28.224,-2.573,0.,.773,2.945,1.352,2.871],
		["stack",34.682,-10.488,0.,1.18,2.874,1.936,7.427],["stack",40.544,5.991,PI*.5,.898,2.874,1.936,7.427],
		["anvil",38.819,-4.475,.238,1.,1.12,1.07,1.409],
		["wheelshop",25.461,20.974,0.,.854,2.79,1.185,2.421],["wheelshop",51.683,-15.334,PI*.5,1.,2.79,1.185,2.421],
		["font",5.572,-34.584,.162,1.,2.,2.,1.741],["font",-5.357,-40.449,.07,.963,2.,2.,1.741],
		["orrery",-7.67,-78.401,.491,1.102,1.67,1.524,3.34],["folio",7.88,-62.438,-1.675,.967,1.17,.891,1.61],
		["folio",8.033,-64.222,-1.311,.967,1.17,.891,1.61],["folio",6.07,-60.419,-2.784,.967,1.17,.891,1.61]]:
		var h:=height(Vector2(v[1],v[2]))
		props.append({"k":v[0],"pos":Vector3(v[1],h,v[2]),"angle":v[3],"size":v[4]})
		var side:=absf(sin(v[3]))>.7
		wall(v[1],v[2],v[6 if side else 5]*v[4],v[5 if side else 6]*v[4],v[7]*v[4],v[0],h,.114)
func _adventure():
	island("haven",0,24,25,20,0,3.85,"grass")
	island("court",0,0,30,20,1.4,3.5,"grass")
	island("fen",-32,0,22,23,1.4,3.35,"grass")
	island("kiln",32,0,22,23,1.4,3.35,"stone")
	island("keep",0,-38,24,20,3.1,2.05,"stone")
	island("spire",0,-70,33,28,5.42,5.6,"stone")
	span("haven",Vector3(0,0,14),Vector3(0,1.4,10),5.3,"stone",2)
	span("fen",Vector3(-15,1.4,0),Vector3(-21,1.4,0),4.15,"wood",2)
	span("kiln",Vector3(15,1.4,0),Vector3(21,1.4,0),4.15,"wood",2)
	span("bridge",Vector3(0,1.4,-10),Vector3(0,3.1,-28),1.96,"wood",1)
	span("keep",Vector3(0,3.1,-48),Vector3(0,5.42,-56),5.44,"stone",2)
	zone("stone",0,22,4.4,16)
	zone("stone",0,0,4.75,20)
	zone("stone",0,0,30,3.91)
	zone("stone",0,0,11.8,10.2,4.5)
	zone("mud",-24.25,0,6.5,14,1.29)
	zone("mud",-29.2,4.9,5.9,6.,1.)
	zone("poison",-31.8,-2.5,5.9,14.65,1.3)
	zone("poison",-36,5.,7.,3.5,1.)
	zone("spike",-26.7,-7.8,3.6,3.,.05)
	zone("ice",25.5,0,9.,13.,1.55)
	zone("ice",31.4,5.6,5.2,6.8,.75)
	zone("lava",33.7,-3.6,6.2,12.,1.12)
	zone("lava",37.,4.42,6.3,2.15,.4)
	zone("spike",31.3,3.36,3.95,1.59,.18)
	zone("spike",25.7,-7.8,4.33,2.65,.09)
	zone("mud",-10.,-5.4,5.5,3.65,1.18)
	zone("ice",9.55,4.84,6.6,3.6,.83)
	zone("spike",-8.,-39.5,2.5,7.8,.13)
	zone("spike",8.,-39.5,2.5,7.8,.13)
	zone("ice",0,-38.5,9.8,8.,3.96)
	zone("lava",-11.64,-71.,3.5,13.76,1.45)
	zone("lava",11.64,-71.,3.5,13.76,1.45)
	zone("lava",0,-80.39,11.52,2.2,.86)
	# Pillars and gateways frame sightlines. The two magical fields span the entire gap.
	for side in [-1.,1.]:
		prop("broken",side*3.287,15.24,side*.118,1.058)
	wall(0,-10.14,15.,.48,11.,"seal",1.28)
	wall(0,-48.2,15.,.49,11.,"knight",3.)
	for r in spans:
		if r.rail<1:continue
		for side in [-1.,1.]:
			if side>0 and r.rail==1:continue
			var t:Vector2=r.p+Vector2(-r.axis.y,r.axis.x)*(r.w*.5-.04)*side
			var horizontal:bool=absf(r.axis.x)>.5
			wall(t.x,t.y,r.length if horizontal else .12,.12 if horizontal else r.length,1.1+absf(r.b.y-r.a.y),"railing",minf(r.a.y,r.b.y))
	# A little asymmetry keeps the courtyard silhouettes from reading as a grid.
	for e in [["maple",-7.75,21.,1.30],["fir",-10.,18.,1.18],["fir",-9.,26.6,1.4],["fir",8.45,16.9,1.4],
		["maple",9.42,22.66,1.15],["pine",6.7,29.5,.92],["cedar",-7.1,31.,1.15],["fir",-4.71,32.31,1.1],
		["broken",-5.7,26.,.99],["pillar",6.6,20.,.85],["broken",7.69,28.13,.67],["rock",-7.1,19.,1.4],
		["rock",8.9,22.,1.02],["rock",9.8,21.2,.61],["rock",-6.55,29.,1.09],["crate",-4.7,23.15,.93],
		["lantern",-2.75,18.2,1.],["lantern",2.75,18.2,1.],["flag",-4.95,16.1,1.1],["flag",5.4,16.9,1.11],
		["maple",10.5,-5.9,1.36],["pine",13.,-3.8,.91],["cedar",-11.,5.94,1.31],["fir",-13.,3.85,.81],
		["pillar",-5.8,6.,1.],["broken",5.4,5.9,.85],["broken",-5.8,-6.42,1.],["pillar",6.15,-6.,.91],
		["rock",12.24,7.,1.26],["rock",-10.,7.6,.96],["flag",-13.,-3.32,1.],["flag",13.,3.,1.],
		["lantern",-2.68,7.18,1.],["lantern",2.68,7.18,1.],["crate",-8.96,3.043,1.,0.],
		["willow",-38.,8.6,1.45],["willow",-25.,8.,1.2],["fir",-29.,9.7,.95],["willow",-36.,-7.8,1.32],
		["pine",-39.2,-6.32,.91],["broken",-28.7,-5.81,1.1],["rock",-23.52,-7.9,.89],
		["rock",-41.,4.37,1.36],["pillar",-40.7,-3.,1.],["lantern",-37.,2.53,.88],
		["fir",40.,7.96,1.1],["cedar",36.9,8.92,.95],["fir",25.,8.,1.41],["fir",38.,-9.,1.31],
		["broken",30.4,-6.1,.91],["rock",24.,-8.,1.42],["rock",29.,8.87,1.01],["obelisk",41.,-4.,1.25],
		["broken",41.,4.,1.1],["lantern",37.8,2.45,.9],["crate",23.9,6.33,.93]]:
		prop(e[0],e[1],e[2],e[4] if e.size()>4 else sin(e[1]*5.)*.65,e[3])
	# The bridge swings are phase-shifted so both can be crossed without taking damage.
	trap("axe",0,-15.35,.37)
	trap("hammer",0,-22.51,2.18)
	for dir in [-1,1]:
		_room(10.91*dir,-38.,18.,1.)
		_room(14.96*dir,-70.,20.,1.48)
		prop("flag",dir*5.4,-31.,0.,1.1)
		prop("flag",dir*5.5,-45.7,0.,1.14)
		prop("lantern",dir*5.2,-59.7,0.,1.42)
		prop("obelisk",dir*8.63,-79.7,0.,1.47)
		prop("maple",dir*12.5,-60.,dir*.72,1.04)
		for j in 4:
			var px:float=dir*(4.5+j*1.9)
			prop("wall",px,-46.97,0.,1.1)
			prop("wall",px,-29.21,0.,1.1)
		for j in 5:
			var px:float=dir*(5.+j*1.95)
			prop("wall",px,-57.45,0.,1.25)
		for j in 6:
			prop("wall",dir*(1.+j*2.),-82.52,0.,1.17)
	camp("base",-3.5,21.3)
	camp("cross",-4.87,-4.39)
	camp("tower",-4.6,-31.2)
	camp("altar",-3.45,-46.05)
	chest("start",3.38,21.05,"welcome",-.52)
	chest("west",-39.2,-.25,"mire",1.57,"w2")
	chest("east",39.48,-.45,"frost",-1.57,"e2")
	chest("loot",4.61,-44.38,"knight",-.4,"knight")
	chest("secret",6.3,31.32,"cache",-2.55)
	chest("hollow",-28.5,-9.6,"cache",.47)
	enemy("scout","s0",.45,3.76)
	enemy("guard","s1",6.73,-2.85)
	enemy("archer","s2",-8.8,-.24)
	enemy("scout","w1",-24.1,.4,PI*.5)
	enemy("guard","w2",-37.,.95,PI*.5)
	enemy("archer","w3",-28.,-4.1,PI*.5)
	enemy("archer","e1",29.23,-3.54,-PI*.5)
	enemy("guard","e2",37.86,1.23,-PI*.5)
	enemy("scout","e3",25.34,2.5,-PI*.5)
	enemy("elite","knight",0,-39.32)
	enemy("boss","titan",0,-72.6)
func _room(x:float,z:float,dist:float,s:float):
	for i in range(5):
		var y:=z+(float(i)/4.-.5)*dist
		prop("pillar" if i%2==0 else "broken",x,y,0.,s)
	for i in range(10):
		prop("wall",x,z+((i+.5)/10.-.5)*dist,PI*.5,dist/20.+.08)


# Camera sweep from sternum to boom endpoint. Its narrow padding keeps the near plane outside masonry.
var overheads:Array=[]
func roof(p:Vector3,size:Vector3):
	overheads.append(AABB(p-size*.5,size))
# Let the end of the orbit slide up a continuous slope. A hard limit at
# the player's heels would force the boom to shorten rapidly during a rise.
# Only consider the same span or its landings. Do not climb a floor above.
func orbit_floor(anchor:Vector3,ideal:Vector3,allow:float)->float:
	var point:=B.flat(ideal)
	var floor_y:=height(point)+.283
	var result:=minf(anchor.y+.261,floor_y)
	if floor_y<ideal.y-.081 or floor_y<anchor.y+.261 or allow<=.0:return result
	if not floor_cells.is_empty() and floor_cells.has(cell(point)):return result
	for s in ground_index.get(bin_at(point),EMPTY_LIST):
		if s.has("h") or absf(s.a.y-s.b.y)<.13:continue
		var axis:Vector2=s.axis
		var offset:=point-B.flat(s.a)
		var along:=offset.dot(axis)
		var side:=absf(offset.cross(axis))
		if along<-.15 or along>s.length+.15 or side>s.w*.5:continue
		var base:=B.flat(anchor-s.a)
		var grade:float=(s.b.y-s.a.y)/s.length
		if absf(base.cross(axis))>s.w*.5+.53:continue
		var level:float=s.a.y+grade*clampf(base.dot(axis),.0,s.length)
		if absf(level-anchor.y)>.35:continue
		var blend:float=allow*(1.-smoothstep(.07,.35,absf(level-anchor.y)))
		blend*=smoothstep(.0,.266,s.w*.5-side)
		return lerpf(result,minf(anchor.y+2.47,floor_y),blend)
	return result
func camera_fraction(a:Vector3,b:Vector3)->float:
	var r:=.184
	var length:=a.distance_to(b)
	if length<.001:return 1.
	var fraction:=1.
	# Include the near-plane allowance in the sweep itself. Otherwise an
	# overhead edge first clips 39 mm in a single display update.
	var padded:=b+(b-a)*(.04/length)
	var start:=a.min(padded)-Vector3.ONE*.993
	var end:=a.max(padded)+Vector3.ONE*.993
	var group:Array=wall_index.get(bin_at(B.flat(a)),EMPTY_LIST) if length<5.53 else walls
	for j in 2:
		for o in (barrier if j==0 else group):
			if start.x>o.p.x+o.half.x or end.x<o.p.x-o.half.x or start.z>o.p.y+o.half.y or end.z<o.p.y-o.half.y:continue
			if start.y>o.top or end.y<o.base-.13:continue
			if j==0 and ((o.k=="seal" and unlocked>=2) or (o.k=="knight" and elite_done)):continue
			var low:=Vector3(o.p.x-o.half.x,o.base-.13,o.p.y-o.half.y)
			var ext:=Vector3(o.half.x*2.,o.top-o.base+.13,o.half.y*2.)
			var radius:=r
			if o.k=="gallery":radius=.991
			elif o.k in ["lancet","gatehouse","keep","lantern"]:radius=.37
			var box:=AABB(low,ext).grow(radius)
			if box.has_point(a):
				box=AABB(low,ext).grow(.091)
				if box.has_point(a):
					# The rounded corners of a turret are walkable inside its bounding box.
					# Start on the curved side instead of discarding this collider entirely.
					var limit:=maxi(1,ceili(fraction*length/.086))
					for i in range(1,limit+1):
						var at:=a.lerp(b,i*fraction/limit)
						if not box.has_point(at):break
						if in_rect(B.flat(at),o,-.142):
							fraction*=float(i-1)/limit
							break
					continue
			var hit=box.intersects_segment(a,padded)
			if hit!=null:fraction=minf(fraction,maxf(.0,a.distance_to(hit)-.038)/length)
	for cap:AABB in overheads:
		if cap.end.x<start.x or cap.position.x>end.x or cap.end.z<start.z or cap.position.z>end.z:continue
		var q=cap.grow(r).intersects_segment(a,padded)
		if q!=null:fraction=minf(fraction,maxf(.0,a.distance_to(q)-.039)/length)
	# Look both up and down. In the cistern a rising ray can enter the thickness of a bridge.
	var steps:=maxi(1,ceili(length*fraction/.321))
	for i in range(1,steps+1):
		var v:=a.lerp(b,i*fraction/steps)
		if v.y<height(B.flat(v))+.21:
			var lo:=float(i-1)*fraction/steps
			var hi:=float(i)*fraction/steps
			for j in 10:
				var mid:=(lo+hi)*.5
				var q:=a.lerp(b,mid)
				if q.y<height(B.flat(q))+.21:hi=mid
				else:lo=mid
			fraction=lo
			break
	return clampf(fraction,.035,1.)
