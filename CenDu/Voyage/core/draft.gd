## Building takes place on a 2 metre grid. A floor and a prop may share one cell.
## Transactions record stable object IDs, so undoing a deletion cannot refill a chest.
extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const Story=preload("res://core/chronicle.gd")
const B=preload("res://core/book.gd")
const MAX_PIECES=900
const MAX_ENEMIES=48
const MAX_HISTORY=72
var plan:Dictionary
var base:Atlas
var halls:Array=[]
var guild:=0
var cursor:=Vector2.ZERO
var focus:=Vector2.ZERO
var size:=30.
var page:=0
var tool:=0
var angle:=0
var loot:=0
var lift:=0
var radius:=0
var history:Array=[]
var future:Array=[]
var cells:Dictionary={}
var message:=""
var life:=0.
var changed:=false
var controls:=false
var transaction:Array=[]
var holding:=false
var last:=Vector2.INF
var revision:=0
var enemies:=0
var guests:={}
var scene_slot:=-1
var preview:=true
var paint_height:=0.
var rotation:=0.
var hints:=true
var erase_only:=false

func _init(p:Dictionary,point:Vector2):
	plan=p.duplicate(true)
	base=Atlas.new(Atlas.blank(plan.mode=="island"))
	Story.new().populate(base,{})
	cursor=Atlas.snap(point)
	focus=cursor
	index()
static func layer_for(d:Dictionary)->String:return "floor" if d.type=="floor" else "object"
func index():
	cells.clear()
	guests.clear()
	halls.clear()
	enemies=0
	for d in plan.parts:
		var cell:=Atlas.cell(Vector2(d.x,d.z))
		if not cells.has(cell):cells[cell]={}
		cells[cell][layer_for(d)]=d
		if d.type=="guest":guests[d.k]=d
		if d.k==B.Hall.KEY:halls.append(d)
		if B.FOES.has(d.k):enemies+=1
func say(s:String):
	message=s
	life=2.36
func tab()->Array:return B.TOOLS[page][1]
func key()->String:return tab()[tool]
func is_guest()->bool:return page==5
func is_stall()->bool:return page==6
func is_hall()->bool:return key()==B.Hall.KEY
func trim()->String:return B.Hall.DISTRICTS[guild]
func board_y(p:Vector2)->float:return y_at(p)+B.Hall.deck_height(halls,p)
func label()->String:
	if is_hall():return B.Hall.NAME+"  ·  "+Story.AREAS[trim()].title
	if is_guest():return Story.CAST[key()].name+"  ·  "+Story.CAST[key()].job
	if is_stall():
		var area:String=B.Market.REGION[key()]
		return B.label(key())+"  ·  "+("七地通用" if area.is_empty() else Story.AREAS[area].place)
	return B.label(key())
func category(step:int):
	page=posmod(page+step,B.TOOLS.size())
	tool=0
func pick(step:int):tool=posmod(tool+step,tab().size())
func turn():angle=(angle+1)%4
func extra(step:int):
	if is_hall():guild=posmod(guild+step,B.Hall.DISTRICTS.size())
	elif key()=="chest":loot=posmod(loot+step,B.LOOT.size())
	elif page==0:lift=clampi(lift+step,0,8)
	else:turn()
func brush_size():
	if is_hall():extra(1)
	elif page==0:radius=(radius+1)%3
func set_cursor(point:Vector2):
	cursor=Atlas.snap(Vector2(clampf(point.x,-58.,88.),clampf(point.y,-94.,50.)))
func pan(delta:Vector2):
	focus.x=clampf(focus.x+delta.x,-58.,88.)
	focus.y=clampf(focus.y+delta.y,-94.,50.)
func snap_focus():
	focus=cursor
func zoom(amt:float):size=clampf(size+amt,12.,86.)
func recalibrate(p:Vector2)->float:
	var h:=base.base_height(p)
	if h<=Atlas.VOID:
		if plan.mode=="island":h=0.
		else:
			var best:=INF
			for s in base.islands:
				var d:float=p.distance_to(s.p)
				if d<best:
					h=s.h
					best=d
	return h+lift*.375
func y_at(p:Vector2)->float:
	var q:Dictionary=cells.get(Atlas.cell(p),{})
	if q.has("floor"):return q.floor.h
	return base.base_height(p)
func surface(p:Vector2)->String:
	var q:Dictionary=cells.get(Atlas.cell(p),{})
	if q.has("floor"):return q.floor.k
	return base.material(p)
