## Isolated playtest and optional free-lens inspection. All geometry and
## lighting belong to the actual campaign. No user directory is read or saved.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Vault=preload("res://core/vault.gd")

# XYZ world position, subject and vertical FOV.
const DETAILS={
 "bearing":[Vector3(49.143,16.783,-3.584),Vector3(45.611,15.83,-6.028),37.8],
 "pulley":[Vector3(46.517,16.388,-3.958),Vector3(45.598,15.929,-5.993),37.8],
 "top":[Vector3(39.739,18.682,-13.713),Vector3(45.2,15.86,-7.392),43.51],
 "shaft":[Vector3(36.417,7.605,-19.273),Vector3(45.482,8.719,-8.352),58.3],
 "scale":[Vector3(38.161,12.47,-1.27),Vector3(45.671,9.74,-7.693),41.1],
 "hanging":[Vector3(41.297,6.896,-2.377),Vector3(45.723,7.212,-7.313),45.31],
 "front":[Vector3(40.478,8.08,-6.457),Vector3(45.387,7.112,-8.187),45.51],
 "back":[Vector3(44.763,7.34,-4.102),Vector3(45.565,7.445,-5.885),42.12],
 "cabin":[Vector3(43.061,6.716,-7.625),Vector3(45.416,6.395,-8.068),57.39],
 "edge":[Vector3(41.699,4.697,-11.319),Vector3(42.947,1.367,-9.261),29.83],
 "button":[Vector3(43.259,2.744,-5.119),Vector3(42.18,2.047,-6.561),42.4],
 "red":[Vector3(50.891,11.683,-6.538),Vector3(52.683,11.071,-7.582),46.7],
 "wheel":[Vector3(58.812,11.927,-17.432),Vector3(56.774,11.166,-18.356),43.2],
 "stopped":[Vector3(58.812,11.927,-17.432),Vector3(56.774,11.166,-18.356),43.2],
 "lock":[Vector3(68.444,4.629,24.352),Vector3(70.514,4.101,25.655),41.7],
 "trigger":[Vector3(32.219,3.482,26.812),Vector3(30.516,1.279,25.269),46.51],
 "magazine":[Vector3(29.624,2.689,19.171),Vector3(30.606,2.232,17.107),46.57],
 "primed":[Vector3(29.624,2.689,19.171),Vector3(30.606,2.232,17.107),46.57],
 "forge":[Vector3(70.436,5.31,22.48),Vector3(73.05,4.175,23.62),41.58],
 "choir":[Vector3(57.108,12.157,-19.791),Vector3(58.631,11.174,-22.012),41.61],
 "throat":[Vector3(29.961,2.329,17.988),Vector3(30.501,2.24,17.247),42.7],
 "west":[Vector3(37.136,-1.091,21.873),Vector3(37.05,-.695,19.044),59.71],
 "east":[Vector3(55.023,.232,27.431),Vector3(54.93,.252,31.651),63.51],
 "repair":[Vector3(55.041,2.653,29.893),Vector3(55.231,2.671,31.848),47.14],
 "flask":[Vector3(37.422,-.254,20.772),Vector3(36.788,-.362,19.438),47.4],
 "flat":[Vector3(37.35,1.559,22.633),Vector3(37.03,1.153,19.186),47.85]}
