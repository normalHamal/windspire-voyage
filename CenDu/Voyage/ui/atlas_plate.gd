## North-up field chart. Coordinates, lengths and hall footprints come
## from the running Atlas. The compass continues to use the cheaper rings.
extends RefCounted
const Ink=preload("res://ui/ink.gd")
const J=preload("res://core/journey.gd")
const B=J.B
const F=J.Fighter
const Atlas=J.Atlas
const ZONES={
	"grass":"62855b","stone":"a59977","wood":"c59356",
	"mud":"925435","ice":"77d9e6","poison":"b567c6","lava":"fa713a","spike":"67506d","wall":"425355"}
const COASTS={
	"haven":"92a66a","court":"899262","fen":"648767","kiln":"a79c80",
	"keep":"98978c","spire":"c8ab75","bell":"a3937d","drain":"73625b","choir":"a69076",
	"forge":"b69463","lift":"a67d50"}
const NAMES=[
	["天轮圣所",-17.,-70.,-26.,-70.,-1.],["风铸回廊",-12.,-38.,-22.,-38.,-1.],
	["断风桥",3.,-20.,12.,-23.,1.],["回声庭",-12.,-10.,-23.,-19.,-1.],
	["沉翠沼",-43.6,0.,-52.,0.,-1.],["霜烬台",34.,-12.5,40.,-31.,1.],
	["初风台",-13.,25.,-29.,25.,-1.],["钟王上庭",75.,-14.,80.,-14.,1.],
	["悬钟堡",75.,26.,80.,26.,1.]]
const WAY=[
	["浸钟暗渠",Vector2(42.,34.),Vector2(42.,42.26)],
	["三摆悬廊",Vector2(46.,25.25),Vector2(46.,23.)],
	["滚石长阶",Vector2(69.72,6.),Vector2(75.,6.)],
	["青铜升降笼",Vector2(45.5,-8.),Vector2(40.2,-20.5)]]
var ui:Ink
var sim:J
var chart
var actor:F
var box:Rect2
var scale:=1.
var close:=false
var anchor:=""
var map_lo:=Vector2.ZERO
var map_hi:=Vector2.ZERO
var clip:=PackedVector2Array()
var to_draw:=[]
var labels:Array[Rect2]=[]

func draw(card,lead:F,inside:Rect2,pin:String,mag:float,free_at:=Vector2.INF):
	chart=card
	ui=chart.ui
	sim=chart.sim
	box=inside.grow(-1.)
	close=mag>1.01
	actor=lead
	anchor=pin if sim.land.landmarks.has(pin) else ""
	var limits:Rect2=chart.bounds
	if not sim.land.custom:
		limits=limits.expand(Vector2(.0,-92.)).expand(Vector2(.0,46.))
	var origin:Vector2=limits.get_center()
	if close:
		if free_at.is_finite():origin=free_at
		elif anchor!="":origin=B.flat(sim.land.landmarks[anchor].pos)
		elif not sim.story.tracked.is_empty() and sim.targets.has(sim.story.tracked):
			origin=B.flat(sim.targets[sim.story.tracked].p)
		else:origin=lead.xy()
	scale=minf(box.size.x/limits.size.x,box.size.y/limits.size.y)*mag
	if close:scale=clampf(scale,8.1,22.3)
	chart.where=origin
	chart.scale=scale
	chart.center=box.get_center()
	chart.paper=box
	map_lo=origin-box.size*.5/scale
	map_hi=origin+box.size*.5/scale
	clip=rect_points(box)
	_sea()
	_coasts()
	_keep_markers()
	_labels()
	chart.markers(lead,1.14 if close else 1.03,true,anchor)
	_team()
	if not close and not sim.land.custom:_roster()
	_north()
	_ruler()
	_corners()

func pos(pt:Vector2)->Vector2:
	return chart.center+(pt-chart.where)*scale

func safe(pt:Vector2,pad:=1.)->bool:return box.grow(-pad).has_point(pt)

func rect_points(r:Rect2)->PackedVector2Array:
	return PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])

