## Open the actual shared World3D, third-person rigs, composition and HUD.
## No progression writes and no events are delivered to a physical device.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Vault=preload("res://core/vault.gd")

const DETAILS={
 "choir_e":[Vector3(89.672,14.048,-12.174),Vector3(73.9,12.2,-12.8),51.4],
 "choir_w":[Vector3(35.724,9.829,-17.174),Vector3(49.886,10.957,-13.1),54.2],
 "choir_s":[Vector3(45.673,12.327,11.241),Vector3(56.726,9.381,-5.43),56.1],
 "windows":[Vector3(51.991,1.648,74.782),Vector3(49.82,4.072,37.583),35.3],
 "seating":[Vector3(43.,-14.736,67.33),Vector3(46.,-6.7,34.),51.6],
 "plinth":[Vector3(37.883,-2.411,-19.947),Vector3(46.,-2.,-7.1),53.7],
 "frame":[Vector3(47.74,4.83,-8.631),Vector3(50.279,5.55,-8.),55.3],
 "panel":[Vector3(47.5,4.76,50.134),Vector3(46.,2.792,39.7),59.3],
 "aperture":[Vector3(39.354,-1.262,21.323),Vector3(35.771,-1.097,21.711),44.7],
 "wall":[Vector3(57.,4.4,61.),Vector3(54.,3.457,37.),54.2],
 "break":[Vector3(42.792,-.267,20.746),Vector3(56.,-.317,21.728),35.1],
 "cage":[Vector3(44.786,6.249,-8.237),Vector3(50.117,5.172,-8.),42.7],
 "stem":[Vector3(88.,-7.1,3.401),Vector3(64.72,-3.8,5.),52.6],
 "quarter":[Vector3(80.,12.,55.),Vector3(64.,-.4,35.),51.4],
 "tooth":[Vector3(70.,-1.,-37.),Vector3(62.,1.,-18.),62.],
 "southern":[Vector3(78.,10.,76.),Vector3(48.,-3.,33.4),52.],
 "underbell":[Vector3(33.,-7.,56.),Vector3(32.,-5.,36.),57.],
 "cistern":[Vector3(50.,-7.,56.),Vector3(47.,-6.,38.),56.],
 "east":[Vector3(93.,1.,19.),Vector3(70.,-3.,11.),64.],
 "far":[Vector3(96.,18.,53.),Vector3(55.,-.82,17.),51.],
 "high":[Vector3(91.,16.,-51.),Vector3(64.,3.,-15.),57.],
 "stern":[Vector3(60.,1.,-45.),Vector3(62.,3.,-19.),56.],
 "winch":[Vector3(35.,2.8,-21.),Vector3(49.,6.,-9.2),55.],
 "below":[Vector3(50.,-6.,11.),Vector3(63.,1.5,4.),56.2],
 "link":[Vector3(58.,-12.,4.7),Vector3(65.,-5.,16.),61.2],
 "slot":[Vector3(46.,-1.1,20.5),Vector3(36.,-.694,21.),54.8],
 "weir":[Vector3(48.,-.577,21.5),Vector3(56.,-.047,22.6),55.7],
 "nave":[Vector3(46.,-9.103,25.25),Vector3(34.,-1.889,25.25),57.3],
 "underside":[Vector3(44.,-19.,55.7),Vector3(44.,-7.,36.),52.8],
 "western":[Vector3(17.,-.618,43.3),Vector3(25.,1.35,28.),54.9],
 "whole":[Vector3(22.,29.,94.),Vector3(47.,-3.,11.),48.],
 "choir":[Vector3(37.,4.7,-2.),Vector3(54.,5.6,-13.),46.9],
 "cross":[Vector3(41.84,-1.44,32.28),Vector3(51.,-.641,34.3),52.7]}
var plane=SubViewport.new()
var field=Field.new()
var mixer=Field.Sound.new()
var ports=Field.Ports.new()
var sim
var seats=1
var opts=Vault.DEFAULTS.duplicate()
var tag=""
var series=[]
var cameras=[]
var index=-1
var cycle=0
var output=""
var survey=false
var checks=0
var failures=0
func _initialize():start.call_deferred()
func verify(ok,note):
 checks+=1
 if not ok:
  failures+=1
  if failures<7:print("FAIL ",note)