func info(p:Vector2)->String:
	var q:Dictionary=cells.get(Atlas.cell(p),{})
	if q.has("object"):
		if q.object.type=="guest":return Story.CAST[q.object.k].name+" · 访客"
		return B.label(q.object.k)
	if B.Hall.deck_height(halls,p)>.0:return "交印厅  ·  木板"
	return B.label(surface(p))
# Two-metre curtain walls key into the sides of the wider tower bases.
# Their axes may not cover a doorway, another wall or an occupied cell.
const CURTAINS=["rampart","fanlight","standard"]
const TOWERS=["turret","belfry","bastion","needle"]
func joint(one:String,two:String)->bool:
	return (one in CURTAINS and two in TOWERS) or (two in CURTAINS and one in TOWERS)
# The footprint follows the cabinet itself. A low awning or a wheel above it
# does not stop people standing in the neighbouring cells for conversation.
func _market_clearance(p:Vector2,h:float,k:String)->String:
	if surface(p) in B.Market.UNSUITABLE:return "请先铺设安全地表"
	var rect:Dictionary=Atlas.masonry(k,p,angle*PI*.5)[0]
	var half:Vector2=rect.half
	for u in [-1.,0.,1.]:
		for v in [-1.,0.,1.]:
			var test:=p+Vector2(u,v)*half
			if absf(y_at(test)-h)>.085:return "请先铺设平整地表"
			if base.blocked(test,h,.08):return "请为固定建筑留出位置"
	if not base.lift.is_empty() and Atlas.in_rect(p,base.lift,-maxf(half.x,half.y)):return "请避开升降笼"
	for actor in base.enemies+base.townsfolk+base.fixtures+base.machines+base.markers+base.boxes+base.hazards:
		if Atlas.in_rect(B.flat(actor.pos),rect,-.724):return "请为当地物件和居民留出位置"
	return ""
# A legacy free-standing arch extends into both neighbouring cells. Only
# check those side pillars for the new class so old placements stay valid.
func _under_arch(p:Vector2,center:Vector2,yaw:float)->bool:
	var axis:=Vector2(cos(yaw),-sin(yaw))*3.25*B.scale_of("arch")
	return p.distance_squared_to(center+axis)<1.9 or p.distance_squared_to(center-axis)<1.9
func _foundation(p:Vector2,h:float)->String:
	# Two-metre brush tiles. Sample every deck cell including the partial
	# edge tiles. The extra full-size stone skirt must not float over void.
	for i in range(-2,3):
		for j in range(-2,3):
			var test:=p+Vector2(i,j)*Atlas.GRID
			if not Atlas.BOUNDS.has_point(test):return "屋檐超出造境边界"
			if absf(y_at(test)-h)>.028:return "先铺设五格见方的平地"
			if surface(test) not in B.Hall.SAFE:return "交印厅下方需要稳固地面"
	if base.blocked(p,h,3.92):return "请避开固定建筑"
	if not base.lift.is_empty() and Atlas.in_rect(p,base.lift,-3.94):return "请避开升降笼"
	var site:={"p":p,"half":Vector2.ONE*4.2,"r":.0}
	if Atlas.in_rect(B.flat(base.spawn),site):return "请为出生点留出位置"
	for d in base.enemies+base.townsfolk+base.fixtures+base.machines+base.markers+base.boxes+base.hazards:
		var margin:=4.23 if d.get("k","") in ["axe","hammer"] else .42
		if Atlas.in_rect(B.flat(d.pos),site,-margin):return "请避开机关、居民和当地设施"
	for d in plan.parts:
		if d.type=="floor":continue
		var point:=Vector2(d.x,d.z)
		if d.k==B.Hall.KEY and point==p:continue
		var block:=B.Hall.restricts(p,angle,point,d.k,d.type=="guest")
		if not block.is_empty():return block
	return ""
