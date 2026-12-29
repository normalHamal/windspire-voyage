extends SceneTree
const Local=preload("res://world/locals.gd")
const Box=preload("res://world/lightbox.gd")
var actor:Local
var cam:=Camera3D.new()
var box:=Box.new()
var passes:=0
var failed:=0
func _initialize():
 call_deferred("sweep")
func assertion(ok:bool,label:String):
 passes+=1
 if not ok:
  print("FAIL ",label)
  failed+=1
func sweep():
 var values=OS.get_cmdline_user_args()
 var names=values[0].split(",") if values.size()>0 else Local.TRAITS.keys()
 var views=values[1].split(",") if values.size()>1 else ["face"]
 var prefix=values[2] if values.size()>2 else "casting"
 var canvas=DisplayServer.get_name()!="headless"
 root.add_child(cam)
 root.add_child(box)
 if canvas:box.setup(cam)
 cam.current=true
 cam.near=.02;cam.fov=21.8
 for id in names:
  actor=Local.new()
  root.add_child(actor)
  assertion(actor.setup(id,true),"loaded "+id)
  if not is_instance_valid(actor.rig):
   actor.free();continue
  var sk=actor.rig
  sk.force_update_all_bone_transforms()
  var eyes=sk.find_bone("eye_r")
  var chin=sk.find_bone("face_jaw")
  for name in ["head","neck_01","hair_01","lid_upper_r","eye_l","face_lip","face_cheek_l","face_jaw","face_corner_r","spine_01","hand_r"]:
   assertion(sk.find_bone(name)>=0,"missing joint "+name)
  if id=="nia":
   for k in ["bird_chest","bird_head","bird_tail"]:
    assertion(sk.find_bone(k)>-1,"falcon joint "+k)
   var head=sk.find_bone("bird_head")
   assertion(sk.get_bone_parent(head)==sk.find_bone("bird_chest"),"gaze attached to falcon body")
   actor.advance(0.,(.38/.831-actor.offset)/sqrt(actor.pace),0.,0.,0.,0.)
   var initial=sk.get_bone_pose_rotation(head)
   actor.advance(0.,(1.12/.831-actor.offset)/sqrt(actor.pace),0.,0.,0.,0.)
   assertion(sk.get_bone_pose_rotation(head).angle_to(initial)>.47,"falcon redirects gaze")
  var eye_bind=sk.get_bone_global_rest(eyes).origin
  var head_bind=sk.get_bone_global_rest(sk.find_bone("head")).origin
  assertion(eye_bind.y>=1.65 and eye_bind.y<1.81,"eye height "+id)
  var times:=[.0,.434,1.833,2.335,3.19,6.06,10.546,19.37,43.1,646.]
  for point in times:
   actor.advance(0.,point,cos(point)*1.17,sin(point)*.47,.857,.98)
   sk.force_update_all_bone_transforms()
   for j in sk.get_bone_count():
    var b=sk.get_bone_global_pose(j)
    assertion(b.is_finite() and absf(1.-b.basis.determinant())<.004,"bad skin transform "+id+sk.get_bone_name(j))
  var turn_time:float=(4.*(3.786+sin(actor.offset)*.59)-actor.offset+.061)/sqrt(actor.pace)
  actor.advance(0.,turn_time,0.,0.,0.,0.)
  var lid_idx=sk.find_bone("lid_upper_l")
  assertion(sk.get_bone_pose_rotation(lid_idx).angle_to(sk.get_bone_rest(lid_idx).basis.get_rotation_quaternion())>.32,"blink peak "+id)
  var bounds=AABB()
  var tris=0
  for part in actor.model.find_children("*","MeshInstance3D",true,false):
   bounds=bounds.merge(part.mesh.get_aabb())
   for j in part.mesh.get_surface_count():
    tris+=part.mesh.surface_get_array_index_len(j)/3
  print("Resident ",id," ",tris," tris ",sk.get_bone_count()," joints ",eye_bind," limits ",bounds)
  if canvas:
   for v in views:
    var t:float=turn_time+.751
    var y:=0.
    var pitch:=0.
    var angle:=0.
    var hand:=0.
    var speech:=0.
    var focus:=Vector3(.0,eye_bind.y-.022,eye_bind.z-.007)
    var height:=.451
    var el:=.032
    match v:
     "raw","clay","meshflat","skinlit":
      angle=32.
      height=.387
      for part in actor.model.find_children("*","MeshInstance3D",true,false):
       for j in part.mesh.get_surface_count():
        var mat=part.mesh.surface_get_material(j).duplicate()
        if v=="raw":mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
        if v=="clay" and mat.resource_name.begins_with("Complexion"):
         mat.albedo_texture=null
         mat.albedo_color=Color(.74,.69,.64);mat.roughness=.9;mat.metallic_specular=.1
        if v=="meshflat":
         mat.albedo_texture=null;mat.albedo_color=Color(.74,.69,.64);mat.roughness=.95;mat.metallic_specular=.064
         mat.vertex_color_use_as_albedo=false
        if v=="skinlit":mat.metallic_specular=0.;mat.roughness=.8
        part.set_surface_override_material(j,mat)
     "horse","perch","catch","return":
      var pos={"horse":.51,"perch":.63,"catch":1.61,"return":4.184}
      t=(pos[v]/.831-actor.offset)/sqrt(actor.pace)
      angle=-29. if v=="horse" else 13.
      height=.467
      focus=sk.get_bone_global_rest(sk.find_bone("bird_head")).origin+Vector3(0.,-.086,0.)
     "eye":
      height=.204
      focus.y+=.019
      focus.z+=.021
     "side":angle=-81.
     "back":angle=140.
     "quarter":angle=32.
     "close":
      height=.693;focus=Vector3(0,1.665,.06)
      y=-.147;hand=.643;speech=1.
     "blink":t=turn_time
     "talk":t=turn_time+.91;hand=.84;speech=1.;y=-.246;pitch=.038
     "body","gesture","rear","relax","profile":
      height=2.094;focus=Vector3(.0,.996,.0)
      if v=="gesture":hand=.891;speech=1.;angle=15.
      if v=="body":angle=-12.
      if v=="rear":angle=175.
      if v=="profile":angle=89.
     "cloth":height=1.34;focus=Vector3(.0,1.242,.0);angle=27.
     "three":angle=-36.;height=.873;focus=Vector3(0.,1.566,.054)
    actor.advance(0.,t,y,pitch,hand,speech)
    sk.force_update_all_bone_transforms()
    cam.position=focus+Vector3(sin(deg_to_rad(angle))*cos(el),sin(el),cos(deg_to_rad(angle))*cos(el))*height*.5/tan(deg_to_rad(cam.fov)*.5)
    cam.look_at(focus,Vector3.UP)
    await process_frame
    for i in 3:
     RenderingServer.force_draw(false,1./60.)
     await process_frame
    var dest="res://../shots/"+prefix+"_"+id+"_"+v+".png"
    var err=root.get_texture().get_image().save_png(ProjectSettings.globalize_path(dest))
    assertion(err==OK,"plate "+dest)
    print("Saved ",dest)
  actor.free()
 print("Cast checks ",passes," failed ",failed)
 quit(2 if failed else 0)

