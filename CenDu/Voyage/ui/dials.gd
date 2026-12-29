## Retain the expensive vector layers between changes. Combat markers,
## interaction prompts and the reticle are still drawn at camera frame rate.
extends "res://ui/ink.gd"
const J=preload("res://core/journey.gd")
const Chart=preload("res://ui/chart.gd")
const A=preload("res://core/arsenal.gd")
var hud
var sim:J
var p:F
var chart:Chart
var time:=0.
var w:=1600.
var h:=900.
var compact:=false
var narrow:=false
var guide:=true
var device:=Ports.KB
var role:=0
var stamp:=[]
var clock:=-1.
var where:=Vector2.INF
var yaw:=0.
func bind(control,layer:int):
	hud=control
	role=layer
	p=hud.p
	chart=hud.chart
	sim=hud.sim
	mouse_filter=MOUSE_FILTER_IGNORE
func hint(k:String)->String:return Ports.key_hint(device,k)
func relayout():
	size=hud.size
	w=hud.w
	h=hud.h
	compact=hud.compact
	narrow=hud.narrow
	clock=-1.
	stamp=[]
	queue_redraw()
func refresh():
	visible=hud.mini and p.action!="dead"
	if not visible:return
	time=hud.time
	device=hud.device
	guide=hud.guide
	var state:=[]
	if role==0:
		state=[int(p.hp*2.),p.max_hp,int(p.mp),int(p.toxins),int(p.poisoned*7.),p.ground,p.grounded,p.slots.values(),p.tags.keys(),ceili(p.shield_time),device,guide]
		if not p.tags.is_empty() or p.hp<p.max_hp*.26:
			state.append(int(time*(18. if p.hp<p.max_hp*.26 else 2.)))
	elif role==1:
		state=[device,guide,p.weapon,p.slots["护盾"],p.quick,p.count(p.quick),p.count("arrow"),int(p.skill_time*20.),p.mp>=30.,sim.objective(p),p.move,p.action,p.queued,p.crouched]
		if p.action in ["attack","recover","guard","draw"]:state.append(int(p.elapsed*30.) if p.elapsed<1.3 else 39)
	else:
		var delta:=time-clock
		if clock>=0. and delta<(.054 if compact else .032):return
		if delta<.16 and where.distance_squared_to(p.xy())<.016 and absf(p.yaw-yaw)<.012:return
		clock=time
		where=p.xy()
		yaw=p.yaw
		queue_redraw()
		return
	if state!=stamp:
		stamp=state
		queue_redraw()
func _draw():
	if hud==null or not visible:return
	match role:
		0:_vitals()
		1:
			_mission()
			_items()
		2:_map()
func _vitals():
	var x:=26. if compact else 57.
	var y:=32. if compact else 57.
	if compact:
		var color:=Color(B.TEAM_COLOR[p.index])
		diamond(x+4.,y,22.,a(INK,.86))
		diamond_line(x+4.,y,20.,color,1.74)
		txt("P"+str(p.index+1),x+4.,y,15,color,0.)
		x+=44.
	# Custom islands can contain hundreds of heart chests.
	var count:=clampi(roundi(p.max_hp/12.),1,10)
	var step:=25. if compact else 33.
	var amt:=count*p.hp/maxf(1.,p.max_hp)
	for i in count:
		var value:=clampf(amt-i,0.,1.)
		var beat:=1.
		if p.hp<p.max_hp*.26 and value>0.:beat+=.103*sin(time*7.)
		heart(x+i*step,y,step*.877*beat,value,Color("cd65d4") if p.poisoned>0. else Color("ff514d"))
	if p.max_hp>120.:
		txt("%d/%d" % [ceili(p.hp),roundi(p.max_hp)],x+step*count-5.,y,15 if compact else 17,PAPER,-1.,true)
	var water_y:=y+(30. if compact else 39.)
	var width:=174. if compact else 214.
	var lx:=x+18.
	glyph("drop",x,water_y,14.,a(INK,.93))
	glyph("drop",x,water_y,10.7,SKY)
	_meter(lx,water_y,width,12.,p.mp/B.MANA,Color("2da8eb"),Color("83f6ff"),p.mp/B.MANA)
	for i in range(1,4):line(lx+width*.25*i,water_y-4.,lx+width*.25*i,water_y+4.,a(INK,.568),1.35)
	if not compact or p.mp<31:txt(str(int(p.mp)),lx+width+12.,water_y-1.,16,Color("c4f5ff"),-1.,true)
	var y2:=water_y+25.
	if p.toxins>.1 or p.poisoned>0.:
		var val:=p.toxins/100. if p.poisoned<=0. else p.poisoned/13.
		glyph("poison",x,y2,10.,Color("d774fd"))
		_meter(lx,y2,width*.757,9.,val,Color("a450cc"),Color("ec96ff"),val)
		txt("中毒  %.0f 秒" % ceilf(p.poisoned) if p.poisoned>0. else "毒素 "+str(roundi(p.toxins))+"%",lx+width*.757+11.,y2,18 if compact else 16,Color("ffcdff"),-1.,true)
		y2+=25.
	if p.ground in B.HAZARD and p.grounded:
		var key:={"mud":"reed","ice":"cleats","lava":"cinder","poison":"jade","spike":"tonic"}
		var protected:=p.has(key[p.ground]) or (p.ground=="mud" and p.has("tonic")) or (p.ground=="lava" and p.has("ember")) or (p.ground=="poison" and p.has("cure"))
		var msg:String=B.label(p.ground)+" · 已防护" if protected else B.HAZARD[p.ground]
		txt(msg,x-8.,y2,18 if compact else 17,MINT if protected else LIGHT,-1.,true)
		y2+=27.
	var xx:=x
	var tags:={"wind":"风佑","cure":"抗毒","ember":"耐热","tonic":"踏云"}
	for k in p.tags:
		glyph("heal" if k=="wind" else "target",xx,y2,10.,MINT)
		var status:String=tags.get(k,"")+" "+str(ceili(p.tags[k]))+"s"
		txt(status,xx+14.,y2,18 if compact else 16,PAPER,-1.,true)
		xx+=99.
		if xx-x>268.:
			y2+=25.
			xx=x
	if not compact and guide and (p.hp<p.max_hp*.59 or p.poisoned>0.):
		if not p.tags.is_empty():y2+=25.
		var ready:=p.mp>=40. and p.shield_time<=0.
		var word:="风佑  ·  治愈与解毒" if ready else ("风佑  ·  "+str(ceili(p.shield_time))+" 秒" if p.shield_time>0. else "风佑  ·  需要 40 灵力")
		bind_label(hint("heal"),word,x-9.,y2,17,device>=0,MINT if ready else MUTED)
