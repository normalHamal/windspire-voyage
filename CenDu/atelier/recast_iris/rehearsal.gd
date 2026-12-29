## Studio comparison of the actual gallery, not an alternate head rendering.
## Arguments OUTPUT WIDTH [label ...] [flat/nogaze/reverse] [guyan]
extends SceneTree
const Budget=preload("res://world/rig_budget.gd")
const Viewer=preload("res://folio/viewer.gd")
const TAKES=[
 ["straight",0.,.007,.321,-.017,0,0],
 ["window",15.,.041,.411,-.024,0,0],
 ["moon",13.,.011,.359,-.021,2,4],
 ["autumn",-13.,.023,.361,-.018,1,8],
 ["soft",-9.,.005,.364,-.018,3,1],
 ["talk",26.,.053,.344,-.017,0,3],
 ["flank",45.,.028,.392,-.022,0,7],
 ["profile",-66.,.023,.432,-.029,3,5],
 ["gaze",0.,.007,.141,-.003,0,0],
 ["gaze_near",8.,.023,.151,-.001,0,0],
 ["gaze_left",-16.,.025,.132,-.002,1,0],
 ["gaze_cool",13.,.024,.141,-.003,2,4],
 ["gaze_warm",-4.,.016,.141,-.003,1,3],
 ["gaze_soft",1.,.008,.141,-.003,3,1],
 ["full",3.,.037,1.995,-.794,0,0],
 ["chest",0.,.023,.695,-.19,0,0],
 ["eye_r",0.,.015,.049,-.001,0,0],
 ["eye_l",0.,.015,.049,-.001,0,0],
 ["eye_l_cool",0.,.015,.049,-.001,2,0],
 ["eye_l_sunset",0.,.015,.049,-.001,1,0],
 ["eye_r_dark",0.,.015,.049,-.001,3,3],
 ["edge",32.,.013,.145,-.003,0,0],
 ["unlit",0.,.015,.13,-.002,0,0],
 ["move",0.,.015,.129,-.002,0,0]
]
var test:=Viewer.new()
var args:PackedStringArray
var folder:String
var headless:bool
var notes=[]
var checks:=0
var fails:=0
var shadow:float=1.
var stain:Texture2D
func check(truth:bool,why:String):
 checks+=1
 if not truth:
  fails+=1
  push_error(why)
func _initialize():run.call_deferred()
func run():
 args=OS.get_cmdline_user_args()
 headless=DisplayServer.get_name()=="headless"
 folder=args[0]
 var width=int(args[1])
 DirAccess.make_dir_recursive_absolute(folder)
 Budget.style=1 if args.has("guyan") else 0
 root.add_child(test)
 test.setup(Vector2i(width,roundi(width*float(OS.get_environment("PLATE_SHAPE") if OS.has_environment("PLATE_SHAPE") else ".917"))))
 test.clean=true
 test.select("hero",0)
 await process_frame
 check(test.pupil.glasses.size()==1,"Sight was not fitted")
 if test.pupil.glasses.is_empty():
  finish()
  return
 var glass=test.pupil.glasses[0][4]
 print("Glass ",glass.shader.resource_path," pigment ",glass.get_shader_parameter("iris").get_size())
 var path=OS.get_environment("IRIS_PRINT")
 if path:
  var ink=Image.load_from_file(path)
  ink.generate_mipmaps()
  stain=ImageTexture.create_from_image(ink)
 if headless:
  test.studio.key.shadow_enabled=false
 if args.has("coverage"):
  for radius in [.071,.128,.302,.763,1.46,1.983]:
   for angle in range(-66,67,3):
    for pitch in [-.086,.0,.116]:
     acquire(["pose "+str(notes.size()),angle,pitch,radius,.0,0,0],false)
 elif args.has("steps"):
  for i in 31:
   var tag="step"+str(i).pad_zeros(2)
   acquire([tag,-16.+i*1.061,.009,.156,-.003,0,0],true)
   if not headless:await capture(tag)
 else:
  for q in TAKES:
   var label:String=q[0]
   if args.size()>2 and not args.has("all") and not args.has(label):continue
   acquire(q,true)
   if not headless:await capture(label)
 finish()
func finish():
 var f=FileAccess.open(folder.path_join("alignment.json"),FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(notes))
  f.close()
 print("EYES checked ",checks," failed ",fails," takes ",notes.size())
 test.wipe()
 test.free()
 quit(0 if notes.size()>0 and fails==0 else 1)
func capture(tag:String):
 for j in 2:
  RenderingServer.force_draw(false,.016)
  await process_frame
 var photo=test.get_texture().get_image()
 check(photo.save_png(folder.path_join(tag+".png"))==OK,tag+" save")
 print("Plate ",tag," ",photo.get_size())
