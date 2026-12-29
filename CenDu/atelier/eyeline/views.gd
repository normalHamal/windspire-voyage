## Native portrait / gallery front, blink, orbits and dialogue, no gameplay state.
extends SceneTree
const Stage=preload("res://folio/viewer.gd")
const Portrait=preload("res://world/portrait.gd")
const Residents=preload("res://world/locals.gd")
var viewer=Stage.new()
var cast=Portrait.new()
var saved:Dictionary={}
var destination:String
var draw:bool
var specs:Array=[
 ["day",.883,-21.,.039,.329,0,true],
 ["eyes",.883,0.,.016,.203,0,true],
 ["close",.063,0.,.016,.203,0,true],
 ["half",.114,0.,.016,.203,0,true],
 ["sidelit",1.46,26.,-.035,.217,1,true],
 ["orbit",.893,-53.,.065,.213,0,true],
 ["night",2.06,-15.,.07,.245,2,true],
 ["natural",.884,-21.,.023,.221,3,false],
 ["speak",.884,0.,.016,.203,0,true],
 ["shut3",.063,-39.,-.03,.203,0,true],
 ["low",.883,-21.,-.209,.203,0,true]
]
func _initialize():
 run.call_deferred()
func frame_of(t:Transform3D)->Array:
 var m=t.basis
 return [[m.x.x,m.y.x,m.z.x,t.origin.x],[m.x.y,m.y.y,m.z.y,t.origin.y],[m.x.z,m.y.z,m.z.z,t.origin.z],[0.,0.,0.,1.]]
func snapshot(path:String,camera:Camera3D,s:Skeleton3D,viewport:SubViewport):
 s.force_update_all_bone_transforms()
 camera.force_update_transform()
 camera.reset_physics_interpolation()
 var scope={}
 var eyes:=Vector3.ZERO
 for name in ["head","neck_01","eye_l","eye_r","lid_upper_l","lid_lower_l","lid_upper_r","lid_lower_r","face_corner_l","face_corner_r","face_cheek_l","face_cheek_r","face_brow_in_l","face_brow_in_r","face_brow_out_l","face_brow_out_r","face_ala_l","face_ala_r","face_jaw"]:
  var i=s.find_bone(name)
  if i<0:continue
  var pos=s.get_bone_global_pose(i)
  if name in ["eye_l","eye_r"]:eyes+=s.to_global(pos.origin)*.5
  scope[name]={"pose":frame_of(pos),"bind":frame_of(s.get_bone_global_rest(i))}
 var target=camera.global_position+camera.global_basis.x*camera.h_offset+camera.global_basis.y*camera.v_offset
 var offsets={}
 for key in ["eye_l","eye_r"]:
  var i=s.find_bone(key)
  var p=s.get_bone_global_pose(i)
  var ray=(p.basis*s.get_bone_global_rest(i).basis.inverse()).z.normalized()
  var sight=(s.to_local(target)-p.origin).normalized()
  offsets[key]=rad_to_deg(acos(clampf(ray.dot(sight),-1.,1.)))
 saved[path]={"skeleton":frame_of(s.global_transform),"scope":scope,"camera":frame_of(camera.get_camera_transform()),"fov":camera.fov,"centre":Array(PackedFloat32Array([eyes.x,eyes.y,eyes.z])),"offset":offsets}
 if not draw:return
 await process_frame
 for i in 2:RenderingServer.force_draw(false,1./60.)
 var frame=viewport.get_texture().get_image()
 assert(frame and frame.get_width()==viewport.size.x)
 assert(frame.save_png(destination.path_join(path+".png"))==OK)
func time_for(a,phase:float)->float:
 return (4.*(3.786+sin(a.offset)*.59)-a.offset+phase)/sqrt(a.pace)
func run():
 var args=OS.get_cmdline_user_args()
 assert(not args.is_empty())
 destination=args[0]
 draw=DisplayServer.get_name()!="headless"
 DirAccess.make_dir_recursive_absolute(destination)
 root.add_child(viewer)
 viewer.setup(Vector2i(1792,1248) if "study" in args else Vector2i(896,624))
 viewer.clean=true
 root.add_child(cast)
 cast.setup(848)
 var keys=Residents.TRAITS.keys()
 for id in keys:
  if args.size()>1 and not id in args and not "all" in args:continue
  viewer.select(id,0)
  if "reference" in args and viewer.get("visitor")!=null:
   viewer.visitor.clear()
   viewer.home(true)
  assert(not viewer.failed and viewer.actor.local_ready)
  var a=viewer.actor.local_actor
  viewer.frame(2,true)
  for spec in specs:
   if "dialogue" in args:continue
   if "study" in args and not spec[0] in ["eyes","close","half","day"]:continue
   if "narrow" in args and not spec[0] in ["day","eyes","close","shut3","low"]:continue
   if "quick" in args and not spec[0] in ["day","eyes","close"]:continue
   viewer.atmosphere(spec[5])
   viewer.clock=time_for(a,spec[1])
   viewer.gaze=spec[6]
   viewer.beat=1. if spec[0]=="speak" else -1.
   viewer._angle=deg_to_rad(spec[2])
   viewer._pitch=spec[3]
   viewer._zoom=spec[4]/viewer._default_span
   viewer.advance(0.)
   await snapshot(id+"_"+spec[0],viewer.lens,viewer.eyes,viewer)
  viewer.wipe()
  if "study" in args or "review" in args:
   print("OBSERVED ",id)
   await process_frame
   continue
  cast.size=Vector2i(848,848)
  cast.show_actor(id,true)
  var b=cast.actor.local_actor
  cast.time=time_for(b,.883)
  cast.sentence=1.176
  cast.advance(.0,true)
  await snapshot(id+"_talk",cast.camera,b.rig,cast)
  cast.size=Vector2i(804,804)
  cast.show_actor(id,false)
  cast.time=time_for(b,.883)
  cast.sentence=1.176
  cast.advance(.0,true)
  await snapshot(id+"_hud",cast.camera,b.rig,cast)
  cast.size=Vector2i(844,844)
  cast.show_actor(id,true)
  var period=3.786+sin(b.offset)*.59
  cast.time=(period*(1+floor(b.offset/period))+.882-b.offset)/sqrt(b.pace)
  cast.advance(.0,false)
  await snapshot(id+"_book",cast.camera,b.rig,cast)
  cast.release()
  await process_frame
  print("MEASURED ",id," ",saved[id+"_talk"].offset)
 viewer.free()
 cast.free()
 var out=FileAccess.open(destination.path_join("poses.json"),FileAccess.WRITE)
 out.store_string(JSON.stringify(saved,"",true,true))
 out.close()
 print("EYELINE ",saved.size()," samples, live ",draw)
 quit()