func _mission():
	if compact and narrow:return
	var xx:=w-(24. if compact else 53.)
	var yy:=39. if compact else 57.
	var message:=sim.objective(p)
	var width:=text_width(message,20)
	wash(xx-width-99,yy-20.,width+121.,40.,a(INK,0.),a(INK,.541))
	glyph("target",xx-3.,yy,11.,LIGHT)
	txt(message,xx-23.,yy,20 if not compact else 18,PAPER,1.,true)
func _items():
	var x:=76. if compact else 104.
	var y:=h-(88. if compact else 113.)
	var r:=30. if compact else 40.
	disk(x,y,r+7,a(INK,.56))
	circle(x,y,r+4,a(GOLD,.66),1.61)
	disk(x,y,r,a(INK,.811))
	arc(x,y,r,-PI*.17,PI*1.27,LIGHT,2.)
	icon(p.weapon,x,y,r*1.81)
	var group:=[p.slots["护盾"],"skill",p.quick]
	for i in 3:
		var key:String=group[i]
		var size:=r*.633
		var point:Vector2=Vector2(x,y)+[Vector2(-.49,-1.977),Vector2(1.258,-1.517),Vector2(1.94,.14)][i]*r
		var xx:=point.x
		var yy:=point.y
		disk(xx,yy,size+3.,a(INK,.74))
		disk(xx,yy,size,a(INK,.79))
		circle(xx,yy,size+.55,a(PAPER,.729),1.46)
		if i==1:
			var level:float=1.-p.skill_time/2.18
			arc(xx,yy,size+1.,-PI*.5,TAU*level-PI*.5,MINT if p.mp>=30 else MUTED,2.79)
			glyph("skill",xx,yy,size*.784,MINT if p.mp>=30. else DIM,2.5)
			if p.skill_time>0.:txt(str(ceili(p.skill_time)),xx,yy,17,WHITE,0.,true)
		else:
			icon(key,xx,yy,size*1.69,.48 if p.weapon=="bow" and i==0 else 1.)
			if i==2:txt(str(p.count(key)),xx+.759*size,yy+.476*size,16,PAPER,0.,true)
		if not compact and i>0:keycap(hint("skill" if i==1 else "use"),xx-size*.74,yy+size*.762,13,PAPER,device>=0)
	if p.weapon=="bow":txt("×"+str(p.count("arrow")),x+r*.49,y+r*.5,17,LIGHT,0.,true)
	var active:=p.action=="attack" and p.move in B.STRIKES
	var caption:=B.label(p.weapon)
	if active:caption=B.STRIKES[p.move]
	elif p.action=="recover":caption="收势"
	elif p.crouched:caption="蹲行"
	txt(caption,x,y+r+24.,18,LIGHT if active else PAPER,0.,true)
	if active:
		var phase:=p.ratio()
		var tint:=MINT if p.hit_ready() else LIGHT
		if phase>.002:arc(x,y,r+3.,-PI*.5,TAU*phase-PI*.5,tint,3.2)
		var seq:Array=A.CHAINS.get(p.weapon,[])
		var step:=seq.find(p.move)
		if step>=0:
			for j in 3:
				var pos:=Vector2(x+r+14.+j*17.,y-r*.841)
				diamond(pos.x,pos.y,8.,a(INK,.79))
				if j<=step:diamond(pos.x,pos.y,5.,tint if j==step else GOLD)
				elif j<=step+p.queued or (p.repeating and p.buffer<=0.):diamond(pos.x,pos.y,4.,MINT)
				diamond_line(pos.x,pos.y,6.,LIGHT if j<=step else MUTED,1.24)
	elif p.action=="guard" and p.guard_window>.0:
		arc(x,y,r+3.,-PI*.5,TAU*clampf(p.guard_window/(.265 if p.has("mirror") else .181),.0,1.)-PI*.5,MINT,3.4)
	elif p.action=="draw" and p.charge>.0:
		arc(x,y,r+3.,-PI*.5,TAU*p.charge-PI*.5,LIGHT,3.34)
	if not compact and guide:
		var left:=x+r*3.164
		left+=bind_label(hint("bag"),"背包",left,h-42.,17,device>=0)+24.
		if device<0:bind_label("B","建造",left,h-42.,17,false)
func _map():
	var r:=64. if compact else 92.
	var x:=w-r-(33. if compact else 56.)
	var y:=h-r-(48. if compact else 67.)
	chart.compass(self,p,x,y,r,compact)
	var title:String=Atlas.NAMES.get(p.region,"浮岛")
	var yy:=y+r+(27. if compact else 35.)
	if device<0 and not compact:keycap("M",x-text_width(title,18)*.5-14.,yy,14)
	txt(title,x+(15. if device<0 and not compact else 0.),yy,18 if compact else 19,PAPER,0.,true)
