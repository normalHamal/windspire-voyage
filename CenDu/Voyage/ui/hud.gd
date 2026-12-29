extends "res://ui/ink.gd"
const J=preload("res://core/journey.gd")
const Chart=preload("res://ui/chart.gd")
const Dials=preload("res://ui/dials.gd")
const View=preload("res://world/third_person.gd")
var sim:J
var rig:View
var p:F
var chart:Chart
var bindings:Ports
var camera:Camera3D
var w:=1600.
var h:=900.
var compact:=false
var narrow:=false
var device:=Ports.KB
var time:=0.
var incoming:Array=[]
var hits:Array=[]
var mark:=0.
var guard:=0.
var shield_message:=""
var guard_color:=MINT
var severity:=1
var banner:=""
var banner_time:=0.
var boss:F
var target:F
var mini:=true
var feedback:=true
var guide:=true
var panels:Array=[]

func build(session:J,view:View,keys:Ports,map:Chart):
	sim=session
	rig=view
	p=view.actor
	camera=view.camera
	bindings=keys
	chart=map
	mouse_filter=MOUSE_FILTER_IGNORE
	clip_contents=true
	for role in 3:
		var dial:=Dials.new()
		add_child(dial)
		dial.bind(self,role)
		panels.append(dial)
func layout(r:Rect2):
	var corner:float=minf(r.size.x/1600.,r.size.y/900.)
	compact=sim.limit>=2
	narrow=r.size.aspect()<1.16
	if compact:corner=clampf(corner,.724,.917)
	scale=Vector2.ONE*corner
	position=r.position
	size=r.size/corner
	w=size.x
	h=size.y
	for dial in panels:dial.relayout()
func hint(k:String)->String:return Ports.key_hint(device,k)
func project(pt:Vector3)->Vector2:
	return camera.unproject_position(pt)*size/Vector2(camera.get_viewport().size)
func event(e:Dictionary):
	var who:bool=e.id==p.id
	var by:bool=e.data.get("by","")==p.id
	if e.k in ["hit","break","block","parry"]:
		var value:=int(e.data.force)
		if by:
			mark=.23
			var shade:Color=Color("fff6c7") if e.k=="hit" else (SKY if e.k=="parry" else GOLD)
			var text:String=str(int(e.data.damage)) if e.data.has("damage") else ("弹反" if e.k=="parry" else "格挡")
			if e.data.get("crit",false):shade=LIGHT;text+="!"
			hits.append({"pos":e.p,"value":text,"time":.72,"tint":shade,"offset":randf_range(-.28,.28)})
			if e.k=="parry":
				shield_message="被弹反"
				guard=.88
				guard_color=ROSE
			if e.k=="break":
				shield_message="破防"
				guard=.61
				guard_color=LIGHT
			rig.impulse(.11+.088*value,Vector2(.002,.01))
		if who:
			severity=value
			if e.k=="hit":
				incoming.append([e.data.dir,.681])
				rig.impulse(.33+value*.233,Vector2(.013,.041+value*.034))
			else:
				var good:bool=e.k=="parry"
				shield_message="完美弹反" if good else ["格挡","稳住盾面","重击格挡"][value]
				guard_color=MINT if good else LIGHT
				guard=.997 if good else .53
				rig.impulse(.41 if good else .234+value*.125,Vector2(.017,.016))
	if e.k=="quake" and p.pos.distance_to(e.p)<12.4:rig.impulse(.86,Vector2(.02,.069))
func tick(dt:float,t:float):
	device=bindings.device_for(p.index)
	time=t
	for a in hits:a.time-=dt
	for a in incoming:a[1]-=dt
	while not hits.is_empty() and hits[0].time<=0.:hits.pop_front()
	while not incoming.is_empty() and incoming[0][1]<=0.:incoming.pop_front()
	guard=maxf(0.,guard-dt)
	mark=maxf(0.,mark-dt)
	banner_time=maxf(0.,banner_time-dt)
	guide=bindings.opts.get("hints",true)
	mini=bindings.opts.get("hud",true)
	for dial in panels:dial.refresh()
	queue_redraw()