# Journey time, x, z, yaw, pitch, unlocked, height of lift. No camera overrides.
const WALK=[
 ["approach",3.184,39.77,-7.285,1.389,.067,2,1.4],
 ["lower",2.914,42.949,-8.049,1.563,.127,2,1.4],
 ["rising",3.237,45.417,-8.04,1.722,.033,2,5.249],
 ["reverse",3.237,45.586,-8.018,-1.474,-.187,2,6.619],
 ["diagonal",3.237,45.447,-8.024,2.365,-.173,2,5.913],
 ["north",3.237,45.479,-8.121,.012,-.156,2,6.712],
 ["south",3.237,45.478,-7.871,3.043,-.191,2,5.913],
 ["shaft_pov",3.188,45.433,-8.041,.49,.361,2,5.331],
 ["upper",3.123,45.496,-8.079,1.763,-.297,2,9.037],
 ["docked",3.14,49.232,-8.01,-1.57,-.153,2,10.2],
 ["summit",3.276,50.748,-7.782,-2.811,-.579,2,10.2],
 ["unlock",3.781,51.156,-8.41,1.876,-.162,2,10.2],
 ["return",3.781,42.468,-7.891,2.919,-.412,2,10.2],
 ["diverter",2.78,58.747,-17.507,-1.191,-.161,2,10.2],
 ["clutch",2.794,68.466,25.711,1.603,-.237,2,1.4],
 ["ice",3.158,29.491,27.461,.27,-.371,2,1.4],
 ["icing",3.158,30.516,25.269,.0,-.117,2,1.4],
 ["west_bolts",3.827,30.279,20.548,.048,-.119,2,1.4],
 ["west_arm",3.827,30.279,20.548,.048,-.119,2,1.4],
 ["climb",3.524,36.808,20.627,.06,-.019,2,1.4],
 ["near",3.219,36.698,19.934,.062,.117,2,1.4],
 ["drain",2.36,55.397,28.941,-3.039,.243,2,1.4],
 ["sewer",2.36,55.414,30.297,-3.025,.169,2,1.4],
 ["landing",3.757,33.919,19.163,1.34,-.156,2,1.4],
 ["quay00",3.3120,45.3910,-7.8430,-1.5700,-0.3610,2,10.2000],
 ["quay01",3.4850,45.3910,-7.8430,-1.5700,-0.3583,2,9.5426],
 ["quay02",3.7410,45.3910,-7.8430,-1.5700,-0.3459,2,8.5698],
 ["quay03",4.0530,45.3910,-7.8430,-1.5700,-0.3207,2,7.3842],
 ["quay04",4.3430,45.3910,-7.8430,-1.5700,-0.2912,2,6.2822],
 ["quay05",4.6660,45.3910,-7.8430,-1.5700,-0.2565,2,5.0548],
 ["quay06",4.9290,45.3910,-7.8430,-1.5700,-0.2305,2,4.0554],
 ["quay07",5.1800,45.3910,-7.8430,-1.5700,-0.2103,2,3.1016],
 ["quay08",5.4150,45.3910,-7.8430,-1.5700,-0.1980,2,2.2086],
 ["quay09",5.6310,45.3910,-7.8430,-1.5700,-0.1940,2,1.4000],
 ["balcony00",3.3120,45.3410,-7.6090,-2.1250,-0.5400,2,10.2000],
 ["balcony01",3.4850,45.3410,-7.6090,-2.1164,-0.5334,2,9.5426],
 ["balcony02",3.7410,45.3410,-7.6090,-2.0762,-0.5023,2,8.5698],
 ["balcony03",4.0530,45.3410,-7.6090,-1.9943,-0.4390,2,7.3842],
 ["balcony04",4.3430,45.3410,-7.6090,-1.8988,-0.3652,2,6.2822],
 ["balcony05",4.6660,45.3410,-7.6090,-1.7865,-0.2784,2,5.0548],
 ["balcony06",4.9290,45.3410,-7.6090,-1.7021,-0.2132,2,4.0554],
 ["balcony07",5.1800,45.3410,-7.6090,-1.6369,-0.1629,2,3.1016],
 ["balcony08",5.4150,45.3410,-7.6090,-1.5969,-0.1320,2,2.2086],
 ["balcony09",5.6310,45.3410,-7.6090,-1.5840,-0.1220,2,1.4000],
 ["rail00",3.3120,45.1710,-8.3250,-1.0320,-0.5590,2,10.2000],
 ["rail01",3.4850,45.1710,-8.3250,-1.0399,-0.5520,2,9.5426],
 ["rail02",3.7410,45.1710,-8.3250,-1.0766,-0.5191,2,8.5698],
 ["rail03",4.0530,45.1710,-8.3250,-1.1513,-0.4522,2,7.3842],
 ["rail04",4.3430,45.1710,-8.3250,-1.2385,-0.3742,2,6.2822],
 ["rail05",4.6660,45.1710,-8.3250,-1.3411,-0.2824,2,5.0548],
 ["rail06",4.9290,45.1710,-8.3250,-1.4182,-0.2135,2,4.0554],
 ["rail07",5.1800,45.1710,-8.3250,-1.4777,-0.1602,2,3.1016],
 ["rail08",5.4150,45.1710,-8.3250,-1.5142,-0.1275,2,2.2086],
 ["rail09",5.6310,45.1710,-8.3250,-1.5260,-0.1170,2,1.4000],
 ["company",4.211,45.069,-8.424,-.423,.119,2,5.913]]
