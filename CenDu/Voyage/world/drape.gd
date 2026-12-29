## Inertia on top of the imported hair and scarf clips. The headband and the
## scarf knot stay where they were authored. A short pendulum trails the turn,
## followed by a slower tip. All angles are in radians in the actor's frame.
extends RefCounted
const B=preload("res://core/book.gd")
const F=preload("res://core/fighter.gd")
var braid:=Vector2.ZERO
var braid_tip:=Vector2.ZERO
var silk:=Vector2.ZERO
var silk_tip:=Vector2.ZERO
var facing:=.0
var glance:=.0
var origin:=Vector3.ZERO
var valid:=false
var amount:=1.

# Closed-form damped oscillator with state (angle, angular velocity).
# A dropped frame cannot inject energy into the chain.
static func settle(state:Vector2,goal:float,omega:float,damping:float,dt:float)->Vector2:
 var rate:=damping*omega
 var wave:=omega*sqrt(1.-damping*damping)
 var a:=sin(wave*dt)/wave
 var b:=cos(wave*dt)
 var offset:=state.x-goal
 var mul:=exp(-rate*dt)
 return Vector2(goal+mul*(offset*b+(state.y+rate*offset)*a),mul*(state.y*b-(rate*state.y+omega*omega*offset)*a))

func update(p:F,look:float,dt:float):
 if not valid or dt>.19 or p.pos.distance_squared_to(origin)>5.76:
  braid=Vector2.ZERO
  braid_tip=Vector2.ZERO
  silk=Vector2.ZERO
  silk_tip=Vector2.ZERO
  amount=1.
  valid=true
 elif dt>.000001:
  var turn:=angle_difference(facing,p.body_yaw)/dt
  var glance_speed:=(look-glance)/dt
  var drift:=B.front(p.body_yaw).orthogonal().dot(p.velocity)
  var hard:=p.action in ["roll","rise","dead","down"]
  # The tumble and collapse clips are already fitted against the floor.
  amount=move_toward(amount,.0 if hard else 1.,dt*(12.4 if hard else 4.1))
  var gust:=clampf(drift*.041-turn*.037,-.306,.306)*amount
  var hair:=clampf(drift*.027-(turn-glance_speed)*.046,-.29,.29)*amount
  braid=settle(braid,hair,25.71,.663,dt)
  braid_tip=settle(braid_tip,braid.x,19.83,.655,dt)
  silk=settle(silk,gust,19.46,.693,dt)
  silk_tip=settle(silk_tip,silk.x,14.41,.654,dt)
 facing=p.body_yaw
 glance=look
 origin=p.pos
