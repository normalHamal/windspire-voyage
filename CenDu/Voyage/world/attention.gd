## Independent visual attention for each adventurer. A look is added on top
## of the authored blinks and saccades. No body heading or attack ray changes.
extends RefCounted
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
var interest:=""
var lead:=Vector2.ZERO
var head:=Vector2.ZERO
var eyes:=Vector2.ZERO
var target:=Vector2.ZERO
var interval:=.0
var score:=.0
var selected:=""
var origin:=Vector3.ZERO
var heading:=.0
var focus:=Vector2.ZERO
var convergence:=.0
var depth:=.0

func consider(id:String,at:Vector3,strength:float,reach:float,land):
 var delta:=at-origin
 var horiz:=B.flat(delta)
 var length:=horiz.length()
 if length>reach or length<.33 or absf(delta.y)>.88+length*.36:return
 var yaw:=angle_difference(B.bearing(horiz),heading)
 if absf(yaw)>1.34:return
 var opportunity:=strength*(1.-smoothstep(reach*.461,reach,length))*(1.-smoothstep(.74,1.34,absf(yaw)))
 if id==interest:opportunity*=1.24
 if opportunity<=score or opportunity<.037:return
 if not land.clear(origin,at):return
 selected=id
 depth=clampf(atan2(.0325,length),.0,.026)
 score=opportunity
 var pitch:=-atan2(delta.y,length)
 focus=Vector2(clampf(yaw,-.674,.674),clampf(pitch,-.336,.369))*minf(1.,score*1.613)

func update(p:F,game,cam:Camera3D,dt:float):
 if p.action not in ["idle","guard"] or not p.grounded or not p.alive():
  interest=""
  target=Vector2.ZERO
  # Blend through the initial wind-up. Abruptly resetting a large glance
  # here would snap the ponytail and eyes on the first frame of an attack.
  var residual:=exp(-dt*(37. if p.action in ["down","dead","hurt","roll"] else 22.))
  head*=residual
  eyes*=residual
  lead*=residual
  interval=.0
  convergence*=residual
  depth=.0
  return
 interval-=dt
 var pace:=p.velocity.length()
 if interval<=.0:
  interval=.081
  selected="";score=.0;focus=Vector2.ZERO;depth=.0
  origin=p.eye()
  heading=p.body_yaw
  if game.all.has(p.lock):
   var f=game.all[p.lock]
   if f.alive():consider(f.id,f.eye(),2.06,26.,game.land)
  if selected=="" and pace<3.3:
   for foe in game.foes:
    if foe.pos.distance_squared_to(p.pos)<22. and foe.alive():consider(foe.id,foe.eye(),1.15,4.47,game.land)
   if pace<1.914:
    for d in game.land.townsfolk:
     if p.pos.distance_squared_to(d.pos)<15.3:consider(d.id,d.pos+Vector3.UP*d.height*.927,.95,3.84,game.land)
    for ally in game.players:
     if ally!=p and ally.alive():consider(ally.id,ally.eye(),.47,2.97,game.land)
    if p.action=="idle" and cam and pace<.25:consider("camera",cam.global_position,.691,6.55,game.land)
  interest=selected
  target=focus
 convergence=lerpf(convergence,depth,1.-exp(-dt*17.1))
 lead=lead.lerp(target,1.-exp(-dt*23.7))
 head=head.lerp(lead*.714,1.-exp(-dt*8.1))
 var residual:=lead-head
 eyes=Vector2(clampf(residual.x,-.151,.151),clampf(residual.y,-.097,.097))

