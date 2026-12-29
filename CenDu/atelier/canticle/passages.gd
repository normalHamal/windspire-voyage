## Check elevations, doorway sightlines and the full-height shoulder rig on
## the same map as the editable castle. All samples stay in memory.
extends SceneTree
const J=preload("res://core/journey.gd")
const Orbit=preload("res://world/third_person.gd")
const Carillon=preload("res://canticle/canticle.gd")
const VIEW=Carillon.COVER
var s:=J.new()
var p:J.Fighter=s.players[0]
var rig:=Orbit.new()
var cam:=Camera3D.new()
var trouble:=[]
var routes:={}
var samples:=0
var shots:=0
var tallest:=-100.
var distance:=1000.
var height_delta:=.0
var eye_lower:=1000.
var cam_ok:=0
var doors:=0
var red:=0
var rays:=0
var out:={}
func _initialize():
 run.call_deferred()
func require(v:bool,info:String):
 if not v and trouble.size()<23:
  trouble.append(info)
  push_error(info)
func assess(pos:Vector3,angle:float,lock:bool):
 var r:=1.06 if lock else 1.34
 rig.user_distance=r
 for pitch in [-1.197,-.242,.636]:
  p.lock="titan" if lock else ""
  p.pitch=pitch
  p.yaw=angle
  p.body_yaw=angle
  p.pos=pos
  p.cue("idle")
  rig.reset()
  rig.tick(1./60.,2.6,1.778)
  var eye:=cam.global_position
  require(eye.is_finite(),"Camera finite")
  tallest=maxf(tallest,eye.y)
  eye_lower=minf(eye_lower,eye.y-s.land.height(J.B.flat(eye)))
  var aabb:=AABB(VIEW.position+Carillon.ORIGIN,VIEW.size)
  require(not aabb.has_point(eye),"Eye inside the foundry")
  var q:=eye.clamp(aabb.position,aabb.end)
  distance=minf(distance,eye.distance_to(q))
  if s.land.clear(eye,rig.follow+Vector3.UP*1.351):cam_ok+=1
  if lock:
   var target:Vector3=s.all.titan.center()
   require(aabb.intersects_segment(eye,target)==null,"Crown crossed the lock-on line")
   for n in 9:
    var hazard:=target+Vector3(7.3*cos(n*.69813),5.426-target.y,7.3*sin(n*.69813))
    require(aabb.intersects_segment(eye,hazard)==null,"Crown crossed danger ring")
    red+=1
   rays+=1
  shots+=1
func line(key:String,a:Vector2,b:Vector2,probe=true):
 var n:=ceili(a.distance_to(b)/.061)
 var last:=s.land.height(a)
 var sizes:={}
 var hit0:=shots
 var ok0:=cam_ok
 for i in range(n+1):
  var d:=a.lerp(b,float(i)/float(n))
  var y:=s.land.height(d)
  var surface:=s.land.material(d)
  sizes[surface]=1+int(sizes.get(surface,0))
  var xy:=Vector3(d.x,y,d.y)
  require(y>J.Atlas.VOID,key+" gap "+str(xy))
  require(not s.land.blocked(d,y,p.radius),key+" blocked "+str(xy))
  require(absf(last-y)<.197,key+" step "+str(xy))
  require(surface not in ["spike","lava","void"],key+" terrain "+surface+" "+str(xy))
  height_delta=maxf(height_delta,absf(last-y))
  samples+=1
  if probe and (i%13==0 or i==n):
   var angle:=atan2(b.x-a.x,-b.y+a.y)
   for side in [-1.,.0,1.,2.]:assess(xy,angle+side*.5*PI,false)
  last=y
 routes[key]={"samples":n+1,"ground":sizes,"camera_tests":shots-hit0,"eye_rays_in_atlas":cam_ok-ok0}
func gap(a:Vector2,b:Vector2):
 var one:=s.land.position(a.x,a.y)
 var two:=s.land.position(b.x,b.y)
 for u in [.2,1.17,1.812]:
  var v:Vector3=Vector3.UP*u
  require(s.land.clear(one+v,two+v),"Doorway "+str(one)+" "+str(two))
  doors+=1
