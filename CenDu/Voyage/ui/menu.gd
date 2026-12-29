## The menu is drawn at a common logical size. Buttons are registered by the same
## rectangles used for drawing, so mouse and pad always reach the same commands.
extends "res://ui/ink.gd"
const Vault=preload("res://core/vault.gd")
const J=preload("res://core/journey.gd")
const Story=preload("res://core/chronicle.gd")
const MapPlate=preload("res://ui/atlas_plate.gd")
const Portrait=preload("res://world/portrait.gd")
var bust:Portrait
const WORD=preload("res://art/wordmark.svg")
const SETS=[
	["music","音乐音量",0.,1.,.05,"分开调整背景乐与环境声音。"],
	["effects","音效音量",0.,1.,.05,"控制脚步、兵器碰撞、提示音与环境声。"],
	["sensitivity","鼠标灵敏度",.3,2.4,.1,"调整转身与观察时的鼠标速度。"],
	["pad","右摇杆灵敏度",.3,2.4,.1,"调整手柄观察速度。推得越远，转得越快。"],
	["deadzone","摇杆死区",.05,.45,.025,"静止时视角漂移，可以调高这个值。"],
	["fov","视野角度",54.,88.,2.,"第三人称垂直视野。双人左右分屏会自动加宽视角。"],
	["distance","镜头距离",.8,1.35,.05,"调整跟随距离。举弓时自动拉近，遇到墙柱时镜头会避让。"],
	["shoulder","肩后位置",0.,2.,1.,"选择右肩、居中或左肩视角。居中时拉弓会临时移至右肩，避开视线。"],
	["shake","镜头震动",0.,1.,.1,"调整攻击、翻滚和受击引起的震动。"],
	["bob","走动起伏",0.,1.,1.,"开启或关闭行走时的镜头摆动。"],
	["inverse","反转纵向视角",0.,1.,1.,"同时作用于鼠标和右摇杆。"],
	["vibration","手柄振动",0.,1.,1.,"需要支持振动的手柄。"],
	["split","双人分屏方向",0.,1.,1.,"双人可选上下或左右，三至四人自动分区。"],
	["quality","画面质量",0.,2.,1.,"分屏时若帧数偏低，可切到流畅模式。"],
	["fullscreen","全屏显示",0.,1.,1.,"也可以随时按 F11 切换。"],
	["hints","操作提示",0.,1.,1.,"显示旅途中的入门操作与机关提醒。"],
	["hud","显示界面",0.,1.,1.,"隐藏常驻界面，保留准星和战斗反馈。"],
	["hair","岑渡发式",0.,1.,1.,"拂云或归雁。所有分屏共用。在风物鉴赏里也可按 K 换发。"]]
const PAGES=["操作","战斗","地形","造境","七钟回信","授印与留影"]
var app
var mode:=""
var items:Array=[]
var focus:=0
var cols:=1
var targets:Dictionary={}
var state:Array=[]
var page:=0
const PAPER_RECT:=Rect2(98.,180.,938.,608.)
var map_zoom:=false
var pan_at:=Vector2.INF
var drag_point:=Vector2.INF
var paper_origin:=Vector2.ZERO
var pixels_per_metre:=4.
var last_chart:=[]
var map_first:=1
var age:=0.
var clock:=0.
var pulse:=0.
var pointer:=Vector2(-10,-10)
var hot:=""
var pad:=false
var origin:=Vector2.ZERO
var factor:=1.
var fade:=1.
var desc:=""
var page_index:Dictionary={}
var last_slot:=-1
var selected_action:=""
var msg:=""
var msg_time:=0.
var msg_failure:=false
var recent:Dictionary={}
const JOURNEY_STARTS={-1:"新建旅程",-2:"风庭试炼场",-3:"钟庭城堡",-4:preload("res://fair/lanes.gd").NAME,-5:preload("res://core/guesthouse.gd").NAME}
var journeys:=JOURNEY_STARTS.duplicate()
var pages:=[]
var started:=""
var overlay_pad:=false
static func setting(key:String)->Array:
	for row in SETS:
		if row[0]==key:return row
	return []
func setup(main):
	app=main
	bust=Portrait.new()
	add_child(bust)
	bust.setup(804)
	mouse_filter=MOUSE_FILTER_IGNORE
	reflow()
func reflow():
	last_chart=[]
	size=get_viewport().get_visible_rect().size
	factor=minf(size.x/1600.,size.y/900.)
	origin=(size-Vector2(1600,900)*factor)*.5
func local(v:Vector2)->Vector2:return (v-origin)/factor
func title_menu():
	last_slot=app.vault.latest()
	if last_slot>=0:
		recent=app.vault.read("slot",last_slot)
		items.append(["continue","继续旅程","continue"])
	items.append_array([["new","启程巡剑","new"],["lobby","本地分屏","lobby"],["load","巡剑存档","load"],["workshop","造境工坊","build"],["folio","风物鉴赏","book"],["settings","游戏设置","settings"]])
# Only short descriptions are retained while the lobby is open. Reload
# the chosen record when starting, never an earlier snapshot of its body.
func list_journeys(slots:Array,plans:Array):
	journeys=JOURNEY_STARTS.duplicate()
	for i in slots.size():
		var slot:Dictionary=slots[i]
		if slot.empty:continue
		journeys[i]="旅程 %02d   ·   %s   ·   %s" % [i+1,slot.area,B.interval(slot.time)]
	for i in plans.size():
		var plan:Dictionary=plans[i]
		if plan.empty:continue
		var place:="造境浮岛" if plan.studio else "冒险群岛"
		journeys[Vault.COUNT+i]="蓝图 %02d   ·   %s   ·   %d 件" % [i+1,place,plan.count]
func player()->F:return app.sim.players[app.seat]
func prepare(next:String,prefer:=""):
	if not mode.is_empty() and not items.is_empty() and focus>=0 and focus<items.size():
		page_index[mode]=items[focus][0]
	if next!="map" or mode!="map":
		map_zoom=false
		map_first=1
	pan_at=Vector2.INF
	drag_point=Vector2.INF
	last_chart=[]
	mode=next
	msg_time=0.
	if mode not in ["talk","pause"] and bust.active!="":bust.release()
	visible=mode not in ["play","builder"]
	focus=0
	cols=1
	page=0
	age=0.
	hot=""
	pointer=Vector2(-100,-100)
	targets.clear()
	items.clear()
	match mode:
		"title":title_menu()
		"pause":
			bust.show_actor("hero",false,player())
			items=[["resume","继续游戏","continue"],["inventory","旅人背包","bag"],["map","群岛地图","map"],["builder","建造模式","build"],
				["save","保存旅程","save"],["load","读取旅程","load"],["guide","旅人手册","book"],["settings","游戏设置","settings"],["rebind","调整队伍","lobby"],["home","保存并回到标题","home"]]
			if app.sim!=null and not app.sim.land.custom:items.insert(3,["book","七地风土志","book"])
			items.insert(2,["photo","旅途留影","camera"])
		"book":
			for k in Story.ORDER:items.append(["region/"+k,Story.AREAS[k].title,"book"])
		"talk":
			var notes:Story=app.sim.story
			bust.show_actor(notes.speaking)
			items=notes.options(app.sim)
		"letter":
			items=[["moor","群山归港","camp"],["voices","万家和声","sun"],["back","再想一想","back"]]
			focus=2
		"ending":items=[["bye","回到群岛","continue"],["aftermath","看望归汀","camera"]]
		"slots","plans":
			state=app.vault.info("scene" if mode=="plans" else "slot")
			for i in state.size():items.append(["slot"+str(i),"",""])
			focus=clampi(app.active_slot,0,state.size()-1) if mode=="slots" else 0
		"confirm":
			items=[["yes",app.confirm.yes,"check"],["back","取消","close"]]
			cols=2
			if app.confirm.get("safe",false):focus=1
		"inventory":
			cols=6
			for k in B.ORDER:
				if player().count(k)>0 or k in B.QUICK or k=="arrow":
					items.append([k,B.label(k),k])
		"settings":
			for row in SETS:items.append([row[0],row[1],""])
		"guide":
			for i in PAGES.size():items.append(["guide"+str(i),PAGES[i],""])
			cols=items.size()
		"map":
			items.append(["back","返回旅程","back"])
			for d in app.sim.land.markers:
				var place:String=Atlas.NAMES.get(app.sim.land.region(B.flat(d.pos)),"自建风灯")
				if d.id=="tower":place+=" · 南门"
				if d.id=="altar":place+=" · 北门"
				if d.id.begins_with("b:"):place+="   ·   %d, %d" % [d.pos.x,d.pos.z]
				items.append(["port:"+d.id,place,"camp",d.pos])
		"lobby":
			items=[["coop","确认队伍" if app.reassign else "开始分屏","continue"],["split","双人分屏方向","settings"],["remove","移除末席","close"]]
			if not app.reassign:items.insert(1,["cycle","选择旅程","map"])
		"workshop":
			items=[["island","新建空白浮岛","plus"],["trial","打开风庭试炼场样板","target"],["courtyard","打开钟庭城堡样板","build"],["lanes","打开七匠集样板","camp"],["retreat","打开七潮别院样板","camp"],["story","改造冒险关卡","build"],["blueprints","读取蓝图","load"]]
			if not app.vault.read("scene",Vault.PLANS).is_empty():items.append(["recover","找回自动草稿","save"])
		"build_pause":
			items=[["editor","继续建造","build"],["apply","应用并试玩","continue"],["save_plan","保存蓝图","save"],["load_plan","读取蓝图","load"],["guide","旅人手册","book"],["discard","放弃本次修改","close"]]
		"victory":
			items=[["explore","留在群岛","compass"],["home","保存并回到标题","home"]]
		"unplug":
			items=[["rebind","重新分配设备","lobby"],["home","保存并回到标题","home"]]
	if prefer!="":select_id(prefer)
	pulse=0.
	queue_redraw()
