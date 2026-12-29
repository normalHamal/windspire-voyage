## Seven different vignettes on the same three screens of block-printed ink.
## Coordinates are in 1500 x 2000 stationery space.
extends RefCounted
const CUT=preload("res://desk/replies.gd")
var canvas:Node2D
var brush:Color
var gold:=Color("bb8c50")
var black:=Color("223233")
var rust:=Color("a2412d")
var rice:=Color("f1e7ce")
var dice:=RandomNumberGenerator.new()
var shape:=0
func at(x:float,y:float)->Vector2:return Vector2(x,y)
func rnd(l:float,h:float)->float:return dice.randf_range(l,h)
func box(x:float,y:float,w:float,h:float,c:Color):
 canvas.draw_rect(Rect2(x,y,w,h),c)
func stroke(x:float,y:float,u:float,v:float,k:float,c:Color):
 canvas.draw_line(at(x,y),at(u,v),c,k,true)
func ink(p:Array,c:Color):
 var pts:=PackedVector2Array()
 for i in range(0,p.size(),2):pts.append(at(p[i],p[i+1]))
 canvas.draw_colored_polygon(pts,c)
func oval(x:float,y:float,r:float,c:Color):
 canvas.draw_circle(at(x,y),r,c,true,-1.,true)
func ring(x:float,y:float,r:float,k:float,c:Color):
 canvas.draw_circle(at(x,y),r,c,false,k,true)
func line_arc(x:float,y:float,r:float,a:float,b:float,k:float,c:Color):
 canvas.draw_arc(at(x,y),r,a,b,43,c,k,true)
func kite(x:float,y:float,d:float,c:Color):
 ink([x,y-d,x+d*.7,y,x,y+d,x-d*.7,y],c)
func pine(x:float,y:float,h:float,c:Color):
 var lead:=rnd(-.114,.118)
 stroke(x,y,x+lead*h,y-h,h*.025,c)
 for i in 8:
  var t:=.061+.106*i
  var j:=x+lead*(1.-t)*h
  var b:=y+(t-1.06)*h
  for side in [-1.,1.]:
   var w:float=h*(.035+t*.233)*side*rnd(.56,1.03)
   ink([j,b,j+w*.636,b+h*.084,j+w,b+h*.156,j+w*.26,b+h*.115,j,b+h*.149],c)
func ridges(tier:int,vertical:float,top:float,c:Color):
 var noise:=FastNoiseLite.new()
 noise.seed=dice.randi_range(77,9900)
 noise.frequency=.00275+tier*.0016
 noise.fractal_octaves=5
 var edge:=PackedVector2Array([at(52.,1771.+tier*22.)])
 var ridge:=PackedVector2Array()
 for i in 403:
  var x:=52.+i*1396./402.
  var shore:=.39+.53*cos(x*.00565+shape*.81-tier*.39)+.085*sin(x*.016)
  var high:=clampf(.1+.51*shore+.49*noise.get_noise_1d(x),.037,1.)
  var y:=vertical-high*top+rnd(-1.4,1.37)
  if i>0 and y>1726.:y=1726.
  edge.append(at(x,y))
  ridge.append(at(x,y))
  if i%4==1 and tier>0 and high>.29 and dice.randf()<.62 and x>85. and x<1415.:
   pine(x,y+6.,rnd(18.,37.)*tier,Color(c,c.a*.76))
 edge.append(at(1448.,1771.+tier*22.))
 canvas.draw_colored_polygon(edge,c)
 canvas.draw_polyline(ridge,Color(c,c.a*.945),2.1,true)
 for j in 23:
  var pt:=ridge[dice.randi_range(13,375)]
  for h in 3:
   var dy:=rnd(6.,32.)
   stroke(pt.x+h*3.,pt.y+dy,pt.x-12.+h*3.,pt.y+dy+21.,1.,Color(c,.26))
func gull(x:float,y:float,s:float,c:Color):
 ink([x,y,x-.25*s,y-.28*s,x-s,y-.44*s,x-.45*s,y-.16*s,x,y+s*.106,x+s*.23,y-.03*s,x+s,y-.19*s,x+s*.46,y-.22*s],c)