func pair(p:Vector3)->Array:return [p.x,p.y,p.z]
func acquire(q:Array,reset:bool):
 if reset:test.select("hero",0)
 test.gaze=not args.has("nogaze")
 test.atmosphere(q[5])
 if int(q[6])>0:test.acting.next(q[6],true)
 test._angle=deg_to_rad(q[1])
 test._pitch=q[2]
 test._default_span=q[3]
 test._span=test._default_span
 test._aim=test._eye_position+Vector3(.0,q[4],-.024 if q[3]<.215 else -.058)
 test._target=test._aim
 test._zoom=1.
 test.clock=.0
 if reset:
  for j in 4:test.advance(1./30.)
 test.advance(.0)
 var rig:Skeleton3D=test.eyes
 var camera:Camera3D=test.lens
 if q[0].begins_with("eye_"):
  var k="eye_l" if q[0].begins_with("eye_l") else "eye_r"
  var middle=rig.to_global(rig.get_bone_global_pose(rig.find_bone(k)).origin)
  test._aim=middle+Vector3(.0,-.001,.008)
  test._target=test._aim
  test.advance(.0)
 camera.force_update_transform()
 camera.reset_physics_interpolation()
 rig.force_update_all_bone_transforms()
 var label:String=q[0]
 var lens:ShaderMaterial=test.pupil.glasses[0][4]
 if stain:lens.set_shader_parameter("iris",stain)
 var p=Vector4(1.306,.303,6.76,2.041)
 var bias=Vector2.ZERO
 var first=lens.shader.resource_path.ends_with("cornea.gdshader")
 if not first:
  if OS.has_environment("STAMP"):
   var s=OS.get_environment("STAMP").split(",")
   p=Vector4(float(s[0]),float(s[1]),float(s[2]),float(s[3]))
  lens.set_shader_parameter("print_mm",p)
  if OS.has_environment("SHIFT"):
   var coord=OS.get_environment("SHIFT").split(",")
   bias=Vector2(float(coord[0]),float(coord[1]))
   lens.set_shader_parameter("settle_mm",bias)
  if OS.has_environment("LENS"):
   var spec=OS.get_environment("LENS").split(",")
   lens.set_shader_parameter("focus_controls",Vector4(float(spec[0]),float(spec[1]),float(spec[2]),float(spec[3])))
  if OS.has_environment("STRENGTH"):
   lens.set_shader_parameter("glimmer",float(OS.get_environment("STRENGTH")))
 else:
  p=Vector4(.0,.0,6.243,2.34)
 var data={"frame":label,"watch":test.gaze,"turn":q[1],"tilt":q[2],"span":q[3],"light":q[5],"camera":pair(camera.global_position),"attention":test._attention}
 var clip=label=="unlit" or label=="move"
 for src in test.studio.find_children("*","DirectionalLight3D",true,false):
  src.visible=not clip or (label=="move" and src==test.studio.key)
 if label=="move":
  test.studio.key.position=Vector3(2.48,1.33,3.076)
  test.studio.key.look_at(Vector3.ZERO,Vector3.UP)
 var centre=Vector3.ZERO
 var points:Array[Vector3]=[]
 for l in ["eye_l","eye_r"]:
  var j=rig.find_bone(l)
  var pose=rig.get_bone_global_pose(j)
  var base=rig.get_bone_global_rest(j)
  var absolute=rig.global_transform*pose
  var at=absolute.origin
  var delta=(absolute.basis*base.basis.inverse()).orthonormalized()
  var projected=Vector3((.858-p.x-bias.x)*(1. if l=="eye_l" else -1.),.461-p.y-bias.y,18.156).normalized()
  if first:
   projected=Vector3(.048323,.0260521,.998492) if l=="eye_l" else Vector3(-.0492584,.0263138,.9984394)
  elif bias==Vector2.ZERO and absf(p.x-1.306)<.00001:
   projected=Vector3(-.0270418,.0090701,.9995932) if l=="eye_l" else Vector3(.0270931,.0099928,.999583)
  var axis=delta.z
  var centre_ray=(delta*projected).normalized()
  var toward=(camera.global_position-at).normalized()
  var xy=camera.unproject_position(at+centre_ray*.018165)
  var fix=rig.global_transform*rig.get_bone_global_pose(rig.find_bone("head"))
  var direction=rig.get_bone_global_rest(rig.find_bone("head")).basis*fix.basis.inverse()
  check(absf(axis.length()-1.)<.00001 and absf(centre_ray.length()-1.)<.00001,label+" unit")
  check(xy.is_finite()and centre_ray.is_finite(),label+" finite")
  data[l]={"ball":pair(at),"forward":pair(axis),"optical":pair(centre_ray),"toward":pair(toward),"projected":[xy.x,xy.y],"local":pair(direction*centre_ray)}
  centre+=.5*at
  points.append(centre_ray)
 data["distance"]=centre.distance_to(camera.global_position)
 data["convergence"]=rad_to_deg(points[0].angle_to(points[1]))
 notes.append(data)