func start():
 var args=OS.get_cmdline_user_args()
 if args.is_empty():
  printerr("Expected a capture prefix, seat count, lens and output folder")
  quit(2)
  return
 tag=args[0]
 seats=int(args[1]) if args.size()>1 else 1
 var lens=args[2] if args.size()>2 else "show"
 if seats<1 or seats>4:
  quit(2)
  return
 opts.quality=2 if seats<3 else 1
 opts.music=0.
 opts.effects=0.
 opts.vibration=false
 var target=args[3] if args.size()>3 else ProjectSettings.globalize_path("res://../shots")
 DirAccess.make_dir_recursive_absolute(target)
 output=target.path_join(tag)
 root.add_child(mixer)
 mixer.setup(opts)
 plane.size=Vector2i(1024,576) if args.has('quick') else Vector2i(1600,900)
 plane.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 plane.own_world_3d=true
 root.add_child(plane)
 plane.add_child(field)
 ports.setup([-1,-2,1001,1002].slice(0,seats),opts)
 field.setup(opts,ports,mixer)
 sim=Field.J.new(seats)
 field.start(sim)
 field.set_screen("play")
 # The proof window is kept small, but the gameplay subviews render at full size.
 for v in field.views:v.vp.size=Vector2i(v.rect.size.round())
 verify(field.views.size()==seats,"active seats")

 var walk=[
  ["arrival",3.219,11.197,25.221,1.397,-.233,2],
  ["rim",3.09,16.286,25.383,2.163,-.463,2],
  ["bank",2.902,36.831,-7.541,1.601,.051,2,1.4],
  ["lower",2.914,42.949,-8.049,1.563,.127,2,1.4],
  ["rising",3.237,45.417,-8.04,1.722,.033,2,5.249],
  ["upper",3.123,45.496,-8.079,1.763,-.297,2,9.037],
  ["summit",3.276,50.748,-7.782,-2.811,-.579,2,10.2],
  ["belltower",3.841,61.591,-9.361,2.703,-.59,2,10.2],
  ["discharge",2.471,40.792,36.115,1.406,-.047,2],
  ["spill",3.952,49.841,36.057,-1.886,-.194,2],
  ["toward",3.065,42.099,22.233,-1.689,.087,2],
  ["cart",3.821,48.73,21.873,1.935,.241,2],
  ["inlet",2.36,51.227,29.431,1.408,.257,2],
  ["sluice",2.627,44.279,33.401,2.118,.183,2],
  ["amber",2.324,38.354,28.31,-1.678,.124,2],
  ["edge",3.551,45.375,25.721,1.092,-.533,2],
  ["rise",3.271,58.194,23.441,-1.136,-.489,2]]
 var close=[]
 for k in DETAILS:
  var north=k in ["choir_e","choir_w","choir_s","winch","high","stern","choir","below","east","link"]
  close.append([k,3.184,50.748 if north else 29.407,-7.782 if north else 27.053,.31,.413,2,5.116])
 if lens=="ports":series=close+walk
 if lens=="details":series=close
 if lens=="show":series=walk
 if lens=="survey":survey=true
 if lens in ["survey","first","study","east"]:
  if lens=="first":survey=true
  var keys=["southern","high","stem","panel","plinth","frame","aperture","wall","cage","seating","east","cistern","whole","below","far","winch","slot","weir","nave","stern","underside","western","cross"]
  keys+=["choir_e","choir_w","choir_s","windows"]
  if lens=="first":keys=["southern","east","high","far","whole","below","cistern","winch","weir","slot","cross"]
  if lens=="study":keys=["choir_e","choir_w","choir_s","windows","frame","cage","plinth","aperture","quarter","tooth","east","winch","below","underbell","slot","weir","cross"]
  if lens=="east":
   survey=true
   keys=["southern","whole","choir_e","choir_w","choir_s","windows","panel","stem","plinth","cage","frame","high","far"]
  for k in keys:
   for q in close:
    if q[0]==k:series.append(q)
  if lens=="first":series+=[walk[3],walk[4],walk[10],walk[12]]

 if lens=="stress":series=[walk[4],walk[0],walk[8],walk[12]]
 if lens=="found":series=[walk[0],walk[2],walk[4],walk[6],walk[8],walk[10],walk[11],walk[12],walk[13],walk[15]]
 if series.is_empty():
  printerr("Expected one of show, stress, study, survey, details, east or found")
  quit(2)
  return
 index=0