func allowed(p:Vector2)->String:
	if not Atlas.BOUNDS.has_point(p):return "已到达造境边界"
	var k:=key()
	var layers:Dictionary=cells.get(Atlas.cell(p),{})
	var h:=y_at(p)
	if page!=0 and h<=Atlas.VOID:return "云海上要先铺设地表"
	var current:Dictionary=layers.get("object",{})
	if page==0 and B.Hall.covers(halls,p):return "移走交印厅后再更换地面"
	if is_hall():
		if not current.is_empty() and current.k!=k:return "厅心需要放置交印案"
		var trouble:=_foundation(p,h)
		if not trouble.is_empty():return trouble
	elif page!=0:
		for hall in halls:
			var reason:=B.Hall.restricts(B.Hall.centre(hall),int(hall.rot),p,k,is_guest())
			if not reason.is_empty():return reason
	var visiting:bool=current.get("type","")=="guest"
	if visiting and page==0 and k in ["spike","lava","poison"]:return "访客需要安全地表"
	if visiting and page!=0 and current.k!=k:return "请先移走这名访客"
	var shop:bool=current.get("k","") in B.Market.BODY
	if shop and page==0 and k in B.Market.UNSUITABLE:return "街市需要安全地表"
	if shop and page!=0 and current.k!=k:return "请先移走这座摊位"
	if is_stall():
		if not current.is_empty() and not shop:return "这里已有物件"
		var reason:=_market_clearance(p,h,k)
		if not reason.is_empty():return reason
	if is_guest():
		if surface(p) in ["spike","lava","poison","void"]:return "访客需要安全地表"
		if not current.is_empty() and not visiting:return "这里已有物件"
		for e in base.markers+base.boxes+base.fixtures:
			if p.distance_to(B.flat(e.pos))<1.31:return "为当地物件留出位置"
	if plan.parts.size()>=MAX_PIECES and not layers.has("floor" if page==0 else "object") and not guests.has(k):
		return "场景已达到 %d 件" % MAX_PIECES
	if B.FOES.has(k) and enemies>=MAX_ENEMIES:return "每幅蓝图最多布置 %d 名敌人" % MAX_ENEMIES
	if (B.FOES.has(k) or k in ["spawn","camp","chest"]) and surface(p) in ["spike","lava","void"]:return "请选没有钉刺或熔岩的落脚点"
	if k=="spawn" and surface(p)=="poison":return "出生点需要安全地表"
	if layers.has("object") and layers.object.k=="spawn" and page==0 and k in ["spike","lava","poison"]:return "出生点需要安全地表"
	if page!=0 and base.blocked(p,h,.358):return "这里已有固定建筑"
	if p.distance_to(B.flat(base.spawn))<1.49 and (page!=0 and k!="spawn" or k in ["spike","poison","lava"]):return "为出生点留出位置"
	if page!=0:
		for e in base.enemies:
			if p.distance_to(B.flat(e.pos))<.799:return "这里已有驻守者"
		for e in base.townsfolk:
			if p.distance_to(B.flat(e.pos))<1.14:return "为当地居民留出位置"
		var piers:=Atlas.masonry(k,p,angle*PI*.5)
		for pier in piers:
			if Atlas.in_rect(B.flat(base.spawn),pier,-.611):return "为出生点留出位置"
			if base.blocked(pier.p,h,.426):return "城墙与固定建筑重叠"
			for e in base.townsfolk+base.enemies+base.markers+base.boxes:
				if Atlas.in_rect(B.flat(e.pos),pier,-.61):return "城墙与固定物件重叠"
		# Empty spaces below arches are walkable and may hold a trap or a guard.
		for e in plan.parts:
			if e.type=="floor":continue
			var at:=Vector2(e.x,e.z)
			if p==at or p.distance_squared_to(at)>92.:continue
			if joint(k,e.k):continue
			for pier in piers:
				if Atlas.in_rect(at,pier,-.241):return "城墙与已有物件重叠"
			var other_stall:bool=e.k in B.Market.BODY
			if (is_stall() and e.k=="arch" and _under_arch(p,at,e.rot*PI*.5)) or (other_stall and k=="arch" and _under_arch(at,p,angle*PI*.5)):
				return "摊位与拱门重叠"
			if e.k not in B.KEEP and not other_stall:continue
			for other in Atlas.masonry(e.k,at,e.rot*PI*.5):
				if Atlas.in_rect(p,other,-.26):return "这里已有城墙"
				for pier in piers:
					var gap:Vector2=(other.p-pier.p).abs()-other.half-pier.half
					if gap.x<-.045 and gap.y<-.045:return "摊位与城墙重叠" if is_stall() or other_stall else "城墙相互重叠"
	return ""
func begin():
	if holding:return
	holding=true
	transaction=plan.parts.duplicate(true)
	last=Vector2.INF
func finish():
	if not holding:return
	holding=false
	last=Vector2.INF
	if transaction!=plan.parts:
		history.append(transaction)
		if history.size()>MAX_HISTORY:history.pop_front()
		future.clear()
	transaction=[]
