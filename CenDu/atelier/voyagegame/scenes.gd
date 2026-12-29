## Review orbit framing, dungeon clearance and occlusion from normal gameplay cameras.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const J=Field.J
const Vault=preload("res://core/vault.gd")
var host:=Node.new()
var field:=Field.new()
var sim:=J.new()
var speaker:=Field.Sound.new()
var frames:=0
var idx:=0
var cases=[
["start",0,28,0.,-.089],
["moor",0,27.5,PI+.125,-.084],
["harbor",0,27.76,PI-.332,.032],
["harbor2",0,27.76,PI-.448,.027],
["harbor3",0,27.76,PI+.506,.044],
["ferry",-32.1,5.8,PI+.153,-.097],
["kiln",31.42,.403,1.564,-.272],
["mire",-31.57,2.892,-.035,-.271],
["dress",0.,26.67,PI-.47,-.089],
["fleet",0,27.5,PI-.213,.265],
["look",0,27,0.,.142],
["approach",9.06,25.26,PI*.5,.04],
["gateway",18.6,25.26,PI*.5,.02],
["west",28.3,25.26,PI*.5,-.139],
["press",32.677,25.26,1.568,-.212],
["blades",37.667,25.26,PI*.5,-.07],
["nadir",44.57,25.05,-PI*.5,-.33],
["drain",47.67,29.23,1.947,-.128],
["drain2",43.17,21.264,PI*.492,.129],
["ice",57.4,25.637,1.568,-.265],
["smelt",59.31,34.93,.606,-.16],
["stairs",64.73,20.01,-.034,.159],
["stone",67.565,10.871,-.221,.25],
["court",65.,-7.344,-.26,-.221],
["dawn",55.73,-13.121,1.61,-.101],
["lift",49.232,-8.01,-PI*.5,-.153],
["haven",5.22,27.11,-.461,-.064],
["panorama",-1.312,10.2,.09,.283],
["castle",0,-16.052,0.,.186],
["knight",.079,-32.465,.075,-.011],
["crown",.0,-63.17,.06,.071],
["face",.0,24.79,PI-.385,-.064],
["bow",-1.265,6.172,.228,-.23]]
var shots:Array=[]
var destinations:Dictionary={}
var cfg=Vault.DEFAULTS.duplicate()
var ports=Field.Ports.new()
var dir:=ProjectSettings.globalize_path("res://../.work/shots/")
var closing:=false
var bench:=false
var live:=false
var rig_counts=[]
var steps=[]
var last_usec=0
var start_usec:=0
var spot_count:=11
var burst_frames:=8

func _initialize():
 root.add_child.call_deferred(host)
 for a in cases:destinations[a[0]]=a
 for arg in OS.get_cmdline_user_args():
  if arg=="-perf":bench=true;spot_count=34
  elif arg=="-live":bench=true;live=true;spot_count=80;burst_frames=14
  elif arg=="-all":shots.append_array(destinations.keys())
  elif arg=="-high":cfg.quality=2
  elif arg=="-low":cfg.quality=0
  elif arg=="-mid":cfg.quality=1
  elif arg.begins_with("--voyage-"):continue
  elif arg.begins_with("-to="):dir=arg.trim_prefix("-to=").path_join("")
  else:shots.append(arg)
 if shots.is_empty():shots=["start","face","bow","castle","crown"]

