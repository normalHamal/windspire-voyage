extends SceneTree
## Run with --disable-render-loop --fixed-fps 60 --script "$PWD/atelier/forest_qa.gd"
## -- forestQa profile. Additional options are "views" and "borders".
var game
var trial
var jobs=[]
var tag=""
var mode="views"
var start=-1
var stage=-1
var frame=0
var completed=0
var frame_start=0
var fail=0
var total=0
var first_environment
var initial_lod=1.
var observed=[]
func require(ok,label):
 total+=1
 if not ok:
  fail+=1
  print("FAIL ",label)
func _init():
 call_deferred("begin")
func begin():
 var args=OS.get_cmdline_user_args()
 tag=args[0] if args.size() else "forestQa"
 if args.size()>1:mode=args[1]
 start=Time.get_ticks_usec()
 game=load("res://Lab.tscn").instantiate()
 root.add_child(game)
 game.set_process(false)
 game.sound.mute(true)
 trial=game.trial
 first_environment=game.camera.environment
 initial_lod=root.mesh_lod_threshold
 if mode=="check":
  var stage0=trial.Court.new()
  trial.add_child(stage0)
  stage0.temple.placed.connect(func(label,geo,poses):observed.append([label,geo,poses]))
  stage0.grove.placed.connect(func(label,geo,poses):
   if "_wood" in label or "rock" in label or "stump" in label:observed.append([label,geo,poses]))
  stage0.setup()
  trial.yard=stage0
 trial.toggle()
 var yard=trial.yard
 print("Forest startup ",(Time.get_ticks_usec()-start)/1000.," ms. Renderer ",RenderingServer.get_video_adapter_name())
 require(yard.gongs.size()==5,"all gongs present")
 require(game.camera.environment==yard.air.view,"environment override")
 for i in 48:
  var a=TAU*i/48.
  var edge=Vector3(sin(a),.0,cos(a))
  game.model.position=edge*9.37
  for j in 16:
   trial.theta=360.*j/16.
   for e in [-5.4,6.,22.,66.]:
    trial.pitch=e
    trial.distance=7.464
    trial.update_camera(.0)
    var eye=game.camera.position
    require(Vector2(eye.x,eye.z).length()<11.581,"camera outside perimeter")
    require(eye.distance_to(game.model.position)>1.63,"camera too close")
    require(eye.y>.261,"camera below the pavement")
 trial.reset_round()
 if mode=="profile":
  jobs=[["practice",-146.,2.26,4.4],["run",-49.,4.93,4.31],["cliff",65.,6.,4.56],["altar",96.,29.,5.783]]
 elif mode=="borders":
  for i in 12:
   var a=TAU*i/12.
   jobs.append(["edge_"+str(i),rad_to_deg(a),-5.4,7.464,9.37*Vector3(sin(a),.0,cos(a))])
 elif mode=="views":
  for i in 8:jobs.append(["view_"+str(i),i*45.-180.,3.2,4.864])
 elif mode=="details":
  jobs=[["bell",-159.,.8,2.2],["frame",-132.,7.36,3.62],["paving",175.,61.,3.2],["spire",-116.,-4.9,4.57],["lamp",179.,8.31,2.7,Vector3(1.33,0,7.946)]]
 elif mode=="framing":
  jobs=[["A",-152.,2.36,4.264],["B",-148.,1.33,4.083],["C",-146.,2.26,4.4],["D",-141.,1.71,4.287],["E",-139.,2.421,4.093],["F",-134.,.474,3.813]]
 elif mode=="grade":
  for variant in range(5):
   jobs.append(["start_"+str(variant),-146.,2.26,4.4])
   jobs.append(["west_"+str(variant),116.,4.99,4.23])
 elif mode=="check":
  sweep_clearance(yard)
  collision_trials(yard)
  jobs=[]
 stage=0
func sweep_clearance(yard):
 # Scan the collision envelope against the same transformed vertices sent to
 # the renderer. Exclude flexible foliage and the practice gongs themselves.
 var minima={}
 require(observed.size()>36,"all batches observed")
 for group in observed:
  var id=group[0]
  var mesh=group[1]
  var family=id.get_slice("_",0)
  for slot in mesh.get_surface_count():
   var cloud=mesh.surface_get_arrays(slot)[Mesh.ARRAY_VERTEX]
   for pose in group[2]:
    if pose.origin.length()>19.:continue
    var nearest=18.
    for v in cloud:
     var p=pose*v
     if p.y<.06 or p.y>1.91:continue
     nearest=minf(nearest,Vector2(p.x,p.z).length())
    if nearest<minima.get(family,17.99):minima[family]=nearest
    if nearest<9.602:print("Overlap ",id," radius ",pose.origin.length()," scale ",pose.basis.get_scale()," point ",nearest)
 observed.clear()
 print("Forest clearance in metres ",minima)
 for family in minima:require(minima[family]>9.602,"clearance "+family)
