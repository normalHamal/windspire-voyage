## Re-import the portable actor without the game's animation or equipment
## scripts. Use the same four studio lights on every shot, with no HUD.
extends SceneTree
const Placard=preload("res://folio/lightbox.gd")
const Materials=preload("res://Kit/kit.gd")
func _initialize():call_deferred("photograph")
func photograph():
 var argv:=OS.get_cmdline_user_args()
 var project:=argv[0]
 var src:=project+"/model/Stage/"
 var dir:=project+"/.work/stage/"+argv[1]+"/"
 DirAccess.make_dir_recursive_absolute(dir)
 var shots=JSON.parse_string(FileAccess.get_file_as_string(src+"CenDu.Stage.json")).clips
 var glb:=src+"CenDu.Stage.glb"
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 if doc.append_from_file(glb,state)!=OK:quit(2);return
 var rig:=doc.generate_scene(state,30.,false,false)
 if not rig:quit(2);return
 var viewport:=SubViewport.new()
 var w:=int(argv[2])
 viewport.size=Vector2i(w,w*9/16)
 viewport.world_3d=World3D.new()
 viewport.msaa_3d=Viewport.MSAA_4X
 viewport.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(viewport)
 viewport.add_child(rig)
 var sk:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
 var cam:Camera3D=rig.find_children("*","Camera3D",true,false)[0]
 var player:AnimationPlayer=rig.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var links=rig.find_children("*","BoneAttachment3D",true,false)
 for o in rig.find_children("*","MeshInstance3D",true,false):
  if o.skin and "CenDu |" in o.mesh.resource_name:
   o.mesh=preload("res://world/performer.gd").mesh_for(o.mesh,0)
  elif o.mesh.surface_get_arrays(0)[Mesh.ARRAY_COLOR]!=null and not o.skin:
   o.mesh=Materials._for_renderer(o.mesh)
 preload("res://world/iris.gd").coat(rig)
 var pupil=preload("res://visage/pupil.gd").new()
 pupil.install(rig,0,true)
 pupil.light(0,true)
 if pupil.glasses.size()!=1:
  push_error("Missing iris material on the portable actor")
  quit(4)
  return
 var studio:=Placard.new()
 viewport.add_child(studio)
 cam.make_current()
 studio.setup(cam)
 studio.set_mood(0)
 print( "Plate ",viewport.size," / ",cam.fov,"°")
 await process_frame
 for key in shots:
  if argv.size()>3 and not argv.has(key):continue
  var who=shots[key]
  player.play(key,0.)
  player.seek(float(who.moment)/30.,true)
  sk.force_update_all_bone_transforms()
  for o in links:o.on_skeleton_update()
  pupil.contour()
  studio.shadow.visible=not key in ["Jump","Airborne","Glide"]
  await process_frame
  RenderingServer.force_draw(false,1./60.)
  RenderingServer.force_draw(false,1./60.)
  var im:=viewport.get_texture().get_image()
  if not im or im.save_png(dir+key+".png")!=OK:quit(3);return
  print(key," / ",who.moment," ",im.get_size())
  player.stop(true)
 pupil.clear()
 viewport.free()
 await process_frame
 quit()

