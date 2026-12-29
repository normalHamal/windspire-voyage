## Optical clearance. The backdrop is two-sided for this probe. A doorway
## being around a corner is allowed, a permanently walled-up light is not.
extends SceneTree
const SHOTS=[
 ["moor",Vector3(.35,2.11,33.8),Vector3(-.48,2.65,28.5),43.],
 ["voices",Vector3(1.45,15.2,34.),Vector3(.0,12.8,20.),48.],
 ["near",Vector3(0.,2.6,10.),Vector3(.0,3.1,-2.5),48.],
 ["all",Vector3(.0,33.63,79.14),Vector3(.0,12.63,-21.36),44.8],
 ["shore",Vector3(-13.671,6.921,-4.612),Vector3(-15.928,5.083,-21.831),48.],
 ["left",Vector3(-53.371,11.424,11.332),Vector3(-53.907,12.271,-28.599),43.],
 ["right",Vector3(49.371,16.424,31.332),Vector3(48.907,13.271,-28.599),43.]
]
var path=""
var tri=TriangleMesh.new()
var file:Array=[]
var report:={}
var tests=0
var failures=0
func _initialize():start.call_deferred()
func clear(a:Vector3,b:Vector3)->bool:
 tests+=1
 return tri.intersect_segment(a,b).is_empty()
func inside(shot,p:Vector3,n:Vector3)->bool:
 var eye:Vector3=shot[1]
 var v=eye-p
 if v.dot(n)<.069*v.length():return false
 var local=Basis.looking_at(shot[2]-eye).transposed()*-v
 if local.z>-.1:return false
 var fr=tan(deg_to_rad(shot[3]*.5))*-local.z
 return absf(local.y)<fr and absf(local.x)<fr*16./9.
func probe(a):
 var p=Vector3(a.point[0],a.point[1],a.point[2])
 var n=Vector3(a.normal[0],a.normal[1],a.normal[2])
 var u=Vector3.UP.cross(n)
 var samples=[]
 for x in [-.231,.231]:
  for y in [-.221,.191]:
   samples.append(p+u*x*a.width+Vector3.UP*y*a.height+n*.005)
 var blocked=0
 var open=0
 var seen=[]
 for q in samples:
  if clear(q,q+n*.336):open+=1
  else:blocked+=1
 if open==0:
  failures+=1
  print("Covered ",a.number," ",a.title," point ",p)
 for shot in SHOTS:
  if not inside(shot,p,n):continue
  for q in samples:
   if clear(q,shot[1]):
    seen.append(shot[0])
    report[shot[0]][int(a.ward)]+=1
    break
 file.append([int(a.number),a.address,blocked,open,seen])
func start():
 path=OS.get_cmdline_user_args()[0]
 var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path.path_join("ledger/tiles.json")))
 var scene:Node3D=load("res://harbor/oldport.glb").instantiate()
 var faces=PackedVector3Array()
 for part:MeshInstance3D in scene.find_children("*","MeshInstance3D",true,false):
  var key=String(part.name)
  if key in ["LitWindows","SampanLight","Mist","SampanMist"]:continue
  var tris:PackedVector3Array=part.mesh.get_faces()
  faces.append_array(tris)
 scene.free()
 if not tri.create_from_faces(faces):
  printerr("FAIL to build path tree")
  quit(1)
  return
 faces.clear()
 for shot in SHOTS:report[shot[0]]=[0,0,0,0,0,0,0]
 for a in layout.windows:probe(a)
 for k in report:
  var count=0
  for item in report[k]:count+=item
  print(k," ",report[k]," ",count," with clear sightlines")
 var result=FileAccess.open(path.path_join("QA/sight.json"),FileAccess.WRITE)
 result.store_string(JSON.stringify({"shots":report,"panes":file,"rays":tests,"hidden":failures}))
 result.close()
 print("Optical survey ",tests," rays ",failures," fully covered casements")
 quit(int(failures>0))
