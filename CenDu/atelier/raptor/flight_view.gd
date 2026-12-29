## Open the actual shared World3D, third-person rigs, composition and HUD.
## No progression writes and no events are delivered to a physical device.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Vault=preload("res://core/vault.gd")
var plane=SubViewport.new()
var field=Field.new()
var mixer=Field.Sound.new()
var ports=Field.Ports.new()
var sim
var seats=1
var opts=Vault.DEFAULTS.duplicate()
var tag=""
var series=[]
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
 tag=args[0]
 seats=int(args[1]) if args.size()>1 else 1
 var lens=args[2] if args.size()>2 else "field"
 opts.quality=2 if seats<3 else 1
 opts.music=0.
 opts.effects=0.
 opts.vibration=false
 output=ProjectSettings.globalize_path("res://../shots")+"/"+tag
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
 verify(field.sky.flock.birds.size()==13,"one shared flock")
 verify(field.sky.find_children("*","AnimationPlayer",true,false).size()==13,"no duplicate skeleton clocks")
 series=[["opening",0.,0.,28.,0.,-.056],["lane",2.662,0.,28.,0.,-.056],
  ["arrival",3.407,0.,28.,0.,-.056],["loft",3.911,0.,28.,0.,.398],
  ["cross",8.211,-32.3,2.48,.0,.317],["quay",8.015,-29.1,.86,-PI*.5,.215],
  ["sun",6.56,0.,30.,PI,.511],["bridge",4.76,0.,12.659,PI,.306]]
 if lens=="flight":
  series=[]
  for j in 10:series.append(["loft%02d"%j,3.721+j*.081,0.,28.,0.,.521])
 if lens=="split":
  series=[["arrival",3.541,0.,28.,0.,-.056],["cross",8.384,-32.3,2.48,.0,.317]]
 if lens=="quiet":
  series=[["arrival",3.467,0.,28.,0.,-.056],["combat",3.467,0.,28.,0.,-.056],["draft",3.467,0.,28.,0.,-.056]]
 if lens=="proof4":
  series=[["home",3.764,0.,28.,0.,.347],["pier",8.422,-33.1,2.824,.0,.398],
   ["combat",3.764,0.,28.,0.,.347],["draft",3.764,0.,28.,0.,.347]]
 if lens=="spans":
  series=[]
  for j in range(20):series.append(["lane%02d"%j,1.721+j*.195,0.,28.,.0,-.056])
 index=0
func apply(row:Array):
 var homes=[row,["quay",.0,-33.,2.57,.0,.451],["loft",0.,0.,26.6,.0,.434],["spire",.0,.0,-62.,.0,.121]]
 sim.local_time=row[1]
 sim.combat=1 if row[0]=="combat" else 0
 field.editing=row[0]=="draft"
 for i in seats:
  var p=sim.players[i]
  var h=homes[i]
  p.pos=sim.land.position(h[2],h[3]);p.yaw=h[4];p.body_yaw=p.yaw;p.pitch=h[5]
  p.region=sim.land.region(p.xy())
  p.ground=sim.land.material(p.xy())
  field.views[i].rig.reset()
func finish():
 print("Flight views ",checks," checks ",failures," errors")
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
 RenderingServer.force_draw(false,1./60.)
 if cycle==4:
  var near=field.sky.flock.birds[0 if row[2]>-10. else 1]
  if row[0] in ["combat","draft"]:verify(not near.node.visible,"suspended flyby")
  var camera:Camera3D=field.views[0].cam
  var uv=camera.unproject_position(near.node.position)/camera.get_viewport().get_visible_rect().size
  var gap=near.node.position.distance_to(camera.global_position)
  print(row[0]," at ",sim.local_time,"  distance ",snapped(gap,.01),"m  screen ",uv)
  var shot=plane.get_texture().get_image()
  verify(shot.save_png(output+"_"+row[0]+".png")==OK,"capture")
  verify(shot.get_size()==plane.size,"resolution")
  cycle=-1
  index+=1
 cycle+=1
 return false