const VIEWS={
 "quay":["quay00", "quay01", "quay02", "quay03", "quay04", "quay05", "quay06", "quay07", "quay08", "quay09"],
 "balcony":["balcony00", "balcony01", "balcony02", "balcony03", "balcony04", "balcony05", "balcony06", "balcony07", "balcony08", "balcony09"],
 "rail":["rail00", "rail01", "rail02", "rail03", "rail04", "rail05", "rail06", "rail07", "rail08", "rail09"],

 "survey":["edge","shaft","hanging","bearing","cabin","red","wheel","trigger","magazine","west","east"],
 "new":["scale","back","pulley","front","top","button","stopped","lock","primed","forge","choir","throat","repair","flask","flat"],
 "walk":["approach","lower","rising","reverse","north","diagonal","south","shaft_pov","docked","unlock","diverter","clutch","ice","west_bolts","climb","drain"],
 "cover":["lower","rising","reverse","diagonal","north","south","shaft_pov","upper","docked"],
 "parts":["return","unlock","diverter","clutch","ice","icing","west_bolts","west_arm","climb","near","drain","sewer","landing"],
 "round":["rising","docked","ice","climb"],
 "drains":["west","east","repair","flask","flat","climb","near","drain","sewer","landing"],
 "issue":["edge","near","climb","sewer","diagonal","north","shaft_pov","reverse","south","rising","docked"]}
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
var shots=0
var duration=0
var stable=2
func _initialize():start.call_deferred()
func verify(ok,note):
 checks+=1
 if not ok:
  failures+=1
  if failures<7:print("FAIL ",note)
func start():
 var args=OS.get_cmdline_user_args()
 if args.size()<4:
  printerr("Expected tag, seats, comma-separated views, output and optional quick flag")
  quit(2)
  return
 tag=args[0]
 seats=int(args[1])
 if seats<1 or seats>4:
  quit(2)
  return
 opts.quality=2 if seats<3 else 1
 if args.has('low'):opts.quality=0
 opts.music=0.
 opts.effects=0.
 opts.vibration=false
 DirAccess.make_dir_recursive_absolute(args[3])
 output=args[3].path_join(tag)
 var names=[]
 for name in args[2].split(","):
  if name=="all":names.append_array(DETAILS.keys())
  elif name in VIEWS:names.append_array(VIEWS[name])
  else:names.append(name)
 for name in names:
  if name in DETAILS:
   if seats>1:
    printerr("Inspection lenses are single-player only.")
    quit(2)
    return
   var east=name in ["west","east","flat","repair","flask","trigger","primed","magazine","choir","forge","throat","lock"]
   series.append([name,3.193,29.422 if east else 41.658,27.083 if east else -7.652,.31,.413,2,5.226])
  else:
   for row in WALK:
    if row[0]==name:series.append(row)
 if series.size()!=names.size():
  printerr("Unrecognized shot key ",names)
  quit(2)
  return
 root.add_child(mixer)
 mixer.setup(opts)
 plane.size=Vector2i(1024,576) if args.has("quick") else Vector2i(1600,900)
 if args.has("medium"):plane.size=Vector2i(1280,720)
 stable=2 if args.has("quick") else 4
 if args.has("perf"):stable=22
 plane.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 plane.own_world_3d=true
 root.add_child(plane)
 plane.add_child(field)
 ports.setup([-1,-2,1001,1002].slice(0,seats),opts)
 field.setup(opts,ports,mixer)
 sim=Field.J.new(seats)
 field.start(sim)
 field.set_screen("play")
 for v in field.views:v.vp.size=Vector2i(v.rect.size.round())
 verify(field.views.size()==seats,"active seats")
 print("FITTED ",field.stage.fortress.fitted,"  SHOULDER ",sim.land.height(Vector2(42.935,-8.87))>1.32)
 index=0

