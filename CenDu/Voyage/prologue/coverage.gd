## Reversible dolly and lens cues. All framing is authored in metres and all
## time boundaries fall on the 30 fps edit grid. The camera keeps vertical FOV.
extends RefCounted
const Set=preload("res://prologue/waystation.gd")
const Move=preload("res://prologue/airmail.gd")
var set0:Set
var camera:Camera3D
var field
var eye:=Vector3.ZERO
var focus:=Vector3.ZERO
var aim:=Vector3.ZERO
var height:=1.
var stop:=.045
var iris:=6.
var warm:=.0
var light:=1.
var shot:=0
var t:=.0
var clock:=.0
var zoom:=0.
var drift:=Vector2.ZERO
func setup(place:Set,cam:Camera3D):
 set0=place
 field=place.field
 camera=cam
 camera.cull_mask=1|32|512
 camera.near=.007
 camera.far=279.
func block(a:Vector3,b:Vector3,h:float,point:Vector3,opening:float,bias:=.046,warmth:=.0,exposure:=1.):
 eye=a;aim=b;height=h;focus=point;iris=opening;stop=bias;warm=warmth;light=exposure
func segment(time:float)->int:
 var n:=0
 for q in Move.MARKS:
  if time+.000002<float(q[0]):break
  n+=1
 return maxi(0,n-1)
