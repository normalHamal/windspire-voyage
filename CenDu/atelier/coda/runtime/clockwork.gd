## Every position is a function of the same 14 seconds. These coordinates
## also drive the Blender shots, survey points and endpoint tests.
extends RefCounted
const LENGTH:=14.
const FIRST:=[[0.,"触水"],[4.55,"破晓"],[8.45,"旧帆"]]
const LAST:=[[0.,"穿云"],[4.35,"灯火"],[9.15,"回信"]]
const RISE:=14.2
const AXLE:=19.38
const GROOVE:=.512
const ORIGIN:=Vector3(.0,.0,32.)
const CLOTH:=1.554
const BAG:=.397
static func at(x:float)->float:
 var v=clampf(x,.0,1.)
 return lerpf(v,v*v*(3.-2.*v),.588)
static func shell(seconds:float)->float:
 var u=clampf(seconds/LENGTH,.0,1.)*TAU
 return .028*sin(2.*u-.413)+.011*cos(5.*u+.326)
static func lift(seconds:float)->float:
 # A smooth acceleration with a last, lightly damped settling movement.
 var u=clampf(seconds/8.924,.0,1.)
 var travel=u*u*u*(10.-15.*u+6.*u*u)
 var pause=maxf(.0,seconds-8.594)
 return lerpf(3.18,RISE,travel)+.0243*sin(9.331*pause)*exp(-2.24*pause)
static func land(seconds:float)->float:
 var contact=1.-smoothstep(.0,1.651,seconds)
 var follow=maxf(.0,seconds-1.471)
 return -.089+.392*contact-.036*sin(6.8*follow)*exp(-1.79*follow)+shell(seconds)*.554
static func sample(kind:String,seconds:float)->Dictionary:
 var t=clampf(seconds,.0,LENGTH)
 var phase=t/LENGTH
 var u=phase*TAU
 var tremor=sin(3.*u+.248)
 var high=kind=="voices"
 var ledge=land(t)
 var y=lift(t)
 var marks=LAST if high else FIRST
 var shot=0 if t<marks[1][0] else (1 if t<marks[2][0] else 2)
 var end:float=marks[shot+1][0] if shot<2 else LENGTH
 var v=at((t-marks[shot][0])/(end-marks[shot][0]))
 var eye=Vector3.ZERO
 var look=Vector3.ZERO
 var fov=44.
 if high:
  match shot:
   0:
    eye=Vector3(lerpf(1.273,-.832,v),y+lerpf(.083,1.61,v),lerpf(4.52,4.07,v))
    look=Vector3(.016,y+lerpf(1.354,1.209,v),-.086)
    fov=lerpf(45.1,47.2,v)
   1:
    # The hoist is silhouetted against the last bank of cloud. The
    # horizontal vista gives all seven districts a place in the frame.
    eye=Vector3(lerpf(11.87,4.24,v),lerpf(30.76,27.4,v),lerpf(40.32,34.8,v))
    look=Vector3(lerpf(-2.716,.19,v),lerpf(13.649,13.26,v),-49.523)
    fov=lerpf(41.68,40.82,v)
   2:
    eye=Vector3(lerpf(.372,.115,v),y+lerpf(1.022,.811,v),lerpf(1.159,.912,v))
    look=Vector3(lerpf(-.096,.046,v),y+lerpf(.549,.586,v),lerpf(.0,.064,v))
    fov=lerpf(34.11,38.814,v)
 else:
  match shot:
   0:
    eye=Vector3(lerpf(5.649,5.238,v),lerpf(.226,.416,v)+.022*tremor,lerpf(-.352,-1.863,v))
    look=Vector3(lerpf(3.647,3.706,v),lerpf(.426,.542,v),lerpf(-3.824,-4.694,v))
    fov=lerpf(36.,42.7,v)
   1:
    eye=Vector3(lerpf(.514,-.584,v),lerpf(1.997,2.542,v),lerpf(2.258,1.754,v))
    look=Vector3(lerpf(-.677,.217,v),lerpf(3.245,3.731,v),lerpf(-4.589,-4.864,v))
    fov=lerpf(55.68,56.89,v)
   2:
    eye=Vector3(lerpf(-.243,.043,v),CLOTH+ledge+lerpf(.811,1.342,v),lerpf(1.145,.494,v))
    look=Vector3(lerpf(-.093,-.006,v),CLOTH+ledge+.011,lerpf(-.069,.014,v))
    fov=lerpf(44.67,45.856,v)
 eye.x+=.0038*sin(u*2.+.684)
 eye.y+=.0031*tremor
 look.y+=.0027*cos(4.*u)
 var sun=Vector3(.326,.298,-1.) if high else Vector3(-.164,.138,-1.)
 var wave=clampf((t-3.786)/5.104,.0,1.) if high else .0
 return {"time":t,"phase":phase,"night":high,"shot":shot,"unit":v,
  "eye":ORIGIN+eye,"focus":ORIGIN+look,"fov":fov,"sun":sun.normalized(),
  "landing":ledge,"contact":smoothstep(.817,1.733,t),
  "tide":shell(t),"lift":y,"wheel":(y-3.18)/GROOVE,"wave":wave}


