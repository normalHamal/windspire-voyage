## Load the exported binary in a standalone, empty Godot project. No editor
## import cache is read or written. Headless scene playback covers all ticks.
extends SceneTree

var objects:={}
var bad:=[]
func check(good:bool,why:String):
 if not good:
  bad.append(why)
  push_error(why)
func _initialize():
 run.call_deferred()

func vector(a:Array)->Vector3:
 return Vector3(a[0],a[1],a[2])

func run():
 var path:=OS.get_cmdline_user_args()
 if path.size()!=3:
  push_error("Expected GLB, layout.json and report path")
  quit(1)
  return
 var layout:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path[1]))
 var reader:=GLTFDocument.new()
 var state:=GLTFState.new()
 var code:=reader.append_from_file(path[0],state)
 if code!=OK:
  push_error(error_string(code))
  quit(1)
  return
 var top:=reader.generate_scene(state)
 root.add_child(top)
 var tracks:AnimationPlayer=top.find_children("*","AnimationPlayer",true,false)[0]
 var clips=tracks.get_animation_list()
 print("Import ",clips)
 check(clips.size()==1,"Expected one combined action")
 var triangles:=0
 var models:=0
 var banks:={}
 for node in top.find_children("*","Node3D",true,false):
  var title:=String(node.name)
  if title.left(3).is_valid_int():
   var idx:=int(title.left(3))
   check(not objects.has(idx),"Duplicate node "+title)
   objects[idx]=node
  if node is MeshInstance3D:
   models+=1
   var id:int=node.mesh.get_instance_id()
   if not banks.has(id):
    var mesh:Mesh=node.mesh
    var tris:=0
    for j in mesh.get_surface_count():
     var a:=mesh.surface_get_arrays(j)
     check(a[Mesh.ARRAY_VERTEX]!=null,"Empty surface "+title)
     check(a[Mesh.ARRAY_COLOR]!=null,"Missing tint "+title)
     check(a[Mesh.ARRAY_NORMAL]!=null,"Missing normals "+title)
     if a[Mesh.ARRAY_INDEX]!=null:tris+=a[Mesh.ARRAY_INDEX].size()/3
     else:tris+=a[Mesh.ARRAY_VERTEX].size()/3
    banks[id]=tris
   triangles+=banks[id]
 check(triangles>812000,"Triangle count")
 var clip:Animation=tracks.get_animation(clips[0])
 check(absf(clip.length-12.)<.000001,"Incorrect duration")
 tracks.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 tracks.play(clips[0])
 var max_mm:=0.
 var max_h:=0.
 var count:=0
 var max_boulder:=0.
 var markers:Dictionary=layout.anchors
 for i in 361:
  var time:=float(i)/30.
  tracks.seek(time,true)
  tracks.advance(0.)
  var record:Dictionary=layout.frames[i]
  for key in ["swing2","swing3","swing4"]:
   var node:Node3D=objects[int(markers[key].joint)]
   var p:=node.global_transform*Vector3(0.,-4.15,0.)
   var wanted:=vector(record.heads[key])
   max_mm=maxf(max_mm,p.distance_to(wanted)*1000.)
   count+=1
  var elevator:Node3D=objects[int(markers.cage.id)]
  max_h=maxf(max_h,absf(elevator.global_position.y-float(record.lift))*1000.)
  if record.show:
   var roll:Node3D=objects[int(markers.roller.id)]
   max_boulder=maxf(max_boulder,roll.global_position.distance_to(vector(record.roller))*1000.)
 check(max_mm<.116,"Socket playback error %.7f mm"%max_mm)
 check(max_h<.116,"Lift playback error %.7f mm"%max_h)
 check(max_boulder<.224,"Roller playback error %.7f mm"%max_boulder)
 var report:={"frames":361,"socket_checks":count,"socket_mm":max_mm,"cage_mm":max_h,"roller_mm":max_boulder,
   "meshes":banks.size(),"triangles":triangles,"mesh_instances":models,"parts":objects.size(),
   "tracks":clip.get_track_count(),"errors":bad,"version":Engine.get_version_info().string}
 print("ENGINE_TEST ",JSON.stringify(report))
 var f=FileAccess.open(path[2],FileAccess.WRITE)
 f.store_string(JSON.stringify(report,"\t"))
 f.close()
 top.free()
 quit(0 if bad.is_empty() else 1)

