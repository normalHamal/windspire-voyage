## Fit held edges to the visible deck. The body, strike clock and gameplay
## trajectories are authoritative. Only the two local arm chains and FX move.
extends RefCounted
const Atlas=preload("res://core/atlas.gd")
const F=preload("res://core/fighter.gd")
const Ramp=preload("res://world/ramp_pose.gd")
const B=Atlas.B
const TIP=Vector3(-.28336,1.45631,1.20121)
const STEEL=[TIP,Vector3(-.29903,1.43582,1.17651),Vector3(-.357,1.355,1.001),
 Vector3(-.5961,1.0335,.4661),Vector3(-.5949,1.0326,.4669)]
const POINT=[Vector3(0.,1.7563,0.),Vector3(.04,1.57,0.),Vector3(-.04,1.57,0.),
 Vector3(.062,1.444,0.),Vector3(-.062,1.444,0.),Vector3(.078,1.247,-.085),Vector3(-.078,1.247,-.085),
 Vector3(.098,1.203,-.068),Vector3(-.098,1.203,-.068),Vector3(.023,1.674,0.),Vector3(-.023,1.674,0.)]
const KNOT=[Vector3(-.019,1.018,.013),Vector3(.008,1.018,-.024),Vector3(.056,1.018,-.016),
 Vector3(.062,1.018,.022),Vector3(.048,1.018,.042),Vector3(.004,1.018,.043),
 Vector3(-.044,.978,.015),Vector3(.051,.978,.061),Vector3(.074,.978,.023),Vector3(.027,.978,-.043)]
const NOCK=[Vector3(0.,-.688,-.161),Vector3(0.,-.63,-.186)]
var rim:Array=[]
var terrain:Atlas
var extended:=Ramp.new()
var deck:Ramp
var axis:=Vector3.ZERO
var face:=Vector3.UP
var owner_id:=-1
var last_serial:=-1
var last_move:=""
var last_weapon:=""
var anchor:=Vector3.ZERO
var current:=Transform3D.IDENTITY
var local:=Transform3D.IDENTITY
var times:Array[float]=[]
var hands:Array[Vector3]=[]
var tips:Array[Vector3]=[]

func _init():
 # Enclose both shield rims. Include the bevel at their lowest latitude.
 for i in 16:
  var t:=i*TAU/16.
  rim.append(Vector3(.3665*cos(t),.3665*sin(t),.073))

func _section(p:F,contact:Ramp)->Ramp:
 if contact.upright or contact.kneeling:return contact
 # A lance extends beyond the leg solver's reach at the foot of a ramp.
 var point:=p.xy()
 if not terrain.floor_cells.is_empty() and terrain.floor_cells.has(Atlas.cell(point)):return null
 for s in terrain.spans:
  if s.a.y>=s.b.y:continue
  var off:=point-B.flat(s.a)
  var at:=off.dot(s.axis)
  if at< -2.69 or absf(off.cross(s.axis))>s.w*.5+.37:continue
  if at>=(-1.27 if p.grounded else s.length+1.27):continue
  var slope:float=(s.b.y-s.a.y)/s.length
  var height:float=p.pos.y-s.a.y-slope*clampf(at,.0,s.length)
  if height<-.066 or height>(.066 if p.grounded else 1.3):continue
  extended.slab=s
  extended.along=at
  extended.base=s.a.y-p.pos.y
  extended.slope=slope
  extended.floor_h=.0955*sqrt(1.+extended.slope*extended.slope)-.082
  extended.low_h=Ramp._landing(terrain,point-s.axis*(at+.13))
  extended.high_h=Ramp._landing(terrain,point+s.axis*(s.length-at+.13))
  return extended
 return null

func _gap(v:Vector3)->float:
 if not deck:return .004-v.y
 return .011+deck.base+deck._deck(deck.along+v.dot(axis))-v.y

