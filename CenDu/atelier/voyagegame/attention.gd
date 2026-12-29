## Look-at changes are presentation only. Use paired rigs at the same animation
## tick to check ocular lead, heading, reversibility and zero weapon drift.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const J=Field.J
var n:=0
var errors:=0
var worst:=0.
func check(pass0:bool,msg:String):
 n+=1
 if pass0:return
 if errors<9:printerr("FAIL ",msg)
 errors+=1
func _initialize():run.call_deferred()
func rot(rig,bone:String)->Quaternion:
 var c=rig.courier
 return (c.skeleton.global_transform*c.skeleton.get_bone_global_pose(c.joints[bone])).basis.orthonormalized().get_rotation_quaternion()
func run():
 var game=J.new(2)
 var p=game.players[0]
 var actor=game.players[1]
 var frame=Field.Puppet.new()
 var baseline=Field.Puppet.new()
 root.add_child(frame)
 root.add_child(baseline)
 var cam:=Camera3D.new()
 root.add_child(cam)
 var art=Field.Art.new()
 p.yaw=.0;p.body_yaw=.0
 p.pos=Vector3(0.,.0,28.)
 actor.pos=Vector3(.0,.0,32.)
 cam.position=p.eye()+Vector3(.84,.37,-3.)
 for foe in game.foes:foe.hp=0
 game.land.townsfolk.clear()
 frame.build(art,p)
 baseline.build(art,p)
 var watch=frame.courier.attention
 for test in ["right","left","partner","foe","hit","blind","retreat","ranged"]:
  p.cue("idle")
  p.lock=""
  actor.pos=p.pos+Vector3.BACK*3.
  cam.position=p.eye()+Vector3.BACK*3.
  match test:
   "right":cam.position=p.eye()+Vector3(.84,.37,-3.)
   "left":cam.position=p.eye()+Vector3(-.84,-.32,-3.)
   "partner":actor.pos=p.pos+Vector3(.45,.0,-1.5)
   "foe":
    actor.pos=p.pos+Vector3(-1.,.0,-1.8)
    p.lock=actor.id
   "hit":p.cue("hurt",.38)
   "blind":
    cam.position=p.eye()+Vector3(.81,.36,-3.1)
    game.land.wall(.0,26.5,4.,.11,2.3)
   "ranged":
    p.weapon="bow"
    p.cue("draw")
  for j in 60:
   var dt:=1./60.
   watch.update(p,game,cam,dt)
   frame.tick(dt,.0)
   baseline.tick(dt,.0)
   var error=frame.right_hand.distance_to(baseline.right_hand)
   worst=maxf(worst,error)
   check(error<.00001,"unwanted hand displacement")
   check(absf(watch.eyes.x)<.152 and absf(watch.eyes.y)<.098,"eye rotation limit")
   check(p.body_yaw==0. and p.yaw==0.,"body yaw")
   if test=="right" and j==1:check(absf(watch.eyes.x)>absf(watch.head.x),"eyes lead the neck")
  var relative=rot(frame,"head")*rot(baseline,"head").inverse()
  var facing=relative*Vector3.FORWARD
  if test in ["right","partner"]:check(facing.x>.055,test+" yaw "+str(facing))
  if test in ["left","foe"]:check(facing.x<-.06,test+" yaw "+str(facing))
  if test=="right":check(facing.y>.039,"pitch up")
  if test=="left":check(facing.y<-.035,"pitch down")
  if test in ["hit","blind","retreat","ranged"]:check(facing.distance_to(Vector3.FORWARD)<.002,"rest pose "+test)
  if test in ["foe","partner"]:check(watch.interest==actor.id,"actor priority")
  print(test," ",watch.interest," ",facing)
 print("ATTENTION ",n," checks, ",errors," failures. Maximum hand drift ",worst*1000.," mm")
 quit(0 if errors==0 else 1)
