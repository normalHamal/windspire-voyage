## Studio only. Render from a live instance of the game's gallery. The camera
## target and distance are measured in metres from the midpoint of the pupils.
extends SceneTree
const Budget=preload("res://world/rig_budget.gd")
const Gallery=preload("res://folio/viewer.gd")
var studio:=Gallery.new()
var labels=[
 ["turn",37.,.031,.451,-.017,0,1],
 ["forehead",17.,.233,.224,.078,0,1],
 ["day",14.,.043,.421,-.017,3,1],
 ["sideB",79.,.022,.55,-.059,0,1],
 ["awake",7.,.009,.432,-.021,0,1],
 ["harbor",-24.,.051,.443,-.02,0,2],
 ["glow",-28.,-.002,.451,-.032,1,1],
 ["veil",34.,.012,.445,-.027,2,1],
 ["dawn",-16.,.021,.439,-.025,3,1],
 ["ray",68.,-.057,.539,-.054,1,2],
 ["horizon",14.,.033,.737,-.105,0,1],
 ["eyesWide",.0,.009,.201,-.002,0,1],
 ["face",11.,.024,.397,-.017,0,1],
 ["glance",-22.,.038,.429,.002,1,8],
 ["normal",7.,.011,.298,-.029,0,5],
 ["eyes",9.,-.014,.151,-.003,0,1],
 ["crown",-16.,.213,.204,.082,0,1],
 ["lip",27.,-.029,.153,-.059,0,1],
 ["profile",-76.,.003,.445,-.032,3,1],
 ["side",56.,-.007,.317,-.004,0,2],
 ["back",-145.,.163,.568,-.059,3,1],
 ["eyeline",14.,.019,.082,-.006,1,2],
 ["pupil",10.,-.014,.057,-.002,0,3],
 ["irisR",0.,.015,.056,-.001,0,4],
 ["irisL",0.,.015,.056,-.001,0,4],
 ["irisRmoon",0.,.015,.056,-.001,2,4],
 ["irisLshade",0.,.015,.056,-.001,3,4],
 ["level",2.,-.015,.163,.0,0,4],
 ["steady",-13.,.011,.327,-.019,0,4],
 ["scalp",7.,.198,.128,.078,0,2],
 ["temple",47.,.19,.131,.043,0,2],
 ["eve",20.,-.129,.443,-.017,2,3],
 ["light",4.,.034,.452,-.054,3,3],
 ["three",-24.,.048,.335,-.015,0,2],
 ["regalia",16.,-.013,.657,-.079,0,3],
 ["left",-37.,.061,.328,-.018,0,3],
 ["tail",-127.,.206,.515,-.017,0,8],
 ["fall",-104.,.028,.554,-.067,3,1],
 ["knot",107.,.14,.203,.118,0,8],
 ["crest",139.,.398,.338,.049,1,3],
 ["train",175.,.13,.618,-.09,0,7],
 ["sweep",68.,.013,.614,-.093,0,6]]
var size_x:=1056
func _initialize():
 call_deferred("stage")