func select_id(id:String):
	for i in items.size():
		if items[i][0]==id:
			if mode=="map" and focus!=i:pan_at=Vector2.INF
			focus=i
			return
func selected()->String:
	if focus<0 or focus>=items.size():return ""
	return items[focus][0]
func notify(t:String,bad:=false):
	msg=t
	msg_time=2.46
	msg_failure=bad
func tick(dt:float):
	age+=dt
	clock+=dt
	msg_time=maxf(msg_time-dt,0.)
	pulse=maxf(0.,pulse-dt*5.3)
	if mode in ["talk","pause"]:bust.advance(dt,mode=="talk")
	pad=app.ports.last>=0
	if mode=="map":
		if map_zoom and not drag_point.is_finite():
			var d:Vector2=app.ports.move(Ports.KB)
			if pad:d+=app.ports.stick(app.ports.last,JOY_AXIS_RIGHT_X)
			if d.length()>.04:_shift(d.limit_length()*(479.*dt))
		# The simulation is paused. Keep the engraved plate in the canvas
		# until an input, focus, owner or transient message changes it.
		var frame:=[focus,hot,map_zoom,pan_at,pad,app.seat,msg_time]
		if frame==last_chart:return
		last_chart=frame
	if visible:queue_redraw()
func register(id:String,r:Rect2):targets[id]=r
func pick(v:Vector2)->String:
	var p:=local(v)
	var keys:=targets.keys()
	keys.reverse()
	for k in keys:
		if targets[k].has_point(p):return String(k).trim_prefix("shortcut/")
	return ""
func hover(v:Vector2):
	pointer=local(v)
	var prev:=focus
	hot=pick(v)
	# Moving across the list on the way to a letter must not turn pages.
	if mode=="book" and hot.begins_with("region/"):return
	select_id(hot)
	if prev!=focus:
		pulse=1.
		app.mix.ui("tick")
func click(v:Vector2):
	hover(v)
	if hot!="":
		var id:=hot
		if mode=="book" and id.begins_with("region/"):
			select_id(id)
			targets.clear()
			app.mix.ui("page")
			return
		if id.begins_with("minus:") or id.begins_with("plus:"):
			select_id(id.get_slice(":",1))
			adjust(-1 if id.begins_with("minus") else 1)
		else:activate(id)
func adjust(dir:int):
	if mode=="settings":
		app.adjust(SETS[focus],dir)
	elif mode=="lobby" and selected() in ["cycle","split"]:app.lobby_change(selected(),dir)
func activate(id:String):
	if id=="" or not visible:return
	if id=="back":
		app.back()
		return
	app.mix.ui("click")
	if mode=="map":
		if id=="magnify":
			map_zoom=not map_zoom
			pan_at=Vector2.INF
			return
		if id.begins_with("port:") and not app.sim.lamps.has(id.substr(5)):
			map_zoom=true
			pan_at=Vector2.INF
			select_id(id)
			notify("靠近这盏风灯，互动后即可传送。")
			return
	if mode=="book" and id=="track_region":
		app.command(selected())
		return
	if mode=="book" and id in ["previous_mail","next_mail"]:
		navigate("before" if id=="previous_mail" else "after")
		return
	if mode=="book" and id=="mail":
		page=1-page
		targets.clear()
		return
	if mode=="book" and id.begins_with("mark/"):
		app.command("pin/"+id.trim_prefix("mark/"))
		return
	if mode=="settings" and SETS.filter(func(row):return row[0]==id).size()>0:
		select_id(id)
		adjust(1)
	elif mode=="guide" and id.begins_with("guide"):
		select_id(id)
	elif mode=="guide" and id in ["prev_guide","next_guide"]:focus=posmod(focus+(-1 if id=="prev_guide" else 1),PAGES.size())
	else:app.command(id)
func navigate(cmd:String):
	if cmd=="" or items.is_empty():return
	var prev:=focus
	if cmd=="back":
		app.back()
		return
	if cmd=="start" and mode in ["pause","build_pause"]:
		app.back()
		return
	if cmd=="start" and mode=="lobby":activate("coop");return
	if cmd in ["accept","start"]:
		activate(selected())
		return
	if mode=="map" and cmd=="extra":
		activate("magnify")
		return
	if mode=="map" and cmd in ["before","after"] and app.sim.limit>1:
		app.cycle_owner(-1 if cmd=="before" else 1)
		return
	if mode=="pause" and cmd in ["book","select"] and not app.sim.land.custom:
		activate("read_mail" if cmd=="select" else "book")
		return
	if mode=="book" and cmd=="stick":
		activate("impress")
		return
	if mode=="book" and cmd=="select":
		activate("mail")
		return
	if mode=="book" and cmd in ["extra","more"]:
		var area:Dictionary=Story.AREAS[Story.ORDER[focus]]
		activate("pin/"+area.folk[0 if cmd=="extra" else 1])
		return
	if cmd in ["left","right"] and mode=="settings":
		adjust(-1 if cmd=="left" else 1)
		return
	if cmd in ["left","right"] and mode=="lobby" and selected() in ["cycle","split"]:
		adjust(-1 if cmd=="left" else 1)
		return
	if cmd in ["extra","more","select"] and mode=="inventory":
		if cmd=="extra":activate("assign")
		elif cmd=="select":app.back()
		else:app.cycle_owner(1)
		return
	if cmd in ["before","after"] and mode=="inventory":
		app.cycle_owner(1 if cmd=="after" else -1)
		return
	if cmd in ["extra","more"] and mode=="settings":app.command("defaults");return
	if cmd=="guide":app.command("guide");return
	if mode=="map" and cmd in ["more","book"] and not app.sim.land.custom:app.command("book");return
	if mode=="title" and (cmd=="book" or (cmd=="after" and app.ports.last>=0)):activate("prologue");return
	if cmd=="extra" and mode=="title":app.command("quit");return
	if cmd=="more" and mode=="title":app.command("guide");return
	if cmd=="extra" and mode=="lobby":app.command("remove");return
	if cmd=="extra" and mode=="slots" and app.sim!=null and app.intent!="new":app.command("switch_slot_mode");return
	var d:=0
	if cmd in ["up","down"]:d=(cols if mode!="guide" else 1)*(1 if cmd=="down" else -1)
	if cmd in ["left","right","before","after"]:d=1 if cmd in ["right","after"] else -1
	if d==0:return
	if mode=="inventory" and abs(d)==cols:
		focus+=d
		if focus>=items.size():focus%=cols
		if focus<0:
			focus+=ceili(float(items.size())/cols)*cols
			if focus>=items.size():focus-=cols
	else:focus=posmod(focus+d,items.size())
	if prev!=focus:
		if mode=="map":pan_at=Vector2.INF
		pulse=1.
		hot=""
		app.mix.ui("tick")
func _draw():
	if app==null:return
	targets.clear()
	draw_set_transform(origin,0.,Vector2.ONE*factor)
	var start:=-origin/factor
	var full:=size/factor
	if mode in ["title","pause","workshop","build_pause","victory"]:
		var left:=a(Color("061d27"),.941 if mode!="title" else .873)
		var fade_start:=514. if mode!="title" else 497.
		wash(start.x,start.y,fade_start-start.x,full.y,left,a(Color("082730"),.789 if mode=="title" else .916))
		wash(fade_start,start.y,416.,full.y,a(Color("082730"),.789 if mode=="title" else .916),a(Color("072736"),0.))
		wash(start.x,730,full.x,170.-start.y,a(INK,.0),a(INK,.536),true)
		wash(start.x,start.y,full.x,139.-start.y,a(INK,.266),a(INK,0.),true)
	else:
		rect(start.x,start.y,full.x,full.y,Color(.018,.069,.084,.571))
	match mode:
		"title":_title()
		"pause","workshop","build_pause","victory":_side()
		"lobby":_lobby()
		"slots","plans":_records()
		"settings":_settings()
		"inventory":_inventory()
		"confirm","unplug":_question()
		"guide":_guide()
		"map":_map()
		"book":_almanac()
		"talk":_conversation()
		"ending","letter":_letter()
	if msg_time>0. and mode!="map":
		var alpha:=clampf(msg_time*4.,0.,1.)
		var width:=minf(text_width(msg,20)+102.,561.)
		var y:=852. if mode in ["pause","title","workshop","build_pause","victory"] else 92.
		band(800.-width*.5,y-25.5,width,51.,a(INK,.97*alpha),16.)
		txt(msg,800.,y,20,a(ROSE if msg_failure else MINT,alpha),0.,false,width-46.)
