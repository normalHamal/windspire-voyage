## Single, snapped, 2 m stalls. Dimensions describe the low, solid cabinet.
## Masts, wheels and pennants never increase the approach distance.
extends RefCounted
const Visitors=preload("res://core/visitors.gd")
const ORDER:=[
	"fair_mail","fair_oath","fair_mint","fair_forge",
	"fair_bell","fair_guard","fair_star","fair_goods"
]
const REGION:={
	"fair_mail":"haven","fair_oath":"court","fair_mint":"fen","fair_forge":"kiln",
	"fair_bell":"bell","fair_guard":"keep","fair_star":"spire","fair_goods":""
}
const BODY:={
	"fair_mail":Vector3(1.733,2.54,1.255),
	"fair_oath":Vector3(1.721,2.23,1.259),
	"fair_mint":Vector3(1.704,2.49,1.243),
	"fair_forge":Vector3(1.726,2.79,1.546),
	"fair_bell":Vector3(1.712,2.59,1.181),
	"fair_guard":Vector3(1.675,2.47,1.241),
	"fair_star":Vector3(1.605,2.48,1.237),
	"fair_goods":Vector3(1.726,1.91,1.461)
}
const UNSUITABLE:=["spike","poison","lava","bridge","void"]

static func sound(part:Dictionary)->bool:
	if part.get("type")!="object" or part.get("k") not in ORDER:return false
	if not part.get("id") is String or not part.id.begins_with("b:"):return false
	var serial:String=part.id.trim_prefix("b:")
	if not serial.is_valid_int() or int(serial)<=0:return false
	if not Visitors.number(part.get("rot")) or part.rot<0 or part.rot>3 or int(part.rot)!=part.rot:return false
	for field in ["x","z"]:
		if not Visitors.number(part.get(field)):return false
		if fmod(float(part[field]),2.)!=0.:return false
	return true

# Strip only these objects BEFORE exporting guests. A six-tab reader sees the
# same ordered floor, prop and visitor list. Unknown optional tables are ignored.
static func archived(data:Dictionary)->Dictionary:
	if not data.has("plan"):return data
	var keep:=[]
	var market:=[]
	var source:Array=data.plan.parts
	for i in source.size():
		if source[i].k in BODY:market.append([i,source[i]])
		else:keep.append(source[i])
	if market.is_empty():return data
	var blueprint:Dictionary=data.plan.duplicate()
	blueprint.parts=keep
	blueprint.stalls=market
	var copy:=data.duplicate()
	copy.plan=blueprint
	return copy

# Expand AFTER guests so the original order and IDs survive a round trip.
# A guest, prop or unsafe floor painted in an older editor gets priority.
static func expand(data:Dictionary)->bool:
	if not data.get("plan") is Dictionary or not data.plan.has("stalls"):return true
	var p:Dictionary=data.plan
	if not p.get("parts") is Array or not p.stalls is Array or p.stalls.size()>900:return false
	var busy:={}
	var ids:={}
	for d in p.parts:
		if not d is Dictionary or not d.get("id") is String:return false
		if not Visitors.number(d.get("x")) or not Visitors.number(d.get("z")):return false
		if d.get("type")!="floor" or d.get("k") in UNSUITABLE:
			busy[Vector2(d.x,d.z)]=true
		ids[d.id]=true
	var previous:=-1
	var seen:={}
	var spots:={}
	var omitted:=0
	for row in p.stalls:
		if not row is Array or row.size()!=2 or not row[1] is Dictionary:return false
		if not Visitors.number(row[0]) or row[0]<=previous or row[0]>1000000 or int(row[0])!=row[0]:return false
		var d:Dictionary=row[1]
		if not sound(d):return false
		var pos:=Vector2(d.x,d.z)
		if seen.has(d.id) or spots.has(pos):return false
		previous=int(row[0])
		seen[d.id]=true
		spots[pos]=true
		if busy.has(pos) or ids.has(d.id) or p.parts.size()>=900:
			omitted+=1
			continue
		p.parts.insert(clampi(previous-omitted,0,p.parts.size()),d)
	p.erase("stalls")
	return true

