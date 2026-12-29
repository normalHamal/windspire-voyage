## Sightlines against the opaque port at rest. UI and the two foreground
## performances are intentionally outside this architectural check.
extends SceneTree
var coast:=TriangleMesh.new()
var totals:Dictionary={}
var rays:=0
var failures:=0
func _initialize():start.call_deferred()
func v(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func clear(a:Vector3,b:Vector3)->bool:
 rays+=1
 return coast.intersect_segment(a,b).is_empty()
func support()->bool:
 var scene:Node3D=load("res://harbor/oldport.glb").instantiate()
 var faces:=PackedVector3Array()
 for part:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
  if String(part.name) in ["Mist","SampanMist"]:continue
  faces.append_array(part.mesh.get_faces())
 scene.free()
 return coast.create_from_faces(faces)
func sightline(mode:String,record:Dictionary):
 var tag:=mode+" / "+str(int(record.shot))
 if not totals.has(tag):totals[tag]={"frames":0,"in_frame":0,"centre":0,"disc_samples":0}
 var count:Dictionary=totals[tag]
 count.frames+=1
 var eye:=v(record.eye)
 var sun:=v(record.sun).normalized()
 var world:=Basis.looking_at(v(record.target)-eye)
 var camera:=world.transposed()*sun
 var half_span:float=-camera.z*tan(deg_to_rad(record.fov*.5))
 # A safety sphere around each position leaves room for the lens and waves.
 for axis in [Vector3.RIGHT,Vector3.UP,Vector3.BACK]:
  if not clear(eye-axis*.41,eye+axis*.41):failures+=1
 if half_span<=.0 or absf(camera.y)>half_span or absf(camera.x)>half_span*16./9.:return
 count.in_frame+=1
 if clear(eye,eye+sun*340.):count.centre+=1
 var mask:=Basis.looking_at(sun)
 for j in 16:
  var arc:=TAU*float(j)/16.
  var ray:=sun+.024*(mask.x*cos(arc)+mask.y*sin(arc))
  if clear(eye,eye+ray*340.):count.disc_samples+=1
func start():
 var path:=OS.get_cmdline_user_args()[0]
 var tracks:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path.path_join("ledger/curves.json")))
 if not support():
  printerr("FAIL to build path tree")
  quit(1)
  return
 for mode in ["moor","voices"]:
  if tracks[mode].size()!=421:failures+=1
  for record in tracks[mode]:sightline(mode,record)
 for tag in totals:print(tag," ",totals[tag])
 if not totals.has("moor / 1") or totals["moor / 1"].centre<1:failures+=1
 var note:=FileAccess.open(path.path_join("QA/sun.json"),FileAccess.WRITE)
 note.store_string(JSON.stringify({"shots":totals,"rays":rays,"failures":failures}," "))
 note.close()
 print("Harbor paths ",rays," rays ",failures," failures")
 quit(int(failures!=0))
