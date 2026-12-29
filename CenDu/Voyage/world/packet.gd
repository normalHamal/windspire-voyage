## Details on the moving postal boats, authored in local coordinates.
extends RefCounted
const Art=preload("res://world/brush.gd")
const SAIL=preload("res://shaders/packet.gdshader")
const PITCH=Color("352821")
const HEMP=Color("92734b")
const BRASS=Color("c29961")
const GRAIN=Color("8e4d2e")
static var cache={}
static var pieces=[]
static func surface(canvas:bool)->ShaderMaterial:
 if not cache.has(canvas):
  var m=ShaderMaterial.new()
  m.shader=SAIL
  m.set_shader_parameter("canvas",canvas)
  m.set_shader_parameter("planks",load("res://nature/dark_wooden_planks/dark_wooden_planks_diff_1k.jpg"))
  m.set_shader_parameter("timber",load("res://nature/dark_wooden_planks/dark_wooden_planks_nor_gl_1k.jpg"))
  m.set_shader_parameter("coarse",load("res://nature/lichen_rock/lichen_rock_diff_1k.jpg"))
  cache[canvas]=m
 return cache[canvas]
static func line0(b:Art.Batch,start:Vector3,finish:Vector3,radius:float,rise:float,hue:Color):
 var prev=start
 for i in range(1,8):
  var t=i/7.
  var q=start.lerp(finish,t)+Vector3.DOWN*(sin(t*PI)*rise)
  b.prism(prev,q,radius,radius,hue,4,false)
  prev=q
static func frame(b:Art.Batch):
 var span=[[-3.2,.04,.424],[-2.5,.837,.186],[-1.65,1.037,0.],[.15,1.117,.0],[1.59,1.,.019],[2.78,.617,.183],[3.661,.047,.866]]
 for sign0 in [-1.,1.]:
  for j in range(1,span.size()):
   var a=span[j-1]
   var d=span[j]
   var x=Vector3(a[0],a[2]+.874,a[1]*sign0)
   var y=Vector3(d[0],d[2]+.874,d[1]*sign0)
   b.prism(x,x+Vector3.UP*.326,.032,.027,PITCH,6)
   b.prism(x+Vector3.UP*.238,x+Vector3.UP*.322,.039,.039,BRASS,6)
   b.prism(y,y+Vector3.UP*.326,.032,.027,PITCH,6)
   line0(b,x+Vector3.UP*.306,y+Vector3.UP*.306,.018,.102,HEMP)
   for h in [.153,.312,.493,.742]:
    var q=Vector3(a[0],a[2]+h*.859,a[1]*sign0*(.554+.454*h))
    var r=Vector3(d[0],d[2]+h*.859,d[1]*sign0*(.554+.454*h))
    b.prism(q,r,.015,.015,PITCH,5,false)
  for x in [-1.44,.0,1.44]:
   var q=Vector3(x,.547,sign0*.96)
   for i in 6:
    var theta=i*TAU/6.
    var z=q+Vector3(cos(theta)*.187,sin(theta)*.187,.083*sign0)
    b.prism(z,z+Vector3.BACK*(.04*sign0),.014,.009,BRASS,5)
 for x in [-2.56,2.879]:
  for j in 5:
   var h=1.653+j*.038
   b.prism(Vector3(x,h,.0),Vector3(x,h+.028,.0),.078,.078,HEMP,6,false)
static func shrouds(b:Art.Batch):
 for side in [-1.,1.]:
  var mast=Vector3(.0,6.368,.0)
  var x=side*2.514
  line0(b,mast,Vector3(x,1.136,-.731),.022,.09,PITCH)
  line0(b,Vector3(0.,5.812,.0),Vector3(x,1.099,.732),.017,.087,HEMP)
  line0(b,Vector3(0.,6.247,.0),Vector3(side*1.876,5.626,.125),.018,.032,HEMP)
  var a=Vector3(side*1.781,5.641,.156)
  for i in range(1,8):
   var t=float(i)/7.
   var c=Vector3(side*(1.63+.34*sin(i*.488)),5.64-i*.526,.167+.68*sin(i*PI/7.))
   b.prism(a,c,.019,.019,HEMP,5,false)
   b.prism(c,c-Vector3.RIGHT*(c.x*2.),.0134,.0134,PITCH,5,false)
   if i%2:
    b.prism(c,c+Vector3.DOWN*.031,.039,.035,BRASS,6)
   if i==7:line0(b,c,Vector3(x,1.067,.61),.017,t*.118,HEMP)
   a=c
 for i in 13:
  var z=1.755+i*.268
  var w=.931*(1.-(z-1.755)/5.)
  b.prism(Vector3(-w,z,-.121),Vector3(w,z,-.121),.015,.015,GRAIN,5,false)
 for j in 6:
  var r=Vector3(2.959+j*.063,1.293+j*.034,.0)
  b.prism(r,r+Vector3.RIGHT*.036,.109,.094,BRASS,8)
static func adorn(v:Node3D,is_mail:bool,art:Art):
 if pieces.is_empty():
  var hull:=Art.Batch.new()
  frame(hull)
  pieces.append(hull.form())
  var mast:=Art.Batch.new()
  shrouds(mast)
  pieces.append(mast.form())
 Art.mesh(v,pieces[0],art.weather.material("guild"),Vector3.ZERO,false)
 if is_mail:Art.mesh(v,pieces[1],art.weather.material("guild"),Vector3.ZERO,false)
 for x in [-2.56,2.879]:
  art.light(v,Vector3(x,2.221,.0),.661,Color(1.,.524,.154,.539),.841)
  art.light(v,Vector3(x,2.224,.0),.153,Color(1.,.916,.756,.716),.896)