func pose(tag:String):
 var count=4 if tag=="quad" else (2 if tag=="dual" else 1)
 if tag=="title":
  field.title()
  return
 if not field.running or sim.limit!=count:
  var devices=[-1,4,8,10].slice(0,count)
  ports.setup(devices,cfg)
  sim=J.new(count)
  field.start(sim)
  field.set_screen("play")
 var key=tag.trim_suffix("-hud")
 var q:Array=destinations.get(key,destinations.start)
 var p=sim.players[0]
 p.pos=sim.land.position(q[1],q[2])
 p.yaw=q[3]
 p.body_yaw=0. if key in ["face","moor","harbor","harbor2","harbor3","dress"] else p.yaw
 sim.story.ending="moor" if key=="fleet" else ""
 p.pitch=q[4]
 p.weapon="sword"
 p.lock=""
 p.cue("idle")
 p.guard_pose=0.
 p.force=0
 p.crouched=false;p.stance=0.
 p.grounded=true
 p.ground=sim.land.material(p.xy())
 p.region=sim.land.region(p.xy())
 p.velocity=Vector2.ZERO
 p.foot_phase=.536
 if key=="dress":
  for k in ["jade","ward","cleats"]:p.give(k)
 else:
  for slot in J.B.REMOVABLE:p.slots[slot]=""
 match key:
  "bow":
   p.weapon="bow";p.cue("draw");p.elapsed=1.1;p.charge=1.
  "spear","stick","roll","guard","heavy","thrust","drink","eat","tide","crescent","bellfall","sunder","wind","down","crouch","walk","run","leap","knock":
   p.pos=sim.land.position(-.694,25.)
   p.yaw=PI-.878
   p.body_yaw=.212
   p.pitch=-.178
   if key in ["spear","stick"]:p.weapon=key
   elif key=="guard":p.guard();p.elapsed=.8;p.guard_pose=1.
   elif key in ["crouch","walk","run"]:
    if key=="crouch":p.crouched=true;p.stance=1.
    else:p.velocity=Vector2(0.,-2.324 if key=="walk" else -6.12)
   elif key=="leap":p.grounded=false;p.pos.y+=1.18
   elif key=="knock":p.force=2;p.cue("hurt",.94);p.elapsed=.364
   elif key in ["roll","drink","eat","down"]:p.cue(key,.9);p.elapsed=.445
   else:
    if key=="heavy":p.weapon="stick"
    if key=="thrust":p.weapon="spear"
    p.attack(key)
    p.elapsed={"tide":14.,"crescent":8.5,"bellfall":15.4,"wind":14.}.get(key,16.)/30.
  "fight","parry","stun":
   p.pos=Vector3(.58,1.4,6.83);p.lock="s0";p.pitch=-.202
   var f=sim.all.s0
   f.yaw=PI
   if key=="fight":p.attack("tide");p.elapsed=.447
   elif key=="parry":
    p.guard();p.guard_window=.19;p.guard_pose=1.
    sim.strike(f,p,16,1,"chop");p.elapsed=.124;f.elapsed=.151
   else:sim.strike(p,f,24,1,"jab");f.elapsed=.151
  "dual","quad":
   sim.players[1].pos=Vector3(0.,3.1,-35.2)
   sim.players[1].weapon="stick"
   sim.players[1].pitch=-.067
   if key=="quad":
    sim.players[2].pos=sim.land.position(40.01,25.02)
    sim.players[2].yaw=PI*.5;sim.players[2].weapon="spear"
    sim.players[3].pos=sim.land.position(0.,-63.17)
    sim.players[3].weapon="bow"
  "hero":
   p.pos=sim.land.position(-.94,24.7)
   p.yaw=PI+.17
   p.body_yaw=.43
   p.pitch=-.07
  "launch":
   p.pos=sim.land.position(.0,28.)
   field.views[0].rig.reset()
 sim.gears.rolling=2.028
 sim.gears.time=2.033
 sim.local_time=2.181
 sim.elapsed=2.0 if key=="launch" else 58.
 for v in field.views:
  v.rig.reset()
  v.rig.user_distance=.967 if key.begins_with("harbor") else 1.
  v.hud.visible=tag.ends_with("-hud") or key in ["launch","dual","quad","fight","bow"]
 field.draw_frame(.0,.0)

func _process(_dt):
 if closing:return false
 if frames==0:
  host.add_child(speaker)
  speaker.setup(cfg)
  host.add_child(field)
  field.setup(cfg,ports,speaker)
 var tag:String=shots[idx]
 var nth=frames%spot_count
 if nth==0:pose(tag)
 if nth==burst_frames:
  start_usec=Time.get_ticks_usec();last_usec=start_usec
  steps.clear();rig_counts.clear()
 if live and field.running:sim.advance(1./60.,[])
 var p=sim.players[0]
 if tag in ["tide","crescent","bellfall","sunder","heavy","thrust","fight"]:p.elapsed+=(1./454.)
 field.draw_frame(1./60.,1./60.)
 if bench or nth in [1,9]:RenderingServer.force_draw(false)
 if bench and nth>=burst_frames:
  var end=Time.get_ticks_usec()
  steps.append((end-last_usec)/1000.);last_usec=end
 if nth==spot_count-1:
  var code=0
  if not bench:
   RenderingServer.force_draw(false)
   var im=root.get_texture().get_image()
   code=im.save_png(dir.path_join("voyage_"+tag+".png"))
  if bench:
   var elapsed=(Time.get_ticks_usec()-start_usec)/1000.
   var ms=elapsed/(spot_count-burst_frames)
   steps.sort()
   for v in field.views:rig_counts.append(v.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
   print("TIMING ", tag, " per-viewport batches ",rig_counts," frame p50 ",steps[steps.size()/2]," ms p95 ",steps[int(steps.size()*.95)]," ms")
   print("METRIC ",tag," ",snappedf(ms,.1),"ms ",snappedf(1000./ms,.01)," fps   batches ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"   primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"   VRAM ",snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,.1),"MiB")
  print(tag," p ",p.pos," cam ",field.views[0].cam.position," errors ",code)
  idx+=1
  if idx>=shots.size():
   speaker.finish()
   field.clear()
   host.queue_free()
   closing=true
   create_timer(.18).timeout.connect(quit)
 frames+=1
 return false