func _sea():
	ui.wash(box.position.x,box.position.y,box.size.x,box.size.y,Color("0e2c37"),Color("1e4343"),true)
	var pitch:=5. if scale>8.1 else 10.
	var start:=pos((map_lo/pitch).ceil()*pitch)
	var k:=pitch*scale
	var grid:=Color(.62,.843,.776,.084)
	var pt:=start
	while pt.x<box.end.x:
		ui.line(pt.x,box.position.y,pt.x,box.end.y,grid,1.)
		pt.x+=k
	pt=start
	while pt.y<box.end.y:
		ui.line(box.position.x,pt.y,box.end.x,pt.y,grid,1.)
		pt.y+=k
	# Copperplate cloud whorls stay faint enough to read as sea, not paths.
	for d in [[.173,.274,.719],[.248,.771,1.1],[.719,.353,1.391],[.808,.123,.917],[.448,.016,.611],[.968,.683,.837],[.04,.811,.482]]:
		var origin:=box.position+box.size*Vector2(d[0],d[1])
		for j in 4:
			var points:=PackedVector2Array()
			for i in 41:
				var t:=float(i)/40.
				var theta:=t*7.4
				var size:float=(.07+.93*t)*d[2]
				var p:=origin+Vector2(cos(theta)*71.*size-73.*t*t,sin(theta)*34.*size+j*4.5)
				if safe(p,2.):points.append(p)
				else:
					if points.size()>=2:ui.draw_polyline(points,Color(.43,.739,.686,.08),1.,true)
					points.clear()
			if points.size()>=2:ui.draw_polyline(points,Color(.43,.739,.686,.08),1.,true)

func _hull(points:PackedVector2Array,col:Color):
	if points.size()>=3:ui.draw_colored_polygon(points,col)

func _trim(points:PackedVector2Array)->PackedVector2Array:
	var p:=points
	for q in p:
		if box.has_point(q):continue
		var result:=Geometry2D.intersect_polygons(p,clip)
		if result.is_empty():return PackedVector2Array()
		p=result[0]
		if p.size()<3 or Geometry2D.triangulate_polygon(p).is_empty():return PackedVector2Array()
		break
	return p

func _seam(p:PackedVector2Array,col:Color,weight:float=1.):
	if p.size()<3:return
	var points:=p.duplicate()
	points.append(points[0])
	ui.draw_polyline(points,col,weight,true)

func _coasts():
	for q in chart.shapes:
		var range_m:float=q.r+1.6
		if q.p.x<map_lo.x-range_m or q.p.x>map_hi.x+range_m or q.p.y<map_lo.y-range_m or q.p.y>map_hi.y+range_m:continue
		var cut:=PackedVector2Array()
		for pt in q.pts:cut.append(pos(pt))
		cut=_trim(cut)
		if cut.is_empty():continue
		to_draw.append([q,cut])
		if q.layer!=0:continue
		var shadow:=Transform2D(.0,Vector2(2.6,7.7))*cut
		_hull(_trim(shadow),Color(.012,.064,.07,.481))
		if not close:
			_seam(cut,Color(.319,.66,.663,.082),22.)
			_seam(cut,Color(.373,.811,.751,.116),11.)
			_seam(cut,Color(.53,.839,.78,.197),4.7)
	for row in to_draw:
		var q:Dictionary=row[0]
		var poly:PackedVector2Array=row[1]
		var fill:=Color(ZONES.get(q.k,"78856f"))
		if q.layer==0:
			fill=Color(COASTS.get(q.id,ZONES.get(q.k,"78856f")))
			var wall:=Transform2D(.0,Vector2(.69,4.96))*poly
			_hull(_trim(wall),fill.darkened(.575))
			var tones:=PackedColorArray()
			for v in poly:
				var r:=clampf((v.y-pos(q.p).y)/(q.r*scale),-.86,.91)
				tones.append(fill.darkened(.279*r) if r>.0 else fill.lightened(-r*.223))
			ui.draw_polygon(poly,tones)
			_seam(poly,Color("e1c48c"),1.51)
		elif q.layer==1:
			_hull(poly,fill)
			_span(q)
		else:
			_hull(poly,fill)
			if q.k in B.HAZARD:
				_seam(poly,fill.darkened(.313))
				_hazard(q,fill)
			elif q.layer==4:
				_seam(poly,Color("aa9e82"))
	for q in chart.dots:
		var at:=pos(q.p)
		var r:float=scale*q.s
		if not safe(at,r+1.):continue
		if q.k=="tower":
			ui.disk(at.x,at.y,r+1.1,Color("333d42"))
			ui.disk(at.x,at.y,r,Color("556669"))
			ui.circle(at.x,at.y,r,Color("dabc85"),1.48)
			ui.disk(at.x,at.y,.58*r,Color("364951"))
			for i in 6:
				var a:=Vector2.from_angle(i*TAU/6.)
				ui.draw_line(at+a*(r*.673),at+a*(r*.93),Color("bdaa84"),1.72,true)
		elif q.k in ["arch","pillar","broken","wall","obelisk"]:
			ui.rect(at.x-r,at.y-r,r*2.,r*2.,q.col)
		elif q.k in ["pine","fir","cedar"]:
			ui.poly([at.x-r*.93,at.y+r*.658,at.x,at.y-r,at.x+r*.93,at.y+r*.658],q.col)
		else:
			ui.disk(at.x+.718,at.y+.67,r,q.col.darkened(.385))
			ui.disk(at.x,at.y,r*.891,q.col)
	_doors()

