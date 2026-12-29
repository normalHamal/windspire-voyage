## Focused market acceptance. The root folder is supplied by the caller.
extends SceneTree
const Draft=preload("res://core/draft.gd")
const J=preload("res://core/journey.gd")
const B=J.B
const A=J.Atlas
const Vault=preload("res://core/vault.gd")
const Catalog=B.Market
const Pieces=preload("res://fair/pieces.gd")
var passes:=0
var fails:=0
var disk:Vault
func test(outcome:bool,note:String):
 if outcome:passes+=1
 else:fails+=1;printerr("FAIL ",note)
func put(d:Draft,k:String,x:float,z:float,r:=0,ok:=true):
 d.set_cursor(Vector2(x,z))
 for i in B.TOOLS.size():
  if k not in B.TOOLS[i][1]:continue
  d.page=i
  d.tool=d.tab().find(k)
  d.angle=r
  var placed=d.paint()
  test(placed==ok,"paint "+k+" "+str(Vector2(x,z))+" "+d.message)
  return
 test(false,"unknown key "+k)
func _initialize():
 var argv=OS.get_cmdline_user_args()
 disk=Vault.new(argv[0] if not argv.is_empty() else OS.get_cache_dir().path_join("Market_"+str(Time.get_ticks_usec())))
 var mode=argv[1] if argv.size()>1 else "local"
 if mode=="check":
  for kind in ["scene","slot"]:
   var data=disk.read(kind,2)
   test(not data.is_empty(),"edited "+kind)
   var count:=0
   var kept:=0
   for p in data.plan.parts:
    if p.k in B.Market.BODY:count+=1
    if p.k=="lantern":kept+=1
   test(count==7 and kept==1,"newer edit from old reader has priority")
 else:
  rules()
  models()
  var d=assemble()
  saves(d)
  if mode=="write":
   var old=disk.read("slot",0)
   test(old.opened.get("b:2",false),"old chest remains open")
   test(old.plan.parts[2].k=="ling","old visitor restored")
   test(disk.read("scene",0).plan.parts[1].loot=="cleats","old prize")
   var before=JSON.parse_string(FileAccess.get_file_as_string(disk.path("scene",4))).payload
   test(disk.write("scene",3,disk.read("scene",0)),"write earlier plan")
   var after=JSON.parse_string(FileAccess.get_file_as_string(disk.path("scene",3))).payload
   test(before==after,"old plan byte identical after round trip")
 if argv.is_empty():
  for name in DirAccess.get_files_at(disk.home):DirAccess.remove_absolute(disk.home.path_join(name))
  DirAccess.remove_absolute(disk.home)
 print("MARKET ",passes," checks ",fails," failures")
 quit(int(fails>0))
func rules():
 test(B.TOOLS.size()==7 and B.TOOLS[4][1]==B.KEEP and B.TOOLS[5][1]==B.Visitors.ORDER and B.TOOLS[6][1]==B.FAIR,"append-only tools")
 for k in B.FAIR:
  var d:=Draft.new(A.blank(true),Vector2.ZERO)
  test(B.label(k)!="补给","label")
  put(d,k,0.,12.,0,false)
  put(d,k,46.,20.,0,false)
  put(d,k,0.,0.)
  var id=d.plan.parts[0].id
  put(d,k,0.,0.,0,false)
  put(d,k,0.,0.,1)
  test(d.undo() and d.plan.parts[0].id==id,"undo rotation")
  test(d.undo(true) and d.plan.parts[0].rot==1,"redo rotation")
  put(d,k,2.,0.,2)
  put(d,k,.0,2.,3)
  put(d,"ling",.0,.0,0,false)
  put(d,"ling",-.0,-2.)
  put(d,k,.0,-2.,0,false)
  put(d,"lava",.0,.0,0,false)
  put(d,"bridge",.0,.0,0,false)
  put(d,"spike",-2.,.0)
  put(d,k,-2.,.0,0,false)
  put(d,"wood",.0,.0)
  test(d.paint(true) and d.cells[A.cell(Vector2.ZERO)].has("floor"),"erase object first")
  test(d.undo(),"recover stall")
  d.lift=3
  put(d,"stone",.0,.0)
  var layout=A.new(d.plan)
  test(layout.height(Vector2.ZERO)==1.125,"paving height")
  var size:Vector3=Catalog.BODY[k]
  for part in d.plan.parts:
   if part.k!=k:continue
   var point:=Vector2(part.x,part.z)
   var here:=layout.height(point)
   var colliders:=A.masonry(k,point,part.rot*PI*.5)
   test(colliders.size()==1,"one physical footprint")
   var footprint=colliders[0]
   var want=Vector2(size.x,size.z) if int(part.rot)%2==0 else Vector2(size.z,size.x)
   test((footprint.half*2).is_equal_approx(want),"rotation exchanges width and depth")
   test(layout.blocked(point,here,.01),"solid base")
   test(not layout.clear(B.v3(point+Vector2(-1.,0.),here+.81),B.v3(point+Vector2(1.,0.),here+.81)),"blocks sight through counter")
   test(not layout.blocked(point,here+size.y+.01,.01),"open above")
  test(not layout.blocked(Vector2(0.,-2.),0.,.35),"guest stands directly in front")
  var e=Draft.new(A.blank(false),Vector2.ZERO)
  put(e,k,0.,28.,0,false)
  put(e,k,0.,12.,0,false)
  put(e,k,0.,-20.,0,false)
  put(e,"arch",-4.,30.,0,true)
  put(e,k,-6.,30.,0,false)
  var standard:=Draft.new(A.blank(true),Vector2.ZERO)
  put(standard,k,-2.,.0)
  put(standard,"arch",.0,.0,0,false)
  put(standard,"gatehouse",.0,.0,0,false)
