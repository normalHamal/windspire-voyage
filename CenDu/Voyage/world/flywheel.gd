## The rolling bell counterweight. The axis is local Y and the gameplay
## collision envelope is a radius of 1.37 m, including the stud heads.
extends RefCounted
const A=preload("res://world/brush.gd")
static var cache:ArrayMesh
const R=1.298

static func metal(alloy:float,depth:float=.97,edge:float=.211,shade:float=.41)->Color:
 return Color(alloy/15.,depth,edge,shade).linear_to_srgb()
static func band(batch:A.Batch,h0:float,h1:float,r0:float,r1:float,finish:Color,facets:int=52):
 var dh=h1-h0
 var dr=r0-r1
 for j in facets:
  var a:=Vector3.BACK.rotated(Vector3.UP,TAU*j/facets)
  var b:=Vector3.BACK.rotated(Vector3.UP,TAU*(j+1)/facets)
  var v:=Vector3.UP*h0
  var w:=Vector3.UP*h1
  var norm:=((a+b).normalized()*dh+Vector3.UP*dr).normalized()
  batch.face(a*r0+v,b*r0+v,b*r1+w,finish,norm,a*r1+w)

static func shape()->ArrayMesh:
 if cache:return cache
 var a:=A.Batch.new()
 var black:=metal(0,.89,.273)
 var light:=metal(3,.951,.742)
 var bronze:=metal(2,.983,.471)
 var dark:=metal(2,.694,.248,.653)
 var green:=metal(4,.937,.314)
 var amber:=metal(14,.71,.118)
 var granite:=metal(9,.781,.163,.771)
 # Forged equatorial tyre and an inset strip of dark jade enamel.
 var profile=[
  [.000,1.308,green],[.083,1.308,green],[.086,1.325,black],
  [.106,1.325,light],[.116,1.317,bronze],[.132,1.309,dark],
  [.168,1.309,black],[.178,1.318,light],[.198,1.313,bronze],
  [.212,1.286,black],[.215,1.273,black]]
 for i in range(6):
  var h=.23+i*.076
  profile.append([h,sqrt(R*R-h*h),granite])
 profile.append_array([[.63,1.143,granite],[.65,1.147,bronze],[.67,1.136,light],
  [.686,1.126,dark],[.689,1.097,black],[.714,1.082,black],[.733,1.093,light],
  [.755,1.082,bronze],[.867,.963,dark],[.891,.951,bronze],[.905,.944,light],
  [.911,.912,black],[.935,.891,black],[.957,.872,granite],[1.068,.728,granite],
  [1.095,.697,bronze],[1.136,.654,light],[1.165,.578,bronze],[1.127,.539,black],
  [1.131,.481,black],[1.181,.453,bronze],[1.199,.411,light],[1.191,.36,dark],
  [1.173,.346,black],[1.173,.251,green],[1.221,.221,light],[1.247,.16,bronze],
  [1.244,.123,black],[1.263,.098,amber],[1.274,.001,amber]])
 for sign0 in [-1.,1.]:
  for i in range(profile.size()-1):
   var x=profile[i];var y=profile[i+1]
   if sign0>0:band(a,x[0],y[0],x[1],y[1],y[2])
   else:band(a,-y[0],-x[0],y[1],x[1],y[2])
  for j in 26:
   var basis:=Basis(Vector3.UP,TAU*j/26.)
   var axis:=basis.z
   var mid:Vector3=Vector3.UP*(.811*sign0)+axis*1.019
   var norm:=mid.normalized()
   if j%2==0:
    a.prism(mid-norm*.038,mid+norm*.036,.093,.084,black,9)
    a.prism(mid+norm*.036,mid+norm*.049,.074,.059,light,8)
   else:
    a.prism(mid-norm*.022,mid+norm*.023,.092,.039,bronze,4)
   if j%2==0:
    for path in [[.219,.349],[.349,.517],[.517,.636]]:
     var low:float=path[0]
     var high:float=path[1]
     var p0=Vector3.UP*(sign0*low)+axis*sqrt(R*R-low*low)
     var p1=Vector3.UP*(sign0*high)+axis*sqrt(R*R-high*high)
     a.prism(p0,p1,.042,.042,dark,6,false)
     a.prism(p0*1.026,p1*1.026,.019,.019,light,5,false)
    var endcap:Vector3=Vector3.UP*sign0
    var plug:=axis*.511+endcap*1.136
    a.prism(plug-endcap*.019,plug+endcap*.031,.042,.031,light,6)
 for j in 39:
  var along:=Basis(Vector3.UP,TAU*j/39.).z
  a.prism(along*1.289,along*1.321,.062,.053,bronze,7)
  a.prism(along*1.321,along*1.331,.045,.026,light,7)
 cache=a.form()
 return cache
