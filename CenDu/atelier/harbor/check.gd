## Geometry and cue-sheet assertions. Intended to run in the isolated project.
extends SceneTree
const Wharf=preload("res://harbor/wharf.gd")
var harbor=Wharf.new()
var errors=0
var tests=0
var path=""
func check(ok:bool,label:String):
 tests+=1
 if not ok:
  errors+=1
  if errors<25:printerr("FAILURE ",label)
func _initialize():start.call_deferred()
func start():
 path=OS.get_cmdline_user_args()[0]
 var data:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path.path_join("ledger/tiles.json")))
 var expected:Array=data["windows"]
 check(expected.size()==Wharf.COUNT,"Manifest count")
 root.add_child(harbor)
 harbor.pose(-.5,-.7,1.06,.03)
 harbor.setup(2)
 var first=harbor.built
 var node_count=harbor.get_child_count()
 check(is_equal_approx(harbor.elapsed,13.5),"Rollover")
 check(is_equal_approx(harbor.night_mix,.0) and is_equal_approx(harbor.level,1.),"Clamp cues")
 check(harbor.parts.size()==Wharf.PARTS.size(),"Number of streams")
 for k in Wharf.PARTS:check(harbor.parts.has(k),"Part "+k)
 if errors>0:quit(1);return
 var vert_count=0
 var triangle_count=0
 var low_count=0
 for k in harbor.parts:
  var part:MeshInstance3D=harbor.parts[k]
  check(part.mesh.get_surface_count()==1,"One draw per part "+k)
  var fields=part.mesh.surface_get_arrays(0)
  var count=fields[Mesh.ARRAY_INDEX].size()/3
  var target=int(data["streams"][k]["triangles"])
  check(count==target,"Compiled topology "+k+" "+str(count)+" "+str(target))
  check(part.visible or k in ["Mist","SampanMist"],"Enabled "+k)
  check(is_instance_valid(part.material_override),"Material "+k)
  check(is_instance_valid(part.material_override.shader),"Shader "+k)
  vert_count+=fields[Mesh.ARRAY_VERTEX].size()
  triangle_count+=count
  if k not in ["Traces","Pennants","Mist","SampanMist"]:low_count+=count
 for key in Wharf.TEXTURES:
  var map=harbor.masonry.get_shader_parameter(key)
  check(map!=null and map.get_width()==1024 and map.get_height()==1024,"PBR map "+key)
 var mapped:Dictionary={}
 for mesh_name in ["LitWindows","SampanLight"]:
  var part:MeshInstance3D=harbor.parts[mesh_name]
  var fields=part.mesh.surface_get_arrays(0)
  var positions:PackedVector3Array=fields[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=fields[Mesh.ARRAY_NORMAL]
  var paint:PackedColorArray=fields[Mesh.ARRAY_COLOR]
  var indices:PackedInt32Array=fields[Mesh.ARRAY_INDEX]
  check(positions.size()==paint.size(),"Packed vertex colors "+mesh_name)
  var labels:PackedInt32Array=[]
  for i in positions.size():
   var code=paint[i]
   var j=roundi(code.r*31.)+32*roundi(code.g*31.)
   labels.append(j)
   check(j>=0 and j<Wharf.COUNT,"Light serial "+str(j))
   if j<0 or j>=Wharf.COUNT:continue
   var room=expected[j]
   check(roundi(code.b*7.)==int(room.ward),"Ward "+str(j))
   check(roundi(code.a*15.)==int(room.profile),"Profile "+str(j))
   check(mesh_name==room.stream,"Grouped mesh "+str(j))
   var n=Vector3(room.normal[0],room.normal[1],room.normal[2])
   var p=Vector3(room.point[0],room.point[1],room.point[2])
   check(n.dot(normals[i])>.988,"Façade normal "+str(j))
   check(absf((positions[i]-p).dot(n))<.014,"Plane "+str(j))
   mapped[j]=1
  for k in range(0,indices.size(),3):
   var j=labels[indices[k]]
   check(j==labels[indices[k+1]] and j==labels[indices[k+2]],"Opaque triangle ownership")
 check(mapped.size()==813,"Consecutive aperture numbers")
 check(Wharf.lit(.0)==0 and Wharf.lit(1.)==813,"Extremes")
 for serial in range(1,814):
  check(mapped.has(serial-1),"Window "+str(serial))
  var on:float=Wharf.ignition(serial)
  check(absf(on-float(expected[serial-1].onset))<.00002,"Cue "+str(serial))
  check(Wharf.glow(serial,.0)<.0001,"No night leak")
  check(Wharf.glow(serial,1.)>.999,"Seventh ward at dawn")
  check(Wharf.lit(on+.00001)==serial,"First light")
  if serial<813:check(on<Wharf.ignition(serial+1),"No ties")
 for grade in [2,1,0,1,2]:
  harbor.setup(grade)
  check(harbor.get_child_count()==node_count and harbor.built==first,"Idempotent setup")
  for k in harbor.parts:
   check(harbor.parts[k].visible==((grade>0 or k not in ["Pennants","Traces"]) and k not in ["Mist","SampanMist"]),"Quality "+k)
 for j in range(0,240):
  var seconds=14.*j/240.
  var tide=.108*sin(TAU*2.*j/240.)
  harbor.pose(seconds,1.,.601,tide)
  var boat:Transform3D=harbor.parts.Sampan.transform
  check(harbor.parts.SampanMist.visible and harbor.parts.Mist.visible and boat.is_equal_approx(harbor.parts.SampanMist.transform),"Moving glow")
  check(boat.is_equal_approx(harbor.parts.SampanLight.transform),"Cabin held")
  check(is_equal_approx(harbor.parts.Float.position.y,tide),"Float tracks tide")
  check(is_equal_approx(harbor.parts.Tidewall.position.y,.0),"Sea wall stays")
  check((boat*Wharf.BOAT-Wharf.BOAT).length()<.159,"Ship pivot")
  harbor.pose(seconds+14.,1.,.601,tide)
  check(boat.is_equal_approx(harbor.parts.Sampan.transform),"Seam")
  check(is_equal_approx(harbor.windows.get_shader_parameter("wave"),.601),"Music cue")
 for node in harbor.find_children("*","",true,false):
  check(not node is Camera3D and not node is Light3D and not node is CollisionObject3D and not node is Viewport,"No simulation ownership")
 print("GUITING ",harbor.parts.size()," surface groups, ",triangle_count," triangles (low ",low_count,"), ",vert_count," vertices")
 print("HARBOR ",mapped.size()," lamps, ",tests," checks, ",errors," errors")
 quit(int(errors>0))
