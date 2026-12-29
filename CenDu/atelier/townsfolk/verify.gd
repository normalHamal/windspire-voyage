## Round-trip: native code and the imported, animated glTF run on separate rigs.
extends SceneTree
const C=preload("coach.gd")
const Local=preload("res://world/locals.gd")
const Iris=preload("res://world/iris.gd")
const Box=preload("res://folio/lightbox.gd")
var model:Node3D
var sk:Skeleton3D
var player:AnimationPlayer
var lens:Camera3D
var lights:Box
var failed:=false
var folder:String
var displays:=false
var schedule:Dictionary
var plate:SubViewport

func _initialize():
 call_deferred("check_cast")

func expect(ok:bool,problem:String):
 if not ok:
  push_error(problem)
  failed=true

func check_cast():
 var args:=OS.get_cmdline_user_args()
 folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 displays=DisplayServer.get_name()!="headless"
 if displays:
  lens=Camera3D.new()
  lights=Box.new()
  schedule=JSON.parse_string(FileAccess.get_file_as_string(args[2]))
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_DISABLED
  plate=SubViewport.new()
  root.add_child(plate)
  var size=int(args[3]) if args.size()>3 else root.size.y
  plate.size=Vector2i(size,size)
  plate.own_world_3d=true
  plate.msaa_3d=Viewport.MSAA_4X
  plate.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  plate.add_child(lens)
  plate.add_child(lights)
  lights.setup(lens)
  # A static backdrop isolates motion and texture differences for the test.
  var surface=lights.backdrop.material_override
  var frozen=surface.shader.duplicate()
  frozen.code=surface.shader.code.replace("TIME*.0037","0.0")
  surface.shader=frozen
  lights.key.directional_shadow_max_distance=6.
  lens.current=true
  lens.near=.018
  lens.fov=21.8
  print("Camera ",plate.size)
 var ids=Array(args[1].split(",")) if args.size()>1 else C.PARTS.keys()
 for who in ids:
  var path="res://company/"+who+".glb"
  if not ResourceLoader.exists(path):
   expect(false,"Missing imported GLB: "+path)
   continue
  model=load(path).instantiate()
  if displays:plate.add_child(model)
  else:root.add_child(model)
  sk=model.find_children("*","Skeleton3D",true,false)[0]
  var players=model.find_children("*","AnimationPlayer",true,false)
  if players.is_empty():
   expect(false,"No animation player: "+path);model.free();continue
  player=players[0]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  print(who," ",player.get_animation_list())
  var director=C.new(root,who)
  if displays:
   Local.Surface.prepare(model)
   Iris.coat(model)
   await stage(who,director)
  else:
   inspect(who,director)
  director.release()
  model.free()
  Local.Surface._surfaces.clear()
  Local.Surface._looks.clear()
  Iris.library.clear()
 print("End checks: ", "failed" if failed else "passed")
 quit(1 if failed else 0)

func animate(key:String,frame:int):
 if player.assigned_animation!=key:
  sk.reset_bone_poses()
  player.play(key)
 player.seek(frame*C.DT,true,true)
 sk.force_update_all_bone_transforms()

