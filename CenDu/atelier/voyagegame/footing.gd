## Independent pose probes across each slope, heading and move. The ankle and
## ball contact references are those of the authored standing pose.
extends SceneTree
const J=preload("res://core/journey.gd")
const B=J.B
const Puppet=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
var errors:=0
var cases:=0
var worst:=.0
var toe_error:=.0
var knee_tip:=.0
func check(ok:bool,message:String):
 cases+=1
 if not ok:
  errors+=1
  if errors<=8:printerr("FAIL ",message)

func _initialize():run.call_deferred()
func run():
 var game:=J.new()
 var p=game.players[0]
 var figure=Puppet.new()
 root.add_child(figure)
 figure.build(Art.new(),p)
 figure.floor_at=game.land
 var c=figure.courier
 var s:Skeleton3D=c.skeleton
 var flat=p.pos
 figure.tick(.0,.0)
 var resting_shadow=figure.shade.global_position.y
 var baseline=c.hand
 for ramp in game.land.spans:
  if ramp.a.y==ramp.b.y:continue
  p.pos=ramp.a.lerp(ramp.b,.5)
  for h in 20:
   p.yaw=h*PI/10.
   p.body_yaw=p.yaw
   p.velocity=Vector2.ZERO
   c.rest=0.
   figure.tick(.0,.0)
   var floor_level=p.pos+Vector3.UP*c.footing.heel_plane
   var up=c.footing.normal
   check(figure.shade.visible and figure.shade.global_basis.y.normalized().distance_to(up)<.00005,"shadow orientation")
   for side in ["_l","_r"]:
    var foot=s.to_global(s.get_bone_global_pose(c.joints["foot"+side]).origin)
    var ball=s.to_global(s.get_bone_global_pose(c.joints["ball"+side]).origin)
    var da=absf((foot-floor_level).dot(up)-.102098)
    var db=absf((ball-floor_level).dot(up)-.034931)
    worst=maxf(worst,da)
    toe_error=maxf(toe_error,db)
    check(da<.0015 and db<.0015,"contact %.6f %.6f %s %s %s"%[da,db,ramp.id,h,side])
   for move in [2.,4.6]:
    p.velocity=B.front(p.yaw)*move
    for i in 12:
     p.foot_phase=i/12.
     figure.tick(.0,.0)
     check(c.hand.is_finite(),"invalid hand position")
     for side in ["_l","_r"]:
      var hip=s.to_global(s.get_bone_global_pose(c.joints["thigh"+side]).origin)
      var knee=s.to_global(s.get_bone_global_pose(c.joints["calf"+side]).origin)
      var foot=s.to_global(s.get_bone_global_pose(c.joints["foot"+side]).origin)
      var extension=knee.distance_to(foot)+hip.distance_to(knee)
      check(absf(extension-.908)<.001,"segment %f"%extension)
 p.pos=flat
 p.velocity=Vector2.ZERO
 p.yaw=.0;p.body_yaw=.0
 c.rest=0.
 figure.tick(.0,.0)
 check(c.hand.distance_to(baseline)<.0001,"pose restore %.6f"%c.hand.distance_to(baseline))
 p.grounded=false
 for k in [1.,2.,6.]:
  p.pos.y=k
  figure.tick(.0,.0)
  check(figure.shade.visible==(k<4.25),"shadow visible")
  if k<4.25:check(absf(figure.shade.global_position.y-resting_shadow)<.004,"shadow movement")
 print("BRIDGE FEET ",cases," checks, ",errors," failures. Standing sole ",worst*1000.," mm / toe ",toe_error*1000.," mm")
 figure.queue_free()
 await process_frame
 quit(1 if errors else 0)
