## Camera-only sweep including the half-second follow-through after standing.
## Look for impacts at the lips of overhead beams and the upper plane of the
## cistern. Call with -- 144 for the extended sweep, measured at 120 Hz.
extends SceneTree
const Rig=preload("res://world/third_person.gd")
const J=preload("res://core/journey.gd")
const A=preload("res://world/brush.gd")
var g:=J.new()
var p=g.players[0]
var frame=Rig.new()
var cam:=Camera3D.new()
var edges=0
var valid=0
var trials=0
var peak=.0
func _initialize():go.call_deferred()
func step():
 p.expire(1./120.)
 frame.tick(1./120.,p.elapsed)
func go():
 root.add_child(cam)
 root.add_child(frame)
 frame.build(A.new(),p,cam,g)
 frame.bob_enabled=false
 frame.amplitude=.0
 p.grounded=true
 g.story.seals.keep=true
 var params=OS.get_cmdline_user_args()
 var n:=maxi(1,int(params[0])) if params.size() else 48
 for start in [.061,6.,11.967]:
  p.pos=g.land.position(44.+start,36.5)
  for h in n:
   p.yaw=h*TAU/n
   p.body_yaw=p.yaw
   var vmax=.0
   var bad_at=[]
   var where=0.
   for offset in [.18,.2,.218,.257,.274,.34,.374,.51,.68,1.06,1.12]:
    frame.reset()
    p.pitch=-.12
    p.cue("idle")
    for i in 5:step()
    p.cue("down",1.12)
    for i in ceili(offset*120.):step()
    var eye=cam.position
    p.cue("rise",.212 if offset<1.12 else 22./30.)
    var limit=ceili(p.duration*120.)
    for i in limit+60:
     if i==limit:p.cue("idle")
     step()
     var speed=eye.distance_to(cam.position)*120
     valid+=1
     if speed>4.18:edges+=1
     if speed>vmax:
      vmax=speed
      where=offset
      bad_at=[i,limit,frame.boom,cam.position]
     eye=cam.position
    trials+=1
   peak=maxf(peak,vmax)
   if vmax>4.18:print("ANOMALY ",start," ",p.yaw," ",vmax," ",where," ",bad_at)
 print("CAMERA RETURN ",trials," transitions, ",valid," ticks, peak ",peak," m/s, ",edges," failures")
 quit(1 if edges else 0)
