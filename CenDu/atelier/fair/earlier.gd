## Run under an unmodified six-page project to check V2 in both directions.
extends SceneTree
const Draft=preload("res://core/draft.gd")
const J=preload("res://core/journey.gd")
const Vault=preload("res://core/vault.gd")
var fails:=0
var passes:=0
func test(outcome:bool,note:String):
 if outcome:passes+=1
 else:fails+=1;printerr("FAIL ",note)
func _initialize():
 var argv:=OS.get_cmdline_user_args()
 var disk:=Vault.new(argv[0])
 test(J.B.TOOLS.size()==6,"reader is older")
 var donor=Draft.new(J.Atlas.blank(true),Vector2.ZERO)
 if argv[1]=="write":
  donor.set_cursor(Vector2(-4.,0.))
  donor.page=0
  test(donor.paint(),"legacy grass")
  donor.page=1
  donor.tool=donor.tab().find("chest")
  donor.loot=2
  test(donor.paint(),"legacy chest")
  donor.page=5
  donor.tool=0
  donor.set_cursor(Vector2(-2.,.0))
  test(donor.paint(),"legacy visitor")
  var s=J.new(3,donor.plan)
  s.opened[donor.plan.parts[1].id]=true
  test(disk.write("scene",0,{"plan":donor.plan}),"V2 scene")
  test(disk.write("slot",0,s.serialize()),"V2 slot")
  test(disk.write("scene",4,disk.read("scene",0)),"legacy resave for comparison")
 else:
  var file=disk.read("scene",1)
  var slot=disk.read("slot",1)
  test(file.has("plan") and slot.has("plan"),"older application opens both files")
  for source in [file,slot]:
   var plan:Dictionary=source.plan
   test(plan.get("stalls",[]).size()==8,"8 shops in ignored optional table")
   var d=Draft.new(plan,Vector2.ZERO)
   test(d.guests.size()==14,"all old guests")
   for p in plan.parts:test(not p.k.begins_with("fair_"),"no unknown prop IDs")
   var last=d.plan.stalls[0][1]
   d.set_cursor(Vector2(last.x,last.z))
   d.page=1
   d.tool=d.tab().find("lantern")
   test(d.paint(),"old edit overrides booth")
   if source==file:
    test(disk.write("scene",2,{"plan":d.plan}),"save scene from older build")
   else:
    source.plan=d.plan
    var old=J.new(4,{},source)
    test(old.opened.get("b:2",false),"opened chest ID survives old reader")
    test(disk.write("slot",2,old.serialize()),"save slot from older build")
 print("LEGACY ",passes," checks ",fails," failures")
 quit(int(fails>0))

