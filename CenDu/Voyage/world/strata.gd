## Floating islands have a shared stone pass and a second sheet for
## water, spindrift and mist. Construction is local to the backdrop and
## never consumes the world generator or modifies a navigation surface.
extends RefCounted
const Rock=preload("res://shaders/strata.gdshader")
const U=Vector3.UP
const X=Vector3.RIGHT
const DOWN=Vector3.DOWN
const Z=Vector3.BACK
# Depth, radius, cavity light, moss. A pair of close courses makes each
# undercut while wider intervals expose the fractured strata.
const COURSES=[
 Vector4(.0,1.,.944,.919),Vector4(.032,1.024,.882,.857),
 Vector4(.072,1.043,.941,.697),Vector4(.111,.966,.512,.591),
 Vector4(.241,.994,.761,.434),Vector4(.344,1.012,.893,.219),
 Vector4(.411,.914,.621,.197),Vector4(.519,.904,.844,.084),
 Vector4(.792,.827,.927,.096),Vector4(.841,.742,.592,.126),
 Vector4(1.073,.759,.861,.049),Vector4(1.329,.667,.837,.039),
 Vector4(1.425,.558,.646,.019),Vector4(1.687,.527,.836,.0),
 Vector4(1.949,.354,.789,.0),Vector4(2.121,.241,.713,.0),
 Vector4(2.269,.082,.673,.0)]
const CLOSE=[0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16]
const MID=[0,2,3,5,6,8,9,11,13,14,16]
const FAR=[0,2,3,5,8,11,13,16]
class IsleMesh:
 var pos:=PackedVector3Array()
 var normal:=PackedVector3Array()
 var tone:=PackedColorArray()
 var uv:=PackedVector2Array()
 var ids:=PackedInt32Array()
 func point(p:Vector3,n:Vector3,color:Color,t:=Vector2.ZERO)->int:
  var i:=pos.size()
  pos.append(p);normal.append(n);tone.append(color);uv.append(t)
  return i
 func triangle(a:int,b:int,c:int):
  ids.append(a);ids.append(b);ids.append(c)
 func panel(a:int,b:int,c:int,d:int):
  triangle(a,b,c);triangle(a,c,d)
 func patch(a:Vector3,b:Vector3,c:Vector3,d:Vector3,n:Vector3,tint:Color):
  var j:=point(a,n,tint)
  point(b,n,tint);point(c,n,tint);point(d,n,tint)
  if (b-a).cross(c-a).dot(n)>.0:panel(j,j+3,j+2,j+1)
  else:panel(j,j+1,j+2,j+3)
 func form()->ArrayMesh:
  var a:=[]
  var m:=ArrayMesh.new()
  if not ids.size():return m
  a.resize(Mesh.ARRAY_MAX)
  a[Mesh.ARRAY_VERTEX]=pos
  a[Mesh.ARRAY_NORMAL]=normal
  a[Mesh.ARRAY_COLOR]=tone
  a[Mesh.ARRAY_TEX_UV]=uv
  a[Mesh.ARRAY_INDEX]=ids
  m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  return m
var cliff:=IsleMesh.new()
var peaks:=IsleMesh.new()
var river:=IsleMesh.new()
var dice:=RandomNumberGenerator.new()
var polygon:=PackedVector2Array()
var pines:=PackedVector3Array()
var at:=Vector3.ZERO
var radius:=1.
var bearing:=Vector2.ZERO
func shale()->ShaderMaterial:
 var m:=ShaderMaterial.new()
 m.shader=Rock
 for row in [["ore","lichen_rock","diff"],["relief","lichen_rock","nor_gl"],
             ["quartz","dark_rock","diff"],["earth","forest_ground_04","diff"]]:
  m.set_shader_parameter(row[0],load("res://nature/%s/%s_%s_1k.jpg"%[row[1],row[1],row[2]]))
 return m