func apply(row:Array):
 var homes=[row,["herb",.0,-26.866,.486,-.591,-.136],["right",0.,3.211,22.291,.452,.129],["gate",.0,2.323,-34.973,2.559,.19]]
 sim.land.unlocked=row[6] if row.size()>6 else 0
 sim.land.elite_done=false
 sim.land.lift.h=row[7] if row.size()>7 else 1.4
 sim.land.landmarks.cage.pos.y=sim.land.lift.h
 sim.local_time=row[1]
 sim.combat=0
 field.editing=false
 for i in seats:
  var p=sim.players[i]
  var h=homes[i]
  p.pos=sim.land.position(h[2],h[3]);p.yaw=h[4];p.body_yaw=p.yaw;p.pitch=h[5]
  verify(p.pos.y>-20.,"camera on land "+h[0])
  if i==0 and not sim.land.passable(p.xy(),p.pos.y,.33,true):print("Reposition ",h[0])
  p.region=sim.land.region(p.xy())
  p.ground=sim.land.material(p.xy())
  field.views[i].rig.reset()
func vector(p:Vector3)->Array:
 return [p.x,p.y,p.z]
func finish():
 var f=FileAccess.open(output+".camera.json",FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(cameras,"  ",true,true)+"\n")
  f.close()
 else:verify(false,"camera appendix")
 print("Undercroft ",checks," checks ",failures," errors")
 index=-1
 quit(1 if failures else 0)
func _process(_dt):
 if index<0:return false
 if index>=series.size():
  finish()
  return false
 var row=series[index]
 if cycle==0:apply(row)
 if survey and index==0 and cycle==0:
  for n in field.sky.find_children("*","GeometryInstance3D",true,false):n.hide()
  field.sky.environment.environment.fog_enabled=false
  field.views[0].cam.environment.fog_enabled=false
  field.stage.boroughs.hide()
 field.draw_frame(1./60.,.0)
 if survey and not DETAILS.has(row[0]):
  for n in field.sky.find_children("*","GeometryInstance3D",true,false):n.show()
  field.sky.environment.environment.fog_enabled=true
  field.views[0].cam.environment.fog_enabled=true
  field.stage.boroughs.show()
  survey=false
 if DETAILS.has(row[0]):
  var spec=DETAILS[row[0]]
  var proof:Camera3D=field.views[0].cam
  proof.global_position=spec[0]
  proof.far=268.
  proof.look_at(spec[1])
  proof.fov=spec[2]
 RenderingServer.force_draw(false,1./60.)
 if cycle==(2 if plane.size.x<1200 else 4):
  var camera:Camera3D=field.views[0].cam
  var viewport:SubViewport=field.views[0].vp
  var draw=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
  var prim=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
  print(row[0]," at ",sim.local_time,"  camera ",camera.global_position,"  calls ",draw,"  prims ",prim)
  var p=sim.players[0]
  var counts=[]
  for player in field.views:
   var port:SubViewport=player.vp
   var d=port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   var q=port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
   counts.append({"camera":vector(player.cam.global_position),"forward":vector(-player.cam.global_basis.z),
    "draws":d,"primitives":q})
  cameras.append({"ports":counts,"shot":row[0],"seconds":sim.local_time,"position":vector(p.pos),
   "yaw":p.yaw,"pitch":p.pitch,"ground":p.ground,"passable":sim.land.passable(p.xy(),p.pos.y,.33,true),
   "lift":sim.land.lift.h,"unlocked":sim.land.unlocked,"elite":sim.land.elite_done,"camera":vector(camera.global_position),
   "forward":vector(-camera.global_basis.z),"fov":camera.fov,"draws":draw,"primitives":prim})
  var shot=viewport.get_texture().get_image() if DETAILS.has(row[0]) else plane.get_texture().get_image()
  verify(shot.save_png(output+"_"+row[0]+".png")==OK,"capture")
  verify(shot.get_size()==plane.size,"resolution")
  cycle=-1
  index+=1
 cycle+=1
 return false