func _span(q:Dictionary):
	var span:Dictionary=q.span
	var normal:=Vector2(-span.axis.y,span.axis.x)
	var along:Vector2=span.axis
	var origin:=pos(B.flat(span.a))
	var length:float=span.length*scale
	var count:=roundi(length/(5.31 if span.k=="wood" else 10.74))
	var width:float=span.w*.5*scale
	for i in range(1,count):
		var p:=origin+along*(length*i/count)
		var a:=p+normal*width
		var b:=p-normal*width
		if safe(a) and safe(b):ui.draw_line(a,b,Color(.193,.149,.112,.413),1.,true)
	for sign in [-1.,1.]:
		var a:Vector2=origin+normal*width*sign
		var b:=a+along*length
		var edge:=Color("e8c489") if span.rail==2 or (span.rail==1 and sign<0.) else Color("634332")
		for segment in Geometry2D.intersect_polyline_with_polygon(PackedVector2Array([a,b]),clip):
			if segment.size()>=2:ui.draw_polyline(segment,edge,1.57,true)

func _hazard(q:Dictionary,color:Color):
	if q.layer==3 and not close:return
	var at:=pos(q.p)
	var room:Vector2=q.half*scale
	var accent:=color.lightened(.381)
	if q.k=="spike":
		var base:=3.71 if close else 2.22
		var count:=Vector2i((room/(base*1.18)).floor()).max(Vector2i.ONE)
		for i in count.x:
			for j in count.y:
				var v:=at+room*(Vector2(i+.5,j+.5)*2./Vector2(count)-Vector2.ONE)*.841
				if safe(v,base+1.):ui.poly([v.x-base*.861,v.y+base*.71,v.x,v.y-base,v.x+base*.861,v.y+base*.71],accent)
	elif room.x>6.1 and room.y>6.1:
		for t in [-.26,.17]:
			var offset:Vector2=Vector2(room.x*.089,room.y*t)
			var vector:=Vector2(room.x*.473,-room.y*.142)
			var a:=at+offset-vector
			var b:=at+offset+vector
			if safe(a) and safe(b):ui.draw_line(a,b,accent,1.,true)

func _doors():
	for w in sim.land.barrier:
		if w.k=="seal" and sim.land.unlocked>=2:continue
		if w.k=="knight" and sim.land.elite_done:continue
		var p:=pos(w.p)
		if not safe(p,8.):continue
		var center:=Vector2(7.36 if w.k=="seal" else 9.84,.0)
		ui.draw_line(p-center,p+center,Ink.INK,4.89,true)
		ui.draw_line(p-center,p+center,Ink.ROSE,2.1,true)
		ui.diamond(p.x,p.y,4.,Ink.ROSE)
	if not close:return
	if not sim.gears.solved.has("diverter"):
		for hazard in sim.land.machines:
			if hazard.k=="plate":
				var at:=pos(B.flat(hazard.pos))
				var a:=scale*.832
				if safe(at,a+2.):
					ui.boxcut(Rect2(at.x-a,at.y-a,a*2.,a*2.),ui.a(Ink.INK,.668),a*.271,Ink.SKY,1.)
					ui.diamond_line(at.x,at.y,a*.514,Ink.SKY,1.08)
			elif hazard.k=="roller":
				var at:=pos(B.flat(sim.gears.boulder()))
				if safe(at,9.):
					ui.disk(at.x,at.y,7.4,Ink.INK)
					ui.circle(at.x,at.y,6.8,Ink.SKY,1.3)
					ui.arc(at.x,at.y,4.,PI,PI*1.5,Ink.SKY,1.38)
	for q in sim.land.fixtures:
		if q.k not in ["chain","ride"]:continue
		var p:=pos(B.flat(q.pos))
		if not safe(p,10.):continue
		ui.disk(p.x,p.y,8.5,Ink.INK)
		if q.k=="chain":
			for s in [-2.5,2.5]:ui.circle(p.x,p.y+s,3.191,Ink.SKY,1.4)
		else:
			ui.poly([p.x-4.,p.y-1.,p.x,p.y-6.,p.x+4.,p.y-1.],Ink.SKY)
			ui.poly([p.x-4.,p.y+1.,p.x,p.y+6.,p.x+4.,p.y+1.],Ink.SKY)