static func lift(p:Vector2,y:=.0)->Vector3:return Vector3(p.x,y,p.y)
func r(a:float,b:float)->float:return dice.randf_range(a,b)
func island(p:Vector3,s:float,pts:PackedVector2Array,drift:Vector2,age:PackedFloat32Array):
 pines.clear()
 at=p;radius=s;polygon=pts
 dice.seed=936791+roundi(p.x*627.41)+roundi(p.y*42773.)+roundi(p.z*19573.)
 bearing=(Vector2(0.,-22.)-Vector2(p.x,p.z)).normalized()
 var level:=2 if s>5.4 else (1 if s>3.41 else 0)
 var steps:=3 if level==2 else (2 if level==1 else 1)
 var rows:Array=CLOSE if level==2 else (MID if level==1 else FAR)
 var slots:=pts.size()*steps
 var phase:=r(.0,TAU)
 var profile:=PackedVector2Array()
 var slope:=PackedVector3Array()
 var grit:=PackedVector3Array()
 for i in slots:
  var k:=floori(i/float(steps))
  var v:=pts[k].lerp(pts[(k+1)%pts.size()],(i%steps)/float(steps))
  var f:=v.normalized()
  var q:=phase+TAU*i/slots
  var wet:=smoothstep(.876,.992,bearing.dot(f)) if s>4.1 else .0
  profile.append(v)
  slope.append(lift(f))
  grit.append(Vector3(r(-.112,.079)+.376*(age[k]-.959),
    .039*sin(3.*q)+.047*cos(6.*q+phase)+r(-.046,.039),wet))
 # The cap uses the original polygon, including the edges under the towers.
 var centre:=cliff.point(p,U,Color(.09,.893,.763,.0))
 for j in slots:
  var wet:=grit[j].z
  cliff.point(p+lift(profile[j]),U,Color(wet,.944,.88,.0))
 for j in slots:cliff.triangle(centre,centre+1+j,centre+1+(j+1)%slots)
 var first:=cliff.pos.size()
 for ci in rows.size():
  var course:Vector4=COURSES[rows[ci]]
  var h:=course.x
  for k in slots:
   var q:=TAU*k/slots+phase
   var g:=grit[k]
   var t:=sin(6.61*h+2.*q)
   var depth:=h*(1.+g.y*(.47+.49*smoothstep(.179,.94,h)))+.048*minf(h*9.,1.)*t
   var f:=course.y
   var scarp:=clampf(h*13.7,.0,1.)*(g.x+.039*cos(11.*q+3.039*h)+.023*t)
   if ci>0:
    f*=1.+scarp+r(-.022,.022)
    if g.z>.0:f=lerpf(f,minf(f,.968-.046*h),g.z)
   var local:Vector2=profile[k]*f-drift*depth*.45
   var sample:=p+lift(local,-s*depth)
   var facing:=slope[k]+U*(.074*cos(4.*q)+.146*t-.39*smoothstep(.34,1.89,h))
   var occlusion:=clampf(course.z+g.x*.831+.091*sin(7.*q+1.933*h),.297,.997)
   var turf:=clampf(course.w+.177*sin(4.*q-phase+h*.894)+.141*t,.0,1.)
   cliff.point(sample,facing.normalized(),Color(g.z,turf,occlusion,.0),Vector2(depth*s,q))
   if ci>0:
    var a:=first+(ci-1)*slots+k
    var b:=first+(ci-1)*slots+(k+1)%slots
    if (ci+k)%2:cliff.panel(a,a+slots,b+slots,b)
    else:cliff.panel(a+slots,b+slots,b,a)
 var bottom:=cliff.point(p-lift(drift*1.071,2.365*s),DOWN,Color(.0,.0,.521,.0))
 var last:=first+(rows.size()-1)*slots
 for k in slots:cliff.triangle(bottom,last+(k+1)%slots,last+k)
 var cap:=first+slots*(2 if level==2 else 1)
 for k in slots:
  if k%(3 if level==0 else 2)==1:continue
  if grit[k].z>.33:continue
  var out:=slope[k]
  var a:=cliff.pos[cap+k]
  var shelf:=s*r(.091,.188)
  if k%4==0:
   var base:=a+out*r(-.11,.021)*s
   crag(base,out,shelf,s*r(.192,.528),shelf*r(.741,1.442),.875)
  if level==2 and (k%3==0 or k%5==0):
   var anchor:=cliff.pos[first+5*slots+k]
   crag(anchor,out,s*r(.076,.167),s*r(.321,.667),s*r(.081,.211),.197)
  if level>0 and k%4==2:
   runner(a+out*.083,out,s*r(.188,.469),level)
 # Smaller fragments broke off the lower ribs. They retain the island's
 # prevailing lean, well below the fixed upper walkable silhouette.
 for j in level+1:
  var k:=dice.randi_range(0,slots-1)
  var d:=slope[k]
  var start:=cliff.pos[last-slots+k]+d*r(.121,.254)*s+U*r(.029,.192)*s
  var length:=r(.17,.44)*s
  crag(start,d,length*.22,length,length*.264,.0)

