## Courier choreography. The paper glider's beak is the moving end effector.
## Each time sample is independent so replay, pause and scrubbing agree.
extends RefCounted
const BILL:=Vector3(0.,.06151,.07413)
const H:=.86
const POS:=Vector3(-.072,H,.011)
const FIRST:=Vector3(.246,H,-.021)
const LEDGE:=Vector3(.339,H+.065,-.138)
const STUD_FROM:=8.265
const STUD_TO:=8.949
const TONGUE_FROM:=9.389
const TONGUE_TO:=10.165
const READ_AT:=17.5
const END:=34.4
const MARKS:=[
 [0.0,"雨霁"],[4.4,"空位"],[7.7,"开扣"],[11.6,"七封信"],
 [14.533333,"亲启"],[17.5,"岑渡"],[20.366667,"墨迹"],[22.533333,"风声"],
 [24.733333,"收信"],[28.366667,"去向"],[31.533333,"归汀"]]
var root:Node3D
var mail
var letter:Node3D
var bird:Node3D
var shade:Node3D
var offset_a:=Vector3.ZERO
var offset_b:=Vector3.ZERO
var bill_gap:=0.
var held:=false
var crank:=0.
var span:=1.
var keel:=PackedVector3Array()
static func step(a:float,b:float,t:float)->float:
 var q=clampf((t-a)/(b-a),0.,1.)
 return q*q*(3.-2.*q)
static func pace(a:float,b:float,t:float)->float:
 var q:=clampf((t-a)/(b-a),0.,1.)
 return q*q*q*(10.+q*(-15.+6.*q))
static func arc(t:float,a:float,b:float,c:float,d:float)->float:
 return step(a,b,t)-step(c,d,t)
static func spline(knots:Array,t:float)->Vector3:
 if t<=knots[0][0]:return knots[0][1]
 if t>=knots[-1][0]:return knots[-1][1]
 var i=1
 while t>knots[i][0]:i+=1
 var a=knots[maxi(0,i-2)]
 var b=knots[i-1]
 var c=knots[i]
 var d=knots[mini(knots.size()-1,i+1)]
 return (b[1] as Vector3).cubic_interpolate_in_time(c[1],a[1],d[1],(t-b[0])/(c[0]-b[0]),c[0]-b[0],a[0]-b[0],d[0]-b[0])
func setup(owner0:Node3D,bundle,contact:Node3D):
 root=owner0
 mail=bundle
 mail.position=POS
 mail.rotation.y=-.137
 bird=mail.add_bird()
 # The origin is not the contact point once the bird tips forward.
 # Keep the lower hull in body coordinates, without the hinged wings.
 var body:MeshInstance3D=bird.find_child("Bird",true,false)
 var local:=bird.global_transform.affine_inverse()*body.global_transform
 for i in body.mesh.get_surface_count():
  var shape=body.mesh.surface_get_arrays(i)
  for v in shape[Mesh.ARRAY_VERTEX]:
   var q:Vector3=local*v
   if q.y<.05:keel.append(q)
 letter=mail.piece("main")
 shade=contact
 mail.pose(.164,0.)
 offset_a=root.to_local(mail.catch_tip())
 mail.pose(.226,0.)
 offset_b=root.to_local(mail.strap_tip())
 mail.pose(.0,.0)

func push(t:float)->float:
 return .169*step(STUD_FROM,STUD_TO,t)+.057*step(STUD_TO,TONGUE_FROM,t)+.389*step(TONGUE_FROM,TONGUE_TO,t)+.385*step(TONGUE_TO,11.421,t)
func perch(t:float)->Vector3:
 # Incoming from the cloud sea, two drops in altitude and a flared landing.
 return spline([
  [-.6,Vector3(3.62,1.48,-10.1)],[.0,Vector3(2.1,1.486,-6.65)],
  [1.026,Vector3(-.742,1.485,-3.64)],[1.92,Vector3(-1.16,1.782,-1.59)],
  [2.91,Vector3(-.155,1.25,-.201)],[3.61,Vector3(.315,1.086,.013)],
  [3.996,FIRST+Vector3(.017,.024,.009)],[4.26,FIRST],[4.58,FIRST]],t)
func leave(t:float)->Vector3:
 # Brush past the reader then head out through the pier opening.
 return spline([
  [22.727,Vector3(.221,H,.014)],[23.114,Vector3(.264,1.138,.081)],
  [23.621,Vector3(.681,1.636,.281)],[24.412,Vector3(1.186,1.817,.929)],
  [25.34,Vector3(1.892,1.61,2.08)],[26.28,Vector3(2.144,2.17,2.897)],
  [27.29,Vector3(1.671,2.432,3.944)],[28.49,Vector3(.483,1.792,5.626)],
  [29.63,Vector3(1.011,1.4,8.895)],[30.776,Vector3(2.554,2.206,12.573)],
  [32.061,Vector3(.172,3.683,17.617)],[34.5,Vector3(-5.75,5.428,36.677)]],t)
