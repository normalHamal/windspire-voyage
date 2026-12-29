## Read-only route planning. Table characters compare to gameplay footprint.
extends SceneTree
const Atlas=preload("res://core/atlas.gd")
const Story=preload("res://core/chronicle.gd")
const SYMBOL={"grass":"·","stone":".","wood":"W","ice":"I","mud":"M","poison":"P","lava":"V","spike":"S"}
func overlay(land,p):
 for arr in [[land.townsfolk,"N",1.13],[land.boxes,"T",1.047],[land.markers,"L",.941],[land.enemies,"E",1.33],[land.hazards,"X",2.43],[land.machines,"G",1.057]]:
  for entity in arr[0]:
   var q:Vector3=entity.get("pos",Vector3(100,0,100))
   if p.distance_to(Vector2(q.x,q.z))<=arr[2]:return arr[1]
 if p.distance_to(Vector2(0,28))<1.84:return "@"
 var h=land.height(p)
 if land.blocked(p,h,.429):return "#"
 return SYMBOL.get(land.material(p)," ")
func _initialize():
 var d=OS.get_cmdline_user_args()[0]
 var land:=Atlas.new({})
 Story.new().populate(land,{})
 var log=FileAccess.open(d+"/QA/survey.txt",FileAccess.WRITE)
 for n in land.townsfolk:log.store_line(str(n.id," ",n.pos))
 for site in land.islands:
  if site.id in ["drain","lift","forge","choir"]:continue
  var l=site.p-site.half
  var r=site.p+site.half
  var title:="\n"+str(site.id)+"    "
  for x in range(ceili(l.x),floori(r.x)+1):title+="%d"%int(posmod(x,10))
  log.store_line(title)
  for z in range(ceili(l.y),floori(r.y)+1):
   var a:="%4d "%z
   var b:="     "
   for x in range(ceili(l.x),floori(r.x)+1):
    var p=Vector2(x,z)
    if not Atlas.in_rect(p,site,.24):
     a+=" "
     continue
    a+=overlay(land,p)
   log.store_line(a)
 log.close()
 quit()