func _menu_rows(x:float,y:float,width:float,gap:float,pt:int):
	for i in items.size():
		var row:Array=items[i]
		var yy:=y+i*gap
		var on:=focus==i
		var main:=LIGHT if on else PAPER
		var xx:=x+11.*(1.-pulse*.51) if on else x
		register(row[0],Rect2(x-62.,yy-gap*.47,width+92.,gap*.94))
		if on:
			wash(x-26.,yy-gap*.39,width*.56,gap*.78,a(GOLD,.224),a(GOLD,.163))
			wash(x-26.+width*.56,yy-gap*.39,width*.487,gap*.78,a(GOLD,.163),a(GOLD,.0))
			for sign in [-1.,1.]:
				wash(x-27.,yy+sign*gap*.39,width*1.044,1.3,a(GOLD,.86),a(GOLD,.0))
			var dx:=x-45.+cos(clock*3.)*2.46
			diamond(dx,yy,7.47,LIGHT)
			diamond_line(dx,yy,12.94,a(GOLD,.79),1.38)
			line(dx-34.,yy,dx-12.5,yy,GOLD,1.17)
			diamond(dx-34.,yy,2.96,GOLD)
		glyph(row[2],xx,yy,pt*.584,main,2.11)
		spaced(row[1],xx+47.,yy-1.,pt,4.3 if row[1].length()<6 else 1.84,main,false,true)
		if on:glyph("arrow",x+width-46.+sin(clock*3.)*3.,yy,13.,LIGHT,2.09)
func _title():
	var cx:=362.
	var y:=87. if items.size()>=7 else 103.
	edge_line(cx-227.,y+10.,454.,a(GOLD,.87),false)
	crest(cx,y+9.,43.,GOLD,MINT)
	for t in [-1.,1.]:
		diamond(cx+37.*t,y+9.,3.69,GOLD)
		diamond_line(cx+52.*t,y+9.,4.,GOLD,1.04)
	var mark:=Rect2(cx-282.,y+39.,564.,163.58)
	draw_texture_rect(WORD,Rect2(mark.position+Vector2(1,6),mark.size),false,Color(.031,.131,.16,.7))
	draw_texture_rect(WORD,mark,false,PAPER)
	spaced("WINDSPIRE",cx,y+226.,22,12.,LIGHT,true,true)
	for sign in [-1.,1.]:
		var xx:float=cx+sign*137.
		line(xx,y+226.,xx+sign*66.,y+226.,GOLD,1.1)
		diamond(xx+sign*66.,y+226.,3.69,GOLD)
	spaced("七钟回信  ·  巡剑篇",cx,y+272.,22,6.,GOLD,true,true)
	txt("v3.0",665.,851.,16,a(PAPER,.73))
	_menu_rows(235.,406. if items.size()>=7 else 435.,361.,56. if items.size()>=7 else 59.,26)
	if selected()=="continue":
		var area:String=recent.get("area","")
		txt("旅程 %02d   /   %s   /   %s" % [last_slot+1,area,B.interval(recent.get("time",0))],cx,822.,17,a(PAPER,.8),0.,true,456.)
	_bottom_link("guide",pad_key("Y","F1"),"旅人手册",57.,851.)
	_bottom_link("prologue",pad_key("RB","F2"),"观看序章",240.,851.)
	_bottom_link("quit",pad_key("X","Esc"),"退出游戏",429.,851.)
	_command_hint(1545.,851.)
func pad_key(joystick:String,keys:String)->String:return joystick if pad else keys
func _command_hint(x:float,y:float):
	var label:="选择"
	bind_label(pad_key("↑","↑ ↓"),label,x-234.,y,18,pad,PAPER)
	bind_label(pad_key("A","回车"),"确认",x-103.,y,18,pad,LIGHT)
func _bottom_link(id:String,key:String,caption:String,x:float,y:float):
	var w:=bind_label(key,caption,x,y,18,pad,LIGHT if hot==id else PAPER)
	# A shortcut and the full row or button can activate the same action.
	# Keep both hit boxes instead of replacing the first with the footer.
	register("shortcut/"+id if targets.has(id) else id,Rect2(x-9.,y-22.,w+21.,44.))
func _back():
	_bottom_link("back",pad_key("B","Esc"),"返回",63.,852.)
func _heading(name:String,sub:String):
	glyph("target",109.,92.,21.,GOLD,2.1)
	spaced(name,159.,89.,39,4.2,PAPER,false,true)
	txt(sub,1497.,94.,17,GOLD,1.)
	wash(79.,144.,1444.,1.6,a(GOLD,.936),a(GOLD,.117))
	diamond(82.,144.,4.1,GOLD)
	if mode!="lobby":_back()
func _traveller():
	var p:=player()
	var x:=708.
	var dim:=float(mini(932,852+int(55.*(1.-exp(-age*.28)))))
	var left:=-origin/factor
	var full:=size/factor
	wash(left.x,left.y,full.x,full.y,a(BLACK,.516),a(BG,.59))
	_halo(x,427.,271.,GOLD)
	var rect0:=Rect2(x-dim*.5,56.,dim,dim)
	draw_texture_rect(bust.get_texture(),rect0,false)
	wash(left.x,left.y,528.-left.x,full.y,a(BLACK,.56),a(BLACK,.81))
	wash(528.,left.y,134.,full.y,a(BLACK,.81),a(BLACK,.0))
	wash(797.,left.y,172.,full.y,a(BLACK,.0),a(BLACK,.626))
	wash(969.,left.y,full.x+left.x-969.,full.y,a(BLACK,.626),a(BLACK,.475))
	wash(left.x,525.,full.x,225.,a(BLACK,.0),a(BLACK,.914),true)
	wash(left.x,750.,full.x,150.-left.y,a(BLACK,.914),a(BLACK,.942),true)
	spaced(p.label,x,690.,33,7.,PAPER,true,true)
	txt(B.ITEMS[p.weapon][0],x,733.,19,LIGHT,.0,true)
	var effects=[[p.hp,p.max_hp,ROSE],[p.mp,B.MANA,SKY]]
	for i in effects.size():
		var d:Array=effects[i]
		var y:=768.+i*25.
		rect(x-114.,y-3.,177.,6.,a(WHITE,.158))
		rect(x-114.,y-3.,177.*clampf(d[0]/float(d[1]),.0,1.),6.,d[2])
		diamond(x-122.,y,5.,d[2])
		txt(str(ceili(d[0])),x+113.,y,17,d[2],1.)
func _side():
	var name:="旅途暂歇"
	var sub:="P A U S E"
	var yy:=159.
	var brief:=""
	var xpos:=153.
	match mode:
		"pause":
			_traveller()
			xpos=82.
			yy=99.
			brief=Atlas.NAMES.get(player().region,"群岛")+"    /    "+B.interval(app.sim.elapsed)
		"build_pause":
			name="造境工坊"
			sub="B U I L D"
			brief="%d 件布置   /   %d 名守卫" % [app.draft.plan.parts.size(),app.draft.enemies]
			if not app.draft.guests.is_empty():brief+="   /   %d 位访客" % app.draft.guests.size()
		"workshop":
			name="造境工坊"
			sub="W O R K S H O P"
			brief="从一座浮岛出发，造一片自己的天地。"
			yy=176. if items.size()>=8 else 216.
		"victory":
			name="风归群岛"
			sub="T H E   S K Y   A W A K E N S"
			brief="天轮重新转动。你已收到 %d 封回信。" % app.sim.story.seals.size()
			yy=181.
	crest(xpos+11.,yy-34.,47.,GOLD,MINT)
	txt(sub,xpos+62.,yy-35.,16,LIGHT)
	spaced(name,xpos-17.,yy+38.,53,6.,PAPER,false,true)
	txt(brief,xpos-11.,yy+111.,21,MUTED)
	if mode=="victory":
		var total:=0
		for f in app.sim.players:total+=f.stats.parries
		txt("用时 "+B.interval(app.sim.elapsed),xpos-11.,yy+197.,23,PAPER)
		txt("宝箱  %d / %d     完美弹反  %d 次" % [app.sim.opened.size(),app.sim.land.boxes.size(),total],xpos-11.,yy+251.,22,LIGHT)
		_menu_rows(xpos+35.,yy+377.,382.,66.,25)
	else:
		_menu_rows(xpos+41.,yy+195.,412.,43. if mode=="pause" else (59. if mode=="workshop" and items.size()>=7 else 66.),24)
	if mode=="pause" and not app.sim.land.custom:_correspondence()
	if mode!="victory":_back()
	_command_hint(1545.,852.)