func crag(a:Vector3,out:Vector3,w:float,h:float,d:float,moss:float):
 var right:=U.cross(out)
 var bias:=right*r(-.097,.164)*h
 var n:=5
 var phase:=r(-.757,.674)
 var centre:=cliff.point(a+U*.171*w,U,Color(.149,moss,.93,.0))
 var tip:=cliff.point(a+bias-U*h-out*w*.193,-U,Color(.017,.0,.641,.0))
 var ring:=cliff.pos.size()
 for i in n:
  var theta:=TAU*i/n+phase
  var edge:=right*cos(theta)*w+out*sin(theta)*d
  var x:=a+edge*r(.718,1.184)
  x.y+=r(-.171,.091)*w
  var y:=x.lerp(a,.224)+bias*.746-U*h*r(.573,.834)
  var z:=x.lerp(a,.271)+U*w*r(.062,.236)
  var facing:=edge.normalized()
  cliff.point(z,(facing+U*.783).normalized(),Color(.127,moss*.971,r(.829,.983),.0))
  cliff.point(x-U*h*.123,(facing+U*.429).normalized(),Color(.127,moss*.569,r(.774,.979),.0))
  cliff.point(y,(facing-U*.224).normalized(),Color(.146,moss*.144,r(.586,.819),.0))
 for i in n:
  var j:=ring+3*i
  var k:=ring+3*((i+1)%n)
  cliff.triangle(centre,j,k)
  cliff.panel(j,k,k+1,j+1)
  cliff.panel(j+1,k+1,k+2,j+2)
  cliff.triangle(tip,k+2,j+2)
func ledge(a:Vector3,out:Vector3,w:float):
 # A surviving stretch of broken masonry, sunk into the cap by its base.
 var tangent:=U.cross(out)
 for j in 3:
  var b:=a+tangent*(j-1.)*w*.873+out*w*r(-.264,.206)
  var step:=tangent*w*r(.379,.472)
  var side:=out*w*r(.318,.513)
  var head:=b+U*w*r(.181,.53)+tangent*r(-.047,.066)
  var foot:=b-U*w*.269
  var aa:=head+step+side;var bb:=head-step+side
  var cc:=head-step-side;var dd:=head+step-side
  var ea:=foot+step+side;var eb:=foot-step+side
  var ec:=foot-step-side;var ed:=foot+step-side
  var col:=Color(.0,r(.294,.67),r(.769,.981),.794)
  cliff.patch(aa,bb,cc,dd,U,col)
  cliff.patch(aa,bb,eb,ea,out,col)
  cliff.patch(bb,cc,ec,eb,-tangent,col)
  cliff.patch(cc,dd,ed,ec,-out,col)
  cliff.patch(dd,aa,ea,ed,tangent,col)
  cliff.patch(ea,eb,ec,ed,-U,col)
  # Three remaining rows of chipped ceramic tiling and a wooden fascia.
  var trim:=Color(.0,.0,.823,.263)
  var end:=out*w*.109
  cliff.patch(aa+end,bb+end,bb+end-U*.131*w,aa+end-U*.131*w,out,trim)
  for l in 3:
   var q:=head+tangent*(l-1)*w*.273
   var offset:=tangent*w*.127
   var rise:=U*w*r(.066,.135)
   var lip:=q+side*r(1.197,1.63)+U*.064*w
   var back:=q-side*r(.463,.978)+U*r(.183,.33)*w
   var glaze:=Color(.0,r(.287,.886),r(.73,.981),.923)
   cliff.patch(lip-offset,lip+rise,back+rise,back-offset,U-tangent*.44,glaze)
   cliff.patch(lip+rise,lip+offset,back+offset,back+rise,U+tangent*.44,glaze)
   cliff.patch(lip+offset,lip-offset,back-offset,back+offset,-U,trim)
   cliff.triangle(cliff.point(lip+offset,out,glaze),cliff.point(lip+rise,out,glaze),cliff.point(lip-offset,out,glaze))
