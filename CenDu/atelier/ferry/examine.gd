## Validate all meshes in a clean, unlit node. This script never loads the game.
extends SceneTree
const Quay=preload("res://pier/quay.gd")
var checks:=0
var errors:=0
func test(ok:bool,label:String):
 checks+=1
 if not ok:
  errors+=1
  if errors<15:printerr("FAIL ",label)
func _initialize():start.call_deferred()
func start():
 var quay=Quay.new()
 root.add_child(quay)
 test(quay.get_child_count()==0,"no scene before setup")
 quay.pose(.57)
 quay.after_rain(.68,.937)
 quay.setup()
 quay.setup()
 test(quay.get_child_count()==1,"idempotent build")
 test(quay.parts.size()==5,"five streams")
 test(not quay.is_processing(),"no automatic wind clock")
 for klass in ["Camera3D","Light3D","CollisionShape3D","WorldEnvironment","AnimationPlayer"]:
  test(quay.find_children("*",klass,true,false).is_empty(),"no "+klass)
 test(quay.timber!=quay.pennon,"only separate wind shader")
 test(is_equal_approx(quay.timber.get_shader_parameter("damp"),.68),"damp")
 test(is_equal_approx(quay.pennon.get_shader_parameter("breeze"),.937),"wind")
 for key in Quay.MAPS:
  var tex=quay.timber.get_shader_parameter(key)
  test(tex!=null and tex.get_width()==1024,"texture "+key)
 var face_count:=0
 for key in Quay.GROUPS:
  test(quay.parts.has(key),"stream "+key)
  if not quay.parts.has(key):continue
  var obj:MeshInstance3D=quay.parts[key]
  test(obj.transform==Transform3D.IDENTITY,"local pivot "+key)
  var g:Mesh=obj.mesh
  test(obj.material_override==(quay.pennon if key=="Wind" else quay.timber),"same bank "+key)
  test(g.get_surface_count()==1,"single draw "+key)
  var arrays=g.surface_get_arrays(0)
  var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
  var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
  var coords:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
  var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
  var elements:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
  var vcount=vertices.size()
  test(vcount==coords.size() and vcount==normals.size() and vcount==colors.size(),"attrs "+key)
  test(arrays[Mesh.ARRAY_TANGENT]!=null and arrays[Mesh.ARRAY_TANGENT].size()==vcount*4,"tangent "+key)
  var visible=0
  var loose=0
  var hidden=0
  var bad=0
  var posts:={}
  for i in range(vcount):
   var p=vertices[i]
   var channel=colors[i].r
   var code=roundi(channel*31.)
   var level=colors[i].a
   posts[code]=true
   if absf(float(code)-channel*31.)>.131:bad+=1
   if (absf(p.x)<2.299 and p.y>.07 and p.y<3.35):hidden+=1
   if absf(p.x)<1.9 and absf(p.z)<1.85 and p.y>.025 and p.y<3.45:visible+=1
   if key=="Wind" and level>.23:loose+=1
  print(key," ",vcount," vertices / ",elements.size()/3," faces / ",posts.size()," finishes / ",g.get_aabb())
  test(bad==0,"vertex role byte "+key)
  test(hidden==0,"open sightline "+key)
  test(visible==0,"table clearance "+key)
  if key=="Wind":test(loose>100,"loose hems")
  face_count+=elements.size()/3
 test(face_count>31000 and face_count<88000,"cutscene budget")
 print("PORTICO ",face_count," triangles")
 for time in [-12.79,-.001,.0,.11,.446,1.0,7.99,8.,33.4,117.8]:
  quay.pose(time)
  var phase=quay.pennon.get_shader_parameter("cycle")
  quay.pose(time+8.)
  test(is_equal_approx(phase,quay.pennon.get_shader_parameter("cycle")),"loop")
  test(is_equal_approx(phase,fposmod(time,8.)*(TAU/8.)),"absolute position")
 if quay.parts.has("Roof"):
  quay.canopy(false)
  test(not quay.parts.Roof.visible,"cutaway")
  quay.canopy(true)
  test(quay.parts.Roof.visible,"cover")
 quay.free()
 print("PIER ",checks," checks ",errors," failures")
 quit(int(errors>0))

