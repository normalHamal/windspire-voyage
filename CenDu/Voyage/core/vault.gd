## Each slot is replaced atomically. A backup is kept until the next clean write.
extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const B=preload("res://core/book.gd")
const COUNT=5
const PLANS=5
const VERSION=2
const DEFAULTS={"music":.63,"effects":.79,"sensitivity":1.,"inverse":false,"shake":.68,
	"fov":56.,"distance":1.,"shoulder":0,"hair":0,"quality":1,"fullscreen":false,"split":0,"bob":true,"hints":true,
	"pad":1.,"deadzone":.182,"vibration":true,"hud":true}
var home:="user://"
var issue:=""
func _init(folder:String="user://"):
	home=folder
	if not home.ends_with("/"):home+="/"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(home))
func path(kind:String,slot:int)->String:
	return home+"wind_"+kind+"_"+str(slot+1)+".json"
func _valid(data:Dictionary,kind:String)->bool:
	if kind=="settings":return true
	if not (data.get("plan") is Dictionary):return false
	var plan:Dictionary=data.plan
	if plan.get("mode","") not in ["island","story"] or not (plan.get("parts") is Array) or not plan.has("nonce"):return false
	var guests:={}
	for d in plan.parts:
		if not d is Dictionary:return false
		for k in ["k","id","type","x","z","rot"]:
			if not d.has(k):return false
		if not B.Visitors.number(d.x) or not B.Visitors.number(d.z):return false
		if not Atlas.BOUNDS.has_point(Vector2(d.x,d.z)):return false
		if d.type=="floor" and not d.has("h"):return false
		if d.k in B.Market.BODY and not B.Market.sound(d):return false
		if d.k==B.Hall.KEY and not B.Hall.valid(d):return false
		if d.type=="guest":
			if d.k not in B.Visitors.ORDER or guests.has(d.k):return false
			if not d.id is String or not d.id.begins_with("b:") or guests.has(d.id):return false
			if not d.id.trim_prefix("b:").is_valid_int():return false
			if not B.Visitors.number(d.rot) or d.rot<0 or d.rot>3 or int(d.rot)!=d.rot:return false
			guests[d.k]=true
			guests[d.id]=true
			continue
		if not B.FLOORS.has(d.k) and not B.FOES.has(d.k) and not B.PROPS.has(d.k):return false
	if kind=="scene":return true
	for k in ["heroes","time","clock","foes","opened","fallen","lamps","stash","victory","area","players","when"]:
		if not data.has(k):return false
	if not data.heroes is Array or data.heroes.is_empty() or data.heroes.size()>4:return false
	for p in data.heroes:
		if not (p is Dictionary):return false
		for k in ["pos","hp","mp","max","slots","weapon","quick","bag","stats","checkpoint","tags","yaw","pitch","poisoned","toxins","death","safe","shield_time","skill_time"]:
			if not p.has(k):return false
		if not p.pos is Array or p.pos.size()!=3 or p.weapon not in B.WEAPONS:return false
	return true
func _read(name:String,kind:String):
	if not FileAccess.file_exists(name):return null
	var f=FileAccess.open(name,FileAccess.READ)
	if f==null or f.get_length()>12000000:return null
	var parser:=JSON.new()
	var err:=parser.parse(f.get_as_text())
	f.close()
	if err!=OK:return null
	var record=parser.data
	if not record is Dictionary:return null
	if record.get("edition",0)!=VERSION or not (record.get("payload") is String):return null
	if record.payload.sha256_text()!=record.get("checksum",""):return null
	if parser.parse(record.payload)!=OK:return null
	var data=parser.data
	if not data is Dictionary or not B.Visitors.expand(data) or not B.Market.expand(data) or not B.Hall.expand(data) or not _valid(data,kind):return null
	return data
func read(kind:String,slot:int)->Dictionary:
	issue=""
	var name:=path(kind,slot)
	var data=_read(name,kind)
	if data!=null:return data
	data=_read(name+".bak",kind)
	if data!=null:
		issue="主文件损坏，已恢复备用记录"
		return data
	if FileAccess.file_exists(name):issue="记录损坏或版本不符"
	return {}
func write(kind:String,slot:int,data:Dictionary)->bool:
	issue=""
	if not _valid(data,kind):
		issue="记录中有无效数据"
		return false
	var name:=path(kind,slot)
	var payload:=JSON.stringify(B.Visitors.archived(B.Market.archived(B.Hall.archived(data))),"",true,true)
	var envelope={"edition":VERSION,"checksum":payload.sha256_text(),"payload":payload}
	var f:=FileAccess.open(name+".tmp",FileAccess.WRITE)
	if not f:
		issue="无法写入本地存档"
		return false
	f.store_string(JSON.stringify(envelope))
	f.flush()
	f.close()
	if _read(name+".tmp",kind)==null:
		issue="写入校验失败，原记录已保留"
		return false
	var p:=ProjectSettings.globalize_path(name)
	var backup:=p+".bak"
	if _read(name,kind)!=null:
		if FileAccess.file_exists(backup):DirAccess.remove_absolute(backup)
		if DirAccess.rename_absolute(p,backup)!=OK:
			issue="无法备份原记录"
			return false
	elif FileAccess.file_exists(p):DirAccess.remove_absolute(p)
	if DirAccess.rename_absolute(p+".tmp",p)!=OK:
		if FileAccess.file_exists(backup):DirAccess.copy_absolute(backup,p)
		issue="保存失败，原记录已保留"
		return false
	return true
func settings()->Dictionary:
	var d:=DEFAULTS.duplicate()
	var saved:=read("settings",0)
	for k in d:
		if not saved.has(k):continue
		if typeof(d[k])==TYPE_BOOL:d[k]=bool(saved[k])
		elif typeof(d[k])==TYPE_INT:d[k]=int(saved[k])
		else:d[k]=float(saved[k])
	d.hair=clampi(d.hair,0,1)
	return d
func info(kind:String)->Array:
	var items:=[]
	for i in (PLANS if kind=="scene" else COUNT):
		var d:=read(kind,i)
		if d.is_empty():
			items.append({"empty":true,"issue":issue})
		else:
			var n:=0
			var guests:=0
			for part in d.plan.parts:
				if B.FOES.has(part.k):n+=1
				elif part.get("type","")=="guest":guests+=1
			var hero:Dictionary=d.heroes[0] if kind=="slot" else {}
			var story:Dictionary=d.get("chronicle",{}) if kind=="slot" else {}
			items.append({"empty":false,"weapon":hero.get("weapon","sword"),"abilities":story.get("seals",{}).size(),"ending":story.get("ending",""),"area":d.get("area",""),"studio":d.plan.mode=="island",
				"time":d.get("time",0.),"count":d.plan.parts.size(),"foes":n,"guests":guests,"players":d.get("players",1),
				"when":d.get("when",0.),"seals":d.get("stash",{}).get("sigil",0),"issue":issue,
				"victory":d.get("victory",false),"chests":d.get("opened",{}).size()})
	return items
func latest()->int:
	var slot:=-1
	var stamp:=0.
	var slots:=info("slot")
	for i in slots.size():
		if slots[i].get("when",0.)>stamp:
			slot=i
			stamp=slots[i].when
	return slot
static func date(timestamp:float)->String:
	var utc:=int(timestamp)+int(Time.get_time_zone_from_system().bias)*60
	var d:=Time.get_datetime_dict_from_unix_time(utc)
	return "%04d.%02d.%02d   %02d:%02d" % [d.year,d.month,d.day,d.hour,d.minute]