func _labels():
	if sim.land.custom:return
	if close:
		for part in WAY:
			var pt:=pos(part[1])
			var snap:=pos(part[2])
			var tag:String=part[0]
			var gutter:=ui.text_width(tag,17)*.5+7.
			var label:=Rect2(snap.x-gutter,snap.y-12.,gutter*2.,24.)
			if not box.encloses(label) or not safe(pt,2.):continue
			var fit:=true
			for area in labels:
				if area.intersects(label):fit=false;break
			if not fit:continue
			if snap.distance_to(pt)>36.:
				ui.draw_line(pt,snap,Ink.BG,2.9,true)
				ui.draw_line(pt,snap,Ink.SAND,1.,true)
				ui.diamond(pt.x,pt.y,2.67,Ink.LIGHT)
			ui.boxcut(label,Color(.046,.106,.126,.913),4.7)
			ui.txt(tag,snap.x,snap.y,17,Ink.PAPER,0.,true)
			labels.append(label)
		return
	for entry in NAMES:
		var origin:=pos(Vector2(entry[1],entry[2]))
		var index:=pos(Vector2(entry[3],entry[4]))
		var dir:float=entry[5]
		var width:=ui.text_width(entry[0],18)
		var x:=clampf(index.x+dir*10.,box.position.x+(width if dir<0. else .0),box.end.x-(width if dir>0. else .0))
		ui.draw_line(origin,index,Color(.786,.688,.504,.84),1.16,true)
		ui.diamond(index.x,index.y,2.766,Ink.GOLD)
		ui.txt(entry[0],x,index.y,18,Ink.PAPER,-dir,true)
		labels.append(Rect2(Vector2(x-(width if dir<0. else .0),index.y-12.),Vector2(width,24.)))

func _avoid(pt:Vector2,r:float):
	if safe(pt,0.):labels.append(Rect2(pt-Vector2.ONE*r,Vector2.ONE*r*2.))

func _keep_markers():
	if sim.limit==1 and not close:return
	for p in sim.players:_avoid(pos(p.xy()),14.)
	for d in sim.land.fixtures:_avoid(pos(B.flat(d.pos)),7.)
	for e in sim.land.markers:_avoid(pos(B.flat(e.pos)),15. if e.id==anchor else 9.)
	for d in sim.land.boxes:
		if not sim.opened.has(d.id):_avoid(pos(B.flat(d.pos)),9.)
	for q in sim.land.townsfolk:_avoid(pos(B.flat(q.pos)),7.8)
	for key in sim.targets:_avoid(pos(B.flat(sim.targets[key].p)),17.)
	for f in sim.foes:
		if f.alive():_avoid(pos(f.xy()),6.)

