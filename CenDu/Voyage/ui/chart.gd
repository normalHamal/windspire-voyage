## Shared north-up atlas and player-relative compass map. Geometry is read from the active layout.
extends RefCounted
const B=preload("res://core/book.gd")
const Art=preload("res://world/brush.gd")
const Ink=preload("res://ui/ink.gd")
const Atlas=preload("res://core/atlas.gd")
const J=preload("res://core/journey.gd")
const F=preload("res://core/fighter.gd")
const Plate=preload("res://ui/atlas_plate.gd")
var paper:=Rect2()
const WATER=Color("18373d")
const COLORS={"grass":"567f58","stone":"a69c79","mud":"865339","ice":"6ed9e7","lava":"f46e3a","wood":"a4774d","poison":"bb67be","spike":"553f52","bridge":"ae814e","wall":"485250"}
var shapes:Array=[]
var dots:Array=[]
var sim:J
var ui:Ink
var scale:=3.
var center:=Vector2.ZERO
var where:=Vector2.ZERO
var radius:=0.
var mask:=PackedVector2Array()
var yaw:=0.
var rotate:=false
var mini:=true
var atlas_size:=1.
var bounds:=Rect2(Vector2(-50,-87),Vector2(132,132))
func _init(session:J):
	sim=session
	for q in sim.land.islands:add_shape(q,0)
	for q in sim.land.spans:add_shape(q,1)
	for q in sim.land.zones:add_shape(q,2)
	if sim.land.custom:bounds=Rect2(-20.,-19.,40.,38.)
	for d in sim.land.plans.parts:
		var p:=Vector2(d.x,d.z)
		bounds=bounds.expand(p-Vector2(2,2)).expand(p+Vector2(2,2))
		if d.type=="floor":
			add_shape({"k":d.k,"p":p,"half":Vector2.ONE*1.035,"r":0.},3)
	for d in sim.land.walls:
		if d.k in ["wall","gallery","castle","lancet","gatehouse","girder"] and d.half.length()>1.18:
			add_shape({"k":"wall","p":d.p,"half":d.half.max(Vector2(.388,.388)),"r":.0},4)
		elif d.k=="keep":
			dots.append({"p":d.p,"s":maxf(d.half.x,d.half.y),"k":"tower","col":Color("516570")})
	for q in sim.land.props:
		var tree:bool=q.k in ["maple","pine","fir","cedar","willow"]
		if not tree and q.k not in ["rock","wall","pillar","obelisk","broken","arch"]:continue
		dots.append({"p":B.flat(q.pos),"s":q.size*(1.09 if tree else .59),"k":q.k,"col":Color("d7ac4e") if q.k=="maple" else (Color("295846") if tree else Color("545e51"))})
func add_shape(q:Dictionary,layer:int):
	var ring:=Art.arc_rect(q.half,q.r,3,999.) if q.r>.01 else PackedVector2Array([-q.half,Vector2(q.half.x,-q.half.y),q.half,Vector2(-q.half.x,q.half.y)])
	for j in ring.size():ring[j]+=q.p
	shapes.append({"pts":ring,"p":q.p,"r":q.half.length(),"col":Color(COLORS.get(q.k,"476a53")),"layer":layer,
		"k":q.k,"id":q.get("id",""),"half":q.half,"span":q if layer==1 else {}})
func pos(v:Vector2)->Vector2:
	var q:Vector2=(v-where)*scale
	return center+(q.rotated(-yaw) if rotate else q)
func inside(p:Vector2,margin:float=4.)->bool:
	return center.distance_squared_to(p)<pow(radius-margin,2) if mini else paper.grow(-margin).has_point(p)
func geometry():
	if mini:
		mask=PackedVector2Array()
		for k in 40:mask.append(center+Vector2.from_angle(k*TAU/40)*radius)
	for d in shapes:
		if mini and where.distance_to(d.p)>d.r+radius/scale:continue
		var pts:=PackedVector2Array()
		var outside:=false
		for point in d.pts:
			var v:=pos(point)
			pts.append(v)
			if not inside(v,.1):outside=true
		var chunks:Array=Geometry2D.intersect_polygons(pts,mask) if outside else [pts]
		for piece in chunks:
			if piece.size()<3:continue
			if outside and Geometry2D.triangulate_polygon(piece).is_empty():continue
			ui.draw_colored_polygon(piece,d.col)
			if d.layer==0:
				var outline:PackedVector2Array=piece.duplicate()
				outline.append(outline[0])
				ui.draw_polyline(outline,Color(.95,.854,.594,.568),1.8,true)
	for d in dots:
		var p:=pos(d.p)
		var r:float=scale*d.s
		if not inside(p,r):continue
		if d.k in ["arch","pillar","broken","wall","obelisk"]:
			ui.rect(p.x-r,p.y-r,r*2,r*2,d.col)
		else:ui.disk(p.x,p.y,r,d.col)
		if d.k=="tower":ui.circle(p.x,p.y,r*.891,Color("dbc289"),1.15)
