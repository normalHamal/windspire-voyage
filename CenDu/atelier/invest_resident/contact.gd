## Read each assigned *imported* skin and inspect the pressure points.
## Contact marks in the fixture are barycentric coordinates on source faces.
extends SceneTree
const Grantor=preload("res://invest_resident/grantor.gd")
var errors:=0
var trials:=0
func _initialize():
 call_deferred("go")

func as_point(x:Array)->Vector3:
 return Vector3(x[0],x[1],x[2])*.001
func closest(v:PackedVector3Array,query:Vector3)->int:
 var d:=1.
 var id:=-1
 for j in v.size():
  var e:=query.distance_squared_to(v[j])
  if e<d:
   d=e
   id=j
 if d>1.e-11:
  errors+=1
  push_error("Source vertex disappeared "+str(sqrt(d)))
 return id

func markers(a:Grantor,data:Array)->Array:
 var mesh:MeshInstance3D=a.gaze.crease.target
 var cloth:=mesh.skin
 var names:=["Grantor | Fingers"] if a.role in ["ling","su","yuan"] else ["Journey | Leather"]
 var found:=[]
 for i in mesh.mesh.get_surface_count():
  var m=mesh.mesh.surface_get_material(i)
  if not m or m.resource_name not in names:continue
  var ar:=mesh.mesh.surface_get_arrays(i)
  var p:PackedVector3Array=ar[Mesh.ARRAY_VERTEX]
  var joint:PackedInt32Array=ar[Mesh.ARRAY_BONES]
  var map:PackedFloat32Array=ar[Mesh.ARRAY_WEIGHTS]
  for probe in data:
   var parts:=[]
   for z in probe.base.size():
    var index:=closest(p,as_point(probe.base[z]))
    for j in range(4*index,4*index+4):
     if map[j]<.000002:continue
     var id:=a.sk.find_bone(cloth.get_bind_name(joint[j]))
     var rest:Vector3=cloth.get_bind_pose(joint[j])*p[index]
     parts.append([id,rest,probe.weights[z]*map[j]])
   found.append([parts,as_point(probe.rim)])
 if found.size()!=2:
  errors+=1
  push_error(a.key+" incorrect contact count "+str(found.size()))
 return found

func go():
 var opt:=OS.get_cmdline_user_args()
 var fixture:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(opt[0]))
 var a:=Grantor.new()
 var summary:={}
 root.add_child(a)
 for k in Grantor.ORDER:
  if not a.setup(k):
   errors+=1
   continue
  var points:=markers(a,fixture[k])
  var tiny:=10.
  var far:=.0
  var release:=.0
  var skin:=a.sk.global_transform
  for j in 253:
   a.seek(float(j)/120.)
   var die:=a.die()
   for q in points:
    var p:=Vector3.ZERO
    for vertex in q[0]:
     p+=a.sk.get_bone_global_pose(vertex[0])*vertex[1]*vertex[2]
    var mm:=(skin*p).distance_to(die*q[1])*1000.
    tiny=minf(tiny,mm)
    far=maxf(far,mm)
    trials+=1
    if mm>.055 or not is_finite(mm):errors+=1
  summary[k]=[tiny,far]
  print("PRESS ",k," ",tiny,"..",far)
 a.clear()
 a.free()
 FileAccess.open(opt[1],FileAccess.WRITE).store_string(JSON.stringify({"checks":trials,"errors":errors,"gap_mm":summary},"  ")+"\n")
 print("PRESS tests ",trials," failures ",errors)
 quit(23 if errors else 0)
