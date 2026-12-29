## Open the actual shared World3D, third-person rigs, composition and HUD.
## No progression writes and no events are delivered to a physical device.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Vault=preload("res://core/vault.gd")
const DETAILS={
 "hub":[Vector3(.61,6.771,-10.864),Vector3(0.,7.038,-13.708),37.4],
 "spindle":[Vector3(2.474,6.237,-13.607),Vector3(.0,7.033,-14.576),44.8],
 "backplate":[Vector3(-2.126,6.801,-17.003),Vector3(.0,7.041,-14.717),45.6],
 "throw":[Vector3(-1.037,7.127,-17.964),Vector3(.0,7.712,-20.832),41.3],
 "cornerstone":[Vector3(5.236,11.431,-34.884),Vector3(7.292,10.962,-31.24),35.3],
 "bracket":[Vector3(-7.316,11.191,-42.364),Vector3(-9.052,10.839,-45.159),39.3],
 "lights":[Vector3(-.323,10.469,-34.156),Vector3(.0,12.921,-38.),55.7],
 "collar":[Vector3(-1.031,14.265,-35.866),Vector3(.0,14.474,-38.),46.3],
 "body":[Vector3(1.669,6.054,-37.061),Vector3(4.693,6.743,-37.909),43.1],
 "flight":[Vector3(-1.786,6.351,-38.814),Vector3(-4.693,6.706,-37.917),43.9],
 "votive":[Vector3(7.132,4.503,-37.416),Vector3(10.189,4.489,-37.915),35.3],
 "base":[Vector3(-2.732,4.048,-35.316),Vector3(-4.726,3.937,-37.461),41.1],
 "window":[Vector3(-6.765,9.316,-34.691),Vector3(-10.13,9.34,-35.328),51.3],
 "soffit":[Vector3(3.416,10.477,-35.112),Vector3(.0,14.615,-38.),63.6]}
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
  printerr("Expected a capture prefix, seat count and show, stress or details")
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
 plane.size=Vector2i(1600,900)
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
 if lens=="show":
  series=[
   ["axle",3.141,-.186,-12.021,.051,.452,2],
   ["hammer",3.138,.374,-18.437,-.029,.327,2],
   ["bridgeback",2.857,.122,-26.831,3.211,.178,2],
   ["measure",3.648,.057,-11.643,.219,.472,2],
   ["chain",2.475,.273,-17.828,.122,.478,2],
   ["cap",3.118,.184,-18.733,-.113,.454,2],
   ["warden",3.22,2.475,-32.78,1.231,.016,2],
   ["dispatch",3.693,-2.22,-42.441,-1.718,.018,2],
   ["sight",4.066,2.942,-35.411,1.017,.027,2],
   ["eagle",2.713,-2.622,-40.158,-1.98,.157,2],
   ["clerestory",3.247,7.168,-34.496,1.353,.514,2],
   ["register",2.656,-7.652,-35.455,-1.769,-.013,2],
   ["front",3.31,-.067,-32.151,-.324,.093,2],
   ["vault",3.163,.156,-33.541,-.027,.897,2],
   ["hearth",1.585,-.231,-34.426,-.176,.824,2],
   ["bishop",1.717,-1.375,-42.829,2.849,.772,2],
   ["archivolt",3.728,1.726,-41.317,2.641,.876,2],
   ["steeple",4.131,-2.423,-41.217,-2.281,.729,2],
   ["rose",4.325,-.112,-36.158,.726,1.081,2],
   ["south",3.796,-.764,-44.474,2.94,.463,2],
   ["headroom",3.181,2.451,-34.021,.622,.683,2],
   ["shoe",1.937,-.371,-32.974,-.847,.511,2]]
 if lens=="stress":
  series=[
   ["hammer",3.138,.374,-18.437,-.029,.327,2],
   ["sight",4.066,2.942,-35.411,1.017,.027,2],
   ["bishop",1.717,-1.375,-42.829,2.849,.772,2],
   ["relief",3.512,-6.172,-42.159,-1.719,.107,2]]
 if lens=="details":
  series=[]
  for k in DETAILS:
   if k in ["hub","spindle","backplate","throw"]:series.append([k,3.198,.113,-16.427,.0,.413,2])
   else:series.append([k,3.947,.0,-33.727,.0,.547,2])
 if series.is_empty():
  printerr("Expected one of show, stress or details")
  quit(2)
  return
 index=0
func apply(row:Array):
 var homes=[row,["herb",.0,-26.866,.486,-.591,-.136],["right",0.,3.211,22.291,.452,.129],["gate",.0,2.323,-34.973,2.559,.19]]
 sim.land.unlocked=row[6] if row.size()>6 else 0
 sim.land.elite_done=false
 sim.local_time=row[1]
 sim.combat=0
 field.editing=false
 for i in seats:
  var p=sim.players[i]
  var h=homes[i]
  p.pos=sim.land.position(h[2],h[3]);p.yaw=h[4];p.body_yaw=p.yaw;p.pitch=h[5]
  verify(p.pos.y>-20.,"camera on land "+h[0])
  if i==0:verify(sim.land.passable(p.xy(),p.pos.y,.33,true),"route clear "+h[0])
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
 print("Arcade ",checks," checks ",failures," errors")
 index=-1
 quit(1 if failures else 0)
func _process(_dt):
 if index<0:return false
 if index>=series.size():
  finish()
  return false
 var row=series[index]
 if cycle==0:apply(row)
 field.draw_frame(1./60.,.0)
 if DETAILS.has(row[0]):
  var spec=DETAILS[row[0]]
  var proof:Camera3D=field.views[0].cam
  proof.global_position=spec[0]
  proof.look_at(spec[1])
  proof.fov=spec[2]
 RenderingServer.force_draw(false,1./60.)
 if cycle==4:
  var camera:Camera3D=field.views[0].cam
  var viewport:SubViewport=field.views[0].vp
  var draw=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
  var prim=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
  print(row[0]," at ",sim.local_time,"  camera ",camera.global_position,"  calls ",draw,"  prims ",prim)
  var p=sim.players[0]
  cameras.append({"shot":row[0],"seconds":sim.local_time,"position":vector(p.pos),
   "yaw":p.yaw,"pitch":p.pitch,"ground":p.ground,"passable":sim.land.passable(p.xy(),p.pos.y,.33,true),
   "unlocked":sim.land.unlocked,"elite":sim.land.elite_done,"camera":vector(camera.global_position),
   "forward":vector(-camera.global_basis.z),"fov":camera.fov,"draws":draw,"primitives":prim})
  var shot=viewport.get_texture().get_image() if DETAILS.has(row[0]) else plane.get_texture().get_image()
  verify(shot.save_png(output+"_"+row[0]+".png")==OK,"capture")
  verify(shot.get_size()==plane.size,"resolution")
  cycle=-1
  index+=1
 cycle+=1
 return false