func runner(a:Vector3,out:Vector3,length:float,level:int):
 var side:=U.cross(out)
 var phase:=r(.0,TAU)
 a-=out*.082
 var prev:=a
 var reach:=length*r(.073,.133)
 var thickness:=minf(.041,length*.012)
 var left:=cliff.point(a-side*thickness,out,Color(.0,.0,.721,.269))
 var right:=cliff.point(a+side*thickness,out,Color(.0,.0,.721,.269))
 var spans:=4+level
 for j in range(1,spans+1):
  var t:=j/float(spans)
  var tip:=a+out*(length*.053+sin(t*6.31+phase)*length*.026)
  tip+=side*sin(phase+6.469*t)*reach*.674-U*length*t
  var edge:=side*(thickness*(1.-.836*t))
  var il:=cliff.point(tip-edge,out,Color(.0,.0,.81,.269))
  var ir:=cliff.point(tip+edge,out,Color(.0,.0,.81,.269))
  cliff.panel(left,right,ir,il)
  left=il;right=ir
  for signum in [-1.,1.]:
   var start:=prev.lerp(tip,r(.017,.684))
   var size:=reach*r(.717,1.296)*(1.-.509*t)
   var branch:Vector3=side*signum*size+out*r(.037,.105)-U*size*r(.39,1.683)
   var mid:Vector3=start+branch*.514+out*.09
   var fan:=branch.cross(out).normalized()*size*r(.212,.54)
   var hue:=r(.291,.977)
   var first:=cliff.point(start,out,Color(.0,hue,.481,.477),Vector2(.5,.0))
   cliff.point(mid-fan,out,Color(.0,hue,.774,.477),Vector2(.0,.436))
   cliff.point(start+branch,out,Color(.0,hue,.971,.477),Vector2(.5,1.))
   cliff.point(mid+fan,out,Color(.0,hue,.681,.477),Vector2(1.,.436))
   cliff.point(mid+out*size*.113,out,Color(.0,hue,.931,.477),Vector2(.5,.44))
   for k in 4:cliff.triangle(first+k,first+(k+1)%4,first+4)
  prev=tip
func rim(dir:Vector2,right:Vector2,offset:float)->float:
 # Intersect each ribbon with the actual polygon. A skirting bank and
 # all eight ribbons meet the crest instead of piercing the cliff.
 var hit:=.0
 for k in polygon.size():
  var a:=polygon[k]
  var b:=polygon[(k+1)%polygon.size()]
  var px:=a.dot(right)
  var qx:=b.dot(right)
  if absf(qx-px)<.00001 or offset<minf(px,qx) or offset>maxf(px,qx):continue
  var s:=(offset-px)/(qx-px)
  hit=maxf(hit,dir.dot(a.lerp(b,s)))
 return hit
