## Analytic upper bound on per-camera visible plant geometry. Orthographic
## projection of each visibility sphere onto the map can only add overlap.
## Every point of maximum coverage is witnessed at a centre or an intersection
## of two projected circles, because costs only drop as distance increases.
extends SceneTree
const Border=preload("res://herbal/border.gd")
const Atlas=preload("res://core/atlas.gd")
const CAP=23500
var fails=0
func note(ok,label):
 if not ok:
  fails+=1
  printerr("FAIL ",label)
static func outline(stage):
 var sites=[]
 var eyes=PackedVector2Array()
 var total=0
 var remote=0
 for row in stage.rows:
  var c=row.bounds.get_center()
  var center=Vector2(c.x,c.z)
  eyes.append(center)
  var radii=[]
  var costs=[]
  for layer in row.layers:
   var rad=layer.visibility_range_end
   var group=layer.multimesh
   var n=group.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3*group.instance_count
   radii.append(rad)
   costs.append(n)
  for j in range(1,costs.size()):
   assert(costs[j-1]>=costs[j])
  var width=.0
  for stem in row.stems:
   width=maxf(width,c.distance_to(stem.pose.origin))
  for r in radii:
   for v in sites:
    var delta=v.point-center
    var span=delta.length()
    if span<.00001:continue
    for k in v.stop:
     if span>r+k+.0001 or span<absf(r-k)-.0001:continue
     var u=(span*span+r*r-k*k)/(2.*span)
     var h=sqrt(maxf(.0,r*r-u*u))
     var axis=delta/span
     var normal=axis.orthogonal()
     eyes.append(center+axis*u+normal*h)
     eyes.append(center+axis*u-normal*h)
  sites.append({"id":row.id,"point":center,"cost":costs,"stop":radii,"radius":width})
  total+=costs[0]
  remote+=costs[-1]
 var top=0
 var draws=0
 var which=[]
 var centre=Vector2.ZERO
 for pos in eyes:
  var cost=0
  var images=[]
  for v in sites:
   var span=v.point.distance_to(pos)
   for i in v.stop.size():
    if span<=v.stop[i]+.00091:
     cost+=v.cost[i]
     images.append(v.id+"."+str(i))
     break
  if cost>top:
   centre=pos
   top=cost
   which=images
  draws=maxi(draws,images.size())
 return {"peak":top,"draws":draws,"eyes":eyes.size(),"centre":centre,"slots":which,"sites":sites,"remote":remote,"total":total}
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var directory=args[0]+"/QA/"
 var tag=args[1] if args.size()>1 else "budget"
 var report={}
 for config in [[2,1],[1,1],[2,2],[1,2],[0,1],[0,2],[1,3],[0,4],[2,4]]:
  var field=Border.new()
  root.add_child(field)
  field.setup(Atlas.new(),config[0],config[1])
  field.reserve([])
  var estimate=outline(field)
  print(config," peak ",estimate.peak," max calls ",estimate.draws," at ",estimate.centre," ",estimate.slots)
  var low=config[0]==0 or config[1]>=3
  for s in estimate.sites:
   note(s.stop[0]>=s.radius+.98,"inspection tolerance "+s.id+" "+str(config))
   if config==[0,1]:print("  ",s.id," ",s.point," near end ",snappedf(s.stop[0],.01)," width ",snappedf(s.radius,.01)," ",s.cost)
  if low:
   note(estimate.peak<=CAP,"close portrait budget "+str(config))
   note(estimate.remote<=CAP,"whole map mantle")
  report[str(config)]=estimate
  field.free()
 var file=FileAccess.open(directory+tag+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify(report," "))
 file.close()
 print("Distance fields ",fails," issues")
 quit(fails)