func _correspondence():
	var notes:Story=app.sim.story
	var region:=Story.realm(player().region)
	var current:Dictionary=Story.AREAS[region]
	var tint:=Color(current.tint)
	var x:=949.
	boxcut(Rect2(x-39.,127.,575.,621.),a(BG,.943),17.,a(GOLD,.606),1.3)
	edge_line(x,176.,495.,a(GOLD,.727),false)
	crest(x+247.,176.,36.,GOLD,MINT)
	spaced("七钟回信",x+248.,236.,33,9.,PAPER,true)
	para(Story.PROLOGUE,x,304.,501.,20,MUTED,1.6)
	para(Story.PURPOSE,x,419.,501.,20,PAPER,1.58)
	for i in Story.ORDER.size():
		var key:String=Story.ORDER[i]
		var row:Dictionary=Story.AREAS[key]
		var pos:=x+32.+i*71.
		var learned:=notes.seals.has(key)
		diamond_line(pos,533.,26.,Color(row.tint) if learned else DIM,1.24)
		if learned:icon(row.icon,pos,533.,36.)
		else:diamond(pos,533.,6.,a(Color(row.tint),.686))
		txt(row.gift,pos,585.,16,Color(row.tint) if learned else MUTED,0.)
	line(x,621.,x+498.,621.,a(GOLD,.48))
	txt(current.title+"    /    印信  %d / 7" % notes.seals.size(),x,655.,20,tint)
	para(current.task if not notes.seals.has(region) else current.clue,x,693.,504.,17,PAPER,1.34)
	bind_label(pad_key("View","Tab"),"展读来信",x+327.,655.,17,pad,LIGHT if hot=="read_mail" else PAPER)
	register("read_mail",Rect2(x-39.,127.,575.,621.))

func _row(r:Rect2,index:int,key:String):
	var active:=index==focus
	register(key,r)
	var c:=Color(.087,.226,.239,.93) if active else Color(.034,.105,.123,.84)
	if not active and mode=="book" and hot==key:c=c.lightened(.12)
	boxcut(r,c,7.,LIGHT if active else a(MUTED,.224),1.8 if active else 1.)
	if active:
		wash(r.position.x+2.,r.position.y+7.,r.size.x*.63,r.size.y-14.,a(GOLD,.074),a(GOLD,0.))
		diamond(r.position.x-19.,r.get_center().y,6.3,LIGHT)
		diamond_line(r.position.x-19.,r.get_center().y,11.46,GOLD)
func _records():
	var scenes:=mode=="plans"
	var writing:bool=app.intent in ["save","save_plan"]
	var title:="保存蓝图" if scenes and writing else ("读取蓝图" if scenes else ("保存旅程" if writing else "选择旅程"))
	if app.intent=="new":title="新建旅程"
	elif app.intent=="load" and app.sim!=null:title="读取旅程"
	_heading(title,"造境工坊   /   本地蓝图" if scenes else "巡剑篇   /   独立存档")
	for i in state.size():
		var row:Dictionary=state[i]
		var y:=249.+116.*i
		var key:String=items[i][0]
		_row(Rect2(203.,y-51.,1194.,102.),i,key)
		var c:=LIGHT if i==focus else PAPER
		txt("%02d"%(i+1),282.,y,32,c,0.)
		line(358.,y-25.,358.,y+25.,a(GOLD,.49))
		if row.empty:
			glyph("plus",436.,y,16.,DIM)
			var available:bool=not scenes and app.sim==null and app.intent=="load"
			var empty_label:="空白位置    ·    启程巡剑" if available else "空白位置"
			txt(empty_label if row.issue=="" else row.issue,502.,y,23,MUTED if i==focus else DIM)
		else:
			if scenes:glyph("build",439.,y,30.,MINT if row.studio else c)
			else:icon(row.weapon,439.,y,71.)
			var name:=("造境浮岛" if row.studio else "冒险群岛") if scenes else str(row.area)
			txt(name,501.,y-17.,24,c)
			txt(Vault.date(row.when),502.,y+20.,17,MUTED)
			if scenes:
				var layout:="%d 件布置    ·    %d 名守卫" % [row.count,row.foes]
				if row.get("guests",0)>0:layout+="    ·    %d 位访客" % row.guests
				txt(layout,970.,y,21,PAPER,0.)
			else:
				var stats:="风印 %d / 2    宝箱 %d    能力 %d / 7" % [row.seals,row.chests,row.abilities]
				if row.studio:stats="工坊场景    ·    "+str(int(row.count))+" 件布置"
				txt(stats,783.,y-17.,19,PAPER)
				txt(str(int(row.players))+" 人     /     "+B.interval(row.time),783.,y+21.,18,MUTED)
			if not scenes and i==app.active_slot:txt("当前旅程",1247.,y,18,MINT,0.)
			elif row.victory:txt("已通关",1264.,y,18,LIGHT,0.)
		if focus==i:glyph("arrow",1346.,y,17.,LIGHT)
	if app.sim!=null and mode=="slots" and app.intent!="new":_bottom_link("switch_slot_mode",pad_key("X","X"),"读取" if writing else "另存为",281.,852.)
	_command_hint(1545.,852.)
func _question():
	var reconnect:=mode=="unplug"
	var r:=Rect2(391.,265.,818.,368.)
	boxcut(r,a(BG,.973),14.,GOLD,1.5)
	edge_line(521.,312.,558.,GOLD)
	txt("手柄已断开" if reconnect else app.confirm.title,800.,373.,33,PAPER,0.)
	txt("接回设备，或重新加入队伍后继续。" if reconnect else app.confirm.text,800.,441.,21,MUTED,0.,false,735.)
	for i in 2:
		var xx:=635.+329.*i
		_row(Rect2(xx-129.,508.,258.,61.),i,items[i][0])
		txt(items[i][1],xx,538.,21,LIGHT if focus==i else PAPER,0.)
	_command_hint(1545.,852.)
func controller_model(device:int,pt:int,room:float)->String:
	# The OS name can be much wider than the slot number. Keep the maker
	# and the model suffix readable without shrinking the entire label.
	var name:=String(app.ports.model_name(device)).replace("\n"," ").replace("\r"," ").replace("\t"," ").strip_edges()
	if name=="" or text_width(name,pt)<=room:return name
	var tail:=name.right(7).strip_edges()
	var low:=0
	var high:=maxi(0,name.length()-8)
	while high>low:
		var mid:=ceili((high+low)*.5)
		if text_width(name.left(mid)+"…"+tail,pt)>room:high=mid-1
		else:low=mid
	return name.left(low).strip_edges()+"…"+tail
func owner_caption(which:int)->String:
	var device:int=app.ports.device_for(which)
	var label:="P"+str(which+1)+"    /    "+Ports.name_for(device)
	var prefix:=label+"   ·   "
	var model:=controller_model(device,17,maxf(173.,396.-text_width(prefix,17)))
	return label if model=="" else prefix+model
func _lobby():
	_heading("调整队伍" if app.reassign else "本地分屏",("1 至 4 位旅人" if app.reassign else "2 至 4 位旅人")+"   /   加入设备")
	var present:=Input.get_connected_joypads()
	txt("各自按手柄 A 加入     ·     空格加入键鼠     ·     回车加入方向键区",800.,199.,22,PAPER,0.)
	for i in 4:
		var x:=288.+340.*i
		var present_seat:bool=i<app.lobby.size()
		var col:=Color(B.TEAM_COLOR[i]) if present_seat else DIM
		var r:=Rect2(x-157.,250.,314.,242.)
		boxcut(r,a(INK,.91),13.,a(col,.743),1.5)
		diamond_line(x-119.,286.,22.,col,1.54)
		txt("P"+str(i+1),x-119.,286.,17,col,0.)
		if present_seat:
			disk(x,366.,80.,a(col,.097))
			arc(x,366.,80.,-PI-.786,.786,a(col,.397),1.53)
			arc(x,366.,87.,-PI-.53,.53,a(col,.179),1.2)
			var image:="face_hero"+("_"+str(i+1) if i>0 else "")
			icon(image,x,337.,181.,1.,false)
			line(x-101.,427.5,x+101.,427.5,a(col,.65))
			diamond(x-104.,427.5,2.26,col)
			diamond(x+104.,427.5,2.26,col)
			var model:=controller_model(app.lobby[i],16,282.)
			txt(Ports.name_for(app.lobby[i]),x,448.,19,col,0.,false,284.)
			var status:="已加入" if model=="" else model
			txt("点击移除" if hot=="seat:"+str(i) else status,x,473.,16,PAPER,0.)
		else:
			var addcol:=LIGHT if hot=="seat:"+str(i) else MUTED
			glyph("plus",x,368.,28.,addcol,2.39)
			txt("等待加入",x,439.,19,addcol,0.)
		register("seat:"+str(i),r)
	var choice:String=journeys.get(app.coop_slot,"当前旅程")
	var details:={"coop":str(app.lobby.size())+" / 4","cycle":choice,"split":"左右" if app.opts.split==0 else "上下","remove":""}
	for i in items.size():
		var y:=(580. if app.reassign else 557.)+62.*i
		var action:String=items[i][0]
		_row(Rect2(462.,y-25.,676.,52.),i,action)
		var main:=LIGHT if focus==i else PAPER
		glyph(items[i][2],507.,y,14.,main)
		txt(items[i][1],548.,y,21,main)
		txt(details[action],1089.,y,19,MINT if action=="coop" else MUTED,1.,false,399.)
		if action in ["cycle","split"]:glyph("arrow",1109.,y,11.,main)
	var joined:int=app.lobby.find(app.ports.last) if pad else -1
	if joined>=0:_bottom_link("seat:"+str(joined),"B","离开席位",63.,852.)
	else:_back()
	_bottom_link("remove","X","移除末席",285.,852.)
	_bottom_link("coop",pad_key("Menu","F"),items[0][1],690.,852.)
	var devices:="已连接  "+str(present.size())+" 只手柄     " if not present.is_empty() else ""
	txt(devices+("再按 B 返回" if joined>=0 else "按左右键切换选项"),1492.,851.,17,MUTED,1.)
	if app.reassign:txt("当前旅程    ·    角色和背包按 P1 至 P4 的席位保存",800.,773.,17,MUTED,0.)