func pass_by(t:float,arrival:bool)->Transform3D:
 var p0:Vector3=perch(t) if arrival else leave(t)
 var t0:=minf(4.202,t) if arrival else maxf(22.784,t)
 var dv:Vector3=(perch(t0+.037)-perch(t0-.037)) if arrival else (leave(t0+.037)-leave(t0-.037))
 dv.y=clampf(dv.y*.67,-.051,.074)
 var basis:=Basis.looking_at(dv.normalized(),Vector3.UP,true)
 var curve:=.47*sin(1.785*t+.43) if arrival else -.52*cos(1.928*t+.6)
 basis*=Basis(Vector3.BACK,curve)
 if arrival:
  # Unwrap yaw at the landing turn. Velocity becomes vertical just before
  # touchdown and cannot serve as a stable forward axis through that instant.
  var spin:=spline([[-.2,Vector3(-.824,.01,.031)],[1.06,Vector3(-.568,-.016,-.26)],
                    [1.962,Vector3(.265,.033,-.374)],[2.95,Vector3(1.019,.31,-.264)],
                    [3.312,Vector3(1.504,.197,-.331)],[3.637,Vector3(2.651,-.047,-.381)],
                    [4.039,Vector3(4.974,-.126,-.058)],[4.26,Vector3(TAU-1.037,0.,0.)],
                    [4.48,Vector3(TAU-1.037,0.,0.)]],t)
  basis=Basis(Vector3.UP,spin.x)*Basis(Vector3.RIGHT,spin.y)*Basis(Vector3.BACK,spin.z)
  p0.y=maxf(p0.y,H)
 else:
  basis=Basis(Vector3.UP,-1.124).slerp(basis,step(22.727,23.337,t))
 return Transform3D(basis,p0)
func latch(t:float)->Transform3D:
 var point:=root.to_local(mail.catch_tip())
 var strap:=root.to_local(mail.strap_tip())
 var arm:=arc(t,7.862,STUD_FROM,STUD_TO,9.135)
 var lift:=arc(t,9.135,TONGUE_FROM,TONGUE_TO,10.638)
 var after:=step(9.012,9.372,t)
 var pos:=spline([
    [4.26,FIRST],[5.12,FIRST],[6.61,FIRST+Vector3(.016,0.,.029)],
    [7.32,Vector3(.132,H+.107,.199)],[7.857,Vector3(.042,H+.003,.225)],
    [8.101,Vector3(.008,H+.01,.211)],[9.056,offset_a+Vector3(.014,-.019,.132)],
    [9.192,offset_b+Vector3(.022,-.019,.146)],
    [9.962,Vector3(-.042,H+.128,.311)],[10.581,Vector3(.116,1.249,.324)],
    [11.214,Vector3(.271,1.083,.191)],[11.85,Vector3(.253,H,.042)],
    [12.38,Vector3(.221,H,.014)],[13.44,Vector3(.221,H,.014)]],t)
 var hop:=arc(t,6.58,7.04,7.15,7.762)
 var flare:=arc(t,9.476,10.23,10.411,11.826)
 pos.y=maxf(pos.y,H+.002*hop)
 var yaw:=lerpf(-1.037,-2.763,step(6.288,7.951,t))-.108*after+.14*sin(t*3.49)*hop
 yaw=lerpf(yaw,-1.124,step(10.308,11.95,t))
 var nod:=.28*arc(t,4.561,4.91,5.066,5.396)+.156*arc(t,5.38,5.621,5.701,6.213)
 var calm:=arc(t,4.26,4.813,22.076,22.727)
 var pitch:=nod+.024*calm*sin(t*3.41)-.375*flare
 yaw+=.08*calm*sin(.9+t*2.35)*(1.-arm-lift)
 var b:=Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,pitch)
 if arm>0.:
  b=b.slerp(Basis(Vector3.UP,-2.827+.082*step(STUD_FROM,STUD_TO,t))*Basis(Vector3.RIGHT,.263)*Basis(Vector3.BACK,-.12*step(STUD_FROM,STUD_TO,t)),arm)
  pos=pos.lerp(point-b*BILL,arm)
 elif lift>0.:
  var a:=step(.898,1.094,strap.y)
  var pin:=Basis(Vector3.UP,-2.986)*Basis(Vector3.RIGHT,lerpf(.547,-.562,a))
  b=b.slerp(pin,lift)
  pos=pos.lerp(strap-b*BILL,lift)
 pos.y=maxf(pos.y,H)
 return Transform3D(b,pos)
func sample(t:float):
 crank=push(t)
 mail.pose(crank,step(12.524,14.922,t))
 letter.visible=t<READ_AT
 var x:Transform3D
 if t<4.26:x=pass_by(t,true)
 elif t<22.727:x=latch(t)
 else:x=pass_by(t,false)
 var a:=1.-step(3.751,4.453,t)
 span=clampf(.038+.096*arc(t,4.75,5.029,5.308,6.065)+a+.713*arc(t,6.52,7.114,7.378,7.93)+
   .31*arc(t,8.141,8.477,8.846,9.067)+.921*arc(t,9.22,9.693,11.342,12.089)+step(22.344,22.94,t),0.,1.)
 if x.origin.y<H+.057 and absf(x.origin.z)<.356:
  var low:=.0
  var local_up:=x.basis.inverse()*Vector3.UP
  for q in keel:low=minf(low,local_up.dot(q))
  x.origin.y=maxf(x.origin.y,H+.00008-low)
 mail.fly(span,t*19.42+.237*sin(t*3.91))
 bird.global_transform=root.global_transform*x
 var p:=x.origin
 shade.position=Vector3(p.x,H+.0014,p.z)
 shade.visible=absf(p.x)<.74 and absf(p.z)<.298 and p.y<H+.153
 var shadow_size:=.132*(1.-step(.016,.154,p.y-H))
 shade.scale=Vector3.ONE*maxf(.00001,shadow_size)
 held=(t>=STUD_FROM and t<=STUD_TO) or (t>=TONGUE_FROM and t<=TONGUE_TO)
 bill_gap=mail.beak_tip().distance_to(mail.catch_tip() if t<TONGUE_FROM else mail.strap_tip()) if held else 0.