func _draw():
	if p==null or not is_instance_valid(camera) or w<1.:return
	var cx:=w*.5
	var cy:=h*.5
	if p.danger>0. or p.hp<p.max_hp*.24 or p.poisoned>0.:
		var danger_color:=Color("a31322") if p.poisoned<=0. else Color("892ba5")
		var opacity:=clampf(p.danger*1.67+(1. if p.hp<p.max_hp*.24 else .52)*(.136+.056*sin(time*4.6)),0.,.8)
		for i in [0,1]:
			var t:float=1.-2*i
			wash(w*i,0,w*.137*t,h,a(danger_color,opacity),a(danger_color,0.))
			wash(0,h*i,w,h*.167*t,a(danger_color,opacity),a(danger_color,0.),true)
	if p.action=="dead":
		_death()
		return
	boss=null
	target=null
	if mini:
		wash(0,0,w,h*.177,Color(.034,.086,.114,.385),a(INK,0.),true)
		wash(0,h,w,-h*.137,Color(.02,.081,.098,.345),a(INK,0.),true)
		_enemies()
		_people()
		if sim.limit>1:_teammates()
		_direction()
		_notices()
		_prompts()
	else:
		_enemies()
	if p.action=="draw":
		var sight:=project(rig.gaze)
		_reticle(clampf(sight.x,48.,w-48.),clampf(sight.y,48.,h-48.))
	elif p.lock!="" and mark>0.:
		var sight:=project(rig.gaze)
		_reticle(sight.x,sight.y)
	elif mark>0.:_reticle(cx,cy)
	if guard>0.:
		var rr:=clampf(guard*4.,0.,1.)
		spaced(shield_message,cx,cy+68.-guard*8.,24,3.,a(guard_color,rr),true,true)
	for d in hits:
		if camera.is_position_behind(d.pos):continue
		var pt:=project(d.pos+Vector3(d.offset,.136+.224*(.72-d.time),0.))
		var life:float=clampf(d.time*4.3,0.,1.)
		var off:float=1.-d.time/.72
		txt(d.value,pt.x+23.,pt.y-29.-45.*off,roundi(26+10.*sin(PI*minf(off*3.7,1.))),a(d.tint,life),0.,true)
	for q in incoming:
		var off:=B.bearing(q[0])-p.yaw-PI*.5
		var col:=a(ROSE,clampf(q[1]*2.34,0.,1.))
		arc(cx,cy,97.,off-.386,off+.386,col,5.+severity)
		arc(cx,cy,105.,off-.224,off+.224,col,2.)
	if p.zone_time>0. and mini and not compact and boss==null:
		var opacity:=minf(B.smooth(p.zone_time/.79),B.smooth((2.8-p.zone_time)/.37))
		var name:String=Atlas.NAMES.get(p.region,"云海")
		spaced(name,cx,155.-p.zone_time*3.1,35,8.,a(PAPER,opacity),true,true)
		edge_line(cx-129.,181.-p.zone_time*3.1,258.,a(LIGHT,opacity))
func _direction():
	var x:=w*.5
	var y:=37. if not compact else 29.
	var range_half:=202. if not compact else (101. if narrow else 145.)
	if not narrow:
		wash(x-range_half,y,range_half,1.4,a(PAPER,.0),a(PAPER,.89))
		wash(x,y,range_half,1.4,a(PAPER,.89),a(PAPER,.0))
		for i in 32:
			var ang:=angle_difference(p.yaw,i*TAU/32.)
			if absf(ang)>1.24:continue
			var xx:=x+ang*range_half/1.24
			var opacity:=1.-.74*pow(absf(ang)/1.24,2.)
			if i%8==0:
				txt(["N","E","S","W"][i/8],xx,y-12.,15,a(PAPER,opacity),0.,true)
			else:line(xx,y-1.7,xx,y-(7.4 if i%2==0 else 4.76),a(PAPER,opacity),1.5)
		poly([x-4.,y+5.,x+4.,y+5.,x,y+10.],PAPER)
	if sim.land.custom:return
	for k in sim.targets:
		var d:Dictionary=sim.targets[k]
		var v:=B.flat(d.p-p.pos)
		var ang:=angle_difference(p.yaw,B.bearing(v))
		if v.length()<2.85:continue
		var xx:=x+clampf(ang/1.24,-1.,1.)*range_half
		var yy:=y+15.
		if narrow:yy=y
		var alpha:=.75 if absf(ang)>1.24 else 1.
		diamond(xx,yy,11.,a(INK,.782))
		diamond_line(xx,yy,9.,a(LIGHT,alpha),1.61)
		diamond(xx,yy,4.51,a(LIGHT,alpha))
		if absf(ang)>1.24:
			var dx:=signf(ang)*16.
			poly([xx+dx*.81,yy-3.7,xx+dx*1.17,yy,xx+dx*.81,yy+3.7],LIGHT)
		if absf(ang)<1.25 and not compact:txt(str(roundi(v.length()))+" 米",xx,yy+21.,15,LIGHT,0.,true)
