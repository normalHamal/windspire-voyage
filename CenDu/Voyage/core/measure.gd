## Optional release-build performance run. No vault reads, persistence, physical
## controller input or routed player actions. Keep the normal render loop,
## 60 Hz physics, combat, per-player HUD and all camera updates active.
extends Node
const Field=preload("res://world/playfield.gd")
const Vault=preload("res://core/vault.gd")
const J=Field.J
var field:Field
var sound:Field.Sound
var ports:Field.Ports
var opts:=Vault.DEFAULTS.duplicate()
var order=[1,2,3,4]
var seconds:=4.
var running:=false
var begin:=0
var previous:=0
var warm:=0
var count:=0
var tick_count:=0
var timeline:=.0
var delta:=.0
var motion:PackedFloat64Array
var sim:J
var failed:=false
var frame_data=[]
var examples=[]
var minimum_passes=[]
var samples=[]
var ticks:=0
var trace:=false
var stalls=[]
var physics_usec:=0
var drawing_usec:=0

func start(stage:Field,mixer:Field.Sound,input:Field.Ports):
 field=stage
 sound=mixer
 ports=input
 for arg in OS.get_cmdline_user_args():
  if arg=="--voyage-stalls":trace=true
  if arg.begins_with("--voyage-quality="):opts.quality=clampi(arg.get_slice("=",1).to_int(),0,2)
  if arg.begins_with("--voyage-seats="):order=[clampi(arg.get_slice("=",1).to_int(),1,4)]
  if arg.begins_with("--voyage-seconds="):seconds=clampf(arg.get_slice("=",1).to_float(),1.,30.)
 opts.vibration=false
 opts.music=.0
 opts.effects=.0
 Engine.max_fps=0
 field.setup(opts,ports,sound)
 if DisplayServer.get_name()=="headless":
  printerr("Voyage profile requires a rendered window.")
  get_tree().quit(2)
  return
 sound.setup(opts)
 get_viewport().size_changed.connect(field.resize)
 var platform={"system":OS.get_name(),"release":not OS.is_debug_build(),"version":Engine.get_version_info().string,"renderer":RenderingServer.get_current_rendering_method(),"adapter":RenderingServer.get_video_adapter_name()}
 print("VOYAGE_DEVICE ",JSON.stringify(platform))
 advance_case()

func advance_case():
 if order.is_empty():
  finish()
  return
 if field.running:
  field.clear()
  await get_tree().process_frame
  await get_tree().process_frame
 count=order.pop_front()
 ports.setup([-1,-2,1001,1002].slice(0,count),opts)
 sim=J.new(count)
 var visits=[[.0,28.,.0,-.09,"sword"],[.0,-33.74,.0,-.088,"stick"],[37.49,25.25,PI*.5,-.082,"spear"],[.0,-62.67,.0,.083,"sword"]]
 frame_data.clear()
 for i in count:
  var p=sim.players[i]
  var home=visits[i]
  p.pos=sim.land.position(home[0],home[1])
  p.yaw=home[2]
  p.body_yaw=p.yaw
  p.pitch=home[3]
  p.weapon=home[4]
  p.region=sim.land.region(p.xy())
  p.ground=sim.land.material(p.xy())
  frame_data.append(J.EMPTY.duplicate(true))
 field.start(sim)
 field.set_screen("play")
 warm=0;begin=0;ticks=0
 previous=Time.get_ticks_usec()
 motion.clear()
 stalls.clear()
 physics_usec=0
 drawing_usec=0
 timeline=0.;delta=.0
 running=true

func _physics_process(dt:float):
 if not running:return
 # A single shared simulation, including a light combo and two shield stances.
 # The four spawn points occupy four separate rooms for a demanding viewpoint mix.
 for i in count:
  var cmd=frame_data[i]
  cmd.look=Vector2(.112*cos(timeline*1.79+i)*dt,.0)
  cmd.tap.clear()
  cmd.hold.clear()
  if i==0 and ticks%172 in [17,37,51]:cmd.tap.attack=true
  if i in [1,3]:cmd.hold.guard=true
 var cpu=Time.get_ticks_usec()
 var clock=sim.local_time
 sim.advance(dt,frame_data)
 delta+=sim.local_time-clock
 timeline+=dt
 ticks+=1
 if trace:physics_usec+=Time.get_ticks_usec()-cpu

func _process(dt:float):
 if not running:return
 var now=Time.get_ticks_usec()
 if begin==0:
  warm+=1
  if warm>=19 and now-previous>730000:
   begin=now
   previous=now
   tick_count=ticks
   examples.clear()
   samples.clear()
   minimum_passes.clear()
   for k in count:
    examples.append(2147483647)
    samples.append(0)
    minimum_passes.append(2147483647)
 else:
  motion.append((now-previous)*.001)
  if trace and now-previous>58500:
   stalls.append([ticks,(now-previous)*.001,physics_usec*.001,drawing_usec*.001])
  previous=now
  for i in count:
   var vp=field.views[i].vp
   var calls:int=vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
   if not field.views[i].hud.visible or vp.render_target_update_mode!=SubViewport.UPDATE_ALWAYS:calls=0
   examples[i]=mini(examples[i],calls)
   var triangles=vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
   minimum_passes[i]=mini(minimum_passes[i],triangles)
   samples[i]+=triangles
  if (now-begin)*.000001>=seconds and motion.size()>=12:
   running=false
   report(now)
   advance_case.call_deferred()
   return
 physics_usec=0
 field.draw_frame(minf(.09,dt),delta)
 delta=.0
 sound.track(minf(.09,dt),"play",sim)
 if trace:drawing_usec=Time.get_ticks_usec()-now

func report(now:int):
 motion.sort()
 var duration=(now-begin)*.000001
 var responsive=ticks>tick_count and examples.min()>0 and minimum_passes.min()>0 and field.views.size()==count
 for i in samples.size():samples[i]=int(float(samples[i])/motion.size())
 failed=failed or not responsive
 var sizes=[]
 for d in field.views:sizes.append(str(d.vp.size))
 var result={"seats":count,"quality":opts.quality,"window":str(get_window().size),"viewports":sizes,"min_batches":examples,"primitives":samples,"frames":motion.size(),"physics":ticks-tick_count,"seconds":snappedf(duration,.001),"fps":snappedf(motion.size()/duration,.1),"p50_ms":snappedf(motion[int(motion.size()*.5)],.1),"p95_ms":snappedf(motion[int(motion.size()*.95)],.1),"joints":field.bodies.p0.courier.budget.stream.active,"active":responsive}
 print("VOYAGE_RESULT ",JSON.stringify(result))
 if trace:print("VOYAGE_STALLS ",JSON.stringify(stalls))

func finish():
 running=false
 sound.finish()
 field.clear()
 await get_tree().create_timer(.116).timeout
 print("VOYAGE_PROFILE ", "FAILED" if failed else "OK")
 get_tree().quit(1 if failed else 0)

