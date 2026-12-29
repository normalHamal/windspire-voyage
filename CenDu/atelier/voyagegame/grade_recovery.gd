## Sample both ways out of a fall on the steep 12 m cistern ramp.
## Default: twelve directions across the foot, middle and crest of the span.
## Optional: --azimuths 24 --station 11.967 --all (every valid input tick).
## The simulation, rate, camera collision solver and model use their real clocks.
extends SceneTree
const Puppet=preload("res://world/puppet.gd")
const Rig=preload("res://world/third_person.gd")
const J=preload("res://core/journey.gd")
const A=preload("res://world/brush.gd")
var g:=J.new()
var p=g.players[0]
var puppet=Puppet.new()
var frame=Rig.new()
var cam:=Camera3D.new()
var count:=0
var errors:=0
var maxes:=Vector3.ZERO
func _initialize():go.call_deferred()
func ok(pass0:bool,why:String):
 count+=1
 if pass0:return
 errors+=1
 if errors<=9:printerr("FAIL ",why)
func read()->Vector3:
 var c=puppet.courier
 return c.skeleton.get_bone_global_pose(c.joints.head).origin
func tick(dt:float):
 p.expire(dt)
 puppet.tick(dt,p.elapsed)
 frame.tick(dt,p.elapsed)
func go():
 root.add_child(cam)
 root.add_child(puppet)
 root.add_child(frame)
 var art:=A.new()
 puppet.build(art,p,false)
 frame.build(art,p,cam,g)
 frame.bob_enabled=false
 frame.amplitude=.0
 puppet.floor_at=g.land
 p.pitch=-.12
 p.grounded=true
 g.story.seals.keep=true
 var params:=OS.get_cmdline_user_args()
 var headings:=int(params[params.find("--azimuths")+1]) if "--azimuths" in params else 12
 var stops:=[.061,6.,11.967]
 if "--station" in params:stops=[float(params[params.find("--station")+1])]
 ok(headings>0,"missing sweep directions")
 for h in headings:
  p.yaw=h*TAU/headings
  p.body_yaw=p.yaw
  for s in stops:
   p.pos=g.land.position(44.+s,36.5)
   maxes=Vector3.ZERO
   var prev:=errors
   var early:=range_pass(params)
   print("GRADE_RESULT %.3f %.3f %.4f %.3f %.3f %.4f %d"%[p.yaw,s,maxes.x,maxes.y,early,maxes.z,errors-prev])
 print("RAMP RISE ",count," checks / ",errors," failures.")
 quit(1 if errors else 0)

func range_pass(params:PackedStringArray)->float:
 var early:=0.
 for hz in [30,60,120]:
  var dt:=1./float(hz)
  var cases=[.18,.232,.273,.327,.36,.416,.458,.51,.59,.68,.759,.87,1.06,1.12]
  if "--all" in params:
   for j in range(ceili(.18*hz),floori(1.115*hz)):cases.append(float(j)/hz)
  for offset in cases:
   p.pitch=-.12
   frame.reset()
   p.cue("idle")
   for i in ceili(.37*hz):tick(dt)
   p.force=2
   p.cue("down",1.12)
   var steps:=ceili(offset*hz)
   for i in steps:tick(dt)
   var start=read()
   var previous=read()
   var eye=cam.position
   var results:=Vector3.ZERO
   var dur:=.212
   if offset<1.12:
    var cmd=J.EMPTY.duplicate(true)
    cmd.tap.jump=true
    g._play(p,dt,cmd)
   else:
    p.cue("rise",22./30.)
    dur=22./30.
   ok(p.action=="rise" and is_equal_approx(p.duration,dur),"duration")
   for i in ceili(dur*hz):
    tick(dt)
    var head:=read()
    var travel:=head.distance_to(previous)/dt
    var sweep:=cam.position.distance_to(eye)
    if "--detail" in params and (travel>15. or start.y-head.y>.11):print("detail ",hz," ",offset," ",i," ",puppet.courier.tick," ",head," ",travel)
    ok(head.is_finite() and cam.position.is_finite(),"valid body")
    results=results.max(Vector3(start.y-head.y,travel,sweep))
    previous=head
    eye=cam.position
   if offset<.35:early=maxf(early,results.y)
   maxes=maxes.max(results)
   ok(results.x<.113 and results.y<17.8 and results.z/dt<4.18,"continuity "+str([p.yaw,p.pos,hz,offset,results]))
   if offset<.35:ok(results.x<.116 and results.y<12.45,"no early lurch "+str([hz,offset,results]))
   ok(previous.y>1.553,"standing")
   ok(p.grounded and p.hp>0.,"simulation unchanged")
 return early