func _settings():
	_heading("游戏设置","即时生效   /   返回时保存")
	var top:=clampi(focus-5,0,SETS.size()-9)
	for i in range(top,top+9):
		var row:Array=SETS[i]
		var y:=213.+66.*(i-top)
		var r:=Rect2(143.,y-29.,827.,58.)
		_row(r,i,row[0])
		var value=app.opts[row[0]]
		var main:=LIGHT if i==focus else PAPER
		var st:=""
		if typeof(value)==TYPE_BOOL:st="开启" if value else "关闭"
		elif row[0]=="quality":st=["流畅","均衡","精细"][int(value)]
		elif row[0]=="split":st=["左右","上下"][int(value)]
		elif row[0]=="hair":st=preload("res://world/rig_budget.gd").COIFFURES[int(value)]
		elif row[0]=="shoulder":st=["右肩","居中","左肩"][int(value)]
		elif row[0]=="fov":st=str(int(value))+"°"
		elif row[0] in ["pad","sensitivity"]:st="%.1f ×"%value
		else:st=str(roundi(value*100))+"%"
		txt(row[1],187.,y,22,main)
		if typeof(value)!=TYPE_BOOL and row[0] not in ["quality","split","shoulder","hair"]:
			var f:float=(value-row[2])/(row[3]-row[2])
			rect(489.,y-2.,222.,4.,a(DIM,.592))
			rect(489.,y-2.,222.*f,4.,MINT)
			diamond(489.+222.*f,y,6.8,PAPER)
		for t in [-1.,1.]:
			var x:float=856.+t*76.
			var key:String=("minus:" if t<0 else "plus:")+row[0]
			var shade:=LIGHT if key==hot else a(main,.735)
			path([x-t*4.,y-8.,x+t*3.,y,x-t*4.,y+8.],shade,2.)
			register(key,Rect2(x-24.,y-28.,48.,56.))
		txt(st,856.,y,19,main,0.)
	rect(999.,188.,3.,580.,a(DIM,.41))
	rect(999.,188.+top*580./SETS.size(),3.,9.*580./SETS.size(),GOLD)
	var details:Array=SETS[focus]
	txt("%02d / %02d" % [focus+1,SETS.size()],1089.,255.,16,GOLD)
	spaced(details[1],1088.,320.,33,2.16,PAPER,false)
	line(1088.,371.,1433.,371.,a(GOLD,.526))
	para(details[5],1088.,426.,338.,21,MUTED,1.82)
	txt("左右调整    ·    上下切换",1088.,689.,18,LIGHT)
	_bottom_link("defaults",pad_key("X","X"),"恢复默认",267.,852.)
	_command_hint(1545.,852.)
func _inventory():
	var p:=player()
	_heading("旅人背包",owner_caption(app.seat))
	var x0:=103.
	var y0:=238.
	for i in items.size():
		var k:String=items[i][0]
		var data:Array=B.ITEMS[k]
		var count:=p.count(k)
		var x:=x0+(i%cols)*119.
		var y:=y0+int(i/cols)*137.
		var r:=Rect2(x,y,108.,119.)
		var center:=r.get_center()
		var sel:=focus==i
		var rare:bool=data[4]=="rare"
		var worn:bool=p.weapon==k or p.slots.values().has(k)
		var rim:=GOLD if rare else (SKY if data[4]=="fine" else DIM)
		var panel:=Color("20554d") if worn else Color("142e36")
		if rare:panel=Color("483e31") if not worn else Color("38604a")
		if sel:panel=panel.lightened(.102)
		boxcut(r,a(panel,.915),7.,LIGHT if sel else a(rim,.54),3. if sel else 1.26)
		if sel:
			var frame:=r.grow(4.7+sin(clock*3.)*.666)
			boxcut(frame,Color.TRANSPARENT,9.,a(LIGHT,.89),1.16)
		register(k,r)
		icon(k,center.x,center.y-2.,87.,1. if count>0 else .275)
		if count>1 or data[1] in ["补给","弹药"]:txt("×"+str(count),r.end.x-10.,r.end.y-17.,16,PAPER if count>0 else DIM,1.,true)
		if worn:
			diamond(x+16.,y+17.,13.,INK)
			glyph("check",x+16.,y+17.,10.,MINT)
		if p.quick==k:glyph("target",x+16.,y+17.,10.,LIGHT,1.8)
	var k:=selected()
	if not B.ITEMS.has(k):return
	var data:Array=B.ITEMS[k]
	var worn:bool=p.weapon==k or p.slots.values().has(k)
	var can_use:bool=data[1] in ["武器","护盾","足具","护符","腕具","补给"] and p.count(k)>0
	var accent:Color=LIGHT if data[4]=="rare" else (SKY if data[4]=="fine" else MUTED)
	txt("随身物品",103.,187.,21,PAPER)
	txt("%d 种" % p.bag.size(),793.,187.,18,MUTED,1.)
	line(864.,189.,864.,765.,a(SAND,.391))
	diamond(864.,194.,4.,GOLD)
	diamond(864.,766.,4.,GOLD)
	var x:=951.
	spaced(data[1],x,222.,20,4.1,accent,false)
	txt("珍稀" if data[4]=="rare" else ("精良" if data[4]=="fine" else "普通"),1474.,222.,18,accent,1.)
	for j in 3:
		circle(1223.,356.,97.+j*5.,a(accent,.224-j*.067))
	icon(k,1223.,358.,195.,1. if p.count(k)>0 else .41)
	txt(data[0],x,511.,34,PAPER)
	if worn or p.quick==k:txt("已装备" if worn else "快捷补给",1474.,511.,18,MINT,1.)
	line(x,552.,1475.,552.,a(SAND,.537))
	txt(data[3],x,591.,22,accent)
	para(data[2],x,645.,517.,20,MUTED,1.56)
	if can_use:
		var verb:="使用" if data[1]=="补给" else ("已装备" if worn else "装备")
		if worn and data[1] in B.REMOVABLE:verb="卸下"
		var r:=Rect2(x,726.,242.,54.)
		boxcut(r,a(GOLD,.269 if hot=="use_item" else .163),5.,LIGHT)
		txt(verb,x+121.,753.,20,LIGHT,0.)
		register("use_item",r)
		if data[1]=="补给":
			var quick:=Rect2(1216.,726.,259.,54.)
			boxcut(quick,a(MINT,.23 if hot=="assign" else .063),5.,a(MINT,.874))
			txt("设为快捷补给",1347.,753.,20,MINT,0.)
			register("assign",quick)
	else:txt("数量不足" if p.count(k)<=0 else "持有时生效",x,757.,18,SAND)
	if app.sim.limit>1:_bottom_link("owner",pad_key("RB","E"),"切换旅人",272.,852.)
	if k in B.QUICK and can_use:_bottom_link("assign",pad_key("X","X"),"设为快捷补给",962.,852.)
	_command_hint(1545.,852.)
func _shift(delta:Vector2):
	var limits:Rect2=app.field.chart.bounds
	var where:=pan_at if pan_at.is_finite() else paper_origin
	pan_at=(where+delta/pixels_per_metre).clamp(limits.position,limits.end)
	focus=0
	hot=""

func chart_input(e:InputEvent)->bool:
	if e is InputEventKey and map_zoom:
		var key:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
		return key in [KEY_W,KEY_A,KEY_S,KEY_D]
	if e is InputEventMouseMotion and drag_point.is_finite():
		var pt:=local(e.position)
		if (e.button_mask&MOUSE_BUTTON_MASK_LEFT)==0:drag_point=Vector2.INF
		else:
			_shift(drag_point-pt)
			drag_point=pt
		return true
	if not e is InputEventMouseButton:return false
	if e.button_index==MOUSE_BUTTON_LEFT and not e.pressed and drag_point.is_finite():
		drag_point=Vector2.INF
		return true
	var pointer_at:=local(e.position)
	if not e.pressed or not PAPER_RECT.has_point(pointer_at):return false
	if e.button_index==MOUSE_BUTTON_WHEEL_DOWN:
		map_zoom=false
		pan_at=Vector2.INF
		drag_point=Vector2.INF
		return true
	if e.button_index not in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_LEFT]:return false
	if not map_zoom:
		_shift(pointer_at-PAPER_RECT.get_center())
		map_zoom=true
	if e.button_index==MOUSE_BUTTON_LEFT:drag_point=pointer_at
	return true