func markers(p:F,scale_mark:float,full:=false,mark:String=""):
	for q in sim.land.hazards:
		if q.has("room") and sim.gears.brake>.99:continue
		var pt:=pos(B.flat(q.pos))
		if inside(pt,5.):ui.diamond(pt.x,pt.y,3.5*scale_mark,Color("ff8551"))
	for f in sim.foes:
		if not f.alive():continue
		var pt:=pos(f.xy())
		if not inside(pt):continue
		var d:=3.6*scale_mark if f.kind not in ["boss","elite"] else 6.*scale_mark
		ui.diamond(pt.x,pt.y,d+1.3,Ink.INK)
		ui.diamond(pt.x,pt.y,d,Color("ff7356"))
	for l in sim.land.markers:
		var pt:=pos(B.flat(l.pos))
		if not inside(pt,9.):continue
		ui.disk(pt.x,pt.y,8.*scale_mark,Ink.INK)
		ui.glyph("camp",pt.x,pt.y,8.*scale_mark,Ink.MINT if sim.lamps.has(l.id) else Ink.PAPER)
	for q in sim.land.boxes:
		var pt:=pos(B.flat(q.pos))
		if not inside(pt,8.):continue
		if sim.opened.has(q.id):
			if not mini:ui.glyph("check",pt.x,pt.y,7.,Color("244034"),2.6)
			continue
		ui.disk(pt.x,pt.y,8.64*scale_mark,Ink.INK)
		ui.glyph("chest",pt.x,pt.y,7.71*scale_mark,Ink.LIGHT)
	for d in sim.land.townsfolk:
		var pt:=pos(B.flat(d.pos))
		if not inside(pt,8.):continue
		var learned:=sim.story.has_reward(d.id)
		var color:Color=Ink.SKY if d.has("role") else (Ink.GOLD if not learned else Ink.MINT)
		var r:=4.7 if mini else 6.2
		ui.disk(pt.x,pt.y,r+1.34,Ink.BG)
		ui.disk(pt.x,pt.y-r*.416,r*.346,color)
		ui.arc(pt.x,pt.y+r*.684,r*.571,-PI,.0,color,1.85)
	for d in sim.land.fixtures:
		if d.k!="lever" or sim.gears.solved.has(d.id):continue
		var pt:=pos(B.flat(d.pos))
		if not inside(pt,6.):continue
		ui.diamond(pt.x,pt.y,5.741,Ink.INK)
		ui.diamond(pt.x,pt.y,3.778,Ink.SKY)
	for k in sim.targets:
		var pt:=pos(B.flat(sim.targets[k].p))
		if not inside(pt,12.):continue
		if not mini:
			ui.diamond_line(pt.x,pt.y,18.,Ink.LIGHT,2.1)
		elif not sim.land.custom:
			ui.diamond_line(pt.x,pt.y,12.,Ink.LIGHT,1.55)
	if mark!="" and sim.land.landmarks.has(mark):
		var m:=pos(B.flat(sim.land.landmarks[mark].pos))
		if inside(m,16.):
			var ink:=Ink.MINT if sim.lamps.has(mark) else Ink.LIGHT
			ui.circle(m.x,m.y,13.8,Ink.BG,3.52)
			ui.circle(m.x,m.y,13.8,ink,1.77)
			for j in 4:
				var point:=m+B.front(PI*.5*j)*14.
				ui.diamond(point.x,point.y,2.931,ink)
	if full:return
	# The active traveller must remain visible when four players share a lamp.
	for slot in sim.players.size():
		var q:F=sim.players[(slot+p.index+1)%sim.players.size()]
		var pt:=pos(q.xy())
		if not inside(pt,7.):continue
		var fwd:=B.front(q.yaw-yaw)
		var side:=fwd.orthogonal()
		var s:=9.7*scale_mark
		var hue:=Ink.LIGHT if q==p and sim.limit==1 else Color(B.TEAM_COLOR[q.index])
		for i in 2:
			var u:=s*(1.37 if i==0 else 1.)
			ui.draw_colored_polygon(PackedVector2Array([pt+fwd*u*1.04,pt-fwd*u*.814+side*u*.674,pt-fwd*u*.45,pt-fwd*u*.814-side*u*.674]),Ink.INK if i==0 else hue)
func compass(canvas:Ink,p:F,x:float,y:float,r:float,compact:=false):
	ui=canvas
	mini=true
	center=Vector2(x,y)
	radius=r
	where=p.xy()
	yaw=p.yaw
	rotate=true
	scale=r/(22.2 if not compact else 18.74)
	ui.disk(x,y,r+9.,Color(.018,.068,.085,.613))
	ui.disk(x,y,r+3.,WATER)
	geometry()
	markers(p,.91 if not compact else .829)
	ui.circle(x,y,r+.71,Color("2f443a"),4.3)
	ui.circle(x,y,r+2.96,Color("deb873"),1.56)
	ui.circle(x,y,r+6.22,Color(.9,.798,.54,.531),1.)
	for i in 32:
		var f:=B.front(i*TAU/32.-yaw)
		var a:=center+f*(r+1.)
		var b:=center+f*(r+(7. if i%4==0 else 3.))
		ui.draw_line(a,b,Ink.GOLD,1.3,true)
	var north:=B.front(-yaw)
	var pt:=center+north*(r+4.)
	ui.disk(pt.x,pt.y,10.,Ink.INK)
	ui.txt("N",pt.x,pt.y,15,Ink.LIGHT,0.)
	pt+=north*14.3
	ui.diamond(pt.x,pt.y,3.5,Ink.LIGHT)
	ui=null
func full_map(canvas:Ink,p:F,r:Rect2,selected:="",factor:=1.,free_at:=Vector2.INF):
	mini=false
	ui=canvas
	rotate=false
	yaw=0.
	Plate.new().draw(self,p,r,selected,factor,free_at)
	ui=null