func cascade(start:Vector3,dir:Vector2,width:float,flow:PackedFloat32Array):
 var right:=Vector2(-dir.y,dir.x)
 var front:=lift(dir)
 var side:=lift(right)
 var height:=start.y+25.
 var push:=clampf(width*.271+.629,.941,1.804)
 # The source stays on the water side of the nearest tree trunk.
 # A low rock at any close root keeps the channel out of the bark.
 var runout:=radius*.159
 for tree in pines:
  var q:=Vector2(tree.x-at.x,tree.z-at.z)
  var side0:=q.dot(right)
  if absf(side0)>width*.52+.19:continue
  var gap:=rim(dir,right,side0)-q.dot(dir)
  if gap<radius*.349:
   var b:=tree+U*.278
   crag(b,front,.621,.574,.497,.937)
   crag(b+side*.432-U*.071,front,.38,.479,.447,.921)
  runout=minf(runout,maxf(.089,gap-.658))
 if radius>5.8:
  var hand:float=-1. if at.z< -32. else 1.
  var off:=hand*width*1.164
  var edge:=rim(dir,right,off)
  var o:=at+lift(dir*(edge-.054)+right*off,-.176)
  ledge(o,front,width*.282)
  crag(o-front*.124*width-U*.048,front,width*.497,width*.609,width*.287,.916)
  runner(o+front*width*.219,front,width*.561,1)
  runner(o+front*width*.217+side*width*.074,front,width*.44,1)
 var sheet_phase:=r(.0,1.)
 var n:=8
 var t0:=[-.137,-.059,.0,.034,.071,.122,.179,.231,.298,.372,.469,.602,.762,1.]
 var knots:=PackedVector3Array()
 for j in n+1:
  var x:=(j/float(n)-.5)*width
  var d:=rim(dir,right,x)
  var lip:=at+lift(dir*d+right*x,.078)
  knots.append(lip)
 for j in n:
  var x:=j/float(n)
  var f:=flow[j]
  var drift:=r(-.094,.107)
  var jet:=r(.979,1.037)
  var origin:=river.pos.size()
  for k in t0.size():
   var time:float=t0[k]
   var fall:=height*maxf(time,.0)*maxf(time,.0)
   var speed:=maxf(time,.0)
   var press:=smoothstep(.003,.291,speed)
   var arc:=push*speed*3.739
   if time<.0:arc=time*runout/.137
   var force:=lerpf(1.,jet,press)
   var travel:=speed*sqrt(height*.2039)+minf(time,.0)
   var phase:=drift*speed*width*smoothstep(.084,.467,speed)
   var norm:=(U+front*(2.*time*height/(push*3.739))).normalized() if time>.0 else U
   for hand in 2:
    var lateral:=(x+hand/float(n)-.5)
    var p:=knots[j+hand]+front*arc*force-U*fall
    p+=side*(phase+lateral*width*(.394*speed*speed-.17*speed))
    p+=side*((hand-.5)*(f-.927)*width*.094*press)
    var u:=(x+hand/float(n))
    river.point(p,norm,Color(f*.77,sheet_phase,.0,speed),Vector2(u,travel))
   var a:=origin+2*k
   if k>0:river.panel(a-2,a-1,a+1,a)
 # Narrower curling streamlets leave the central skin on their own
 # flight paths and break up before entering the valley's cloud bank.
 for j in 5:
  var pivot:=(j*3+2)%n
  var source:=knots[pivot].lerp(knots[pivot+1],r(.12,.74))
  var fan:=r(-.278,.279)*width
  var jet:=r(2.479,4.831)*push
  var spread:=width*r(.016,.049)
  var origin:=river.pos.size()
  for k in 8:
   var time:=k*.119
   var drift:=side*sin(time*6.36+j)*width*.067*time
   var pos:=source+front*time*jet+side*time*fan-U*height*time*time+drift
   var t:=time*sqrt(height*.2039)
   var tangent:=(side+front*sin(k*1.061+j)*.573).normalized()
   var size:=spread*(1.-.421*time)
   var c:=Color(.747,sheet_phase,.315,time)
   river.point(pos-tangent*size,front,c,Vector2(.0,t))
   river.point(pos+tangent*size,front,c,Vector2(1.,t))
   var a:=origin+2*k
   if k>0:river.panel(a-2,a-1,a+1,a)
 # Plumes share the transparent water sheet. A quad is expanded in the
 # current camera basis per view, so split-screen mist stays diffuse.
 for j in 15:
  var t:=r(.019,.188) if j<6 else r(.326,.779)
  var a:=knots[dice.randi_range(0,n)]
  var o:=a+front*push*t*3.803-U*height*t*t
  var w:=width*r(.181,.361)*(1.+3.29*t)
  var h:=w*r(.819,1.494)
  var tint:=Color(r(.44,.952),r(.0,1.),.79,t)
  var first:=river.pos.size()
  for edge in [Vector2(-1.,-1.),Vector2(1.,-1.),Vector2(1.,1.),Vector2(-1.,1.)]:
   river.point(o,front,tint,edge*Vector2(w,h))
  river.panel(first,first+1,first+2,first+3)
 for signum in [-1.,1.]:
  var p:=knots[0 if signum<0. else n]
  runner(p+front*.186+side*signum*width*.137-U*.067,front,width*r(.711,1.049),2)
  for j in 3:
   var anchor:Vector3=p+side*signum*width*r(.063,.153)-front*width*(j*.299+.067)
   anchor.y+=width*r(.034,.136)
   crag(anchor,front,width*r(.106,.204),width*r(.247,.571),width*r(.153,.241),.757)

func summit(loft:Array,phase:float):
 # The ridgeline stores a ring once, so incident faces share a normal.
 # Add a broken shoulder just below the peak to avoid a pyramidal point.
 var top:Vector3=loft[-1][0]
 var ridge:PackedVector3Array=loft[-2]
 var n:=ridge.size()
 var crown:=PackedVector3Array()
 for k in n:
  var f:=TAU*k/n+phase
  var shoulder:=ridge[k].lerp(top,.558+.139*sin(f*4.)+.103*cos(f*7.))
  var crack:=Vector3(sin(f*3.),sin(f*5.),cos(f*2.))*.623
  crown.append(shoulder+crack)
 loft.insert(loft.size()-1,crown)
 var first:=peaks.pos.size()
 for j in loft.size()-1:
  var row:PackedVector3Array=loft[j]
  var previous:PackedVector3Array=loft[maxi(j-1,0)]
  var next:PackedVector3Array=loft[j+1]
  for k in n:
   var w:=(k+1)%n
   var across:=row[w]-row[(k+n-1)%n]
   var up:=next[k]-previous[k]
   var normal:=up.cross(across).normalized()
   var facing:=lift(Vector2.from_angle(TAU*k/n+phase),.343)
   if normal.dot(facing)<.0:normal=-normal
   normal=normal.lerp(facing.normalized(),.413).normalized()
   peaks.point(row[k],normal,Color.WHITE)
   if j>0:
    var a:=first+(j-1)*n+k
    var b:=first+(j-1)*n+w
    peaks.panel(a,b,b+n,a+n)
 var end:=peaks.point(top,U,Color.WHITE)
 for k in n:peaks.triangle(end-n+k,end-n+(k+1)%n,end)

