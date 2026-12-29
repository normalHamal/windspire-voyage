## A–B measurement of the western edge without starting a campaign or editor.
extends SceneTree
const J=preload("res://core/journey.gd")
const A=preload("res://core/atlas.gd")
const Art=preload("res://world/brush.gd")
const Garden=preload("res://world/garden.gd")
const Cliff=preload("res://world/undercroft.gd")
var errors:=0
func _initialize():start.call_deferred()
func check(ok:bool,msg:String):
 if not ok:
  errors+=1
  if errors<8:printerr("FAILED ",msg)
func start():
 var j=J.new()
 var land=j.land
 var fixed=land.height(Vector2(42.935,-8.87))>1.39
 var g=Garden.new()
 var brush=Art.new()
 root.add_child(g)
 g.add_child(g.woods)
 g.woods.add_child(g.woods.grove)
 g.land=land
 g.sim=j
 g.brush=brush
 g.group=Art.group(g,"Probe")
 g.rng.seed=2347169
 g.planks=Art.Batch.new()
 g.slabs=Art.Batch.new()
 g.shapes=Art.Batch.new()
 var first_x=INF
 var min_z=INF
 for q in land.islands:
  if q.id!="lift":g._island(q,Cliff.use(q,land))
 for d in land.spans:
  var start_index=g.slabs.verts.size()
  g._crossing(d)
  if d.id=="kiln" and d.a.x==43.:
   for p in g.slabs.verts.slice(start_index):
    first_x=minf(first_x,p.x)
    min_z=minf(min_z,p.z)
 var corner=Vector2(39.65,-8.15)
 var edge=Art.arc_rect(Vector2(11.,11.5),3.35,5,4.4)
 var rows=[]
 for z in [-8.15,-8.87,-9.30,-9.99,-10.]:
  var collision=corner.x+sqrt(3.35*3.35-pow(z-corner.y,2))
  var last=-INF
  for k in edge.size():
   var a=edge[k]
   var b=edge[(k+1)%edge.size()]
   if z<minf(a.y,b.y) or z>maxf(a.y,b.y) or a.y==b.y:continue
   last=maxf(last,32.+lerpf(a.x,b.x,(z-a.y)/(b.y-a.y)))
  rows.append({"z":z,"x_floor":collision,"x_polygon":last,
   "legacy_floor_gap":43.-collision,"legacy_mesh_gap":first_x-last})
 # Dense samples on a 2mm × 5mm lattice. Probe both sides of the joint.
 var samples=0
 var uncovered=0
 var upper=0
 for i in range(381):
  for k in range(331):
   var p=Vector2(42.35+.002*k,-10.+.005*i)
   if land.height(p)<1.3:uncovered+=1
   if not land.passable(p,1.4,.33,true):upper+=1
   samples+=1
 check(uncovered==0 if fixed else uncovered>0,"original/fixed coverage")
 check(upper==uncovered,"no unintended blocking")
 for p in [Vector2(42.9,-10.01),Vector2(43.5,-10.01),Vector2(42.999,-10.04)]:
  check(land.height(p)==A.VOID,"no extension beyond approach")
 for p in [Vector2(42.98,-9.78),Vector2(42.935,-8.87)]:
  check(land.height(p)>1.31 if fixed else land.height(p)==A.VOID,"test points")
 for p in [Vector2(42.5,-8.01),Vector2(42.65,-8.22),Vector2(43.02,-8.01)]:
  check(land.material(p)=="stone","original footing")
 var custom=A.blank()
 custom.mode="island"
 check(A.new(custom).height(Vector2(42.935,-8.87))==A.VOID,"builder not affected")
 var data={"fixed":fixed,"span_count":land.spans.size(),"island_count":land.islands.size(),
  "samples":samples,"uncovered":uncovered,"blocked":upper,"errors":errors,
  "first_flat_x":first_x,"northern_edge_z":min_z,"legacy":rows,"rng":str(g.rng.state)}
 print("SHOULDER ",JSON.stringify(data))
 var args=OS.get_cmdline_user_args()
 if args.size():
  var file=FileAccess.open(args[0],FileAccess.WRITE)
  file.store_string(JSON.stringify(data,"  ",true,true)+"\n")
  file.close()
 g.free()
 quit(1 if errors else 0)
