## Play back the exported, self-contained GLBs in an empty project, in
## random access order. No import cache, animation drivers or game scripts.
extends SceneTree
const ASSETS={
 "Hoist":[196,195,5,326],
 "Controls":[183,7,6,3],
 "Battery":[90,3,3,2],
 "Chainways":[1,2,2,0]}
const DATUM=13.257
const R=.16*10./PI
var checks:=0
var failures:Array=[]
var max_pos:=0.
var max_axis:=0.
var report:Dictionary={}
var max_pitch_gap:=0.
var max_stroke_error:=0.
var interpolated_links:=0

func _initialize():
 run.call_deferred()
func check(ok:bool,why:String):
 checks+=1
 if ok:return
 if failures.size()<9:printerr("FAIL ",why)
 if failures.size()<99:failures.append(why)
func near(p:Vector3,target:Vector3,name:String,axis:=false):
 var e=p.distance_to(target)
 if axis:max_axis=maxf(max_axis,e)
 else:max_pos=maxf(max_pos,e)
 check(e<.000021,"%s error %.9f"%[name,e])
func contact(h:float,index:int,side:float)->Vector3:
 var absolute=h+4.155+(index-.5)*.16
 var d=absolute-15.94
 if d<=0.:return Vector3(.0,absolute,side*(2.085-R))
 if d>=1.6:return Vector3(.0,15.94+1.6-d,side*(2.085+R))
 return Vector3(.0,15.94+R*sin(d/R),side*(2.085-R*cos(d/R)))
func hoist(body:Dictionary,f:int):
 var h=maxf(1.4,10.2-maxi(0,f-15)*3.8/30.) if f<101 else minf(10.2,1.4+maxi(0,f-105)*3.8/30.)
 near(body.Cage.position,Vector3.UP*h,"floor")
 near(body.Counterweight.position,Vector3.UP*(DATUM-h),"counter stroke")
 for side in [-1.,1.]:
  var tag="South " if side>0 else "North "
  var turn=body[tag+"drum"]
  near(turn.position,Vector3(.0,15.94,side*2.085),"hub position")
  near(turn.basis.y,Vector3.UP.rotated(Vector3.RIGHT,side*(h-1.4)/R),"hub rotation",true)
  var p:=contact(h,0,side)
  for j in 95:
   var ob=body[tag+("%02d"%(j+1))]
   var q=contact(h,j+1,side)
   near(ob.position,(p+q)*.5,"centre")
   near(ob.basis.y,p.direction_to(q),"tangent",true)
   p=q
func between(player:AnimationPlayer,body:Dictionary):
 # Browse the portable asset at 120 Hz. The engine interpolates the raw
 # translation and rotation tracks rather than invoking the game solver.
 for frame in range(781):
  player.seek(frame/120.,true)
  var level:float=body.Cage.position.y
  max_stroke_error=maxf(max_stroke_error,absf(level+body.Counterweight.position.y-DATUM))
  for tag in ["South ","North "]:
   var prev:=Vector3.ZERO
   for k in range(1,96):
    var ob=body[tag+("%02d"%k)]
    var axis:Vector3=ob.basis.y
    var q:Vector3=ob.position
    if k>1:max_pitch_gap=maxf(max_pitch_gap,prev.distance_to(q-axis*.08))
    prev=q+axis*.08
    interpolated_links+=1
 check(max_pitch_gap<.003,"subframe joints")
 check(max_stroke_error<.00001,"subframe hoist equilibrium")
func controls(body:Dictionary,f:int):
 for s in [["Unlock",15],["Brake",39],["Sluice",61]]:
  var base=body[s[0]]
  var grip=body[s[0]+" grip"]
  var q=smoothstep(s[1],s[1]+12.,f)-smoothstep(129.+.133*s[1],141.+.133*s[1],f)
  var angle=lerpf(-.627,.646,q)
  near(grip.position,base.position+Vector3.UP*1.025,"socket")
  near(grip.basis.y,base.basis*Vector3.UP.rotated(Vector3.RIGHT,angle),"control angle",true)
func battery(body:Dictionary,f:int):
 var left=2.52-(f/30.-.5)
 var stroke=.098*(1.-smoothstep(2.18,2.52,left) if left>=2.18 else smoothstep(2.113,2.18,left))
 var depth=-.057 if 1.72<left and left<=2.52 else 0.
 near(body.Catch.position,Vector3.UP*(1.038+stroke),"keeper")
 near(body.Trigger.position,Vector3(.0,depth,1.689),"pressure tile")
func load_workshop(directory:String,key:String):
 var dims=ASSETS[key]
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 var err=doc.append_from_file(directory.path_join(key+".glb"),state)
 check(err==OK,"GLB parse "+key)
 if err!=OK:return
 var parent=doc.generate_scene(state,30.)
 root.add_child(parent)
 var body={}
 var geometry={}
 var paint={}
 for n in parent.find_children("*","MeshInstance3D",true,false):
  body[String(n.name)]=n
  geometry[n.mesh]=true
  for surface in n.mesh.get_surface_count():
   var material=n.mesh.surface_get_material(surface)
   check(material is BaseMaterial3D,"material "+String(n.name))
   if material:paint[material]=true
 check(body.size()==dims[1] and geometry.size()==dims[2],"expected assembly "+key)
 var players=parent.find_children("*","AnimationPlayer",true,false)
 check(players.size()==(1 if dims[3] else 0),"animation players "+key)
 var tracks=0
 if players:
  var player:AnimationPlayer=players[0]
  var names=player.get_animation_list()
  check(names.size()==1,"single take")
  var clip=player.get_animation(names[0])
  check(absf(clip.length-(dims[0]-1)/30.)<.0001,"clip length "+key)
  tracks=clip.get_track_count()
  check(tracks>0 and tracks<=dims[3],"all useful tracks "+key)
  player.play(names[0])
  player.advance(0.)
  for i in dims[0]:
   # Alternate the two ends of the action so stateful playback errors show.
   var f:int=(i>>1) if i%2==0 else dims[0]-1-(i>>1)
   player.seek(f/30.,true)
   match key:
    "Hoist":hoist(body,f)
    "Controls":controls(body,f)
    "Battery":battery(body,f)
  if key=="Hoist":between(player,body)
 else:
  near(body.West.position,Vector3(-1.191,.0,.0),"West")
  near(body.East.position,Vector3(1.191,.0,.0),"East")
 report[key]={"frame_count":dims[0],"nodes":body.size(),"prototypes":geometry.size(),"materials":paint.size(),"tracks":tracks}
 print(key," ",JSON.stringify(report[key]))
 parent.free()
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2:
  printerr("Expected assembly directory and report destination")
  quit(1)
  return
 for key in ASSETS:
  load_workshop(args[0],key)
  await process_frame
 var result={"checks":checks,"errors":failures,"max_position_error_m":max_pos,"max_axis_error":max_axis,"assemblies":report,
  "subframes_120hz":{"links":interpolated_links,"max_stroke_error_m":max_stroke_error,"max_pitch_gap_m":max_pitch_gap}}
 var f=FileAccess.open(args[1],FileAccess.WRITE)
 f.store_string(JSON.stringify(result,"  ",true,true)+"\n")
 f.close()
 print("Playback checks ",checks,", errors ",failures.size(),", max m ",max_pos,", max axis ",max_axis)
 quit(0 if failures.is_empty() else 1)