func _map():
	var p:=player()
	var s:J=app.sim
	var location:String=Atlas.NAMES.get(s.land.region(p.xy()),"云海")
	var seat:="P%d" % (p.index+1)
	_heading("群岛地图",seat+"   /   "+location+"       "+s.objective(p))
	var panel:=PAPER_RECT
	boxcut(panel,Color("123139"),9.,a(GOLD,.631))
	var pin:=selected().trim_prefix("port:")
	app.field.chart.full_map(self,p,panel.grow(-19.),pin,3.24 if map_zoom else 1.,pan_at)
	paper_origin=app.field.chart.where
	pixels_per_metre=app.field.chart.scale
	var x:=1081.
	txt("图例",x,204.,23,PAPER)
	var count:=items.size()-1
	var lit:=0
	for i in range(1,items.size()):
		if s.lamps.has(items[i][0].substr(5)):lit+=1
	var current_color:=Color(B.TEAM_COLOR[p.index]) if s.limit>1 else MINT
	if s.limit>1:
		diamond(x+334.,204.,4.9,current_color)
		txt("当前 "+seat,x+417.,204.,18,current_color,1.)
	var names:=["风灯","宝箱","守卫","人物","机关"]
	for i in names.size():
		var xx:=x+11.+i*89.
		var y:=250.
		match i:
			0:glyph("camp",xx,y,10.,MINT)
			1:glyph("chest",xx,y,9.3,LIGHT)
			2:
				diamond(xx,y,6.87,INK)
				diamond(xx,y,5.48,ROSE)
			3:
				disk(xx,y-4.2,3.12,LIGHT)
				arc(xx,y+6.4,5.67,-PI,.0,LIGHT,2.2)
			4:
				diamond(xx,y,7.,INK)
				diamond(xx,y,4.7,SKY)
		txt(names[i],xx+16.,y,17,PAPER)
	for i in 5:
		var key:String=["mud","ice","lava","poison","spike"][i]
		var tone:=Color(MapPlate.ZONES[key])
		boxcut(Rect2(x+4.+89.*i,287.,15.,13.),tone,2.,tone.lightened(.341))
		txt(B.label(key),x+27.+89.*i,293.,17,MUTED)
	line(x,328.,1498.,328.,a(GOLD,.581))
	txt("风灯传送",x,364.,25,PAPER)
	txt("已点亮   %d / %d" % [lit,count],x+417.,364.,17,MINT,1.)
	var tip:="选中风灯可查看位置，点亮后即可传送。"
	if s.combat>0:tip="战斗中无法传送。"
	elif not p.alive() or not p.can_act():tip=seat+" 现在还不能传送。"
	elif count>0 and lit==count:tip="选择目的地，确认后传送"+(" "+seat if s.limit>1 else "")+"。"
	if msg_time>0.:txt(msg,x,408.,17,ROSE if msg_failure else MINT,-1.,false,417.)
	else:txt(tip,x,408.,17,ROSE if s.combat>0 else MUTED,-1.,false,417.)
	if not count:txt("此处没有风灯",x,530.,20,DIM)
	# In long builder lists a pointer must not move the row beneath
	# itself. Scroll only when focus leaves the seven visible rows.
	if focus!=0:
		if focus<map_first:map_first=focus
		elif focus>map_first+6:map_first=focus-6
	var start:=clampi(map_first,1,maxi(1,items.size()-7))
	map_first=start
	for i in range(start,mini(items.size(),start+7)):
		var y:=462.+(i-start)*49.
		var own:=s.lamps.has(items[i][0].substr(5))
		var tint:=MINT if own else DIM
		var state:="传送" if own else "未点亮"
		_row(Rect2(x,y-21.,417.,42.),i,items[i][0])
		glyph("camp",x+24.,y,10.7,tint)
		txt(items[i][1],x+48.,y,18,LIGHT if focus==i else (PAPER if own else MUTED),-1.,false,188.)
		txt("%d 米"%roundi(B.flat(items[i][3]-p.pos).length()),x+314.,y,16,MUTED,1.)
		txt(state,x+396.,y,16,tint,1.)
	if count>7:
		rect(x+425.,441.,2.6,336.,a(DIM,.434))
		rect(x+425.,441.+(start-1)*336./count,2.6,7.*336./count,GOLD)
	if not s.land.custom:
		_bottom_link("book",pad_key("Y","F2"),"风土志",264.,852.)
	_bottom_link("magnify",pad_key("X","X"),"查看全图" if map_zoom else "放大查看",474.,852.)
	if s.limit>1:_bottom_link("owner",pad_key("RB","E"),"切换旅人",699.,852.)
	if map_zoom:
		if pad:bind_label("RS","平移",958.,852.,17,true,MUTED)
		else:txt("按住左键或 WASD 平移",937.,852.,17,MUTED)
	_command_hint(1545.,852.)

