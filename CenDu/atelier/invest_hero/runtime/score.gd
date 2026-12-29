## 归汀 / 授印. Positions in the shared dais frame, time in scene frames.
extends RefCounted
const BASE:=Vector3(0.,0.,-.624)
const REST:=Vector3(-.083,1.171,0.)
const POSE:=Basis(Vector3(-1.,0.,0.),Vector3.UP,Vector3.FORWARD)

static func ramp(a:float,b:float,t:float)->float:
 var x:=clampf((t-a)/(b-a),.0,1.)
 return x*x*x*(10.+x*(6.*x-15.))

static func swell(t:float,a:float,b:float,c:float,d:float)->float:
 return ramp(a,b,t)-ramp(c,d,t)

static func breath(f:float)->float:
 return .633*sin(f*.068-.56)+.367*sin(f*.099+.26)-.258*swell(f,87.,107.,123.,155.)

static func ask(f:float)->float:
 return swell(f,71.,104.,121.,161.)

static func observe(f:float)->float:
 return swell(f,119.,157.,216.,263.)

static func assent(f:float)->float:
 return swell(f,263.,278.,280.,301.)-.084*swell(f,290.,303.,305.,315.)

static func placing(f:float)->Vector3:
 return Vector3(-.126,1.312,.110).lerp(REST,smoothstep(7.,64.,f))+Vector3(-.012,.031,-.004)*(smoothstep(1.,25.,f)-smoothstep(25.,53.,f))

static func lift(f:float)->Transform3D:
 # Die in the player's hand. The caller owns the only visible seal.
 if f<=118.:return Transform3D(Basis.IDENTITY,REST)
 var up:=ramp(118.,157.,f)
 var read:=ramp(164.,192.,f)
 var fall:=ramp(216.,263.,f)
 var tip:=assent(f)
 var weight:=ramp(129.,157.,f)
 var crest:=swell(f,121.,146.,148.,173.)
 var test:=swell(f,143.,166.,177.,205.)
 var center:=REST.lerp(Vector3(-.113,1.532,-.026),up)
 center+=Vector3(.013,.016,.042)*sin(PI*up)
 center+=Vector3(.034,-.008,-.018)*read
 center=center.lerp(Vector3(-.157,1.341,-.121),fall)
 center+=Vector3(-.013,.001,.035)*sin(PI*fall)
 center+=Vector3(.004,-.019,.008)*tip
 center+=Vector3(.00188*sin(f*.083+.61),.0036*breath(f),.00146*sin(f*.064-.852))*weight
 var pitch:=-.968*up+.111*test+.074*read+.249*fall-.024*tip
 var yaw:=-.088*up+.244*test-.112*read+.162*fall
 var roll:=.059*up-.134*crest-.105*test+.152*read-.096*fall+.026*tip
 pitch+=.0122*breath(f)*weight
 yaw+=.0088*sin(f*.073-.353)*weight
 return Transform3D(Basis.from_euler(Vector3(pitch,yaw,roll)),center)

static func hand(f:float)->Transform3D:
 var goal:=lift(f)
 if f>=115.:return goal
 # The hand comes up first. Its fingers pass over the finial, then fold
 # onto the low, reinforced rim only after the resident has withdrawn.
 var travel:=ramp(93.,106.,f)
 var drop:=ramp(101.,114.65,f)
 goal.origin+=Vector3(-.051,.0,-.250)*(1.-travel)
 goal.origin+=Vector3(-.012,.003,.0)*sin(travel*PI)
 goal.origin.y+=.107*(1.-drop)+.011*(1.-travel)
 var lead:=1.-ramp(93.,104.,f)
 goal.basis=Basis.from_euler(Vector3(-.201,-.09,.045)*lead)*goal.basis
 return goal