func barque(x:float,y:float,s:float,canvas_sail:bool):
 ink([x-158*s,y-37*s,x-85*s,y-24*s,x+79*s,y-22*s,x+173*s,y-52*s,x+99*s,y,x-104*s,y],black)
 stroke(x-117*s,y-19*s,x+95*s,y-15*s,2.7*s,gold)
 stroke(x+82*s,y-60*s,x-109*s,y+25*s,4.1*s,black)
 if canvas_sail:
  stroke(x-17*s,y-32*s,x-16*s,y-305*s,7*s,black)
  ink([x-11*s,y-285*s,x+49*s,y-240*s,x+92*s,y-140*s,x+83*s,y-79*s,x-9*s,y-59*s],rust)
  ink([x-24*s,y-238*s,x-49*s,y-212*s,x-97*s,y-95*s,x-82*s,y-73*s,x-25*s,y-57*s],brush)
  ink([x-14*s,y-307*s,x-93*s,y-328*s,x-57*s,y-307*s,x-104*s,y-304*s,x-15*s,y-291*s],rust)
  for i in 4:
   stroke(x-11*s,y+(-93-i*41)*s,x+(84-6*i)*s,y+(-109-i*41)*s,2.2*s,Color(rice,.62))
 else:
  line_arc(x-27*s,y-22*s,47.*s,PI,TAU,17.*s,black)
  stroke(x+104*s,y-126*s,x+156*s,y+37*s,4.*s,black)
  ink([x+92*s,y-105*s,x+122*s,y-43*s,x+77*s,y-34*s],rust)
  oval(x+93*s,y-110*s,9.*s,black)
  stroke(x+76*s,y-114*s,x+114*s,y-120*s,4.*s,black)
 for j in 7:
  var u:=rnd(-.79,.78)*143.*s
  stroke(x+u,y+8.+7.*j,x+u*.61,y+8.+7.*j,rnd(1.,4.),Color(rust,.38))
func reed(x:float,y:float,s:float):
 for i in 11:
  var q:=s*rnd(-59.,60.)
  var h:=s*rnd(38.,123.)
  var j:=x+q*.486
  ink([x,y,x+q*.7+5.,y-h*.7,x+q,y-h,x+q*.7-4.,y-h*.7],Color(brush,rnd(.6,.92)))
  if i%4==1:
   stroke(j,y-h*.57,x+q,y-h,2.5,black)
   stroke(x+q,y-h,x+q*1.21,y-h-27.*s,6.5,black)
func beacon(x:float,y:float,s:float,high:=false):
 var levels:=3 if high else 1
 for i in levels:
  var c:=black if i==0 else brush
  var b:=y-i*84.*s
  var w:=(97.-i*14.)*s
  if i>0:box(x-w*.66,b-78.*s,w*1.32,87.*s,c)
  for v in [-1.,1.]:
   stroke(x+w*.69*v,b,x+w*.69*v,b-102.*s,8.*s,c)
  stroke(x-w,b-6.*s,x+w,b-6.*s,11.*s,c)
  ink([x-w*1.31,b-134.*s,x-w*.83,b-122.*s,x,b-169.*s,x+w*.83,b-122.*s,x+w*1.31,b-134.*s,x+w*.76,b-99.*s,x-w*.76,b-99.*s],c)
  stroke(x-w*.9,b-111.*s,x+w*.9,b-111.*s,2.*s,gold)
  if i==levels-1:
   kite(x,b-171.*s,10.*s,gold)
   stroke(x,b-169.*s,x,b-199.*s,4.*s,black)
  if i>0:
   for j in range(-2,3):box(x+j*13.*s,b-56.*s,7.*s,27.*s,rice)
  else:
   stroke(x,b-115.*s,x,b-82.*s,3.*s,black)
   var d:=b-64.*s
   ink([x-13.*s,d-25.*s,x+13.*s,d-25.*s,x+22.*s,d,x+13.*s,d+25.*s,x-13.*s,d+25.*s,x-22.*s,d],rust)
   kite(x,d,11.*s,rice)
   stroke(x,d+24.*s,x,d+42.*s,2.*s,rust)
func shrine(x:float,y:float):
 var sun:=Color("c66646")
 oval(x,y-19.,87.,Color(sun,.82))
 for i in 34:
  var t:=rnd(-1.,1.)
  var span:=77.*sqrt(1.-t*t)
  stroke(x-span*rnd(.45,1.4),y-19.+t*85.,x+span*rnd(.8,1.41),y-19.+t*85.,rnd(.59,1.44),Color(rice,.211))
 ring(x,y-19.,98.,1.32,Color(gold,.69))
func gilt(x:float,y:float,w:float):
 stroke(x-w,y,x+w,y,1.7,Color(gold,.89))
 kite(x,y,8.,gold)