func _teammates():
	for peer in sim.players:
		if peer==p or rig.occluded.has(peer.id):continue
		var gap:float=peer.pos.distance_to(p.pos)
		var up:bool=peer.alive()
		if gap>24. or (gap<.92 and up):continue
		var at:Vector3=peer.pos+Vector3.UP*(peer.tall+.321 if up else 1.223)
		if camera.is_position_behind(at) or (up and not sim.land.clear(p.eye(),peer.center())):continue
		var pt:=project(at)
		if pt.x<29. or pt.x>w-29. or pt.y<82. or pt.y>h*.811:continue
		var tint:=Color(B.TEAM_COLOR[peer.index]) if up else ROSE
		var tag:="P"+str(peer.index+1)+("  救援" if not up else "")
		var font:=18 if compact else 17
		var span:=text_width(tag,font)+22.
		var anchor:=pt.x
		var edge:=span*.5+4.
		pt.x=clampf(pt.x,edge,w-edge)
		if p.pickup_time>0. and not p.pickup.is_empty():
			# Keep a rescue marker legible while loot notices occupy this corner.
			var row:=90. if compact else 143.
			if pt.y>row-45. and pt.y<row+(p.pickup.size()-1)*(39 if compact else 48)+40.:
				pt.x=minf(pt.x,w-(258. if compact else 287.)-edge)
				if pt.x+edge<anchor:line(pt.x+edge-6.,pt.y,anchor,pt.y,a(tint,.47),1.28)
		band(pt.x-span*.5,pt.y-14.,span,28.,a(BLACK,.753),6.)
		txt(tag,pt.x,pt.y,font,tint,0.)
		if up and peer.hp<peer.max_hp:
			rect(pt.x-22.,pt.y+16.,44.,4.,a(INK,.8))
			rect(pt.x-22.,pt.y+16.,44.*peer.hp/peer.max_hp,4.,tint)
		else:poly([pt.x-5.,pt.y+15.,pt.x+5.,pt.y+15.,pt.x,pt.y+21.],tint)
func _people():
	for npc in sim.land.townsfolk:
		if rig.occluded.has(npc.id):continue
		var dist:=p.pos.distance_to(npc.pos)
		var visitor:bool=npc.has("role")
		var selected:bool=visitor and p.interact.get("k")=="npc" and p.interact.obj.id==npc.id
		if visitor and not selected and (sim.combat>0 or dist>(4.8 if compact else 6.85)):continue
		var dir:Vector3=npc.pos+Vector3.UP*(npc.height-.138)
		if dist>13.2 or camera.is_position_behind(dir):continue
		if not sim.land.clear(p.eye(),dir):continue
		var label:=project(dir+Vector3.UP*.427)
		if label.x<29. or label.x>w-29. or label.y<86. or label.y>h*.846:continue
		var x:=label.x
		var y:=label.y+sin(time*2.1)*2.
		if visitor and not selected:
			diamond(x,y,6.,a(INK,.73),1.19)
			diamond_line(x,y,4.9,SKY,1.2,1.19)
			continue
		var ready:=sim.story.can_learn(sim,npc.id) or sim.story.can_give(npc.id)
		var tint:=SKY if visitor else (LIGHT if ready else MINT)
		var quiet:=dist>8.61 or (sim.combat>0 and dist>3.)
		diamond(x,y,10.,a(INK,.797),1.17)
		diamond_line(x,y,8.,tint,1.4,1.181)
		if ready:diamond(x,y,4.,tint,1.19)
		else:disk(x,y,2.,tint)
		if not quiet and not (visitor and compact):
			txt(npc.name,clampf(x,83.,w-83.),y-25.,18,tint,0.,true)
