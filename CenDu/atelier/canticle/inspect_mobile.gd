## Cross-verify the assembled glTF in an empty game project. This exercises
## the actual generic glTF node hierarchy, not the production vertex shader.
extends SceneTree
var issues:=[]
var objects:={}
var count:=0
var peak_angle:=0.
var peak_mm:=0.
func check(state:bool,label:String):
 if not state and label not in issues:
  push_error(label)
  issues.append(label)
func _initialize():
 run.call_deferred()
func xyz(a:Array)->Vector3:return Vector3(a[0],a[1],a[2])
func run():
 var home:=OS.get_environment("CANTICLE_WORK")
 var file:=home+"/assembly/Canticle.glb"
 var book:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(home+"/assembly/book.json"))
 var poses:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(home+"/poses.json"))
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 var result:=doc.append_from_file(file,state)
 if result!=OK:
  push_error(error_string(result))
  quit(2)
  return
 var top:=doc.generate_scene(state)
 root.add_child(top)
 var meshes:=0
 var triangles:=0
 var surfaces:=0
 var materials:={}
 for item in [top]+top.find_children("*","Node3D",true,false):
  var tag:=String(item.name).left(2)
  if not tag.is_valid_int():continue
  var index:=int(tag)
  check(not objects.has(index),"Repeated node "+tag)
  objects[index]=item
  if item is MeshInstance3D:
   meshes+=1
   for k in item.mesh.get_surface_count():
    var block=item.mesh.surface_get_arrays(k)
    surfaces+=1
    var mat:BaseMaterial3D=item.mesh.surface_get_material(k)
    materials[mat.get_instance_id()]=true
    triangles+=block[Mesh.ARRAY_INDEX].size()/3
    check(mat.albedo_texture!=null and mat.normal_texture!=null,"Painted normals")
    check(block[Mesh.ARRAY_COLOR]!=null,"Local colour lost")
    check(block[Mesh.ARRAY_TEX_UV]!=null,"Coordinates lost")
    check(block[Mesh.ARRAY_NORMAL]!=null,"Normal attribute")
    check(block[Mesh.ARRAY_TANGENT]!=null,"Tangent attribute")
 check(meshes==48 and surfaces>=197 and materials.size()==14,"Mesh material inventory")
 check(triangles==21538,"Triangle count")
 check(objects.size()==65,"Hierarchy")
 if objects.size()!=65:
  print(objects.keys())
  quit(3)
  return
 var players:=top.find_children("*","AnimationPlayer",true,false)
 check(players.size()==1,"Animation mixer")
 var tracks:=players[0] as AnimationPlayer
 tracks.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var names:=tracks.get_animation_list()
 check(names.size()==2,"Two stories")
 for mode in ["moor","voices"]:
  if mode not in names:
   check(false,"Missing "+str(mode))
   continue
  var anim:=tracks.get_animation(mode)
  check(absf(anim.length-12.)<.00001,"Duration")
  check(anim.get_track_count()==15,"Channel count")
  tracks.play(mode)
  for i in range(361):
   tracks.seek(float(i)/30.,true)
   tracks.advance(0.)
   var ref:Array=poses.shots[mode][i][0]
   for q in book.nodes:
    var obj:Node3D=objects[int(q.id)]
    var lane:=int(q.slot)
    var path:=int(q.motion)
    if path==0 and i>0:continue
    var angle:=.0
    if path>0:angle=float(ref[lane][0])*(-1.27 if path==2 else 1.)
    var target:=Basis(Vector3.BACK,angle)
    var err:=obj.basis.x.distance_to(target.x)
    var delta:=obj.global_position.distance_to(xyz(q.pivot))
    peak_angle=maxf(peak_angle,err)
    peak_mm=maxf(peak_mm,delta*1000.)
    if path!=0:count+=1
 check(peak_mm<.023,"Displaced pivot")
 check(peak_angle<.000081,"Wrong rotation")
 check(count==10830,"Sample count")
 var info:={"nodes":objects.size(),"geometries":meshes,"surfaces":surfaces,"materials":materials.size(),
   "triangles":triangles,"takes":names,"checks":count,"axis_distance_mm":peak_mm,
   "unit_axis_delta":peak_angle,"errors":issues,"godot":Engine.get_version_info().string}
 print("MOBILE_CHECK ",JSON.stringify(info))
 var out:=FileAccess.open(home+"/mobile.json",FileAccess.WRITE)
 out.store_string(JSON.stringify(info,"  "))
 out.close()
 top.free()
 quit(0 if issues.is_empty() else 1)