func move(t0:float):
 t=clampf(t0,0.,Move.END)
 clock=12.261+t
 field.sky.tick(clock)
 field.art.tick(clock)
 set0.step(t)
 shot=segment(t)
 var a:float=Move.MARKS[shot][0]
 var b:float=Move.MARKS[shot+1][0] if shot+1<Move.MARKS.size() else Move.END
 var k:=clampf((t-a)/(b-a),.0,1.)
 var m:=lerpf(k,Move.step(a,b,t),.376)
 var bird:=set0.to_local(set0.choreo.bird.global_position)
 var front:=set0.to_local(set0.choreo.letter.global_position)
 var face:=set0.to_local(set0.reader.eyes())
 var ink:=set0.to_local(set0.reader.address())
 match shot:
  0:
   var cart:=Move.spline([[-.4,Vector3(2.48,1.68,-4.619)],
     [.0,Vector3(1.417,1.604,-3.87)],[1.014,Vector3(-.296,1.748,-1.877)],
     [1.941,Vector3(-.795,1.614,-.314)],[2.947,Vector3(.221,1.473,.863)],
     [3.731,Vector3(.461,1.298,.943)],[4.49,Vector3(.612,1.171,.821)]],t)
   var q:=bird+Vector3(0.,.059,.0)
   var landing:=Move.step(2.396,4.267,t)
   var center:=q.lerp(Vector3(.081,.962,.063),landing)
   var h=Move.spline([[0.,Vector3(1.,0,0)],[1.34,Vector3(.801,0,0)],
     [2.25,Vector3(.73,0,0)],[3.13,Vector3(.652,0,0)],[4.4,Vector3(.534,0,0)]],t).x
   block(cart,center,h,q.lerp(Vector3(.158,.943,.063),landing),lerpf(4.11,6.58,m),.103,.0)
  1:
   var p:=Set.NEEDLE
   var offset:=Vector3(.142,.195,.174).lerp(Vector3(.086,.183,.095),m)
   block(p+offset,p+Vector3(-.016*(1.-m),0.,.003),lerpf(.274,.213,m),p,6.45,.189,.032)
  2:
   var stud:=set0.to_local(set0.mail.catch_tip())
   var bill:=set0.to_local(set0.mail.beak_tip())
   var travel:=Move.step(9.216,10.868,t)
   var q:=stud.lerp(bill,Move.arc(t,8.984,9.477,10.04,10.737)*.71)
   var edge:=Vector3(-.053,.935,.136).lerp(Vector3(-.047,1.061,.141),travel)
   var track:=Vector3(-.389,1.075,.263).lerp(Vector3(-.342,1.028,.229),Move.step(7.67,9.211,t))
   track=track.lerp(Vector3(-.408,1.255,.674),travel)
   var h:=lerpf(.208,.526,travel)
   var framing:=edge.lerp(q+Vector3(.013,.011,.018),.34*Move.arc(t,8.857,9.636,9.901,10.827))
   block(track,framing,h,q.lerp(Vector3(-.069,1.055,.059),Move.step(10.026,10.836,t)),7.89,.132,.033)
  3:
   var cart:=Vector3(-.249,1.529,.244).lerp(Vector3(-.17,1.247,.466),m)
   var q:=Vector3(-.061,1.031,.014).lerp(front,Move.step(12.246,14.278,t))
   block(cart,q,lerpf(.415,.295,m),q,6.93,.164,.034)
  4:
   var cart:=front+set0.mail.basis*Vector3(.052,.059,.319).lerp(Vector3(-.038,.008,.236),m)
   var q:=front+Vector3(-.001-.021*m,.005,.0)
   block(cart,q,lerpf(.193,.158,m),q,8.716,.051,.0,.987)
  5:
   var rise:=Move.step(17.76,20.181,t)
   var q:=face.lerp(ink,.302-.175*rise)+Vector3(.04,.003,0.)
   var cart:=Vector3(-.419,1.683,.296).lerp(Vector3(-.347,1.636,.148),m)
   block(cart,q,lerpf(.852,.652,m),face,9.315,.079,.041)
  6:
   var paper:=set0.to_local(set0.letter.global_position)
   var cart:=paper+Vector3(.209,.223,-.424).lerp(Vector3(.168,.194,-.36),m)
   var q:=paper+Vector3(.008,.002,.0)
   block(cart,q,lerpf(.265,.201,m),ink,9.42,.136,.0,.928)
  7:
   var cart:=face+Vector3(.193,.069,.442).lerp(Vector3(.259,.016,.416),m)
   var q:=face+Vector3(.017,-.012,.0)
   block(cart,q,lerpf(.201,.268,m),face+Vector3(.018,0.,.019),11.527,.088,.012)
  8:
   var cart:=Vector3(.543,1.702,.194).lerp(Vector3(.291,1.461,.872),m)
   var q:=face+Vector3(.072+.127*m,-.047-.211*m,.033)
   block(cart,q,lerpf(.648,1.114,m),face,8.931,.069,.037)
  9:
   var p:=Move.spline([[28.3667,Vector3(.138,1.771,-1.473)],
       [29.57,Vector3(.695,1.792,.182)],[30.798,Vector3(1.156,1.639,3.628)],
       [31.538,Vector3(.997,2.54,8.161)]],t)
   var q:=bird.lerp(Vector3(1.762,2.26,28.174),.147)
   block(p,q,lerpf(2.659,3.668,m),bird,lerpf(5.713,2.114,m),.26,.021)
  _:
   var p:=Vector3(.997,2.54,8.161).lerp(Vector3(1.562,3.179,11.711),1.-pow(1.-k,2.))
   var q:=Vector3(1.762,2.26,28.174)
   var u:=Move.step(31.5333,33.864,t)
   block(p,bird.lerp(q,lerpf(.147,1.,u)),lerpf(3.668,8.416,u),bird.lerp(q,u),2.,.29,.019)
 var along:=eye.direction_to(aim)
 if drift.length_squared()>0.:
  var turn:=Basis.looking_at(along,Vector3.UP)
  var offset:=turn*(Vector3(drift.x,drift.y,0.)*height)
  aim+=offset
  eye+=offset
 camera.position=set0.to_global(eye)
 camera.look_at(set0.to_global(aim),Vector3.UP)
 var fov0=rad_to_deg(2.*atan(.5*height*exp(-zoom)/aim.distance_to(eye)))
 camera.fov=clampf(fov0,4.51,97.)
 camera.near=clampf(.024*eye.distance_to(aim),.00462,.045)
 camera.far=303.
 set0.lens.set_shader_parameter("focal",maxf(.046,(focus-eye).dot(along)))
 set0.lens.set_shader_parameter("width",iris)
 set0.lens.set_shader_parameter("stop",stop)
 set0.lens.set_shader_parameter("warmth",warm)
 set0.lens.set_shader_parameter("exposure",light)

