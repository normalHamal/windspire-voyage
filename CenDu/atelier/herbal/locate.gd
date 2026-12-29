extends SceneTree
const Atlas=preload("res://core/atlas.gd")
const Story=preload("res://core/chronicle.gd")
const Beds=preload("res://herbal/beds.gd")
const Catalog=preload("res://herbal/register.gd")
const SOIL={"haven":["grass"],"court":["grass"],"fen":["grass","mud"],"kiln":["stone"],"bell":["stone"],"keep":["stone"],"spire":["stone"]}
var land=Atlas.new({})
var all=[]
var errors=0
var checks=0
var lines=[]
func check(ok:bool,who:String,p:Vector2,why:String):
 checks+=1
 if not ok:
  errors+=1
  print("REVIEW ",who," ",p," ",why)
func locate(key:String,who:String,row:Vector4):
 var p=Vector2(row.x,row.y)
 var h=land.base_height(p)
 var soil=land.material(p)
 var foot:float=Catalog.BOUNDS["herb_"+key].x*row.w+.054
 var permitted=[key] if key!="bell" else ["bell","choir"]
 check(land.region(p) in permitted,who,p,"region "+land.region(p))
 check(soil in SOIL[key],who,p,"surface "+soil)
 if land.blocked(p,h,foot*.997):
  for wall in land.walls:
   if h+1.73>wall.base and h+.03<wall.top and Atlas.in_rect(p,wall,-foot*.997):
    print("WALL ",who," ",wall.k," at ",wall.p," half ",wall.half)
 check(not land.blocked(p,h,foot*.997),who,p,"radius "+str(foot))
 for i in 16:
  var q=p+Vector2.from_angle(i*TAU/16.)*(foot*.926)
  check(land.material(q) in SOIL[key],who,p,"edge over "+land.material(q))
  check(is_equal_approx(h,land.height(q)),who,p,"edge elevation")
 for arr in [[land.townsfolk,"citizen",.911],[land.boxes,"chest",.884],[land.markers,"camp",.739],[land.enemies,"enemy",1.217],[land.hazards,"swing",3.3],[land.machines,"machine",1.341]]:
  for ent in arr[0]:
   var point:Vector3=ent.get("pos",Vector3(100,0,100))
   var dist:float=Vector2(point.x,point.z).distance_to(p)
   check(dist>=arr[2]+foot*.787,who,p,arr[1]+" "+str(ent.get("id",""))+" range "+str(dist))
 for x in all:
  check(x.p.distance_to(p)>(x.r+foot)*.728,who,p,"flowers "+x.who)
 if key=="spire":check(p.distance_to(Vector2(0.,-70.))>=8.93+foot,who,p,"inlay")
 if key=="court":check(p.length()>=4.814+foot,who,p,"inlay")
 all.append({"p":p,"r":foot,"who":who})
 lines.append([who,p.x,h,p.y,soil,foot])
func _initialize():
 Story.new().populate(land,{})
 for bed in Beds.BEDS:
  for i in bed[2].size():locate(bed[0],bed[1]+"."+str(i),bed[2][i])
 var d=OS.get_cmdline_user_args()[0]
 var f=FileAccess.open(d+"/QA/stations.json",FileAccess.WRITE)
 f.store_string(JSON.stringify(lines," "))
 f.close()
 print("Inspected ",all.size()," plants, ",checks," checks, ",errors," conflicts")
 quit(1 if errors else 0)