func _badge(crew:Array,point:Vector2):
	if sim.limit==1:return
	var mark:F=crew[0]
	var t:="P"+str(mark.index+1)
	var tint:=Color(B.TEAM_COLOR[mark.index]) if mark.alive() else Ink.ROSE
	if crew.size()>1:t+=" +"+str(crew.size()-1)
	var separate:=close and crew.size()>1
	var width:=crew.size()*26.+8. if separate else ui.text_width(t,15)+14.
	var at:=Vector2.ZERO
	for d in [Vector2.UP,Vector2.DOWN,Vector2.RIGHT,Vector2.LEFT,Vector2(.869,-1.15),Vector2(-.869,-1.15),Vector2(.869,1.15),Vector2(-.869,1.15),Vector2(1.31,.0),Vector2(-1.31,.0),Vector2(0.,1.64),Vector2(.0,-1.64)]:
		var v:Vector2=point+d*Vector2(width*.5+14.,25.)
		var r:=Rect2(v-Vector2(width,21.)*.5,Vector2(width,21.))
		if not box.encloses(r):continue
		var open:=true
		for b in labels:
			if r.intersects(b):open=false;break
		if not open:continue
		at=v
		labels.append(r)
		break
	if at==Vector2.ZERO:return
	if point.distance_to(at)>32.:ui.draw_line(point+point.direction_to(at)*13.,at,ui.a(tint,.837),1.27,true)
	ui.boxcut(Rect2(at.x-width*.5,at.y-10.5,width,21.),Ink.INK,4.3,ui.a(tint,.754),1.)
	if separate:
		for j in crew.size():
			var f:F=crew[j]
			var seat_tint:=Color(B.TEAM_COLOR[f.index]) if f.alive() else Ink.ROSE
			ui.txt("P"+str(f.index+1),at.x-width*.5+17.+j*26.,at.y,15,seat_tint,0.)
	else:ui.txt(t,at.x,at.y,15,tint,0.)

func _team():
	# The selected seat is not obscured when the team shares one spawn.
	var order:Array=[actor]
	for p in sim.players:
		if p!=actor:order.append(p)
	var groups:=[]
	for p in order:
		var spot:=pos(p.xy())
		if not safe(spot,14.):continue
		var parent:=-1
		for i in groups.size():
			if spot.distance_to(pos(groups[i][0].xy()))<24.:
				parent=i
				break
		if parent>=0:groups[parent].append(p)
		else:groups.append([p])
		labels.append(Rect2(spot-Vector2(11.,11.),Vector2(22.,22.)))
	for crew in groups:
		var p:F=crew[0]
		var pt:=pos(p.xy())
		var fwd:=p.front()
		var side:=fwd.orthogonal()
		var tone:=Color(B.TEAM_COLOR[p.index]) if sim.limit!=1 else Ink.LIGHT
		if not p.alive():tone=Ink.ROSE
		if p==actor:
			ui.circle(pt.x,pt.y,14.3,Ink.INK,3.87)
			ui.circle(pt.x,pt.y,14.3,tone,1.97)
		for j in 2:
			var s:=(12.937 if j==0 else 9.65) if p==actor else (11.72 if j==0 else 8.82)
			if p.alive():
				ui.draw_colored_polygon(PackedVector2Array([pt+fwd*s*1.08,pt-fwd*s*.814+side*s*.73,pt-fwd*s*.43,pt-fwd*s*.814-side*s*.73]),Ink.INK if j==0 else tone)
			else:
				var a:=s*.79
				ui.draw_line(pt-Vector2(a,.0),pt+Vector2(a,.0),Ink.INK if j==0 else tone,8.4 if j==0 else 4.3,true)
				ui.draw_line(pt-Vector2(.0,a),pt+Vector2(.0,a),Ink.INK if j==0 else tone,8.4 if j==0 else 4.3,true)
		_badge(crew,pt)

func _roster():
	var left:=box.end.x-218.
	var top:=box.position.y+21.
	if sim.limit>1:
		ui.boxcut(Rect2(left-11.,top-8.,221.,44.+sim.limit*27.),Color(.026,.087,.108,.776),7.6,Color(.736,.732,.549,.232),1.)
		ui.txt("同行旅人",left+4.,top+10.,17,Ink.GOLD)
		ui.txt(str(sim.limit)+" / 4",left+189.,top+10.,15,Ink.MUTED,1.)
		for i in sim.limit:
			var p:F=sim.players[i]
			var tone:=Color(B.TEAM_COLOR[p.index]) if p.alive() else Ink.ROSE
			var y:=top+i*27.+45.
			var t:String=Atlas.NAMES.get(sim.land.region(p.xy()),"云海")
			if not p.alive():t="等待救援"
			if p==actor:ui.diamond(left+4.,y,3.7,tone)
			ui.txt("P"+str(i+1),left+18.,y,16,tone)
			ui.txt(t,left+54.,y,16,Ink.PAPER if p==actor else Ink.MUTED,-1.,false,147.)
	else:
		ui.txt("七地印信",left+11.,top+16.,16,Ink.GOLD)
		ui.txt("%d / 7"%sim.story.seals.size(),left+191.,top+16.,16,Ink.PAPER,1.)
		for j in J.Chronicle.ORDER.size():
			var id=J.Chronicle.ORDER[j]
			var x:=left+20.+j*27.
			var y:=top+48.
			var own:=sim.story.seals.has(id)
			var tone:=Color(J.Chronicle.AREAS[id].tint)
			ui.diamond_line(x,y,7.39,tone if own else Ink.DIM,1.356)
			ui.diamond(x,y,4.3 if own else 1.46,tone)
		ui.line(left+14.,top+73.,left+192.,top+73.,Color(.72,.703,.549,.294),1.)