func inspect(who:String,director):
 var results={}
 var samples=0
 var max_distance:=.0
 var max_turn:=.0
 for key in C.CUTS:
  if not player.has_animation(key):
   expect(false,who+": imported clip missing "+key);continue
  var clip=player.get_animation(key)
  expect(absf(clip.length-8.)<.0001,who+" invalid duration "+key)
  director.begin(key)
  var other:Skeleton3D=director.sk
  var indexes=PackedInt32Array()
  for i in sk.get_bone_count():
   indexes.append(other.find_bone(sk.get_bone_name(i)))
  expect(-1 not in indexes and indexes.size()==other.get_bone_count(),who+" joint map")
  var p:=.0
  var a:=.0
  var worst:=""
  var before:=PackedVector3Array()
  var closed:=.0
  for frame in C.COUNT:
   director.evaluate(frame)
   other.force_update_all_bone_transforms()
   animate(key,frame)
   for i in sk.get_bone_count():
    var k:int=indexes[i]
    var desired:=other.get_bone_global_pose(k).origin
    var actual:=sk.get_bone_global_pose(i).origin
    if frame==0:before.append(actual)
    if frame+1==C.COUNT:closed=maxf(closed,actual.distance_to(before[i]))
    var d:=desired.distance_to(actual)
    if d>p:
     p=d
     worst="%s.%d"%[sk.get_bone_name(i),frame]
    var q:=sk.get_bone_pose_rotation(i)
    var v:=other.get_bone_pose_rotation(k)
    var angle:=2.*minf((q-v).length(),(q+v).length())
    a=maxf(a,angle)
    samples+=1
  if key.begins_with("Loop_"):expect(closed<.000002,who+" closure "+key+" "+str(closed*1000))
  expect(p<.00018 and a<.00022,"%s.%s error %.6f mm %.7f rad at %s"%[who,key,p*1000,a,worst])
  results[key]={"frames":C.COUNT,"tracks":clip.get_track_count(),"joints":indexes.size(),"worstJoint":worst,"tipErrorMM":p*1000.,"orientationErrorRadians":a,"startEndDistanceMM":closed*1000.}
  max_distance=maxf(max_distance,p)
  max_turn=maxf(max_turn,a)
  director.release()
 print("%s · %d joint samples · %.6f mm · %.7f rad"%[who,samples,max_distance*1000.,max_turn])
 var report=FileAccess.open(folder.path_join(who+".godot.json"),FileAccess.WRITE)
 report.store_string(JSON.stringify(results,"  ",false,true))
 report.close()

func stage(who:String,director):
 var extra=Local.new()
 plate.add_child(extra)
 var ok=extra.setup(who,true)
 expect(ok,who+" comparison rig")
 Iris.coat(extra)
 extra.hide()
 var entries:Array=schedule.get("default",[]).duplicate()
 entries.append_array(schedule.get(who,[]))
 for row in entries:
  var stem:String=row[0]
  var key:String=row[1]
  var frame:=int(row[2])
  var study:=bool(row[3])
  animate(key,frame)
  model.show()
  extra.hide()
  if study:
   director.begin(key)
   for j in frame+1:director.evaluate(j)
   for i in extra.rig.get_bone_count():
    var to=director.sk.find_bone(extra.rig.get_bone_name(i))
    extra.rig.set_bone_pose_rotation(i,director.sk.get_bone_pose_rotation(to))
   extra.rig.force_update_all_bone_transforms()
   director.release()
  var height:float=row[4]
  var heading:=deg_to_rad(float(row[5]))
  var rise:=deg_to_rad(float(row[6]))
  var anchor:=Vector3(float(row[7]),float(row[8]),float(row[9]))
  if row.size()>11 and row[11]=="eyes":
   var left:=sk.get_bone_global_pose(sk.find_bone("eye_l")).origin
   var right:=sk.get_bone_global_pose(sk.find_bone("eye_r")).origin
   anchor+=(left+right)*.5
  lights.set_mood(int(row[10]))
  var direction:=Vector3(sin(heading)*cos(rise),sin(rise),cos(heading)*cos(rise))
  lens.position=anchor+direction*height*.5/tan(deg_to_rad(lens.fov)*.5)
  lens.look_at(anchor,Vector3.UP)
  lens.force_update_transform()
  lens.reset_physics_interpolation()
  await process_frame
  var base:String=folder.path_join(who+"_"+stem)
  capture(base+".png")
  if study:
   model.hide()
   extra.show()
   await process_frame
   capture(base+"_live.png")
 print("Camera pairs/stills ",who," · ",entries.size())
 extra.free()

func capture(path:String):
 for i in 3:RenderingServer.force_draw(false,1./60.)
 var image:=plate.get_texture().get_image()
 expect(image.save_png(path)==OK,"Writing "+path)