func _enemies():
	for f in sim.foes:
		if not f.alive():continue
		var d:float=p.pos.distance_to(f.pos)
		if d>26.:continue
		var locked:bool=p.lock==f.id
		var large:bool=f.kind in ["boss","elite"]
		if large and d<(20. if f.kind=="boss" else 15.5) and f.aggro>0.:boss=f
		if not locked and (d>13.6 or (d>7.5 and f.aggro<=0. and f.hp>=f.max_hp)):continue
		if camera.is_position_behind(f.center()):continue
		if not sim.land.clear(p.eye(),f.center()):continue
		var pos3:Vector3=f.pos+Vector3.UP*(f.tall+.19)
		var point:=project(pos3)
		if point.x<10 or point.x>w-10 or point.y< -120 or point.y>h:continue
		var enemy_size:=clampf(117.-d*3.,70.,112.)
		var margin:=maxf(47.,enemy_size*.5+5.)
		var x:=clampf(point.x,margin,w-margin)
		var y:=clampf(point.y,88.,h-34.)
		if locked:
			target=f
			var center:=project(f.center())
			var off:=11.+sin(time*3.)*2.
			for side in [-1.,1.]:
				var dx:float=center.x+(off+17.)*side
				path([dx+side*6.,center.y-8.,dx,center.y,dx+side*6.,center.y+8.],LIGHT,2.82)
			var marker_y:=y-59.+sin(time*4.)*3.46
			poly([x-9.,marker_y,x+9.,marker_y,x,marker_y+11.],LIGHT)
		if not large:
			_meter(x-enemy_size*.5,y,enemy_size,6.6,f.hp/f.max_hp,Color("cf3432"),Color("f26a48"),f.damage_trail/f.max_hp)
			if locked or d<6.95:txt(f.label,x,y-18.,18 if compact else 17,PAPER,0.,true,margin*2.-4.)
		if f.action in ["guard","parry","break","stagger","block"] or (f.action=="attack" and f.elapsed<B.MOVES[f.move][0]):
			var warn:bool=f.action=="attack"
			var msg:String="跃起躲避" if f.move=="quake" else ("重击" if warn and B.MOVES[f.move][4]==2 else "!")
			if not warn:msg=B.ACTION_LABEL.get(f.action,"")
			var col:Color=Color("ffbb78") if warn else MINT
			if warn and msg=="!":col=LIGHT
			txt(msg,x,y+(17 if not large else 0),19,col,0.,true)
	if boss!=null:
		var width:=minf(w*.41,594.)
		var x:=w*.5
		var y:=h-(49. if not compact else 37.)
		wash(x-width*.706,y-47.,width*1.412,64.,a(INK,0.),a(INK,.614),true)
		spaced(boss.label+(" · 暴怒" if boss.enraged else ""),x,y-29.,24,4.,LIGHT,true,true)
		_meter(x-width*.5,y,width,10.,boss.hp/boss.max_hp,Color("b22836"),Color("fa6c4b"),boss.damage_trail/boss.max_hp)
		for t in [-1.,1.]:
			var xx:float=x+t*(width*.5+6.)
			diamond_line(xx,y,7.,LIGHT,1.36)
			diamond(xx,y,3.,GOLD)


func _prompts():
	var x:=w*.5
	var y:=h*(.755 if boss==null else .709)
	if not p.interact.is_empty() and p.can_act():
		var label:String=p.interact.label
		var width:=text_width(label,22)+90.
		wash(x-width*.5-28,y-25,width*.5+28,50.,a(INK,0.),a(INK,.9))
		wash(x,y-25,width*.5+28,50.,a(INK,.9),a(INK,0.))
		keycap(hint("interact"),x-width*.5+34.,y,18,LIGHT,device>=0)
		txt(label,x-width*.5+63.,y,22,PAPER,-1.,true)
		diamond(x+width*.5+9.,y,3.66,LIGHT)
	elif p.action in ["stagger","down","rise","drink","eat"]:
		var msg:String=B.ACTION_LABEL.get(p.action,"")
		txt(msg,x,y,20,PAPER,0.,true)
		_meter(x-63.,y+23.,126.,5.,p.ratio(),GOLD,LIGHT,p.ratio())
	elif guide and not compact and not sim.land.custom and boss==null and p.note_time<=0.:
		if sim.elapsed<11. and p.region=="haven":
			var label:="左摇杆移动    右摇杆观察    A 互动    View 背包" if device>=0 else "WASD 移动     空格 跳跃     E 互动     F2 风土志     F1 手册"
			if device==Ports.KEYS:label="方向键移动    / 跳跃    逗号互动    单引号背包"
			txt(label,x,h-53.,18,PAPER,0.,true)
		elif sim.elapsed<49. and sim.combat>0:
			var msg:="RS 锁定    Y 攻击    LT 格挡    B 翻滚" if device>=0 else "Tab 锁定    左键连击    右键举盾    Alt 翻滚"
			if device==Ports.KEYS:msg="[ 锁定    回车连击    退格举盾    句号翻滚"
			txt(msg,x,h-54.,18,PAPER,0.,true)
		elif p.region=="bridge":
			txt("观察摆动节奏，贴近左侧护栏",x,h-53.,18,PAPER,0.,true)
	if p.note_time>0. and p.note!=shield_message:
		var yy:=h*(.817 if boss==null else .787)
		var opacity:=clampf(p.note_time*3.56,0.,1.)
		var width:=minf(text_width(p.note,20)+52.,w*.56)
		band(x-width*.5,yy-18.,width,36.,a(INK,.738*opacity),12.)
		txt(p.note,x,yy,19,a(LIGHT,opacity),0.,false,width-20.)