func picture(n:Node2D,slot:int):
 canvas=n
 shape=slot
 dice.seed=17193+slot*271
 brush=Color(CUT.PIGMENT[shape])
 black=Color("17272a").lerp(brush,.35)
 var light:=Color("c7a976")
 var sun:float=[964.,505.,1191.,740.,1077.,501.,1064.][slot]
 shrine(sun,1477.)
 for i in 17:
  var x:=rnd(220.,1290.)
  var y:=rnd(1431.,1562.)
  stroke(x-rnd(40.,145.),y,x+rnd(36.,141.),y,rnd(1.3,4.8),Color(rice,.65))
 for layer in 3:
  var c:=brush.lerp(black,.23*layer).lerp(rice,.45-.127*layer)
  ridges(layer,1567.+layer*62.,[196.,133.,158.][layer],Color(c,.421+.076*layer))
 for i in 7:
  var x:=rnd(160.,1338.)
  gull(x,rnd(1408.,1512.),rnd(8.,31.),black)
 # Channels of the inner sea.
 box(52.,1730.,1396.,217.,rice.lerp(brush,.119))
 for i in 230:
  var x:=rnd(137.,1362.)
  var y:=rnd(1729.,1945.)
  var c:=gold if absf(x-sun)<(y-1674.)*.41 else (brush if i%2==0 else rice)
  stroke(x-rnd(9.,83.),y,x+rnd(3.,79.),y,rnd(1.,4.2),Color(c,rnd(.26,.64)))
 match shape:
  0:
   barque(779.,1826.,1.01,true)
   barque(1149.,1747.,.343,false)
   barque(321.,1770.,.445,false)
  1:
   beacon(940.,1761.,1.25)
   for i in 12:
    var y:=1790.-3.52*i
    box(525.+i*46.,y-12.,107.,11.,black)
    stroke(535.+i*46.,y-27.,513.+i*46.,y+46.,6.,black)
   barque(373.,1795.,.76,false)
  2:
   barque(679.,1824.,1.18,false)
   for j in 5:
    var x:=862.+86.*j
    var y:=1740.-j*6.
    stroke(x+11.,y-73.,x,y+63.,11.,black)
    line_arc(x+50.,y-72.,48.,.42,2.73,3.,rust)
   reed(231.,1855.,.98)
  3:
   for j in 4:
    var x:=460.+j*125.
    var y:=1763.+15.*sin(j*1.71)
    var h:float=[114.,223.,158.,118.][j]
    var c:=brush.darkened(.036*j)
    ink([x-55.,y,x-17.,y-h,x+18.,y-h,x+44.,y-74.,x+53.,y],c)
    for t in 3:
     box(x-22.-t*2.,y-h+12.+26.*t,46.+4.*t,4.,black)
    for r in 24:
     oval(x+r*5.2,y-h-r*4.9,9.+r*1.19,Color(c,.092))
    box(x-12.,y-49.,21.,44.,rust)
    oval(x-1.,y-48.,10.5,Color("dca65e"))
   barque(1026.,1821.,.619,false)
  4:
   beacon(617.,1765.,1.042,true)
   beacon(958.,1696.,.53,true)
   for j in 6:
    stroke(740.+j*28.,1733.,898.+j*14.,1677.,2.,black)
   barque(1097.,1839.,.599,false)
  5:
   for v in 3:
    var x:=726.+v*156.
    var y:=1728.-v*39.
    box(x,y-111.,165.,138.,black)
    for k in 5:box(x+31.*k,y-124.,18.,21.,black)
    for k in 6:box(x+9.+23.*k,y-89.,7.,19.,gold)
    stroke(x+37.,y-106.,x+37.,y-218.,4.,black)
    ink([x+37.,y-214.,x+138.,y-192.,x+86.,y-183.,x+117.,y-162.,x+37.,y-174.],rust)
   barque(382.,1812.,.852,false)
  6:
   var x:=660.
   var y:=1598.
   for r in [74.,102.,127.]:
    line_arc(x,y,r,.38,TAU-.33,7.,brush)
   for i in range(1,12):
    var v:=Vector2.from_angle(i*TAU/12.)
    canvas.draw_line(at(x,y)+v*67.,at(x,y)+v*139.,black,5.,true)
    kite(x+v.x*122.,y+v.y*122.,10.,rust if i%3==0 else gold)
   ring(x,y,37.,5.,brush)
   kite(x,y,35.,gold)
   box(x-43.,y+119.,86.,36.,black)
   barque(1009.,1817.,.71,true)
 # Pine banks framing the scene. Keep the centre of the water open.
 for j in 2:
  var x:=52. if j==0 else 1448.
  var h:=1. if j==0 else -1.
  for row in 3:
   var y:=1742.+76.*row
   var w:float=rnd(150.,324.)+row*57.
   var c:=brush.lerp(black,.37+.21*row)
   ink([x,y-84.,x+h*w*.51,y-38.,x+h*w,y-13.,x+h*w*.56,y+8.,x,y+18.],c)
   for i in range(1,22):
    var d:=i/23.
    var q:=x+h*w*d
    var t:=y-70.+58.*d
    if shape==2:
     if i in [6,12]:reed(q,t,.72)
    elif (i>4 or row==2) and d<.82:pine(q,t,rnd(47.,181.)*(1.-d),c)
    if i%3==0:stroke(q,t+29.,q+49.*h,t+37.,1.,gold)
 gilt(750.,1916.,71.)
 canvas=null