func stage():
 var args:=OS.get_cmdline_user_args()
 if OS.get_environment("CEN_FACE").is_valid_int():size_x=int(OS.get_environment("CEN_FACE"))
 Budget.style=1 if args.has("guyan") else 0
 root.add_child(studio)
 studio.setup(Vector2i(size_x,roundi(size_x*1.08)))
 studio.clean=true
 studio.select("hero",0)
 if args.has("jade"):
  studio.fighter.slots["护符"]="jade"
  studio.fighter.bag["jade"]=1
 var level:=int(OS.get_environment("LEVEL"))
 studio.actor.courier.budget.install(level)
 studio.actor.courier.budget.stream.upload()
 print("Budget ",level," style ",Budget.style," stream ",studio.actor.courier.budget.stream.active)
 if args.has("debug"):
  for ob in studio.actor.find_children("*","MeshInstance3D",true,false):
   if not ob.mesh is ArrayMesh or not ob.is_visible_in_tree():continue
   print("MESH ",ob.name," ",ob.mesh.resource_name," ",ob.is_visible_in_tree())
   if ob.mesh.get_surface_count()>26:continue
   for i in ob.mesh.get_surface_count():
    var m=ob.get_active_material(i)
    if not m: continue
    print("MAT ",i," ",m.resource_name," ",m.get_class()," ",ob.mesh.surface_get_array_len(i)," verts")
    if m is StandardMaterial3D:
     print(m.albedo_color," metallic ",m.metallic," rough ",m.roughness," vertex ",m.vertex_color_use_as_albedo," enabled ",m.normal_enabled," a ",m.transparency," ",m.albedo_texture," ",m.normal_texture)
 await process_frame
 var count=0
 if args.has("moods"):
  var angle:=float(OS.get_environment("LOOK")) if OS.get_environment("LOOK")!="" else 11.
  var light:=int(OS.get_environment("KEY_LIGHT"))
  for i in studio.acting.POSES.size():
   var name0:String=studio.acting.POSES[i].key
   studio.select("hero",0)
   studio.acting.next(i,true)
   shoot([name0,angle,.031,.385,-.031,light,4])
   for j in 2:
    RenderingServer.force_draw(false,1./60.)
    await process_frame
   var im:=studio.get_texture().get_image()
   assert(im.save_png(args[0]+"/"+name0+".png")==OK)
   print("POSE ",name0," ",im.get_size())
   count+=1
  studio.select("hero",0)
 if args.has("takes"):
  var courier=studio.actor.courier
  var skeleton=courier.skeleton
  var clips=[
    ["Run",7,78.],["Crouch_Idle",8,91.],["Sword_01",22,-54.],
    ["Cast_Sun",14,-93.],["Glide",7,112.],["Rise",14,-91.],
    ["Crouch_Walk",8,155.],["Sword_Combo",24,21.],["Death",50,81.],
    ["Idle",3,67.],["Run",17,-77.],["Roll",8,-95.]]
  for take in clips:
   if not courier.player.has_animation(take[0]):continue
   shoot(["live",take[2],.03,.643,.0,0,1])
   courier.player.play(take[0],0.)
   courier.player.seek(float(take[1])/30.,true)
   skeleton.force_update_all_bone_transforms()
   courier.shot=take[0]
   courier.tick=float(take[1])
   courier.gear.update_gear(studio.fighter,courier.shot,courier.tick)
   courier.quiver.advance(courier)
   courier.outfit.update_gear(studio.fighter,level<2)
   courier.brooch.update()
   courier.budget.fittings.apply()
   courier.budget.stream.upload()
   var pivot:Vector3=studio.anchor("head")
   var up:Vector3=Vector3.UP
   var forward=Vector3(sin(deg_to_rad(take[2])),.066,cos(deg_to_rad(take[2]))).normalized()
   var radius=.697*.5/tan(deg_to_rad(studio.lens.fov)*.5)
   studio.lens.position=pivot+radius*forward
   studio.lens.look_at(pivot,up)
   studio.lens.force_update_transform()
   studio.pupil.contour()
   for i in 3:
    RenderingServer.force_draw(false,1./60.)
    await process_frame
   var still:=studio.get_texture().get_image()
   assert(still.save_png(args[0]+"/"+take[0]+str(take[1])+".png")==OK)
   print("TAKE ",take[0]," ",take[1]," ",still.get_size())
   count+=1
 for q in labels:
  var key:String=q[0]
  if args.size()>1 and not key in args and not "all" in args:continue
  if args.size()==1 and count>=9:continue
  if "pin" in args:studio.select("hero",0)
  shoot(q)
  studio.actor.courier.budget.stream.upload()
  for i in 3:
   RenderingServer.force_draw(false,1./60.)
   await process_frame
  var im:=studio.get_texture().get_image()
  assert(im.save_png(args[0]+"/"+key+".png")==OK)
  print("PLATE ",key," ",im.get_size())
  count+=1
 studio.wipe()
 studio.free()
 await process_frame
 quit(0 if count>0 else 1)
func shoot(q:Array):
 studio._angle=deg_to_rad(q[1])
 studio._pitch=q[2]
 studio.atmosphere(q[5])
 studio._default_span=q[3]
 studio._aim=studio._eye_position+Vector3(.0,q[4],-.028 if q[3]<.239 else -.059)
 if absf(q[1])>90.:studio._aim.z-=.086
 if q[0] in ["knot","crest"]:studio._aim.z=-.108
 if q[0]=="pupil":studio._aim.x=.033
 if q[0].begins_with("iris"):studio._aim.x=.033 if q[0].begins_with("irisL") else -.033
 if q[0]=="temple":studio._aim.x=.051
 studio._span=studio._default_span
 studio._target=studio._aim
 studio._zoom=1.
 studio.clock=0.
 for i in q[6]:studio.advance(1./30.)
 studio.advance(.0)
 if q[0].begins_with("iris"):
  var point="eye_l" if q[0].begins_with("irisL") else "eye_r"
  var focus=studio.eyes.to_global(studio.eyes.get_bone_global_pose(studio.eyes.find_bone(point)).origin)
  studio._aim=focus+Vector3(.0,-.001,.01)
  studio._target=studio._aim
  studio.advance(.0)
 studio.lens.force_update_transform()
 studio.eyes.force_update_all_bone_transforms()