func _notices():
	if p.pickup_time<=0. or p.pickup.is_empty():return
	var x:=w-(22. if compact else 51.)
	var y:=90. if compact else 143.
	for i in p.pickup.size():
		var item:Array=p.pickup[i]
		var alpha:=B.smooth(minf(5.4-p.pickup_time-.068*i,p.pickup_time)/.259)
		var xx:=x+(1.-alpha)*72.
		var k:String=item[0]
		var yy:=y+i*(39 if compact else 48)
		var color:=LIGHT if B.ITEMS[k][4]=="rare" else PAPER
		wash(xx-228.,yy-21.,232.,42.,a(INK,.048*alpha),a(INK,.818*alpha))
		icon(k,xx-21.,yy,38.,alpha)
		txt(B.label(k)+"   ×"+str(int(item[1])),xx-52.,yy,18,a(color,alpha),1.,true)
func _reticle(x:float,y:float):
	if p.action=="draw":
		var rad:=lerpf(33.,12.,p.charge)
		var col:=MINT if p.charge>.925 else PAPER
		arc(x,y,rad,-PI*.5,TAU*p.charge-PI*.5,col,2.)
		for i in 4:
			var v:=Vector2.from_angle(PI*.5*i)
			var t:=Vector2(x,y)
			draw_line(t+v*(rad+4.),t+v*(rad+11.),a(INK,.72),4.,true)
			draw_line(t+v*(rad+4.),t+v*(rad+11.),col,2.,true)
		var count:=str(p.count("arrow"))
		var flank:=-1. if x+rad+19.+text_width(count,17)>w else 1.
		txt(count,x+flank*(rad+14.),y+rad*.78,17,col,-flank,true)
	elif p.lock=="":
		for i in 4:
			var v:=Vector2.from_angle(PI*.5*i)
			var pt:=Vector2(x,y)
			draw_line(pt+v*5.,pt+v*10.,Color(0,0,0,.73),3.,true)
			draw_line(pt+v*5.,pt+v*10.,a(PAPER,.91),1.4,true)
	disk(x,y,2.7,Color(.04,.092,.073,.7))
	disk(x,y,1.72,WHITE)
	if mark>0.:
		for i in 4:
			var v:=Vector2.from_angle(PI*.5*i+PI*.25)
			var pt:=Vector2(x,y)
			draw_line(pt+v*(7.+mark*26.),pt+v*(16.+mark*46.),a(LIGHT,clampf(mark*8.,0.,1.)),3.5,true)
func _death():
	var opacity:=B.smooth((p.elapsed-.119)/.84)
	rect(0,0,w,h,a(Color("220f1b"),opacity*.69))
	var x:=w*.5
	var y:=h*.47
	spaced("风 息",x,y-39.,62,7.,a(Color("ffd5ac"),opacity),true,true)
	edge_line(x-177.,y+16.,354.,a(GOLD,opacity))
	txt(p.death_reason,x,y+58.,23,a(PAPER,opacity),0.,true)
	if p.elapsed>1.24:
		var msg:="回到风灯" if p.checkpoint!="" else "回到出发点"
		var prompt:=hint("interact")
		keycap(prompt,x-77.,y+126.,20,LIGHT,device>=0)
		txt(msg,x-45.,y+125.,21,PAPER)
		if sim.limit>1:txt("附近的同伴也能救起你",x,y+176.,18,MUTED,0.)

