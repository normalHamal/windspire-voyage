## Standalone experiment. Compares the same skinned pose in the compatibility renderer.
extends SceneTree
const Cd=preload("res://assets/CD.glb")
const Dress=preload("res://world/performer.gd")
const Eye=preload("res://world/iris.gd")
const Slots=preload("res://world/fittings.gd")
const Palette=preload("res://world/joint_stream.gd")
var acts=[]
var cases=[]
var count=4
var level=2
var length=58
var warm=12
var duration=1./60.
var target
var counter=0
var start=0
var samples=[]
var prior=0
var close=false
var intro=false
var dir=ProjectSettings.globalize_path("res://../.work/shots/")
func _initialize():
 var args=OS.get_cmdline_user_args()
 for opt in args:
  if opt=="-lite":length=13;warm=4
  elif opt=="-close":intro=true;count=1;level=1
  elif opt=="-solo":count=1
  else:cases.append(opt)
 if not cases.size():cases=["native","fixed","palette"]
 scene.call_deferred()
func scene():
 root.msaa_3d=Viewport.MSAA_DISABLED
 target=Node3D.new()
 root.add_child(target)
 var lens=Camera3D.new()
 root.add_child(lens)
 lens.current=true
 lens.fov=36.
 lens.position=Vector3(0.,1.055,3.572)
 if intro:lens.position=Vector3(0.,1.598,.874)
 var env=Environment.new()
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("cadeed")
 env.ambient_light_energy=.462
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("2c3b43")
 lens.environment=env
 for i in 2:
  var light=DirectionalLight3D.new()
  root.add_child(light)
  light.light_color=Color("ffe7ce") if i==0 else Color("8dbcf3")
  light.rotation_degrees=Vector3(-27.,-35. if i==0 else 118.,0.)
  light.light_energy=.834
func spawn(mode):
 for q in acts:q.obj.free()
 acts.clear()
 for j in count:
  var obj=Cd.instantiate()
  target.add_child(obj)
  obj.position.x=(j-(count-1)*.5)*.943
  obj.rotation.y=-.24
  var rig=obj.find_children("*","Skeleton3D",true,false)[0]
  var player=obj.find_children("*","AnimationPlayer",true,false)[0]
  player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
  for part in obj.find_children("*","MeshInstance3D",true,false):
   if "Sleet" in part.name:continue
   var k=part.name.split("|")[-1].strip_edges().split(" ")[0].to_lower()
   var path="res://assets/lod/"+k+"_"+str(level)+".res"
   var source=part.mesh
   var mesh=load(path)
   if mesh and not mesh.surface_get_material(0):
    for i in source.get_surface_count():mesh.surface_set_material(i,source.surface_get_material(i))
   if mesh:part.mesh=mesh
  Dress.prepare(obj,j)
  var slots=Slots.new()
  if mode!="native":slots.bind(obj)
  Eye.coat(obj)
  var palette
  if mode=="palette":
   palette=Palette.new()
   if not palette.install(obj):push_error("GPU palette unavailable")
  player.play("Idle")
  acts.append({"obj":obj,"rig":rig,"player":player,"slots":slots,"palette":palette})
func _process(_dt):
 if close or not target:return false
 var idx=int(counter/length)
 var n=counter%length
 var mode=cases[idx]
 if n==0:spawn(mode)
 if n==warm:
  start=Time.get_ticks_usec()
  prior=start
  samples.clear()
 for j in acts.size():
  var q=acts[j]
  if mode!="static" or n<warm:
   q.player.seek(n*duration+j*.479,true)
   q.rig.force_update_all_bone_transforms()
   q.slots.apply()
   if q.palette:q.palette.upload()
 RenderingServer.force_draw(false)
 var now=Time.get_ticks_usec()
 if n>=warm:
  samples.append(now-prior)
  prior=now
 if n==length-1:
  var ms=(now-start)/(1000.*(length-warm))
  samples.sort()
  print("METRIC ",mode," ",count," actors, ",snappedf(ms,.01)," ms   p50 ",samples[samples.size()/2]*.001," p95 ",samples[int(samples.size()*.95)]*.001,"   batches ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
  var im=root.get_texture().get_image()
  im.save_png(dir.path_join("voyage_skin_"+mode+("_close" if intro else "")+".png"))
  if idx==cases.size()-1:
   close=true
   target.queue_free()
   create_timer(.16).timeout.connect(quit)
 counter+=1
 return false