func models():
 var seen:={}
 for k in B.FAIR:
  for far in [false,true]:
   var mesh=Pieces.sample(k,far)
   test(mesh==Pieces.sample(k,far),"shared mesh")
   test(mesh.get_surface_count()==1,"one material")
   var box=mesh.get_aabb()
   test(box.position.x>-.992 and box.position.z>-.992 and box.end.x<.992 and box.end.z<.992,"2 m square")
   var n=mesh.surface_get_array_index_len(0)/3
   test(n<=(2250 if far else 5555),"triangle budget "+k+" "+str(n))
   var obj=Pieces.object(k,far)
   seen[obj.material_override]=true
   obj.free()
 test(seen.size()==1,"one material bank")
func assemble():
 var d:=Draft.new(A.blank(true),Vector2.ZERO)
 put(d,"grass",-14.,0.)
 put(d,"chest",-14.,0.)
 for i in B.FAIR.size():
  var x:=float(i*2-8)
  put(d,"stone",x,0.)
  put(d,B.FAIR[i],x,0.,i%4)
  if i<7:
   put(d,B.Visitors.ORDER[i*2],x,2.)
   put(d,B.Visitors.ORDER[i*2+1],x,-2.,2)
 test(d.guests.size()==14,"complete company")
 return d
func saves(d:Draft):
 var s=J.new(4,d.plan)
 s.opened["b:2"]=true
 var snapshot=s.serialize()
 var as_text=JSON.stringify(JSON.parse_string(JSON.stringify(d.plan,"",true,true)),"",true,true)
 for row in [["scene",{"plan":d.plan}],["slot",snapshot]]:
  test(disk.write(row[0],1,row[1]),"write "+row[0])
  var data=disk.read(row[0],1)
  test(data.has("plan"),"read "+row[0])
  if not data.has("plan"):continue
  test(JSON.stringify(data.plan,"",true,true)==as_text,"round trip "+row[0])
  var raw=JSON.parse_string(JSON.parse_string(FileAccess.get_file_as_string(disk.path(row[0],1))).payload)
  test(raw.plan.stalls.size()==8 and raw.plan.visitors.size()==14,"extensions")
  for item in raw.plan.parts:test(item.k not in B.Market.BODY,"older reader safe")
  for pair in [["rot",4],["rot",1.1],["id","old"],["x",1.1],["k","chest"],["type","floor"]]:
   var bad=raw.duplicate(true)
   bad.plan.stalls[0][1][pair[0]]=pair[1]
   test(not Catalog.expand(bad),"reject invalid "+pair[0])
  var clone=raw.duplicate(true)
  clone.plan.stalls[1][1]=clone.plan.stalls[0][1].duplicate(true)
  test(not Catalog.expand(clone),"reject duplicate market ID")
 var next=J.new(4,{},disk.read("slot",1))
 test(next.land.boxes.size()==1 and next.opened.has("b:2"),"chest still opened")
 for pl in next.players:test(not next.land.blocked(pl.xy(),pl.pos.y,pl.radius),"spawn free")
 test(next.story.visit=="","no dialogue mutation")

