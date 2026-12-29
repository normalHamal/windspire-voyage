## Exercise the assembled hero through authored transitions, including the frame
## on either side of the release, using only gameplay controls.
extends SceneTree
const J=preload("res://core/journey.gd")
const A=J.A
const F=J.Fighter
const B=J.B
const P=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
var figure:=P.new()
var c
var hero:F
var game:J
var total:=0
var errors:=0
func _initialize():
 run.call_deferred()
func check(ok:bool,message:String):
 total+=1
 if not ok:
  if errors<22:printerr("FAIL "+message)
  errors+=1
func run():
 root.add_child(figure)
 game=J.new()
 for f in game.foes:f.hp=.0
 hero=game.players[0]
 figure.build(Art.new(),hero,true)
 c=figure.courier
 for yaw in [.0,.759,-2.136]:
  hero.yaw=yaw
  hero.body_yaw=yaw
  for pitch in [-.91,-.61,-.31,0.,.31,.61,.91]:
   hero.weapon="bow"
   hero.pitch=pitch
   hero.cue("draw")
   for j in 38:
    hero.expire(1./30.)
    figure.tick(1./30.,hero.elapsed)
   hero.attack("release")
   for j in 4:
    hero.expire(1./60.)
    figure.tick(1./60.,hero.elapsed)
   var nock=c.gear.global_transform*c.gear.arrow_nock
   var tip=c.gear.global_transform*c.gear.arrow_point
   var err=1000.*nock.distance_to(hero.nock())
   check(err<.2,"arrow socket "+str(yaw)+" "+str(pitch)+" diff "+str(err)+" mm")
   check(rad_to_deg(nock.direction_to(tip).angle_to(hero.facing()))<.25,"arrow direction")
 hero.yaw=.0;hero.body_yaw=.0;hero.pitch=.0
 for hz in [17,24,30,60,120]:
  for hold in [.0,.19,.632,1.021,1.89]:
   await shot(hz,hold)
  for cancel in ["roll","guard"]:await aborted(hz,cancel)
  await transitions(hz)
 figure.queue_free()
 await process_frame
 print("Motion ",total," checks / ",errors," failures")
 quit(1 if errors else 0)


func reset():
 game.arrows.clear()
 game.events.clear()
 hero.cue("idle")
 hero.pos=Vector3(0.,0.,28.)
 hero.yaw=.0;hero.body_yaw=.0;hero.pitch=.0
 hero.grounded=true;hero.velocity=Vector2.ZERO;hero.vy=.0
 hero.crouched=false;hero.stance=.0
 hero.charge=.0
 hero.bag.arrow=99
 hero.buffer=.0
 hero.cooldown=.0
 hero.last_guard=false
 hero.weapon="bow"
 figure.tick(.0,0.)
func step(hz:int,cmd:Dictionary):
 var dt=1./hz
 game.advance(dt,[cmd])
 figure.tick(dt,game.elapsed)
 check(c.skeleton.global_transform.is_finite(),"matrix")
 check(abs(c.player.current_animation_position*30.-c.tick)<.014 or not c.player.is_playing(),"motion clock "+c.shot)
 for id in ["eye_l","eye_r","pelvis","spine_02","hand_l","hand_r","foot_l","foot_r"]:
  var joint=c.skeleton.get_bone_global_pose(c.joints[id])
  check(joint.is_finite() and joint.basis.determinant()>.821,"invalid pose "+id+" "+c.shot)
func shot(hz:int,duration:float):
 reset()
 var previous=.0
 var first_launch=-1.
 var draw_seen=false
 var last_nock=Vector3.ZERO
 var held=ceili(duration*hz)
 var post=0
 for i in ceili((duration+.93)*hz):
  var cmd=J.EMPTY.duplicate(true)
  if i==0:cmd.tap.attack=true
  if i<held:cmd.hold.attack=true
  step(hz,cmd)
  if c.shot=="Bow_Draw":
   draw_seen=true
   check(c.tick>=previous-.0001,"backward draw")
   previous=c.tick
   last_nock=c.gear.global_transform*c.gear.arrow_nock
  if c.shot=="Bow_Loose" and post==0:
   post=1
   var nock=c.gear.global_transform*c.gear.arrow_nock
   check(previous>24.4,"short draw reached full extension")
   check(nock.distance_to(hero.nock())<.084,"transfer string "+str(nock.distance_to(hero.nock())))
   check(last_nock.distance_to(nock)<.089,"discontinuous draw "+str(last_nock.distance_to(nock)))
  if hero.count("arrow")<99 and first_launch<0.:
   first_launch=float(i)/hz
   check(game.arrows.size()==1,"one shot emitted")
   if game.arrows.size()==1:
    var d=game.arrows[0]
    var end=hero.nock()+hero.facing()*(.784+(hero.elapsed-hero.start_hit)*(31.+26.*hero.charge))
    end.y-=2.92*(hero.elapsed-hero.start_hit)**2
    check(d.pos.distance_to(end)<.001,"first substep "+str(d.pos.distance_to(end)))
    check(absf(d.power-clampf(held/(float(hz)*F.PULL_TIME),0.,1.))<.001,"retained charge")
 check(hero.count("arrow")==98 and draw_seen and post,"saw draw, loose and one arrow")
 var t=float(held)/hz
 var expected=t+maxf(.0,F.PULL_TIME-t)*F.QUICK_LOOSE+2./30.
 check(absf(first_launch-expected)<=2.1/hz,"launch time "+str(first_launch)+" expected "+str(expected))
 await process_frame
func aborted(hz:int,key:String):
 reset()
 for i in ceili(1.3*hz):
  var cmd=J.EMPTY.duplicate(true)
  if i==0:cmd.tap.attack=true
  if i<.53*hz:cmd.hold.attack=true
  if i==ceili(.53*hz):cmd.tap[key]=true
  step(hz,cmd)
 check(hero.count("arrow")==99 and game.arrows.is_empty(),"cancel "+key)
 await process_frame
func transitions(hz:int):
 reset()
 hero.weapon="sword"
 var states={}
 for i in ceili(6.13*hz):
  var t=float(i)/hz
  var cmd=J.EMPTY.duplicate(true)
  if i==0 or i==ceili(1.692*hz):cmd.tap.crouch=true
  if t>.965 and t<2.66:cmd.walk=Vector2(1.,.0)
  if t>2.62 and t<3.67:cmd.hold.guard=true
  if i==ceili(4.073*hz):cmd.tap.jump=true
  if i==ceili(5.143*hz):cmd.tap.roll=true
  step(hz,cmd)
  states[c.shot]=true
 for clip in ["Crouch_Down","Crouch_Idle","Crouch_Walk","Crouch_Up","Walk","Guard_Raise","Guard","Airborne","Landing","Roll","Idle"]:
  check(states.has(clip),"no "+clip+" at "+str(hz)+" Hz")
 await process_frame