func _arm(c,id:int,model:Node3D,points:Array)->Transform3D:
 var pivot:Vector3=c.skeleton.get_bone_global_pose(id).origin
 var world:=model.transform
 var angle:=.0
 var turn:=Vector3.ZERO
 var q:=Basis.IDENTITY
 var bias:=.0
 for k in 6:
  var needed:=-INF
  var edge:=Vector3.ZERO
  for point in points:
   var v:Vector3=pivot+q*(world*point-pivot)
   var extra:=_gap(v)
   if extra>needed:
    needed=extra
    edge=v
  var ray:=edge-pivot
  var n:=Vector3.UP
  if deck:
   var pos:=deck.along+edge.dot(axis)
   if pos>.0 and pos<deck.slab.length:n=face
  if k==0:
   # A soft toe-in anticipates the surface. Keep the angular velocity
   # continuous when a low pass just grazes the wood.
   if needed<=-.025:break
   if needed<.025:bias=(.025-needed)*(.025-needed)*10.
   turn=ray.cross(Vector3.UP).normalized()
   if turn.cross(ray).dot(n)<.23:turn=ray.cross(n).normalized()
   if turn.length_squared()<.5:break
  var rate:=turn.cross(ray).dot(n)
  if rate<.04 or absf(needed+bias)<.00008:break
  var next:=clampf(angle+clampf((needed+bias)/rate,-.119,.24),.0,.86)
  if absf(next-angle)<.00001:break
  angle=next
  q=Basis(turn,angle)
 if angle<=.0:return Transform3D.IDENTITY
 var delta:=Transform3D(q,pivot-q*pivot)
 c._local_turn(id,angle,turn)
 model.transform=delta*world
 return delta

func _swing(c,id:int,q:Quaternion):
 if q.w<.0:q=-q
 var normal:=Vector3(q.x,q.y,q.z)
 var length:=normal.length()
 if length>.000001:c._local_turn(id,2.*atan2(length,q.w),normal/length)

# The lowest shield point sometimes lies directly beneath its shoulder in
# the plane normal. Rotate the upper arm and forearm as a two-link chain,
# preserving the hand's orientation, instead of flipping around that pole.
func _lift(c,model:Node3D,points:Array)->Transform3D:
 var rise:=-INF
 for point in points:rise=maxf(rise,_gap(model.transform*point))
 if rise<=-.025:return Transform3D.IDENTITY
 if rise<.025:rise=(rise+.025)*(rise+.025)*10.
 var upper:int=c.joints.upperarm_l
 var lower:int=c.joints.lowerarm_l
 var hand:int=c.joints.hand_l
 var shoulder:Vector3=c.skeleton.get_bone_global_pose(upper).origin
 var elbow:Vector3=c.skeleton.get_bone_global_pose(lower).origin
 var wrist:Vector3=c.skeleton.get_bone_global_pose(hand).origin
 var offset:=Vector3.UP*rise
 var target:=wrist+offset
 var a:=elbow-shoulder
 var b:=wrist-elbow
 var d:=target.distance_to(shoulder)
 if d>=a.length()+b.length() or d<=absf(a.length()-b.length()):
  return _arm(c,upper,model,points)
 var dir:=shoulder.direction_to(target)
 var along:=(a.length_squared()-b.length_squared()+d*d)/(2.*d)
 var out:=a.slide(dir).normalized()
 if out.length_squared()<.5:out=Vector3.RIGHT.slide(dir).normalized()
 var physical:=dir*along+out*sqrt(maxf(0.,a.length_squared()-along*along))
 var first:=Quaternion(a.normalized(),physical.normalized())
 var second:=Quaternion(b.normalized(),(target-shoulder-physical).normalized())
 _swing(c,upper,first)
 _swing(c,lower,second*first.inverse())
 _swing(c,hand,second.inverse())
 var anchor_position:Vector3=(c.skeleton.get_bone_global_pose(hand)*c.gear.left_anchor).origin
 offset=anchor_position-model.position
 model.position=anchor_position
 return Transform3D(Basis.IDENTITY,offset)

# When aiming steeply down into a rising surface, seat the arrow before
# completing the forward lean. Project the measured reach envelope of
# Bow_Draw onto the ramp. The original aim filter still runs independently,
# and every pose from full draw onward retains the exact original pitch.
func draw_angle(c,angle:float)->float:
 if terrain==null or c.demo or angle<.34 or c.shot!="Bow_Draw" or c.tick>=31.:return angle
 var ground:=_section(c.p,c.footing.ramp)
 if not ground:return angle
 var pulled:=smoothstep(7.,31.,c.tick)
 var direction:Vector3=c.global_basis.transposed()*B.v3(ground.slab.axis)
 # A fast tap can expose the point while the stave is still turning
 # out of its carry position. Include its lateral travel before seating.
 var fore:=direction.dot(Vector3(-.105,.0,1.035))
 var side:=direction.dot(Vector3(.59,.0,.91))
 var drawn:=direction.dot(Vector3(-.105,.0,.889))
 var step:=.083*smoothstep(.0,1.4,c.p.velocity.length())
 var first:=ground.base+ground._deck(ground.along+maxf(fore,side))
 var last:=ground.base+ground._deck(ground.along+drawn)
 var seated:=minf(.64,1.52*maxf(.0,first+step-.087))
 var ready:=1.52*maxf(.0,last+step-.427)
 ready*=1.-smoothstep(24.,31.,c.tick)
 var cap:=1.09-lerpf(seated,ready,pulled)
 var risk:=angle-cap
 var feather:=minf(.055,1.09-cap)
 if risk<=-feather or feather<=.00001:return angle
 if risk<feather:risk=(risk+feather)*(risk+feather)/(4.*feather)
 return angle-risk