func _guide():
	_heading("旅人手册","键盘与鼠标    /    标准手柄")
	var pitch:=1365./float(PAGES.size())
	var tab_width:=pitch-10.
	for i in items.size():
		var x:=122.5+pitch*i
		var row:Array=items[i]
		register(row[0],Rect2(x,175.,tab_width,52.))
		if focus==i:
			band(x,175.,tab_width,52.,a(GOLD,.163))
			line(x+25.,227.,x+tab_width-25.,227.,GOLD,1.87)
		spaced(row[1],x+tab_width*.5,200.,24,6.,LIGHT if focus==i else MUTED)
	if focus==0:
		var commands:=[
			[["行走与观察","WASD  /  鼠标","左  /  右摇杆"],["奔跑  /  下蹲","Shift  /  Ctrl","移动按 LS / 静止按 LS"],["跳跃","空格","X"],
			["翻滚","Alt 或鼠标侧键","B"],["互动与救援","E","A"],["攻击与拉弓","鼠标左键","Y 或 RT"],["重击","F","RB"],["举盾与弹反","鼠标右键","LT"],["目标锁定","Tab 或中键","按下右摇杆"]],
			[["切换武器","1 至 4 或滚轮","十字键左右"],["裂风","Q","LB"],["风佑","R","LT + LB"],
			["选择补给","Z  /  X","十字键上"],["使用补给","C","十字键下"],["水  /  果  /  解毒","H  /  G  /  V","背包内选择"],["背包","I","View"],["地图与建造","M  /  B","暂停菜单"],["暂停与存档","Esc  /  F5","Menu"]]]
		for j in 2:
			var x:=109.+719.*j
			for i in 9:
				var y:=274.+49.*i
				var row:Array=commands[j][i]
				if i%2==0:rect(x-11.,y-22.,674.,45.,a(INK,.571))
				txt(row[0],x+22.,y,20,PAPER)
				txt(row[1],x+338.,y,18,LIGHT,0.)
				txt(row[2],x+557.,y,18,MINT,0.)
		txt("旅途留影    F3  /  暂停菜单              拍摄    空格  /  A              隐藏界面    H  /  View              返回    Esc  /  B",800.,718.,18,GOLD,0.)
		txt("方向键区    ↑ ↓ ← → 移动    U O 转身    P 和分号俯仰    回车攻击    退格举盾    逗号互动    句号翻滚    / 跳跃    - 下蹲    = 奔跑",800.,764.,17,MUTED,0.)
	else:
		var cards:Array=[
			[["buckler","看准举盾时机","攻击命中前约 0.18 秒举盾可弹反，折光重盾能把时机延长到约 0.26 秒。弹反会将箭矢打回，也会使近战对手失衡。"],
			["guard","当心敌人的盾","守卫的盾牌闪蓝光时也能弹反。等蓝光褪去再用重击破防，或翻滚到它身后。格挡越重的攻击，恢复时间越久。"],
			["sword","三段连击","按住或连按攻击，剑、棍、枪可各出三式。收剑前接下一击，第三式能击倒守卫。用弓时松开发射，举盾可取消。"],
			["hero","使用风之力","裂风对前方敌人造成强冲击，消耗 30 点灵力。风佑消耗 40 点，恢复附近同伴的生命并解毒，短时间内减少受伤。"],
			["elite","守住身位","翻滚中段可以避开攻击。中重击能打断进食和喝水。沉重的攻击会使人倒地，起身时短暂免伤。"],
			["boss","看脚下的圆环","缚风王砸向地面时会发出震波。提前跳起或离开红圈，盾牌无法挡住震波。首领半血时会暴怒。"]],
			[["reed","泥泞","泥地让移动速度降到平地的约三分之一。芦苇长靴或踏云药剂可以让你轻快地穿过沼泽。"],
			["cleats","冰面","松开移动键后仍会滑行一段。装备霜齿钉靴能立即找回抓地力，靠近钉刺前记得换靴。"],
			["cinder","熔岩","踩入熔岩会持续失血。烬石护符减少九成灼伤，耐热香露可以完全隔绝热量 25 秒。"],
			["jade","毒池","毒素积满后会中毒 13 秒。青羽面罩防止积毒。解毒露可清除中毒并保护 18 秒。"],
			["feather","钉刺与云海","触碰钉刺或坠落即死。不落之羽会自动消耗并把你送回安全位置，踏云药剂可护你踏过钉刺 20 秒。"],
			["axe","断风桥","站稳，等斧头或锤头刚刚荡过中线再通过。桥上只有一侧有护栏，翻滚时不要偏离方向。"]],
			[["arch","摆放与移除","WASD 或左摇杆移动视野，鼠标或右摇杆指向格子。左键或 A 放置，右键或 X 移除。固定遗迹不能移除。"],
			["maple","选择物件","数字键 1 到 7 或 LB、RB 切分类。第 5 页搭城堡，第 6 页请访客，第 7 页摆街市。Q、E 或十字键左右选物，R 或 Y 旋转。"],
			["chest","高度与宝物","中括号键或十字键上下调整铺地高度，也可指定宝箱掉落。按 F 或 LS 切换笔刷，滚轮或扳机缩放。"],
			["scout","布置守卫","生灵页可放出生点和 48 名守卫。访客页请七地居民来闲谈，再放一次可搬家。按 F 或 LS 定位。"],
			["hammer","撤销与保存","Ctrl + Z 撤销，Ctrl + Y 重做，手柄按 View 撤销。F5 或建造菜单保存独立蓝图，可以反复读取。"],
			["lancet","七潮别院","在造境工坊打开样板。城堡页选择交印厅，方括号或十字键上下换纹饰，R 或 Y 转向。按回车试玩，手柄从建造菜单进入。"]],
			[["face_hero","肩后视角","用鼠标或右摇杆绕人观察。Tab 或按下右摇杆锁敌。拉弓时镜头拉近，在设置里可切换左肩、居中或右肩。"],
			["face_ling","第一封回信","先开初风台右边的行装箱，再找风灯边的乔翎交谈。选择接回信，学会借风。跳到半空再按一次跳跃就能借力。"],
			["feather","七地风土志","按 F2 或从暂停菜单打开风土志。X、Y 寻访两位居民，回车或 A 追踪委托。按 Tab 或 View 看信，用上下键翻信。"],
			["belfry","初风台的岔路","从初风台往北，经回声庭去取东西两枚风印，能打开断风桥的门。从行装箱往东过桥，可以直接进入悬钟堡。"],
			["axe","悬钟堡的两层路","留意西厅冰面上的压板。过三摆悬廊时，等巨斧摆开再冲。掉下去可沿南坡绕行，或找金链按互动键攀回。"],
			["face_ke","截停机关","炉室东墙可以制动悬摆。登上庭击败司钟长，再转动冰地的分流轮。去西边解开笼锁，最后回西厅找柯时学空中突进。"]],
			[["sigil","开匣看印","取得印信后，按 F2 或从暂停菜单进风土志，再按 R 或按下右摇杆打开印匣。Q 和 E 或肩键换印，回车或 A 捧起。"],
			["fair_mail","蘸朱落印","拖动或用右摇杆转印，F 或 X 翻面。再按回车或 A 落印。F 或 X 展读回信，P 或 Y 保存到图片目录。"],
			["face_ling","回看授印","在印匣选中印信，按 V 或 Y 重看。也可找授印人交谈。空格或 A 暂停，拖动或用右摇杆环视，按 K 或 LS 换发式。"],
			["face_hero","看他的眼睛","标题选风物鉴赏，选岑渡。V 或 X 推近，C 或十字键上换神态，G 或 LS 引导目光。按 Y 看「带信」口型。"],
			["face_lou","旅途留影","旅途中按 F3 或在暂停菜单选留影。用 Q 和 E 或肩键换人，V 或 X 换机位，L 或 Y 换光照，空格或 A 拍照。"],
			["face_li","看望归汀","收齐七枚印信，交给天轮圣所的黎昼。作出选择后在终章选看望归汀。日后还可回来找黎昼重读终章。"]]]
		for j in 6:
			var current:Array=cards[focus-1][j]
			var x:=132.+690*(j%2)
			var y:=269.+176*int(j/2)
			boxcut(Rect2(x,y,648.,157.),a(INK,.741),8.,a(GOLD,.3))
			icon(current[0],x+71.,y+79.,98.)
			txt(current[1],x+142.,y+36.,23,LIGHT)
			para(current[2],x+142.,y+75.,482.,18,PAPER,1.39)
	_bottom_link("prev_guide",pad_key("LB","Q"),"上一页",1166.,851.)
	_bottom_link("next_guide",pad_key("RB","E"),"下一页",1386.,851.)


func _halo(x:float,y:float,r:float,tint:Color):
	disk(x,y,r,a(tint,.049))
	for scale in [.697,.841,.91,1.]:
		circle(x,y,r*scale,a(tint,.192 if scale<1. else .427),1.76)
	for i in range(48):
		var u:=Vector2.from_angle(TAU*i/48.+.012*clock)
		var inner:=Vector2(x,y)+u*r*(.914 if i%3==0 else .965)
		var outer:=Vector2(x,y)+u*r
		draw_line(inner,outer,a(tint,.582),1.71,true)
		if i%6==0:
			var g:=Vector2(x,y)+u*r*.841
			diamond(g.x,g.y,5.,tint)
			diamond_line(g.x,g.y,11.,a(tint,.525))
func _conversation():
	var notes:Story=app.sim.story
	var id:=notes.speaking
	if id=="":return
	var r:=Story.homeland(id)
	var data:Dictionary=Story.CAST[id]
	var area:Dictionary=Story.AREAS[r]
	var tint:=Color(area.tint)
	var left:=-origin/factor
	var full:=size/factor
	wash(left.x,left.y,full.x,full.y,a(BG,.463),a(BLACK,.958))
	wash(0.,0.,701.,900.,a(tint,.083),a(tint,.0))
	_halo(402.,389.,299.,tint)
	crest(399.,342.,256.,a(tint,.08),a(tint,.06))
	var top:=minf(1.,age*3.79)
	var pic:=Rect2(-31.,51.+9.*(1.-top),890.,890.)
	draw_texture_rect(bust.get_texture(),pic,false)
	wash(left.x,668.,full.x,231.-left.y,a(BG,.0),a(BG,.956),true)
	wash(622.,left.y,943.,full.y,a(BLACK,.0),a(BLACK,.42))
	spaced(area.title,81.,82.,23,4.,PAPER,false,true)
	diamond(84.,129.,4.,tint)
	line(84.,129.,218.,129.,a(tint,.586))
	txt(data.job,787.,114.,22,tint)
	spaced(data.name,782.,184.,55,6.,PAPER,false,true)
	if notes.visit!="":
		txt("造境访客",1452.,154.,19,tint,1.)
	elif notes.has_reward(id):
		glyph("check",1452.,154.,16.,MINT)
		txt("已回信",1424.,154.,18,MINT,1.)
	wash(784.,244.,697.,1.7,a(tint,.78),a(tint,.071))
	diamond(784.,244.,4.,tint)
	var body:=notes.line()
	para(body,786.,304.,685.,27,PAPER,1.746)
	if notes.last_receipt!="":
		boxcut(Rect2(775.,474.,719.,88.),a(tint,.083),9.,a(tint,.321))
		icon(area.icon if not data.has("item") else data.item,823.,517.,63.)
		para(notes.last_receipt,876.,503.,591.,18,tint,1.593)
	else:
		spaced("风  俗",787.,506.,16,1.,tint,false)
		txt(area.epithet,889.,506.,21,MUTED)
		var score:=notes.seals.size()
		if notes.visit!="":txt("闲谈  ·  不计入七地印信",1467.,506.,16,MUTED,1.)
		for j in (7 if notes.visit=="" else 0):
			diamond_line(1326.+j*23.,506.,6.,tint if j<score else DIM,1.31)
			if j<score:diamond(1326.+j*23.,506.,3.7,tint)
	for i in items.size():
		var y:=600.+i*59.
		var row:=Rect2(773.,y-25.,713.,52.)
		var chosen:=i==focus
		var color:=LIGHT if chosen else PAPER
		register(items[i][0],row)
		wash(row.position.x,row.position.y,row.size.x,row.size.y,a(tint,.25 if chosen else .04),a(INK,.05))
		if chosen:
			line(row.position.x,row.position.y,row.position.x,row.end.y,color,2.6)
			diamond(808.,y,5.3,color)
		diamond_line(808.,y,9.,color if chosen else DIM)
		txt(items[i][1],849.,y,22,color)
		if chosen:
			keycap(pad_key("A","E"),1435.,y,17,LIGHT,pad)
	txt("P"+str(app.seat+1)+"    /    "+area.place,104.,815.,20,WHITE,-1.,true)
	_bottom_link("bye",pad_key("B","Esc"),"离开交谈",105.,860.)