func collision_trials(yard):
 for g in yard.gongs:
  for i in 8:
   var dir=Vector3(sin(i*PI/4.),.0,cos(i*PI/4.))
   game.model.position=g.root.position+dir*.742
   trial.velocity=-dir*3.14
   trial.movement=-dir
   trial.travel("Walk",1./60.,{"speed":3.14})
   var gap=game.model.position.distance_to(g.root.position)
   require(gap>.738 and gap<.741,"gong approach")
  game.model.position=g.root.position
  trial.velocity=Vector3.ZERO;trial.movement=Vector3.ZERO
  trial.travel("Idle",1./60.,{"speed":.0})
  require(game.model.position.distance_to(g.root.position)>.738,"exact centre")
  yard.contact(g,g.root.position+Vector3.UP*1.165,1.33)
  require(g.pulse.visible,"bronze shock wave")
  for j in 52:yard.update(1./60.,1.+j/60.,game.camera.position,game.model.position)
  require(is_zero_approx(g.pivot.rotation.x) and not g.pulse.visible,"gong returns to rest")
 require(yard.flutter.size()==0,"leaves return to ground")
 trial.reset_round()
func graded(index):
 var yard=trial.yard
 var a=yard.air
 var m=a.view
 var presets=[
  ["b8cdd9",.504,"ffdea6",1.408,"b1d1e6",.489,"99b6c1",1.158,1.149,4.64,1.,1.,1.,.108],
  ["abcdde",.584,"ffdb98",1.78,"98c3e1",.497,"a8c6d4",1.201,1.199,4.916,1.056,1.097,1.019,.146],
  ["adbfd1",.641,"ffe5bd",1.589,"92b5d3",.524,"87a9bb",1.183,1.291,5.074,1.024,1.133,.911,.183],
  ["98c9dc",.538,"ffd795",1.871,"9eb7d7",.447,"93acb3",1.164,1.246,5.577,1.019,1.059,1.033,.157],
  ["aebed1",.613,"ffdbad",2.031,"afc4dd",.573,"abc1cd",1.116,1.263,5.276,1.038,1.137,.954,.131]]
 var row=presets[index]
 m.ambient_light_color=Color(row[0]);m.ambient_light_energy=row[1]
 a.key.light_color=Color(row[2]);a.key.light_energy=row[3]
 a.fill.light_color=Color(row[4]);a.fill.light_energy=row[5]
 m.fog_light_color=Color(row[6]);m.fog_depth_curve=row[7]
 m.tonemap_exposure=row[8];m.tonemap_white=row[9]
 m.adjustment_enabled=true
 m.adjustment_brightness=row[10];m.adjustment_contrast=row[11];m.adjustment_saturation=row[12]
 yard.beams.get_child(0).material_override.set_shader_parameter("intensity",row[13])
func _process(_dt):
 if stage<0:return false
 if stage>=jobs.size():
  trial.toggle()
  require(game.camera.environment==first_environment,"return to studio")
  require(is_equal_approx(initial_lod,root.mesh_lod_threshold),"restore geometry detail")
  require(game.studio.key.visible,"studio key visible")
  for part in game.model.find_children("*","MeshInstance3D",true,false):
   require(part.layers&trial.ACTOR_LIGHT_MASK==0,"studio light mask restored")
  print("Test ",mode," complete, assertions ",total," failures ",fail)
  game.queue_free()
  quit(1 if fail else 0)
  return false
 var row=jobs[stage]
 if frame==0:
  trial.reset_round()
  if mode=="grade":graded(stage/2)
  trial.theta=row[1];trial.pitch=row[2];trial.distance=row[3]
  if row.size()>4:game.model.position=row[4]
  trial.update_camera(.0)
  trial.yard.update(.0,.0,game.camera.position,game.model.position)
  game.hud.queue_redraw()
 if mode=="profile" and frame==6:
  root.get_texture().get_image()
  frame_start=Time.get_ticks_usec()
 trial.simulate(1./60.)
 game.hud.queue_redraw()
 RenderingServer.force_draw(false,1./60.)
 frame+=1
 if mode=="profile" and frame>=36:
  root.get_texture().get_image()
  var ms=(Time.get_ticks_usec()-frame_start)/30000.
  print("Test ",row[0]," ms ",snappedf(ms,.01)," fps ",snappedf(1000./ms,.1)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," VRAM MiB ",Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/(1024.*1024.))
  frame=0;stage+=1
 elif mode!="profile" and frame>=3:
  var file=ProjectSettings.globalize_path("res://../.work/shots/"+tag+"_"+str(row[0])+".png")
  var result=root.get_texture().get_image().save_png(file)
  print("Test ",row[0]," ",result)
  frame=0;stage+=1
 return false