func adjust(c):
 deck=null
 var p:F=c.p
 if terrain==null or c.demo or p.action in ["down","rise","dead","roll"]:return
 deck=_section(p,c.footing.ramp)
 if deck:
  axis=c.global_basis.transposed()*B.v3(deck.slab.axis)
  face=Vector3.UP-axis*deck.slope
 elif not p.grounded or c.shot!="Hit_Heavy" or p.weapon!="stick":
  return
 var kit=c.gear
 var slots:Dictionary=kit.slots
 var right:int=c.joints.upperarm_r
 if slots.Spear.visible:
  _arm(c,right,slots.Spear,POINT)
 elif slots.Club.visible:
  _arm(c,right if deck else c.joints.hand_r,slots.Club,KNOT)
 elif kit.blade.visible and c.budget.fittings.tracks.has(kit.blade):
  _arm(c,right,kit.blade,STEEL)
 if not deck:return
 if slots.Shield.visible or slots.Mirror.visible:
  var disk:Node3D=slots.Mirror if slots.Mirror.visible else slots.Shield
  if _gap(disk.position)>-.47:_lift(c,disk,rim)
 elif slots.Bow.visible and not c.shot.begins_with("Bow_"):
  var lift:=_lift(c,slots.Bow,NOCK)
  if lift!=Transform3D.IDENTITY:
   kit.bow_origin=slots.Bow.transform
   kit.arrow_nock=lift*kit.arrow_nock
   for strand in kit.strings:strand.transform=lift*strand.transform

# Each fighter carries a short, world-space history. An interruption, change
# of actor, new weapon or seek discards the former swing. Paused poses at the
# same tick replace a sample rather than growing the history.
func _discard():
 if times.is_empty():return
 times.clear()
 hands.clear()
 tips.clear()

func trail(c,strike:bool)->bool:
 if not deck or not strike or c.demo or c.portrait or c.performing:
  _discard()
  return false
 var p:F=c.p
 var kit=c.gear
 var tip:Vector3
 match p.weapon:
  "sword":tip=kit.blade.transform*TIP
  "spear":tip=kit.slots.Spear.transform*Vector3(0.,1.756,0.)
  "stick":tip=kit.slots.Club.transform*Vector3(0.,1.018,0.)
  _:
   _discard()
   return false
 var t:float=c.tick
 var frame:Transform3D=c.global_transform
 if owner_id!=p.get_instance_id() or p.action_serial!=last_serial or p.weapon!=last_weapon or p.move!=last_move:
  _discard()
 if not times.is_empty() and (t<times[-1]-.00001 or t-times[-1]>4. or frame.origin.distance_squared_to(current.origin+anchor)>1.44):
  _discard()
 owner_id=p.get_instance_id()
 last_serial=p.action_serial
 last_weapon=p.weapon
 last_move=p.move
 if times.is_empty():anchor=frame.origin
 frame.origin-=anchor
 current=frame
 local=frame.affine_inverse()
 var hand:Vector3=(c.skeleton.get_bone_global_pose(c.joints.hand_r)*kit.right_anchor).origin
 if not times.is_empty() and t<=times[-1]+.00001:
  hands[-1]=frame*hand
  tips[-1]=frame*tip
 else:
  times.append(t)
  hands.append(frame*hand)
  tips.append(frame*tip)
 while times.size()>4 and times[2]<t-4.:
  times.pop_front()
  hands.pop_front()
  tips.pop_front()
 return true

func track(t:float,part:int,original:Vector3)->Vector3:
 if times.is_empty() or t<times[0]:return original
 var data:=hands if part==0 else tips
 if t>=times[-1]:return local*data[-1]
 var j:=times.bsearch(t,false)
 var i:=j-1
 var a:=maxi(0,i-1)
 var b:=mini(j+1,times.size()-1)
 var span:=times[j]-times[i]
 var u:=(t-times[i])/span
 var v:=1.-u
 # Time-aware Hermite tangents retain the arc through variable render rates.
 var start:Vector3=(data[j]-data[a])*(span/(times[j]-times[a]))
 var end:Vector3=(data[b]-data[i])*(span/(times[b]-times[i]))
 return local*(data[i].lerp(data[j],u*u*(3.-2.*u))+(v*start-u*end)*(u*v))

func protect(v:Vector3)->Vector3:
 # A cubic can overshoot even when both measured samples clear the floor.
 v.y+=maxf(.0,_gap(v)-.007)
 return v