func _almanac():
	var notes:Story=app.sim.story
	var key:String=Story.ORDER[focus]
	var r:Dictionary=Story.AREAS[key]
	var c:=Color(r.tint)
	_heading("七地风土志","云海历四一二年       人物  %02d / 14      印信  %d / 7" % [notes.met.size(),notes.seals.size()])
	var stamp_btn:=Rect2(496.,62.,184.,59.)
	var can_open:=not notes.seals.is_empty()
	var edge:=GOLD if can_open else DIM
	var hover_box:=hot=="impress"
	boxcut(stamp_btn,a(edge,.225 if hover_box else .074),7.,a(edge,.87 if hover_box else .375))
	bind_label(pad_key("RS","R"),"七地印匣",514.,92.,18,pad,LIGHT if hover_box else (PAPER if can_open else MUTED))
	register("impress",stamp_btn)
	var box:=Rect2(467.,172.,1049.,629.)
	boxcut(box,Color(.038,.112,.139,.957),13.,a(GOLD,.54))
	wash(474.,180.,1035.,178.,a(c,.103),a(INK,.039))
	for j in Story.ORDER.size():
		var k:String=Story.ORDER[j]
		var row:Dictionary=Story.AREAS[k]
		var y:=215.+j*81.
		var active:=focus==j
		var area_tint:=Color(row.tint)
		var pos:=Rect2(86.,y-35.,354.,74.)
		var own:=notes.seals.has(k)
		_row(pos,j,items[j][0])
		txt("%02d" % (j+1),108.,y,16,area_tint)
		txt(row.title,152.,y-11.,24,PAPER if not active else LIGHT)
		txt(row.place,152.,y+16.,16,MUTED)
		icon(row.icon,362.,y,51.,1. if own or active else .71)
		if own:glyph("check",405.,y,10.,MINT)
		elif notes.regions.has(k):diamond(405.,y,4.6,area_tint)
	if notes.ending!="":
		txt("终章  ·  "+Story.EPILOGUES[notes.ending].title,106.,773.,19,LIGHT)
	else:txt("收齐印信，向黎昼交回七封信。",108.,773.,17,PAPER)
	_bottom_link("mail",pad_key("View","Tab"),"返回风土志" if page==1 else "展读来信",755.,852.)
	bind_label(pad_key("↑","↑ ↓"),"切换来信" if page==1 else "切换地区",1068.,852.,18,pad,PAPER)
	var destination:=notes.waypoint(app.sim,key)
	var action:="追踪委托"
	if notes.seals.has(key) and Story.CAST.has(destination):action="追踪"+Story.CAST[destination].name
	if notes.marked(destination,key):action="取消追踪"
	_bottom_link("track_region",pad_key("A","回车"),action,1331.,852.)
	if page==1:
		_bottom_link("previous_mail",pad_key("LB","Q"),"上一封",294.,852.)
		_bottom_link("next_mail",pad_key("RB","E"),"下一封",510.,852.)
		_mailbag(key,r,notes)
		return
	spaced(r.place,507.,224.,39,4.,PAPER,false)
	txt(r.title+"    /    "+r.epithet,1477.,225.,21,c,1.)
	para(r.past,509.,285.,968.,20,PAPER,1.493)
	line(508.,354.,1477.,354.,a(c,.312))
	txt("风俗",508.,388.,18,c)
	para(r.custom,586.,388.,884.,19,MUTED)
	for j in 2:
		var id:String=r.folk[j]
		var actor:Dictionary=Story.CAST[id]
		var x:=509.+j*499.
		var hot_key:="pin/"+id
		var hot_rect:=Rect2(x,451.,468.,127.)
		register(hot_key,hot_rect)
		var known:=notes.met.has(id)
		var show:=notes.tracked==id or hot==hot_key
		boxcut(hot_rect,a(c,.198 if show else .069),6.,a(c,.88 if show else .216))
		icon("face_"+id,x+64.,514.,124.,1. if known else .759,false)
		txt(actor.name,x+142.,477.,21,WHITE)
		txt(actor.job,x+234.,477.,16,c)
		para(actor.bio,x+142.,509.,309.,16,MUTED,1.47)
		if known:diamond(x+447.,471.,4.1,tint_or(id))
		if show:txt("追踪",x+451.,558.,15,LIGHT,1.)
	line(509.,602.,1476.,602.,a(c,.276))
	var learned:=notes.seals.has(key)
	disk(569.,686.,45.,a(BLACK,.65))
	circle(569.,686.,44.,a(c,.65))
	icon(r.icon,569.,686.,73.)
	txt(r.gift,643.,637.,26,c)
	txt("已习得" if learned else "待习得",745.,638.,16,MINT if learned else MUTED)
	para(r.effect,642.,680.,830.,19,WHITE,1.438)
	var task:String=r.clue if learned else r.task
	if not learned and notes.done(app.sim,key):task="可以去找"+Story.CAST[r.folk[0]].name+"收回信了。接过印信，学会「"+r.gift+"」。"
	if key in ["keep","spire"] and not learned and not notes.done(app.sim,key):
		if app.sim.land.unlocked<2:task="先取沉翠沼和霜烬台的风印，解除断风桥封印。再"+r.task
		elif key=="spire" and not app.sim.land.elite_done:task="先击败霜誓骑士，打开圣所大门。再"+r.task
	if key=="spire" and notes.can_choose():task="七枚印信已齐。去圣所南门东侧找黎昼，决定浮陆的去向。"
	wash(513.,736.,961.,44.,a(c,.08),a(c,.021))
	var following:=notes.route==key
	txt(task,531.,758.,18,c,-1.,false,804. if following else 919.)
	if following:
		diamond_line(1357.,758.,6.,LIGHT,1.72)
		txt("追踪中",1378.,758.,17,LIGHT)
	for j in 2:
		var who:String=r.folk[j]
		var mark:="取消追踪" if notes.marked(who) else "追踪"+str(Story.CAST[who].name)
		_bottom_link("mark/"+who,"X" if j==0 else "Y",mark,294.+216.*j,852.)
func _mailbag(key:String,r:Dictionary,notes:Story):
	var slip:Array=Story.LETTERS[key]
	var dye:=Color(r.tint)
	var stamped:=notes.seals.has(key)
	var ink:=Color("3f382e")
	var rust:=Color("814124")
	var sheet:=Rect2(497.,195.,988.,517.)
	boxcut(sheet,Color("faedca"),12.,Color("dde3bc"),1.34)
	wash(509.,209.,963.,486.,Color(1.,.958,.893,.403),Color(.874,.74,.44,.303))
	frame(516.,213.,950.,479.,Color(.647,.497,.316,.43),1.3)
	for x in [517.,1465.]:
		for y in [214.,691.]:diamond(x,y,5.42,SAND)
	spaced(slip[0],568.,281.,36,6.,ink,false)
	txt(slip[1],1404.,288.,18,rust,1.)
	line(569.,337.,1403.,337.,a(rust,.48))
	var yy:=para(slip[2],572.,387.,826.,23,ink,1.73)
	para(slip[3],572.,yy+25.,826.,23,ink,1.73)
	txt(slip[4],1400.,644.,22,rust,1.)
	if stamped:
		disk(620.,625.,44.,Color("9c2d23"))
		circle(620.,625.,37.,Color("e8ab57"),2.3)
		crest(620.,624.,43.,Color("ffd788"),Color("f7b465"))
		txt(r.title+"  ·  已回信",686.,638.,18,rust)
	else:txt("尚待 "+Story.CAST[r.folk[0]].name+" 落印",573.,641.,18,rust)
	txt(slip[5] if stamped else r.task,519.,756.,18,dye,-1.,false,965.)
func tint_or(id:String)->Color:
	return MINT if app.sim.story.has_reward(id) else GOLD
func _letter():
	var notes:Story=app.sim.story
	_halo(800.,401.,376.,GOLD)
	boxcut(Rect2(267.,96.,1066.,701.),Color(.037,.103,.131,.966),16.,a(GOLD,.814))
	crest(800.,179.,57.,GOLD,MINT)
	spaced("致云下的归汀",800.,257.,23,8.,LIGHT)
	edge_line(459.,305.,682.,GOLD)
	if mode=="letter":
		txt("七地回信已齐。你要如何回答归汀？",800.,359.,33,PAPER,0.)
		for j in 2:
			var key:String=items[j][0]
			var e:Dictionary=Story.EPILOGUES[key]
			var y:=471.+j*99.
			_row(Rect2(368.,y-43.,866.,88.),j,key)
			txt(e.title,418.,y,25,LIGHT if focus==j else PAPER)
			txt(e.desc,612.,y,19,MUTED)
		_row(Rect2(663.,669.,274.,58.),2,"back")
		txt("再想一想",800.,699.,21,LIGHT if focus==2 else PAPER,0.)
		txt("选择会写入当前存档，之后仍可自由探索。",800.,763.,17,MUTED,0.)
	else:
		if not Story.EPILOGUES.has(notes.ending):return
		var e:Dictionary=Story.EPILOGUES[notes.ending]
		spaced(e.title,800.,379.,49,7.,PAPER)
		para(e.text,425.,472.,754.,24,PAPER,1.765)
		txt(e.answer,800.,630.,20,LIGHT,0.)
		for j in 2:
			var cx:=633.+334.*j
			_row(Rect2(cx-153.,690.,306.,64.),j,items[j][0])
			var tone:=LIGHT if focus==j else PAPER
			glyph(items[j][2],cx-83.,722.,12.9,tone)
			txt(items[j][1],cx+15.,722.,23,tone,0.)