func _north():
	var pt:=box.position+Vector2(68.,75.)
	var r:=35.4
	if close:
		pt=box.position+Vector2(27.,33.)
		r=16.
	if _covers(pt,31. if close else 53.):return
	ui.disk(pt.x,pt.y,r*1.17,Color(.041,.124,.139,.721))
	ui.circle(pt.x,pt.y,r,Color(.778,.764,.549,.541),1.24)
	if not close:
		ui.circle(pt.x,pt.y,r+6.63,Color(.778,.764,.549,.308),1.)
		for i in 32:
			var fwd:=B.front(i*TAU/32.)
			ui.draw_line(pt+fwd*(r+1.65),pt+fwd*(r+(6.22 if i%4==0 else 3.44)),Ink.GOLD,1.,true)
		ui.txt("W",pt.x-53.,pt.y,13,Ink.MUTED,0.)
		ui.txt("E",pt.x+53.,pt.y,13,Ink.MUTED,0.)
		ui.txt("S",pt.x,pt.y+53.,13,Ink.MUTED,0.)
	ui.txt("N",pt.x,pt.y-(r+18. if not close else r+9.),17 if not close else 13,Ink.LIGHT,0.,true)
	var step:=4 if close else 8
	for i in step:
		var forward:=B.front(i*TAU/step)
		var tangent:=forward.orthogonal()*r*(.114 if step==8 else .217)
		var tip:=pt+forward*(r*(1.193 if i==0 else (.847 if i%2==0 or step==4 else .539)))
		var foot:=pt+forward*(r*.176)
		var light:=Ink.LIGHT if i==0 else (Ink.SAND if i%2==0 else Ink.MUTED)
		ui.draw_colored_polygon(PackedVector2Array([pt,foot+tangent,tip]),light)
		ui.draw_colored_polygon(PackedVector2Array([pt,foot-tangent,tip]),light.darkened(.496))
	ui.disk(pt.x,pt.y,r*.16,Ink.BG)
	ui.circle(pt.x,pt.y,r*.143,Ink.GOLD,1.)
	ui.diamond(pt.x,pt.y,r*.073,Ink.PAPER)

func _covers(p:Vector2,d:float)->bool:
	for q in sim.players:
		if p.distance_to(pos(q.xy()))<d+25.:return true
	for key in sim.targets:
		if p.distance_to(pos(B.flat(sim.targets[key].p)))<d+20.:return true
	for m in sim.land.markers:
		if p.distance_to(pos(B.flat(m.pos)))<d+13.:return true
	return false

func _ruler():
	var point:=box.position+Vector2(27.,box.size.y-23.)
	var metres:=20 if scale<6. else 5
	var distance:=scale*metres
	if _covers(point+Vector2(distance*.59,0.),69.):return
	ui.boxcut(Rect2(point.x-11.,point.y-23.,distance+64.,44.),Color(.03,.105,.12,.823),6.)
	var al=Ink.SAND
	for i in 5:
		var x:=point.x+distance*.25*i
		ui.line(x,point.y-5.,x,point.y+5.,al,1.29)
		if i<4:ui.line(x,point.y,x+distance*.25,point.y,al,2.82 if i%2==0 else 1.)
	ui.txt(str(metres)+" 米",point.x+distance+9.,point.y,14,Ink.PAPER)

func _corners():
	for sx in [1.,-1.]:
		for sy in [1.,-1.]:
			var corner:=Vector2(box.position.x if sx>0. else box.end.x,box.position.y if sy>0. else box.end.y)
			ui.path([corner.x+sx*19.,corner.y,corner.x,corner.y,corner.x,corner.y+sy*19.],Color(.764,.672,.419,.66),1.2)

