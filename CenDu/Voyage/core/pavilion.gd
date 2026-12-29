## Seven-trade assembly hall. Its origin is at the foot of the little table,
## the doorway looks down local +X. Values are full plan dimensions in metres.
## World and save readers must not load any rendering resources.
extends RefCounted
const KEY:="atrium"
const DISTRICTS:=["haven","court","fen","kiln","bell","keep","spire"]
const NAME:="交印厅"
const RISE:=.119
const BOARDS:=3.737
const INNER:=3.310
const BEAM:=2.9
const GATE:=2.246
const SAFE:=[ "wood","stone","grass","mud","ice" ]
const MOVABLE:=[ "scout","archer","guard","crate","chest","camp","flag","spawn" ]
const GRID:=2.
const BLOCKS:=[
 [.0,.0,1.24,.404,1.093,.027],
 [-.083,.0,.093,.093,1.148,.044],
 [-3.405,.0,.49,7.30,4.393,.0],
 [3.405,-2.42,.49,2.46,4.393,.0],
 [3.405,2.42,.49,2.46,4.393,.0],
 [.0,-3.32,7.30,.66,4.393,.0],
 [.0,3.32,7.30,.66,4.393,.0],
 [-2.582,-3.263,1.58,.774,2.683,.0],
 [-2.582,3.263,1.58,.774,2.683,.0],
 [2.582,-3.263,1.58,.774,2.683,.0],
 [2.582,3.263,1.58,.774,2.683,.0],
 [-1.842,-2.684,.452,.452,2.26,.226],
 [-1.842,2.684,.452,.452,2.26,.226],
 [1.842,-2.684,.452,.452,2.26,.226],
 [1.842,2.684,.452,.452,2.26,.226]
]
static func theme(d:Dictionary)->String:
 return String(d.get("guild",DISTRICTS[0]))
static func axis(yaw:float)->Vector2:
 return Vector2(cos(yaw),-sin(yaw)).round()
static func masonry(p:Vector2,yaw:float)->Array:
 var forward:=axis(yaw)
 var right:=forward.orthogonal()
 var blocks:=[]
 for dims in BLOCKS:
  var half:=.5*Vector2(dims[2],dims[3])
  if forward.x==0.:half=Vector2(half.y,half.x)
  blocks.append({"p":p+forward*dims[0]+right*dims[1],"half":half,"top":dims[4],"r":dims[5]})
 return blocks
static func centre(d:Dictionary)->Vector2:
 return Vector2(d.x,d.z)
static func inside(p:Vector2,h:Vector2)->bool:
 var u:=(p-h).abs()
 return maxf(u.x,u.y)<=BOARDS
static func deck_height(items:Array,p:Vector2)->float:
 for hall in items:
  if inside(p,centre(hall)):return RISE
 return 0.
static func restricts(h:Vector2,rot:int,p:Vector2,kind:String,guest:bool)->String:
 var delta:=(p-h).abs()
 if kind==KEY and delta.x<7.78 and delta.y<7.78:return "两座交印厅的屋檐会相碰"
 var u:=maxf(delta.x,delta.y)
 if kind in ["axe","hammer"] and u<=8.:return "请避开交印厅的摆锤范围"
 if kind in ["arch","turret","needle","bastion","belfry","gatehouse","lancet"] and u<=6.:return "请给屋檐留出空隙"
 if u>4.01:return ""
 if u<.011:return "交印案占据厅心"
 var door:=axis(rot*PI*.5)
 var in_door:=absf(door.orthogonal().dot(p-h))<1.16 and door.dot(p-h)>0.
 if in_door:return "请留出交印厅的入口"
 if u>2.01:return "这里是交印厅的外墙"
 if kind not in MOVABLE and not guest:return "请为厅堂留出通道"
 return ""
static func covers(halls:Array,pt:Vector2)->bool:
 for d in halls:
  var delta:Vector2=(pt-centre(d)).abs()
  if maxf(delta.x,delta.y)<=4.:return true
 return false

# Store architecture in a side table after old props are ordered. A reader
# without this class can still walk the map and use the remaining pieces.
static func archived(data:Dictionary)->Dictionary:
 if not data.has("plan"):return data
 var plan:Dictionary=data.plan
 var remainder:=[]
 var extra:=[]
 for i in plan.parts.size():
  var d:Dictionary=plan.parts[i]
  if d.k==KEY:extra.append([i,d])
  else:remainder.append(d)
 if extra.is_empty():return data
 var copy:=data.duplicate()
 copy.plan=plan.duplicate()
 copy.plan.parts=remainder
 copy.plan.halls=extra
 return copy

static func number(v)->bool:
 return (v is float or v is int) and is_finite(float(v))
static func valid(d:Dictionary)->bool:
 if d.get("k")!=KEY or d.get("type")!="object" or d.get("guild") not in DISTRICTS:return false
 if not d.get("id") is String or not d.id.begins_with("b:"):return false
 var n:String=d.id.trim_prefix("b:")
 if not n.is_valid_int() or int(n)<=0:return false
 var j=d.get("rot")
 if not number(j) or j<0 or j>3 or j!=int(j):return false
 for attr in ["x","z"]:
  if not number(d.get(attr)) or fmod(float(d[attr]),GRID)!=.0:return false
 return true
static func expand(data:Dictionary)->bool:
 if not data.get("plan") is Dictionary or not data.plan.has("halls"):return true
 var p:Dictionary=data.plan
 if not p.get("parts") is Array or not p.halls is Array or p.halls.size()>900:return false
 var ids:={}
 var known:={}
 var seen:={}
 var former:=-1
 var lost:=0
 for item in p.parts:
  if not item is Dictionary or not item.get("id") is String:return false
  if not number(item.get("x")) or not number(item.get("z")):return false
  ids[item.id]=true
 for row in p.halls:
  if not row is Array or row.size()!=2 or not row[1] is Dictionary:return false
  if not number(row[0]) or row[0]<=former or row[0]>1000000 or row[0]!=int(row[0]):return false
  former=int(row[0])
  var hall:Dictionary=row[1]
  if not valid(hall):return false
  var at:=centre(hall)
  if seen.has(hall.id) or known.has(at):return false
  known[at]=true
  seen[hall.id]=true
  var busy:bool=ids.has(hall.id) or p.parts.size()>=900
  for other in p.parts:
   if busy:break
   var spot:=centre(other)
   if other.get("type")=="floor":
    var delta:Vector2=(spot-at).abs()
    if maxf(delta.x,delta.y)<=4. and other.get("k") not in SAFE:busy=true
   else:
    busy=not restricts(at,int(hall.rot),spot,String(other.get("k","")),other.get("type")=="guest").is_empty()
  if busy:
   lost+=1
   continue
  p.parts.insert(clampi(former-lost,0,p.parts.size()),hall)
 p.erase("halls")
 return true