func run():
 root.add_child(rig)
 rig.add_child(cam)
 rig.build(null,p,cam,s)
 require(s.land.blocked(Vector2(.0,-10.14),1.4,.33),"Missing seal")
 require(s.land.blocked(Vector2(.0,-48.2),3.1,.33),"Missing royal gate")
 s.land.unlocked=2
 s.land.elite_done=true
 line("single_rail",Vector2(.0,-7.),Vector2(.0,-32.))
 line("knight",Vector2(.0,-32.),Vector2(.0,-47.3))
 line("portal",Vector2(.0,-47.3),Vector2(.0,-72.6))
 line("western_approach",Vector2(12.51,25.25),Vector2(25.6,25.25))
 line("west_hall",Vector2(25.6,25.25),Vector2(36.,25.25))
 line("pendulums",Vector2(36.,25.25),Vector2(56.,25.25))
 line("forge",Vector2(56.,25.25),Vector2(64.26,25.25))
 line("furnace_arch",Vector2(64.26,25.25),Vector2(64.26,16.))
 line("long_stair",Vector2(64.26,16.),Vector2(64.26,-5.))
 line("choir",Vector2(64.26,-5.),Vector2(64.26,-8.71))
 line("lift_balcony",Vector2(64.26,-8.71),Vector2(51.18,-8.71))
 line("lift_door",Vector2(51.18,-8.71),Vector2(45.5,-8.))
 line("drain_exit",Vector2(43.91,36.50),Vector2(57.26,36.50))
 for x in [22.521,35.861,39.739,46.059,52.379,55.974]:
  gap(Vector2(x-1.304,25.25),Vector2(x+1.304,25.25))
 for z in [20.717,14.741,8.764,2.787,-3.19,-5.31]:
  gap(Vector2(64.26,z-1.038),Vector2(64.26,z+1.038))
 for z in [-8.85,-29.278,-37.917,-46.978,-57.36]:
  gap(Vector2(.0,z-1.13),Vector2(.0,z+1.13))
 # Include both call gates plus embarked ascent and descent.
 s.gears.solved.counter=true
 p.pos=s.land.position(45.5,-8.)
 p.grounded=true
 for y in [J.Clockwork.DOWN,J.Clockwork.UP]:
  s.gears.use(s,p,s.land.landmarks.cage)
  for i in 157:
   s.gears.tick(s,1./60.)
   require(absf(p.pos.y-s.land.lift.h)<.0002,"Lift passenger height")
   if i%13==0:assess(p.pos,PI*.5,false)
  require(absf(p.pos.y-y)<.0001,"Lift stop")
  if y==J.Clockwork.DOWN:line("lift_quay",Vector2(45.5,-8.),Vector2(41.5,-8.),false)
 # In the last arena measure lock-on axes and ground circles over a dense
 # annulus of practical player positions, including jumps.
 for j in 64:
  var theta:=j*TAU/64.
  for radius in [1.41,3.56,6.47,9.31]:
   var pt:Vector2=s.all.titan.xy()+Vector2.from_angle(theta)*radius
   if s.land.blocked(pt,5.42,p.radius):continue
   for h in [.0,1.421]:
    assess(s.land.position(pt.x,pt.y)+Vector3.UP*h,theta-.5*PI,true)
 require(shots==cam_ok,"Blocked player centre")
 require(distance>5.,"Insufficient camera clearance")
 var report={
  "errors":trouble,"routes":routes,"floor_samples":samples,"max_step_m":height_delta,
  "doorway_rays":doors,"camera_samples":shots,"clear_center_lines":cam_ok,
  "max_camera_height_m":tallest,"min_crown_gap_m":distance,"min_eye_terrain_m":eye_lower,
  "lock_on_rays":rays,"hazard_rays":red}
 var saved:=FileAccess.open(OS.get_environment("CANTICLE_WORK")+"/passages.json",FileAccess.WRITE)
 saved.store_string(JSON.stringify(report,"  "))
 saved.close()
 report.erase("routes")
 print("PASSAGES ",JSON.stringify(report))
 rig.free()
 quit(0 if trouble.is_empty() else 1)

