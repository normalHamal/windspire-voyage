extends SceneTree
## Two runs of this scene check that the background still places every
## forest, roof, pillar, river source and bird in the same order.
const Brush=preload("res://world/brush.gd")
class Survey extends "res://world/range.gd":
 var trace=[]
 func _float(p:Vector3,s:float):
  trace.append(["hill",p,s,rng.state])
  super._float(p,s)
  trace.append(["tail",rng.state])
 func _river(p:Vector3,d:Vector2,w:float):
  trace.append(["source",p,d,w,rng.state])
  super._river(p,d,w)
 func fir(p:Vector3,h:float):
  trace.append(["tree",p,h,rng.state])
  super.fir(p,h)
 func obj(k:String,p:Vector3,s:float):
  trace.append([k,p,s,rng.state])
  super.obj(k,p,s)
 func _outpost(at:Vector3,s:float):
  trace.append(["tower",at,s,rng.state])
  super._outpost(at,s)
var world=Survey.new()
var eye=Camera3D.new()
var art=Brush.new()
var label="sky"
var mode=""
var failures=0
var tests=0
var idx=-1
var frame=0
var now=5.7
var rows=[]
func _initialize():begin.call_deferred()
func expect(ok,what):
 tests+=1
 if not ok:
  if failures<7:print("FAIL ",what)
  failures+=1
func begin():
 var args=OS.get_cmdline_user_args()
 if args.size():label=args[0]
 if args.size()>1:mode=args[1]
 root.add_child(world)
 var t0=Time.get_ticks_usec()
 world.build(art,0 if mode=="low" else 2)
 world.concord("start")
 print("Build ",(Time.get_ticks_usec()-t0)/1e3,"ms")
 world.trace.append(["end",world.rng.state])
 var signature=var_to_bytes(world.trace)
 var path=ProjectSettings.globalize_path("res://../skyline_reference.bin")
 if mode=="record":
  var f=FileAccess.open(path,FileAccess.WRITE)
  f.store_buffer(signature)
  f.close()
 if FileAccess.file_exists(path):
  expect(FileAccess.get_file_as_bytes(path)==signature,"skyline placement order")
 print("Trace ",world.trace.size()," steps, ",world.outposts," towers, RNG ",world.rng.state)
 for node in world.get_children():
  if not node is MeshInstance3D:continue
  var mesh=node.mesh
  if not mesh or mesh.get_surface_count()==0:continue
  var stream=mesh.surface_get_arrays(0)
  var v:PackedVector3Array=stream[Mesh.ARRAY_VERTEX]
  var i:PackedInt32Array=stream[Mesh.ARRAY_INDEX]
  print("Surface ",node.name," ",mesh.get_aabb()," ",v.size()," vertices, ",i.size()/3," triangles")
  if mode=="check":
   for p in v:expect(p.is_finite(),"finite vertex")
   for n in stream[Mesh.ARRAY_NORMAL]:expect(n.is_finite(),"finite normal")
   for j in i:expect(j>=0 and j<v.size(),"valid index")
 root.add_child(eye)
 if mode=="check":finish();return
 eye.current=true
 eye.near=.1;eye.far=236.
 rows=[
 ["gate",Vector3(-.47,1.53,28.57),Vector3(5.846,5.613,56.89),42.81],
 ["wet",Vector3(-11.91,3.42,-22.173),Vector3(-28.741,-1.958,-23.577),48.7],
 ["ferry",Vector3(-31.712,2.19,4.137),Vector3(-33.014,3.815,25.788),48.7],
 ["low",Vector3(5.914,-6.333,36.368),Vector3(5.934,3.112,56.612),52.9],
 ["river",Vector3(-16.43,2.92,-20.192),Vector3(-21.12,.119,-22.087),43.8],
 ["bell",Vector3(12.521,7.242,-14.426),Vector3(44.061,10.638,-40.813),48.2],
 ["frost",Vector3(-.493,6.825,-59.391),Vector3(-32.109,3.434,-68.211),44.31],
 ["under",Vector3(39.61,-12.214,-12.673),Vector3(43.041,5.38,-39.121),53.74],
 ["aerial",Vector3(-8.349,11.42,46.131),Vector3(5.698,6.886,57.116),38.93],
 ["night",Vector3(-1.471,4.66,31.543),Vector3(5.963,4.118,56.89),44.6]]
 if mode=="stream":
  var q=rows[4]
  rows=[]
  for j in 6:rows.append(["water_"+str(j),q[1],q[2],q[3]])
 idx=0
func finish():
 print("Check ",tests," failures ",failures)
 idx=-1
 quit(failures)
func _process(_dt):
 if idx<0:return false
 if idx>=rows.size():finish();return false
 var row=rows[idx]
 if frame==0:
  eye.position=row[1];eye.look_at(row[2])
  eye.fov=row[3]
  if row[0]=="night":world.concord("voices")
 if mode=="stream":now+=.067
 world.tick(now)
 RenderingServer.force_draw(false,1./60.)
 if frame==3:
  var path=ProjectSettings.globalize_path("res://../shots/"+label+"_"+row[0]+".png")
  var ok=root.get_texture().get_image().save_png(path)
  expect(ok==OK,"capture "+row[0])
  print("Shot ",row[0]," ",ok)
  frame=-1;idx+=1
 frame+=1
 return false

