## Sweep the actual deformed leaf meshes through the thermal and architectural
## boundaries. The probe reads gameplay data, never writes generated obstacles.
extends SceneTree
const Atlas=preload("res://core/atlas.gd")
const Border=preload("res://herbal/border.gd")
const Story=preload("res://core/chronicle.gd")
const X=Vector3(.674,.791,.377)
const Y=Vector3(-.493,1.34,.705)
const Z=Vector3(1.021,4.892,-1.418)
var land=Atlas.new({})
var orchard=Border.new()
var cases:={}
var faults:=0
var sites:=0
var tests:=0
var swept:=0
var overall:=.0
var submerged:=.0
func verify(value:bool,where:String,issue:String):
 tests+=1
 if not value:
  var tag=where+" "+issue
  if not cases.has(tag):
   cases[tag]=true
   print("CLASH ",tag)
   faults+=1
func samples(group):
 var mesh=group.multimesh.mesh
 var data=mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var colors:PackedColorArray=data[Mesh.ARRAY_COLOR]
 var rings=[]
 for phase in range(16):
  var t=TAU*phase/16.
  # Keep the outermost and the lowest point of each five-degree wedge.
  var tips=PackedVector3Array()
  var base=PackedVector3Array()
  tips.resize(72);base.resize(72)
  base.fill(Vector3.UP*100.)
  var high=Vector3.ZERO
  var low=Vector3.UP*100.
  for i in vertices.size():
   var v=vertices[i]
   var c=colors[i].a
   var d=sin(t+v.dot(X))
   var e=sin(2.*t+v.dot(Y))
   var f=sin(5.*t+v.dot(Z))
   var wind=Vector3(.064*d-.008*e+.009*f,.007*e+.002*f,.021*d+.014*e-.003*f)
   var q=v+wind*(.931*c)
   var id=posmod(floori(atan2(q.x,q.z)*72./TAU),72)
   if Vector2(q.x,q.z).length_squared()>Vector2(tips[id].x,tips[id].z).length_squared():tips[id]=q
   if q.y<base[id].y:base[id]=q
   if q.y>high.y:high=q
   if q.y<low.y:low=q
   swept+=1
  rings.append([tips,base,high,low])
 return rings
func check_bed(row,layer,i,rings):
 var stem=row.stems[i]
 var where=row.id+"."+str(i)+"."+str(layer)
 var tr=stem.pose
 var p=stem.p
 var h=land.base_height(p)
 var allowed=["grass","mud"] if row.kind=="herb_fen" else ["grass","stone"]
 var size=Vector2(tr.origin.x,tr.origin.z)
 var neck:float=.0
 var lowest:float=100.
 var width:float=.0
 for j in rings.size():
  var phase=rings[j]
  var root:Vector3=tr*phase[3]
  var tip:Vector3=tr*phase[2]
  neck=maxf(neck,tip.y-h)
  lowest=minf(lowest,root.y-h)
  verify(root.y<tr.origin.y,where,"planted")
  verify(row.bounds.has_point(root),where,"root culling")
  verify(row.bounds.has_point(tip),where,"bud culling")
  for pos:Vector3 in phase[0]:
   if pos==Vector3.ZERO:continue
   var world=tr*pos
   var anchor=Vector2(world.x,world.z)
   width=maxf(width,anchor.distance_to(size))
   verify(row.bounds.has_point(world),where,"wind culling")
   verify(land.material(anchor) in allowed,where,"over hazard")
   verify(is_equal_approx(land.base_height(anchor),h),where,"over lip")
   verify(not land.blocked(anchor,h,.01),where,"through support")
 for citizen in land.townsfolk:
  var at:Vector3=citizen.pos
  verify(Vector2(at.x,at.z).distance_to(p)>width+.554,where,"citizen "+citizen.id)
 for chest in land.boxes:
  var at:Vector3=chest.pos
  verify(Vector2(at.x,at.z).distance_to(p)>width+.667,where,"through coffer")
 verify(neck<1.137,where,"above belt")
 verify(width<stem.r+.02,where,"outside trim clearance")
 overall=maxf(overall,neck)
 submerged=minf(submerged,lowest)
 sites+=1
func _initialize():run.call_deferred()
func run():
 Story.new().populate(land,{})
 root.add_child(orchard)
 orchard.setup(land,2,1)
 orchard.reserve([])
 var collection={}
 for row in orchard.rows:
  for layer in row.layers.size():
   var key=row.kind+str(layer)
   if not collection.has(key):collection[key]=samples(row.layers[layer])
   for i in row.stems.size():check_bed(row,layer,i,collection[key])
 orchard.free()
 print("Checks ",tests," sweeps ",swept," stems ",sites," peak ",overall," foot ",submerged," issues ",faults)
 quit(faults)

