## Offline camera pass over the actual playable Lab actor. No input or HUD.
extends SceneTree
const Stage=preload("res://Lab.tscn")
var graph:=SubViewport.new()
var lab=Stage.instantiate()
var footmarks:=[[],[]]
func setup_contacts():
 # The floor receives the original studio key. Use two tight, joint-bound
 # occlusion lobes on each sole in addition to the wide body shadow.
 for i in 2:
  for part in ["foot","ball"]:
   var mark:MeshInstance3D=lab.studio.shadow.duplicate()
   mark.material_override=mark.material_override.duplicate()
   mark.mesh=PlaneMesh.new()
   mark.mesh.size=Vector2(.311,.315) if part=="foot" else Vector2(.301,.382)
   lab.studio.add_child(mark)
   footmarks[i].append(mark)
func update_contacts(rig:Skeleton3D):
 var hip:=rig.get_bone_global_pose(rig.find_bone("pelvis")).origin
 var shadow:MeshInstance3D=lab.studio.shadow
 shadow.position=Vector3(hip.x+.041,.0001,hip.z+.03)
 shadow.material_override.albedo_color=Color(1,1,1,clampf(.837-(hip.y-.952)*1.2,.13,.926))
 for i in 2:
  var side:="_l" if i==0 else "_r"
  var heel:=rig.get_bone_global_pose(rig.find_bone("foot"+side)).origin
  var toe:=rig.get_bone_global_pose(rig.find_bone("ball"+side)).origin
  var shaft:=toe-heel
  for k in 2:
   var point:=heel+shaft*(-.019 if k==0 else 1.084)
   var lift:=point.y-(.103 if k==0 else .054)
   var obj:MeshInstance3D=footmarks[i][k]
   obj.position=Vector3(point.x,.0003,point.z)
   obj.rotation.y=atan2(shaft.x,shaft.z)
   obj.material_override.albedo_color=Color(1.,1.,1.,.804*(1.-smoothstep(0.,.19,lift)))
func save_plate(im:Image,plan:Dictionary,index:int)->bool:
 if not im or im.get_size()!=graph.size:return false
 var raw:bool=plan.format=="ppm"
 var name0:String=plan.directory+"/%05d."%index+plan.format
 var part:String=plan.directory+"/partial."+plan.format
 if raw:
  # P6 is accepted directly by the image2 demuxer. No lossy intermediate
  # or background compressor is needed for a resumable take.
  im.convert(Image.FORMAT_RGB8)
  var fp:=FileAccess.open(part,FileAccess.WRITE)
  if not fp:return false
  fp.store_string("P6\n%d %d\n255\n"%[graph.size.x,graph.size.y])
  if not fp.store_buffer(im.get_data()):return false
  fp.close()
 elif im.save_png(part)!=OK:return false
 return DirAccess.rename_absolute(part,name0)==OK
func _initialize():
 call_deferred("take")
func take():
 var plan=JSON.parse_string(FileAccess.get_file_as_string(OS.get_cmdline_user_args()[0]))
 graph.size=Vector2i(int(plan.w),int(plan.h))
 graph.world_3d=World3D.new()
 graph.render_target_update_mode=SubViewport.UPDATE_DISABLED
 graph.msaa_3d=Viewport.MSAA_4X
 root.add_child(graph)
 graph.add_child(lab)
 lab.set_process(false)
 lab.set_process_input(false)
 lab.sound.mute(true)
 lab.ribbon.hide()
 lab.hud.hide()
 lab.minimal=true
 setup_contacts()
 var plate:ShaderMaterial=lab.studio.backdrop.material_override
 var shader:=Shader.new()
 shader.code=plate.shader.code.replace("shader_type spatial;","shader_type spatial;\nuniform float take_seconds;").replace("TIME*","take_seconds*")
 plate.shader=shader
 lab.studio.set_mood(0)
 lab.studio.key.directional_shadow_max_distance=12.8
 lab.camera.make_current()
 if lab.coiffure!=0 or lab.pupil.glasses.size()!=1 or lab.skeleton.get_bone_count()!=91:
  push_error("Missing Fuyun actor, eye shader or 91-joint bind")
  quit(2)
  return
 print("CAMERA ",graph.size," cuts ",plan.frames.size()," eyes ",lab.pupil.glasses.size()," look ",lab.COIFFURES[lab.coiffure])
 await process_frame
 var count=0
 var prev=""
 var begin=Time.get_ticks_msec()
 for p in plan.frames:
  var index=int(p[0])
  var clip:String=p[2]
  var tick:float=p[3]
  lab.play_clip(clip,tick)
  var cam:Camera3D=lab.camera
  var aim:=Vector3(p[4],p[5],p[6])
  var az=deg_to_rad(p[7])
  var el=deg_to_rad(p[8])
  var span:float=p[9]
  var focal:float=p[10]
  var offset:float=p[11]
  var radius:float=span*focal/27.
  var extent:float=.037*27./focal
  cam.set_frustum(extent,Vector2(offset*extent,0.),.037,120.)
  cam.position=aim+Vector3(sin(az)*cos(el),sin(el),cos(az)*cos(el))*radius
  cam.look_at(aim,Vector3.UP)
  lab.lens_gaze=p[1] in ["Name","Farewell"]
  lab.fixate(0.)
  lab.pupil.contour()
  var sk:Skeleton3D=lab.skeleton
  sk.force_update_all_bone_transforms()
  update_contacts(sk)
  plate.set_shader_parameter("take_seconds",float(index)/30.)
  cam.force_update_transform()
  await process_frame
  for j in (3 if count==0 else 1):
   graph.render_target_update_mode=SubViewport.UPDATE_ONCE
   RenderingServer.force_draw(false,1./30.)
  var im:=graph.get_texture().get_image()
  if not save_plate(im,plan,index):
   push_error("Lost frame "+str(index))
   quit(4)
   return
  count+=1
  if count%15==0 or prev!=p[1] or plan.frames.size()<40:print("SHOT ",index,"  ",p[1],"  ",clip," ",tick," in ",Time.get_ticks_msec()-begin,"ms")
  prev=p[1]
 print("DONE ",count)
 graph.free()
 await process_frame
 quit(0)