func _discard(d:Dictionary):
	plan.parts.erase(d)
	cells[Atlas.cell(Vector2(d.x,d.z))].erase(layer_for(d))
	if d.type=="guest":guests.erase(d.k)
	if d.k==B.Hall.KEY:halls.erase(d)
	if B.FOES.has(d.k):enemies-=1
func _paint(p:Vector2,erase:bool)->bool:
	var cell:=Atlas.cell(p)
	var layers:Dictionary=cells.get(cell,{})
	if erase:
		if layers.has("object"):_discard(layers.object)
		elif layers.has("floor"):
			if B.Hall.covers(halls,p):
				if p==cursor:say("先移走交印厅，才能拆除地面")
				return false
			_discard(layers.floor)
		else:return false
		return true
	var reason:=allowed(p)
	if not reason.is_empty():
		if p==cursor:say(reason)
		return false
	var type:="floor" if page==0 else "object"
	var k:=key()
	if layers.has(type):
		var old:Dictionary=layers[type]
		if old.k==k and old.rot==angle and (type=="object" or is_equal_approx(old.h,recalibrate(p))) and (k!="chest" or old.loot==B.LOOT[loot]) and (not is_hall() or B.Hall.theme(old)==trim()):return false
		_discard(old)
	if is_guest() and guests.has(k):_discard(guests[k])
	if k=="spawn":
		for d in plan.parts:
			if d.k=="spawn":
				_discard(d)
				break
	plan.nonce=int(plan.nonce)+1
	var elem={"id":"b:"+str(plan.nonce),"k":k,"type":type,"x":p.x,"z":p.y,"rot":angle}
	if is_guest():
		elem.type="guest"
		guests[k]=elem
	if type=="floor":elem.h=recalibrate(p)
	if k=="chest":elem.loot=B.LOOT[loot]
	if k==B.Hall.KEY:
		elem.guild=trim()
		halls.append(elem)
	if B.FOES.has(k):enemies+=1
	if not cells.has(cell):cells[cell]={}
	cells[cell][type]=elem
	plan.parts.append(elem)
	return true
func paint(erase:=false)->bool:
	var single:=not holding
	if single:begin()
	if last==cursor:
		if single:finish()
		return false
	last=cursor
	var altered:=false
	var d:=radius if page==0 else 0
	for x in range(-d,d+1):
		for y in range(-d,d+1):
			altered=_paint(cursor+Vector2(x,y)*Atlas.GRID,erase) or altered
	if single:finish()
	if altered:
		changed=true
		revision+=1
	elif erase:say("这里没有可移除的自建物件")
	return altered
func undo(redo:=false)->bool:
	finish()
	var src:=future if redo else history
	var dst:=history if redo else future
	if src.is_empty():
		say("已到最后一步" if redo else "已到最初一步")
		return false
	dst.append(plan.parts)
	plan.parts=src.pop_back()
	index()
	revision+=1
	changed=true
	say("已重做" if redo else "已撤销")
	return true
func spawn_point()->Vector2:
	for d in plan.parts:
		if d.k=="spawn":return Vector2(d.x,d.z)
	return B.flat(base.spawn)
func preview_y()->float:
	if page==0:return recalibrate(cursor)
	return maxf(y_at(cursor),-3.)
func selection()->String:
	if is_hall():return "宽 7.8 米    入口向"+["东","北","西","南"][angle]+"    七地纹饰"
	if is_stall():
		var area:String=B.Market.REGION[key()]
		var hint:="通用货栈"
		if not area.is_empty():
			var pair:Array=Story.AREAS[area].folk
			hint=Story.CAST[pair[0]].name+"  /  "+Story.CAST[pair[1]].name
		return hint+"    朝向  "+["南","东","北","西"][angle]
	if is_guest():return Story.AREAS[Story.homeland(key())].title+"    朝向 "+["南","东","北","西"][angle]
	if key()=="chest":return "宝物  "+B.label(B.LOOT[loot])+"    朝向 "+["南","东","北","西"][angle]
	if page==4:
		var width:float=8. if key()=="gatehouse" else (4.5 if key()=="lancet" else (2. if key() in ["rampart","fanlight","standard"] else 3.6))
		return "宽约 %.1f 米    朝向  %s" % [width,["南","东","北","西"][angle]]
	if page==0:return "高度  +%.2f 米    笔刷  %d × %d" % [lift*.375,radius*2+1,radius*2+1]
	return "朝向  "+["南","东","北","西"][angle]

