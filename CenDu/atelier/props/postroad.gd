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
 var home=["home",2.217,0.,28.,0.,-.056]
 var lane=["lane",2.911,.47,20.408,-.14,-.029]
 var left=["left",3.49,-3.951,20.307,-.294,.126]
 var right=["right",3.14,3.211,22.291,.452,.129]
 var pier=["pier",3.0,-35.345,-1.151,-1.313,.137]
 var gate=["gate",4.37,2.323,-34.973,2.559,.19]
 var keep=["keep",4.37,-7.719,-61.864,-1.743,.149]
 var red=["red",2.411,3.1,9.19,1.184,-.113]
 var rear=["rear",3.77,-9.1,7.457,.58,-.113]
 var herbal=["herbal",5.181,-26.866,.486,-.591,-.136]
 var court=["court",2.431,8.568,4.928,-2.723,-.117]
 series=[home,lane,left,right,pier,gate,keep,red,rear,herbal,court]
 if lens=="cargo":series=[home,rear,["packing",2.81,-8.788,6.203,.16,-.27],["post",2.641,-4.02,25.891,-.295,-.244],["kiln",3.528,26.62,6.923,-1.292,-.127]]
 if lens=="freight":series=[["scribes",2.77,-9.84,4.813,.157,-.365],["posting",2.639,-6.09,24.451,.466,-.339],["icecase",2.743,23.028,4.853,2.293,-.362],["cold",3.741,25.994,4.847,-2.059,-.321]]
 if lens=="kiln":series=[["forge",3.821,37.634,5.493,1.641,.226],["chimney",5.247,36.522,-7.539,-.273,.192],["frost",4.726,33.461,-7.768,.565,.04],["iron",3.436,34.339,-5.132,.027,.288],["distant",2.464,25.294,-2.564,.885,.149],["court2",2.815,36.129,4.199,2.124,.198],["dial",5.763,32.473,-9.136,.97,-.037],["rim",4.222,36.841,6.291,1.395,.32]]
 if lens=="tour":series=[red,gate,keep,["bridge",3.62,-1.423,12.866,-.751,-.14],["lamp",2.614,1.265,-4.72,.344,.037],["forge",3.821,37.634,5.493,1.641,.226],["chimney",5.247,36.522,-7.539,-.273,.192],["needle",5.863,36.921,-2.524,1.208,.061],["apse",3.771,-5.541,-74.214,-.492,.225],["spring",2.369,2.927,-32.471,1.142,-.123]]
 if lens=="street":series=series.slice(0,7)
 if lens=="shop":series=series.slice(7)
 if lens=="first":series=[home,right,red,herbal]
 if lens=="split":series=[left,red]
 if lens in ["parapet","truss","iron","fullroad","crowded","torch","carvings","chimneys"]:
  var east=["red",2.411,3.1,9.19,1.184,-.113]
  var cross=["bridge",3.62,-1.423,12.866,-.751,-.14]
  var step=["step",3.73,-1.046,15.697,.211,-.163]
  var bluff=["bluff",2.61,1.48,14.57,.612,-.295]
  var back=["back",3.822,.265,7.78,2.873,-.286]
  var stair=["stair",2.638,-.522,-50.315,-.391,-.153]
  var upper=["upper",1.975,1.38,-54.887,.521,-.322]
  var plank=["bank",2.712,-14.49,.834,-1.944,-.268]
  var ferry=["low",3.888,18.411,.48,1.11,-.242]
  var blade=["edge",.986,.041,-17.951,-.422,-.155,2]
  var two=["lamp",2.614,1.265,-4.72,.344,.037]
  var none=["seal",3.75,.193,-4.961,.003,.054]
  var one=["half",1.137,-.519,-7.923,.112,.107,1]
  var cliff=["opened",2.977,.546,-6.332,-.153,.097,2]
  var crest=["boss",3.544,.071,-43.974,-.113,.045,2]
  var flame=["lit",4.472,8.99,-34.578,2.776,.089,2]
  var crown=["crown",3.661,10.241,-66.192,.846,.129,2,true]
  var steel=["forge",3.821,37.634,5.493,1.641,.226]
  var near=["near",1.159,-1.739,-5.67,-.781,.063,1]
  var drop=["drop",3.429,.0,-23.817,.477,-.186,2]
  var claw=["claw",3.561,-.634,-25.014,-.458,-.085,2]
  var wall=["wall",2.889,7.915,-37.17,1.279,.021,2]
  var hall=["hall",2.916,9.11,-64.47,1.612,.016,2,true]
  if lens=="torch":series=[none,two,one,near,drop,claw,wall,hall,keep,crest]
  var panorama=[step,east,cross,bluff,back,stair,upper]
  var wood=[plank,ferry,blade]
  var grille=[none,two,one,cliff,crest,keep,flame,crown]
  if lens=="parapet":series=panorama
  if lens=="truss":
   series=wood+[drop,claw,["quay",1.929,-19.321,1.07,1.346,-.198],["rope",3.862,17.544,-1.222,1.784,-.29],["banker",2.881,-16.481,-.131,-1.782,-.201]]
  if lens=="iron":series=grille
  if lens=="fullroad":series=panorama+wood+grille+[steel]
  if lens in ["carvings","chimneys"]:
   var watch=["watch",3.628,-1.586,-43.941,.234,.058,2]
   var flues=["flues",3.512,30.487,-2.379,.334,.223]
   var coal=["coal",2.562,37.489,-2.584,-.522,.282]
   var stacks=["stacks",4.422,35.571,6.029,1.435,.244]
   var ice=["ice",2.581,26.352,-.479,.642,.169]
   var run=["run",2.326,-.292,-22.377,.129,-.079,2]
   var safe=["collar",4.507,-.349,-25.014,-.413,-.085,2]
   var fire=["fire",3.821,36.982,5.787,1.531,.287]
   var ember=["ember",2.684,33.644,6.419,1.431,.167]
   var rim=["rim",4.227,30.467,-3.817,.413,.274]
   var snow=["snow",2.788,28.12,-2.081,.498,.186]
   if lens=="chimneys":series=[flues,coal,stacks,fire,ember,rim,snow,safe]
   else:
    # The upper walkway is only accessible after clearing both gates.
    series=[step,cross,east,back,plank,ferry,two,near,one,cliff,run,drop,safe,watch,
     stair+[2,true],upper+[2,true],keep+[2,true],hall,flues,rim,stacks,ember,snow]
  if lens=="crowded":series=[one,cross,crown]
 if lens=="wind":
  series=[]
  for j in range(9):
   var q=left.duplicate()
   q[0]="flag%02d"%j
   q[1]=2.73+.441*j
   series.append(q)
 index=0
func apply(row:Array):
 var homes=[row,["herb",.0,-26.866,.486,-.591,-.136],["right",0.,3.211,22.291,.452,.129],["gate",.0,2.323,-34.973,2.559,.19]]
 sim.land.unlocked=row[6] if row.size()>6 else 0
 sim.land.elite_done=(row.size()>7 and row[7]) or row[0] in ["stair","upper"]
 sim.local_time=row[1]
 sim.combat=1 if row[0]=="combat" else 0
 field.editing=row[0]=="draft"
 for i in seats:
  var p=sim.players[i]
  var h=homes[i]
  p.pos=sim.land.position(h[2],h[3]);p.yaw=h[4];p.body_yaw=p.yaw;p.pitch=h[5]
  verify(p.pos.y>-20.,"camera on land "+h[0])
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
 print("Post road ",checks," checks ",failures," errors")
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
  var shot=plane.get_texture().get_image()
  verify(shot.save_png(output+"_"+row[0]+".png")==OK,"capture")
  verify(shot.get_size()==plane.size,"resolution")
  cycle=-1
  index+=1
 cycle+=1
 return false