func apply(row:Array):
 var homes=[row,WALK[14],WALK[19],WALK[13]]
 if row[0]=="company":
  homes=[row,["sw",4.211,45.931,-8.424,.66,.071,2,5.913],
    ["ne",4.211,45.069,-7.576,2.642,-.061,2,5.913],
    ["nw",4.211,45.931,-7.576,-2.807,.239,2,5.913]]
 if row[0]=="climb":homes[2]=WALK[2]
 if row[0]=="ice":homes[1]=WALK[1]
 sim.land.unlocked=row[6]
 sim.land.elite_done=false
 sim.land.lift.h=row[7]
 sim.land.landmarks.cage.pos.y=sim.land.lift.h
 sim.local_time=row[1]
 sim.gears.time=row[1]
 sim.gears.solved.clear()
 sim.gears.delay.clear()
 if row[0] in ["primed","icing","west_arm"]:sim.gears.delay.west_darts=2.192
 if row[0]=="stopped":sim.gears.solved.diverter=true
 if row[0] in ["company","rising","diagonal","reverse","north","south","upper","shaft_pov"]:sim.gears.solved.counter=true
 for path in ["quay","balcony","rail"]:
  if row[0].begins_with(path):
   sim.gears.solved.counter=true
   sim.gears.lift_goal=1.4
 sim.combat=0
 field.editing=false
 for i in seats:
  var p=sim.players[i]
  var h=homes[i]
  p.pos=sim.land.position(h[2],h[3])
  p.yaw=h[4]
  p.body_yaw=p.yaw
  p.pitch=h[5]
  verify(p.pos.y>-20.,"camera on land "+h[0])
  verify(sim.land.passable(p.xy(),p.pos.y,.33,true),"Approach "+h[0]+" "+str(p.pos))
  p.region=sim.land.region(p.xy())
  p.ground=sim.land.material(p.xy())
  p.interact=sim.nearby(p)
  field.views[i].rig.reset()
func vector(p:Vector3)->Array:
 return [p.x,p.y,p.z]
func finish():
 var f=FileAccess.open(output+".camera.json",FileAccess.WRITE)
 if f:
  f.store_string(JSON.stringify(cameras,"  ",true,true)+"\n")
  f.close()
 else:verify(false,"camera appendix")
 print("FOUNDRY PROOF ",checks," checks ",failures," errors")
 index=-1
 quit(1 if failures else 0)
func _process(_dt):
 if index<0:return false
 if index>=series.size():
  finish()
  return false
 var row=series[index]
 if cycle==0:
  apply(row)
  duration=0
  shots=0
 var t0=Time.get_ticks_usec()
 field.draw_frame(1./60.,.0)
 if DETAILS.has(row[0]):
  var spec=DETAILS[row[0]]
  var proof:Camera3D=field.views[0].cam
  proof.global_position=spec[0]
  proof.far=268.
  proof.look_at(spec[1])
  proof.fov=spec[2]
 RenderingServer.force_draw(false,1./60.)
 if cycle>=2:
  duration+=Time.get_ticks_usec()-t0
  shots+=1
 if cycle==stable:
  var camera:Camera3D=field.views[0].cam
  var viewport:SubViewport=field.views[0].vp
  var draw=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
  var prim=viewport.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
  print(row[0]," at ",sim.local_time," camera ",camera.global_position," calls ",draw,"  prims ",prim)
  var p=sim.players[0]
  var counts=[]
  for player in field.views:
   var port:SubViewport=player.vp
   var d=port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   var q=port.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
   counts.append({"camera":vector(player.cam.global_position),"forward":vector(-player.cam.global_basis.z),
    "draws":d,"primitives":q,"render_size":[port.size.x,port.size.y]})
  cameras.append({"ports":counts,"shot":row[0],"seconds":sim.local_time,"position":vector(p.pos),
   "yaw":p.yaw,"pitch":p.pitch,"ground":p.ground,"passable":sim.land.passable(p.xy(),p.pos.y,.33,true),
   "lift":sim.land.lift.h,"unlocked":sim.land.unlocked,"elite":sim.land.elite_done,"camera":vector(camera.global_position),
   "forward":vector(-camera.global_basis.z),"fov":camera.fov,"draws":draw,"primitives":prim,
   "mean_force_draw_usec":float(duration)/maxi(shots,1),"sample_frames":shots})
  var shot=viewport.get_texture().get_image() if DETAILS.has(row[0]) else plane.get_texture().get_image()
  verify(shot.save_png(output+"_"+row[0]+".png")==OK,"capture")
  verify(shot.get_size()==plane.size,"resolution")
  cycle=-1
  index+=1
 cycle+=1
 return false
