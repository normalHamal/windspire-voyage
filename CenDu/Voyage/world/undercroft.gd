## Lower works of the bell fortress. Every cap follows the same top ring
## as Garden._tile. Metre coordinates stay in world space for the atlas.
## No character, mechanism, light, obstacle or global RNG is owned here.
extends "res://world/strata.gd"
const A=preload("res://world/brush.gd")
const Map=preload("res://core/atlas.gd")
const FREE=["bell","drain","forge","choir"]
const SAND=Color("b6afa0")
const LIGHT=Color("d6ccb3")
const EARTH=Color("848281")
const DARK=Color("414959")
const SHALE=Color("57616b")
const JOINT=Color("303b46")
const GRATE=Color("252a30")
const BRASS=Color("ce9041")
const GILT=Color("e8ae58")
const PATINA=Color("437271")
const SLATE=Color("224458")
const WEST=Vector3.LEFT
const NORTH=Vector3.FORWARD

# Height, setback, colour of the row below. A three-part drip mould
# transitions into recessed stonework beneath the old raised floor.
const COURSE=[
 [0.,0.,LIGHT],[.099,0.,DARK],[.171,.03,BRASS],[.219,.117,SHALE],
 [.382,.119,EARTH],[.519,.044,SAND],[.656,.061,DARK],[.776,.212,EARTH],
 [.867,.317,SHALE],[.966,.327,JOINT],[1.127,.61,EARTH]]
# Normalized depth, extent, ambient light and lichen cover. The narrow
# ledges alternate between exposed shelves and damp shadow lines.
const ROCK_STEPS=[
 Vector4(.0,.894,.417,.276),Vector4(.033,.972,.614,.426),
 Vector4(.067,1.034,.982,.459),Vector4(.089,1.024,.716,.386),
 Vector4(.112,.951,.513,.328),Vector4(.154,1.022,.929,.354),
 Vector4(.231,1.036,.946,.29),Vector4(.306,.969,.774,.124),
 Vector4(.353,.925,.517,.069),Vector4(.388,.952,.854,.138),
 Vector4(.441,.934,.943,.064),Vector4(.52,.789,.692,.079),
 Vector4(.62,.816,.917,.044),Vector4(.663,.72,.553,.035),
 Vector4(.731,.682,.717,.013),Vector4(.883,.491,.797,.012),
 Vector4(.935,.277,.612,.0),Vector4(1.,.131,.612,.0)]
const CUTS=[
 [0,2,4,6,8,10,12,15,17],
 [0,1,2,4,5,6,8,9,11,12,14,15,17],
 [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17]]
const SMALL=[0,2,4,6,8,10,12,15,17]
const LOW_SPURS=[0,2,6,10,13,17]
var tier:=2
var stone:=A.Batch.new()
var ashlar:ShaderMaterial
var strata:ShaderMaterial
var recess:ShaderMaterial
var inlay:=A.Batch.new()
var tracery:=A.Batch.new()
var arcades:=0
var panes:=0
var overall:Node3D
var total:=0
var records:Dictionary={}
var seams:Dictionary={}

static func use(site:Dictionary,land:Map)->bool:
 return not land.custom and site.id in FREE

func build(root:Node3D,land:Map,quality:int,brush:A):
 if land.custom:return
 var elapsed:=Time.get_ticks_usec()
 tier=clampi(quality,0,2)
 # Retaining walls sit below the weather shader's grass line. Keep the
 # original stone samples, disabling only the overland damp gradient.
 ashlar=brush.weather.material("castle").duplicate()
 ashlar.set_shader_parameter("weather",false)
 ashlar.set_shader_parameter("emission",.056)
 ashlar.set_shader_parameter("lightness",1.061)
 recess=ashlar.duplicate()
 recess.set_shader_parameter("emission",.203)
 recess.set_shader_parameter("lightness",1.187)
 strata=shale()
 overall=A.group(root,"Undercroft")
 var sites:={}
 for s in land.islands:
  if use(s,land):
   var label:String=s.id
   if label=="drain":label+=str(0 if s.p.y<25. else (1 if s.p.y<35. else 2))
   sites[label]=s
 dice.seed=811751
 _isle(sites.bell,5.721,24.53,Vector2(1.317,-1.529))
 _narthex()
 _end("Vestry")
 dice.seed=284711
 _isle(sites.drain0,1.477,16.31,Vector2(-1.719,.787))
 _isle(sites.drain1,1.677,18.81,Vector2(1.278,.217))
 _isle(sites.drain2,1.461,13.71,Vector2(1.614,-1.607))
 _isle(sites.forge,6.41,25.413,Vector2(1.567,1.782))
 _channels()
 _forge()
 _end("Cistern")
 dice.seed=900373
 _isle(sites.choir,7.921,32.633,Vector2(-2.165,1.972))
 _choir()
 _viaduct()
 _end("Choir")
 _screens(land)
 _finish()
 if OS.get_environment("LEVEL")!="":
  print("UNDERCROFT quality ",tier," triangles ",total," build ",snappedf((Time.get_ticks_usec()-elapsed)*.001,.1)," ms")

func _end(label:String):
 var o:=A.group(overall,label)
 _normals()
 var cap:=A.mesh(o,stone.form(),ashlar,Vector3.ZERO,false)
 cap.name="Masonry"
 var bank:=A.mesh(o,cliff.form(),strata,Vector3.ZERO,false)
 bank.name="Crag"
 total+=(stone.indices.size()+cliff.ids.size())/3
 records[label]=[stone,cliff]
 stone=A.Batch.new()
 cliff=IsleMesh.new()

func _finish():
 var inset:=A.mesh(overall,inlay.form(),recess,Vector3.ZERO,false)
 inset.name="Datum"
 inset.visibility_range_end=44.
 inset.visibility_range_end_margin=2.
 var seats:=A.mesh(overall,tracery.form(),ashlar,Vector3.ZERO,false)
 seats.name="Spandrels"
 # Keep the secondary shell out of close-up authoring captures. At 15 m
 # the primary hall still encloses this centre line on all four sides.
 seats.visibility_range_begin=15.
 seats.visibility_range_begin_margin=.8
 total+=(inlay.indices.size()+tracery.indices.size())/3
 records["Datum"]=[inlay,IsleMesh.new()]
 records["Spandrels"]=[tracery,IsleMesh.new()]

func _isle(site:Dictionary,depth:float,fall:float,lean:Vector2):
 var p:=lift(site.p,site.h)
 var half:Vector2=site.half
 var ridge:=A.arc_rect(half,site.r,5,4.4)
 var previous:=PackedVector3Array()
 var rows:Array=[0,4,10] if tier==0 else ([0,2,4,7,10] if tier==1 else [0,1,2,4,6,8,10])
 var old:=LIGHT
 for i in rows+[11]:
  var f:Array=COURSE[i] if i<11 else [depth,.711,DARK]
  var edge:=PackedVector3Array()
  var scale_by:=(half-Vector2.ONE*float(f[1]))/half
  for t in ridge:edge.append(p+lift(t*scale_by,-float(f[0])))
  if i==0:seams[site.p]=edge
  else:
   for j in edge.size():
    var k:=(j+1)%edge.size()
    stone.face(previous[j],previous[k],edge[k],old,Vector3.ZERO,edge[j],old.lerp(DARK,.18))
  previous=edge
  old=f[2]
 # The coping extends horizontally just far enough to seat the rough frieze.
 for j in ridge.size():
  var k:=(j+1)%ridge.size()
  stone.face(p-U*depth,previous[j],previous[k],DARK,DOWN)
 var main:bool=site.id!="drain"
 var count:=maxi(14,roundi((half.x+half.y)*[1.12,1.55,2.24][tier]))
 _rock(p-U*(depth-.27),half-Vector2.ONE*.718,fall,lean,count,main,false)

func _rock(center:Vector3,half:Vector2,depth:float,offset:Vector2,n:int,large:bool,spur:bool):
 var levels:Array=CUTS[tier] if large else (SMALL if tier>0 else LOW_SPURS)
 var cols:=levels.size()
 var base:=cliff.pos.size()
 var phase:=r(.0,TAU)
 var phase2:=r(.0,TAU)
 var bottom:=center+lift(offset,-depth*1.063)
 var pitch:=4.27 if not spur else 2.143
 for i in n:
  var a:=TAU*(float(i)+r(-.129,.129))/n
  var direction:=Vector2(cos(a),sin(a))
  # Rounded rectangles under the galleries, sharper isolated crags under
  # the protruding turrets. Parameterization uses equal angular stations.
  var outline:=direction/pow(pow(absf(direction.x),pitch)+pow(absf(direction.y),pitch),1./pitch)
  var grad:=Vector2(signf(direction.x)*pow(absf(direction.x),pitch-1.),signf(direction.y)*pow(absf(direction.y),pitch-1.))
  var norm:=(direction.lerp(grad,.607)/half).normalized()
  var ridge:=sin(a*7.+phase)*.42+sin(a*3.+phase2)*.637
  var ridge2:=sin(a*5.-phase2)*.607+sin(a*13.+phase)*.411
  var tooth:=r(-.067,.116)+.142*ridge
  var flank:=r(-.064,.073)
  var tint:=r(.771,1.161)+.076*ridge
  var moisture:=r(.093,.462)+.116*ridge2
  var moss:=r(.297,.877)+.164*ridge
  var toe:=clampf(.91+tooth*.342+ridge2*.034,.833,.986)
  var last_depth:=-1.
  for j in cols:
   var l:int=levels[j]
   var f:Vector4=ROCK_STEPS[l]
   var h:=f.x
   var along:=smoothstep(.0,.317,h)
   var shift:=sin(phase+.729*ridge2+12.*h)+sin(phase2+18.43*h+2.11*ridge)
   var shrink:=smoothstep(.311,.903,h)
   var height:=depth*h*lerpf(1.,toe,along)
   var lip:=(.073*ridge+.027*ridge2+r(-.022,.022))*minf(h*7.2,1.)*(1.-shrink*.74)
   height+=depth*(lip*.41+.0072*shift*along)
   height=maxf(height,last_depth+.015)
   if not j:height=.0
   last_depth=height
   var weld:=smoothstep(.703,1.,h)
   height=lerpf(height,depth*h*.947,weld)
   var rad:=f.y*(1.+(tooth+.044*shift+flank*cos(h*9.696))*smoothstep(.0,.111,h))
   var off:=outline*half*rad
   var fall:=offset*(h*h*(2.226-1.226*h))
   if j>1:fall+=norm.orthogonal()*(.036*minf(half.x,half.y)*ridge*(1.-h))
   var point:=center+lift(off+fall,-height)
   var tilt:float=.417 if l in [1,2,5,9,12] else -.27
   tilt=tilt*(1.-shrink)-.721*shrink
   var axis:=(lift(norm+norm.orthogonal()*flank*2.47,tilt)).normalized()
   var light:=clampf(f.z*tint*(.974+.089*shift),.156,.997)
   cliff.point(point,axis,Color(clampf(moisture,.0,.86),clampf(f.w*moss,.0,.96),light,.0))
 var end:=cliff.point(bottom,DOWN,Color(.176,.0,.491,.0))
 var top:=cliff.point(center+U*.117,U,Color(.17,.419,.712,.0)) if spur else -1
 for i in n:
  var a:=base+i*cols
  var b:=base+((i+1)%n)*cols
  for j in cols-1:
   if (i+j)%2:cliff.panel(a+j,a+j+1,b+j+1,b+j)
   else:cliff.panel(b+j,a+j,a+j+1,b+j+1)
  cliff.triangle(a+cols-1,end,b+cols-1)
  if spur:cliff.triangle(top,a,b)

func _normals():
 # Folded bedding can turn a ledge past vertical. Break the shading at
 # these sharp returns only. No station or triangle changes position.
 for j in range(0,cliff.ids.size(),3):
  var i:=cliff.ids[j]
  var k:=cliff.ids[j+1]
  var l:=cliff.ids[j+2]
  var plane:=(cliff.pos[l]-cliff.pos[i]).cross(cliff.pos[k]-cliff.pos[i])
  if plane.dot(cliff.normal[i]+cliff.normal[k]+cliff.normal[l])>.012*plane.length():continue
  plane=plane.normalized()
  for v in 3:
   var m:=cliff.ids[j+v]
   var normal0:=plane.lerp(cliff.normal[m],.278).normalized()
   cliff.ids[j+v]=cliff.point(cliff.pos[m],normal0,cliff.tone[m])

# +Y is up and the local viewing axis is n. Give the intrados its own
# faces all the way back to the recessed panel, including open spans.
func _arch(c:Vector3,n:Vector3,half:float,rise:float,band:float,d:float,open:bool=false,detail:=false):
 var t:=U.cross(n)
 var face_count:=3+tier+(2 if detail or band>.58 else 0)
 var outer:=SAND
 var fill:=SLATE if detail else JOINT
 var back:=c-n*d
 for side:float in [-1.,1.]:
  var u:=t*side
  var a:=c+u*half
  var b:=a+u*band
  for j in range(1,face_count+1):
   var s:=float(j)/face_count
   var f:=1.-s*s
   var h:=s*(1.491-.491*s)
   var x:=c+u*half*f+U*rise*h
   var y:=c+u*(half+band)*f+U*(rise+band)*h
   var tone:=SAND.lerp(EARTH,.263+.219*sin(j*11.81+side))
   var tint:=LIGHT if j in [1,face_count] else tone
   var inset:=.017 if detail else .044
   stone.face(a,x,y,tint,n,b,tint.lerp(EARTH,.066))
   var inner:=(-u*(1.-s)-U*s).normalized()
   stone.face(a,a-n*d,x-n*d,tint.lerp(DARK,.584),inner,x)
   if open:
    stone.face(b,b-n*d,y-n*d,outer,-inner,y)
    stone.face(a-n*d,x-n*d,y-n*d,EARTH,-n,b-n*d)
   else:
    stone.face(back,a-n*d,x-n*d,fill,n)
   if detail or (tier>0 and band>.55):
    var l:=a.lerp(b,.17)+n*inset
    var r0:=x.lerp(y,.17)+n*inset
    stone.face(a,l,r0,DARK,inner.lerp(n,.499),x)
    stone.face(l,a.lerp(b,.304)+n*.01,x.lerp(y,.304)+n*.01,BRASS,n,r0)
    if tier>1:
     # Slightly proud of the stone to keep joints visible in glancing light.
     var k:=a.lerp(x,.04)
     var m:=b.lerp(y,.04)
     stone.face(a+n*.003,b+n*.003,m+n*.003,JOINT,n,k+n*.003)
   a=x
   b=y
 var basis:=Basis(t,U,n)
 var head:=c+U*(rise+band*.49)
 stone.block(head+n*.024,Vector3(band*.797,band*1.319,.167),EARTH,basis)
 if tier>0 or detail:
  _gem(head+n*.111,n,band*.166,band*.427,band*.118,GILT)

func _gem(c:Vector3,n:Vector3,w:float,h:float,depth:float,color:Color):
 var u:=U.cross(n)
 var q:=[c+u*w,c+U*h,c-u*w,c-U*h]
 for i in 4:stone.face(q[i],q[(i+1)%4],c+n*depth,color)

func _pier(base:Vector3,n:Vector3,h:float,w:float,d:float,compact:=false):
 var t:=U.cross(n)
 var axes:=Basis(t,U,n)
 var bands:=[
    [.0,1.174,1.27,SHALE],[.063,1.201,1.263,SAND],[.092,1.091,1.074,EARTH],
    [.181,1.,.969,SAND],[.79,.834,.881,EARTH],[.884,.94,1.131,SHALE],
    [.928,1.179,1.195,LIGHT],[.959,1.241,1.309,BRASS],[1.,1.241,1.309,DARK]]
 var rows:Array=[0,4,8] if tier==0 else ([0,2,4,8] if compact or tier==1 else [0,2,4,6,8])
 var prev=[]
 var pigment:=EARTH
 for id in rows:
  var q:Array=bands[id]
  var p:=base+U*(float(q[0])*h)
  var x:=t*(float(q[1])*w*.5)
  var z:=n*(float(q[2])*d*.5)
  var strip:=[p-x-z,p-x+z,p+x+z,p+x-z]
  if prev:
   for j in 4:
    var k:=(j+1)%4
    stone.face(prev[j],prev[k],strip[k],pigment,Vector3.ZERO,strip[j])
  prev=strip
  pigment=q[3]
 stone.face(prev[0],prev[1],prev[2],pigment,U,prev[3])
 if not compact and tier>1:
  var front:=base+n*d*.471
  stone.block(front+U*h*.426,Vector3(w*.296,h*.721,d*.111),SHALE,axes)
  _gem(front+U*h*.442+n*d*.061,n,w*.123,w*.291,d*.062,BRASS)

func _blind(p:Vector3,n:Vector3,half:float,h:float,rise:float,w:float,depth:float,bars:bool=true):
 var ordinary:=stone
 stone=inlay
 var t:=U.cross(n)
 var side:=Basis(t,U,n)
 var spring:=p+U*h
 var floor0:=p-n*depth
 _arch(spring,n,half,rise,w,depth,false,true)
 stone.face(floor0-t*half,floor0+t*half,floor0+t*half+U*h,JOINT,n,floor0-t*half+U*h)
 stone.block(p+U*.043-n*depth*.408,Vector3(2.*half+2.73*w,.23,depth*1.13),SAND,side)
 stone.block(p+U*.189-n*depth*.451,Vector3(2.*half+.223,.058,depth*.906),BRASS,side)
 for s:float in [-1.,1.]:
  var post:=p+t*(s*(half+w*.5))-n*(depth*.45)
  _pier(post,n,h+.011,w*1.017,depth*.886,true)
  stone.block(post+U*h,Vector3(w*1.417,.1,depth*1.26),LIGHT,side)
 if bars:
  var count:=2 if half<1.1 or tier<2 else 3
  for j in range(-count,count+1):
   var f:=float(j)/(count+1)
   var e:=sqrt(maxf(.0,1.-absf(f)))
   var a:=p+t*(f*half)-n*(depth*.692)+U*.158
   var b:=p+t*(f*half)-n*(depth*.692)+U*(h+rise*e*(1.491-.491*e))
   stone.face(a-t*.041,a+t*.041,b+t*.041,SHALE,n,b-t*.041)
   stone.face(a-n*.092-t*.041,a-t*.041,b-t*.041,DARK,-t,b-n*.092-t*.041)
  for j in range(1,3):
   var at0:=p+U*(h*.368*j)-n*(depth*.587)
   stone.block(at0,Vector3(half*2.06,.083,.062),EARTH,side)
   if tier<1:continue
   for s:float in [-1.,1.]:
    var pivot:=at0+t*(s*half*.738)+n*.031
    _gem(pivot,n,.051,.061,.028,BRASS)
  if tier>0:
   var tongue:=spring-n*(depth*.689)+U*rise*.423
   _gem(tongue,n,w*.397,w*.531,.04,BRASS)

 stone=ordinary

# A shallow open arcade outboard of the wall. The lower ends continue
# into dressed feet and the fractured rock beneath each landing.
func _run(left:Vector3,n:Vector3,width:float,bays:int,fall:float,rise:float,w:=.397,d:=.583,seat:=true):
 var t:=U.cross(n)
 var stride:=width/bays
 var thickness:=w*1.421
 for i in bays+1:
  var spring:=left+t*(stride*i)
  var ankle:=spring-n*(d*.424)-U*fall
  _pier(ankle,n,fall,thickness,d*.977)
  if seat:
   # The footing is keyed into the ledge beneath the face, especially
   # under the centre spandrel where the channel separates two rocks.
   var f:=ankle-n*(1.034+d*.128)
   var width0:=thickness*1.41
   stone.block(f,Vector3(width0,.324,2.211+d*1.257),SHALE,Basis(t,U,n))
   stone.prism(f+n*1.017-U*.11,f-n*1.254-U*1.615,width0*.421,width0*.866,EARTH,5,false)
  if i==bays:continue
  _arch(spring+t*(stride*.5),n,(stride-thickness)*.5,rise,w,d,true)
  # A cut keystone returns into the head. Short pendants on alternate
  # bays give the facade texture without crossing the open arcade.
  if tier>0 and (i+arcades)%2 and seat:
   var center:=spring+t*(stride*.5)+U*(rise+.071)-n*.081
   stone.prism(center,center-U*.754,.179,.071,SHALE,6,false)
   _gem(center-U*.62+n*.125,n,.094,.164,.131,GILT)
 arcades+=1

func _frieze(c:Vector3,n:Vector3,length:float,height:=.337,depth:=.51,slope:=.0):
 var t:=U.cross(n)
 var rot:=Basis(t,U,n)*Basis(Z,slope)
 stone.block(c,Vector3(length,height,depth),EARTH,rot)
 stone.block(c+rot.y*(height*.38),Vector3(length,height*.136,depth*1.103),LIGHT,rot)
 stone.block(c-rot.y*(height*.38),Vector3(length,height*.22,depth*1.21),DARK,rot)
 if tier>0:stone.block(c-rot.y*(height*.176),Vector3(length,height*.103,depth*1.168),BRASS,rot)

func _tower(pos:Vector3,r0:float,leg:float,tilt:Vector2,scale:=1.,square:=false):
 var steps:=8 if square or tier==0 else 12
 var crown:=r0
 var rows:=[
   [.0,.977,SHALE],[.057,1.018,BRASS],[.104,1.026,SAND],[.164,1.028,SHALE],
   [.24,.86,EARTH],[.613,.839,SHALE],[.722,.707,LIGHT],[.766,.716,DARK],
   [.918,.517,SHALE],[1.,.493,EARTH]]
 var previous:=pos
 var outer:=crown*.977
 var last:=SHALE
 for j in range(1,rows.size()):
  var p:=pos-U*(float(rows[j][0])*leg)
  var v:=float(rows[j][1])*r0
  stone.prism(previous,p,outer,v,last,steps,false)
  previous=p
  outer=v
  last=rows[j][2]
 for j in range(0,steps,2):
  var u:=lift(Vector2.from_angle(TAU*j/steps))
  var center:=pos+u*(r0*.829)-U*(leg*.378)
  var basis:=Basis(U.cross(u),U,u)
  stone.block(center,Vector3(r0*.192,leg*.467,r0*.197),DARK,basis)
  if tier>0:stone.block(center+U*(leg*.141),Vector3(r0*.237,.197,r0*.241),EARTH,basis)
  if tier>0:_gem(center+u*(r0*.101),u,.17,.314,.087,BRASS)
 _rock(pos-U*(leg*.636),Vector2.ONE*r0*.871,(leg*.56+13.713)*scale,tilt,7+tier*2,false,true)


func _narthex():
 # Two blind, inward-set grilles appear from the lower corridors. Their
 # iron nozzles stay on the bell side of X=36 and clear both rope levers.
 for z:float in [21.527,29.246]:
  _blind(Vector3(35.818,-2.521,z),X,1.234,1.464,.946,.231,.422)
 for z:float in [19.36,27.134,31.123]:
  _gauge(Vector3(35.793,-2.576,z),X,2.453)
 for pair in [[Vector3(22.,-2.843,16.187),WEST,21.93,5],
              [Vector3(22.297,-2.843,39.267),Z,13.474,3],
              [Vector3(35.72,-2.843,14.871),NORTH,13.42,3]]:
  var origin:Vector3=pair[0]
  var n:Vector3=pair[1]
  _run(origin,n,pair[2],pair[3],3.34,2.421)
  _frieze(origin+U*2.916+U.cross(n)*float(pair[2])*.5-n*.161,n,pair[2],.473,.687)
 for z:float in [16.15,34.35]:
  _tower(Vector3(22.87,-1.771,z),3.297,5.472,Vector2(2.413,1.62 if z<25. else -1.43))
 # The old eastern gate and its two abutments project over a walkable
 # chamber. Catch the original load on the dry side of the retaining wall.
 for z:float in [16.511,33.989]:
  _tower(Vector3(33.373,-2.916,z),2.424,3.764,Vector2(-1.081,-.673),.762)
 # Keep airborne entry shots clear of the approach floor.
 _blind(Vector3(21.83,-4.217,25.25),WEST,1.636,1.978,1.388,.29,.434)

func _gauge(p:Vector3,n:Vector3,height:float):
 var ordinary:=stone
 stone=inlay
 var u:=U.cross(n)
 var q:=Basis(u,U,n)
 stone.block(p+U*height*.5-n*.117,Vector3(.233,height,.339),DARK,q)
 stone.block(p+U*height*.5+n*.058,Vector3(.047,height,.064),BRASS,q)
 var count:=5 if tier==0 else 10
 for i in count:
  var at0:=p+U*(height*(i+.5)/count)
  var major:bool=i%2==0 or tier==0
  var center:=at0+n*.107
  var w:=u*(.137 if major else .076)
  var d:=U*.019
  stone.face(center-w-d,center+w-d,center+w+d,BRASS if major else SAND,n,center-w+d)
 _gem(p+U*(height-.117)+n*.108,n,.089,.131,.022,GILT)
 stone=ordinary

func _channels():
 # A row of seats picks up the four existing bridge shafts without
 # creating a floor between the two low routes.
 for x:float in [37.,43.,49.,55.]:
  var cap:=Vector3(x,-3.313,25.25)
  var base:=cap-U*1.86
  stone.prism(base,cap,.918,.774,SHALE,8)
  stone.prism(cap-U*.414,cap-U*.296,.916,.988,SAND,8)
  stone.prism(cap-U*.256,cap-U*.17,.872,.872,BRASS,8)
  stone.block(base,Vector3(2.096,.727,3.891),EARTH)
 for z:float in [23.913,26.59]:
  var n:=NORTH if z>25. else Z
  var take:=37. if z<25. else 55.
  _run(Vector3(take,-6.818,z),n,18.,3,2.314,2.129,.351,.547)
  _frieze(Vector3(46.,-4.179,z)-n*.29,n,18.778,.658,.823)
  for x:float in [37.,43.,49.,55.]:
   stone.block(Vector3(x,-5.531,z)-n*.318,Vector3(.71,2.639,.837),EARTH)
 # The south gallery rests on an open arcade under the sloped drain.
 # Its top runs below the lowest drain floor at Y=-2.66.
 for side:float in [1.,-1.]:
  var south:bool=side>0.
  var x:=35.728 if south else 56.178
  var z:=39.547 if south else 15.716
  var n:=Z*side
  _run(Vector3(x,-6.872,z),n,20.411,4,3.778,2.732,.491,.971)
  _frieze(Vector3(46.,-3.547,z)-n*.313,n,20.916,.738,1.136)
  for j in 5:
   var center:=Vector3(x+side*5.103*j,-8.367-.471*(j%2),z-side*.829)
   var pull:=(-side if j==4 else (side if j==0 else .27*side))
   _rock(center,Vector2(2.262,2.548),12.71-(j%2)*2.4,Vector2(pull*3.039,-side*3.973),8,false,true)
 # Infill below the long service ramp. Keep the exposed face behind
 # z=34, including its copper datum marks and the three screened intakes.
 for z:float in [34.597,38.84]:
  var n:=NORTH if z<36. else Z
  var c:=Vector3(44.,-2.947,z)
  var b:=Vector3(56.,2.913,z)
  stone.face(c,b,Vector3(56.,-4.311,z),EARTH,n,Vector3(44.,-4.311,z))
  _frieze((c+b)*.5,n,c.distance_to(b),.323,.457,atan2(5.86,12.)*n.z)
 # Sloping soffit and the bottom returns.
 stone.face(Vector3(44.,-2.983,34.56),Vector3(56.,2.877,34.56),Vector3(56.,2.877,38.974),DARK,DOWN,Vector3(44.,-2.983,38.974))
 stone.block(Vector3(50.,-3.99,36.76),Vector3(12.017,.68,4.219),SHALE)
 for j in 3:
  var x:=49.032+2.554*j
  _blind(Vector3(x,-2.493,34.176),NORTH,.861,.523+.611*j,.547+.245*j,.191,.391)
 _gauge(Vector3(55.626,-2.47,34.199),NORTH,3.431)
 # The outer conduit in the original gallery meets a support above the
 # climb, leaving a largely open bay under its western end.
 for x:float in [44.382,49.984,55.531]:
  _pier(Vector3(x,-9.689,36.476),Z,5.854,1.179,4.271)

func _forge():
 for z:float in [21.766,29.473]:
  _blind(Vector3(56.194,-2.491,z),WEST,1.424,2.132,1.614,.368,.418)
 for z:float in [19.539,24.233,26.741,31.747]:
  _gauge(Vector3(56.211,-2.451,z),WEST,3.852)
 for row in [[Vector3(74.267,-1.289,38.677),X,22.198,5],
             [Vector3(56.418,-1.289,39.338),Z,17.091,4],
             [Vector3(73.591,-1.289,15.827),NORTH,17.153,4]]:
  var p:Vector3=row[0]
  var n:Vector3=row[1]
  _run(p,n,row[2],row[3],4.015,2.665,.427,.767)
  _frieze(p+U*3.364+U.cross(n)*float(row[2])*.5-n*.241,n,row[2],.589,.941)
 _tower(Vector3(73.731,.14,38.443),3.636,6.152,Vector2(-2.482,-2.73),1.017)
 _tower(Vector3(73.741,.827,16.857),2.728,5.761,Vector2(-2.293,2.866),.97)
 _tower(Vector3(58.193,-3.187,15.037),3.628,4.932,Vector2(2.729,2.937),1.037,true)
 for x:float in [68.931,60.763]:
  var o:=Vector3(x,-3.716,16.53)
  _rock(o,Vector2(3.362,2.988),16.83,Vector2(.117,4.841),10,false,true)

func _choir():
 for row in [[Vector3(74.283,5.387,-5.49),X,17.018,4],
             [Vector3(50.716,5.387,-4.853),Z,22.593,5],
             [Vector3(73.774,5.387,-23.224),NORTH,23.117,5],
             [Vector3(49.967,5.387,-21.087),WEST,10.523,2]]:
  var p:Vector3=row[0]
  var n:Vector3=row[1]
  _run(p,n,row[2],row[3],5.363,3.032,.457,.731)
  _frieze(p+U*3.71+U.cross(n)*float(row[2])*.5-n*.216,n,row[2],.567,.862)
 for x:float in [50.358,73.642]:
  var p:=Vector3(x,6.812,-22.671)
  _tower(p,3.971,7.384,Vector2((62.-x)*.282,4.128),1.22)
 _tower(Vector3(63.651,8.232,-24.97),4.589,8.317,Vector2(-1.84,5.09),1.139,true)
 for x:float in [60.611,69.396]:
  _rock(Vector3(x,1.583,-5.49),Vector2(3.399,3.482),21.688,Vector2(-1.191,-4.734),11,false,true)
 _votives()
 _counter()

# Seven sealed sound boxes. Unlike the hall windows these are blind
# stone niches, fixed only to the previously bare outside of the choir.
func _votives():
 for z:float in [-7.742,-11.011,-14.28,-17.549]:
  _bell_niche(Vector3(74.587,11.681,z),X,.986,3.797)
 for z:float in [-12.347,-15.073,-17.799]:
  _bell_niche(Vector3(49.29,11.726,z),WEST,.872,3.991)
 for x:float in [51.924,55.541]:
  _bell_niche(Vector3(x,11.743,-4.478),Z,.892,2.911,false)

func _bell_niche(p:Vector3,n:Vector3,w:float,h:float,chime:=true):
 var t:=U.cross(n)
 var basis:=Basis(t,U,n)
 var crown:=p+U*h
 var spring:=p+U*h*.689
 var band:=.202
 var inner:=w-band
 var lip:=p+n*.166
 stone.block(lip,Vector3(w*2.153,.17,.483),LIGHT,basis)
 stone.face(p-t*inner,p+t*inner,spring+t*inner,SLATE,n,spring-t*inner)
 var cuts:=3 if tier>0 else 2
 for side:float in [-1.,1.]:
  var u:=t*side
  var a:=spring+u*inner
  var b:=spring+u*w+n*.204
  stone.face(p+u*inner,a,b,DARK,(n-u).normalized(),p+u*w+n*.204)
  stone.face(p+u*w+n*.204,b,b-n*.376,SAND,u,p+u*w-n*.172)
  for i in range(1,cuts+1):
   var k:=float(i)/cuts
   var y:=k*(1.384-.384*k)
   var f:=1.-k*k
   var c:=spring+u*inner*f+U*((.311*h-band)*y)
   var d:=spring+u*w*f+U*(.311*h*y)+n*.204
   stone.face(spring,a,c,SLATE,n)
   stone.face(a,c,d,SAND if i%2 else LIGHT,n,b)
   stone.face(b,d,d-n*.376,EARTH,(u+U*k).normalized(),b-n*.376)
   a=c
   b=d
  if tier>0:
   var o:=spring+u*(w-.044)+n*.097
   stone.block(o,Vector3(.236,.167,.293),SAND,basis)
 _gem(crown+n*.213,n,.119,.224,.055,GILT)
 var anchor:=p+U*h*.521+n*.036
 if chime:
  # The seven shells are cast as half-round reliefs of differing size.
  # Their silhouette clears the intrados and follows the ascending peal.
  var radius:=w*(.967+.142*sin(p.z*.514))
  var shoulder:=anchor+U*.563
  var span:=U.cross(n)
  var profile:=[
   [.172,.061,BRASS],[.049,.137,LIGHT],[-.014,.289,Color("8b6b40")],
   [-.153,.359,BRASS],[-.222,.359,PATINA],[-.667,.431,Color("865d35")],
   [-.891,.573,GILT],[-.973,.579,DARK],[-1.017,.487,EARTH]]
  var rows:Array=[0,2,4,5,6,8] if tier==0 else [0,1,2,3,4,5,6,7,8]
  var divisions:=3+tier
  for j in divisions:
   var a:=PI*(float(j)/divisions-.5)
   var b:=PI*(float(j+1)/divisions-.5)
   var u:=span*sin(a)+n*(.653*cos(a))
   var v:=span*sin(b)+n*(.653*cos(b))
   var prev0:Vector3
   var prev1:Vector3
   var shade:=BRASS
   for k in rows:
    var at0:=shoulder+U*(radius*float(profile[k][0]))
    var x:=at0+u*(radius*float(profile[k][1]))
    var y:=at0+v*(radius*float(profile[k][1]))
    if k:
     var nrm:=(prev1-prev0).cross(x-prev0).normalized()
     if nrm.dot(n)<0.:nrm=-nrm
     stone.face(prev0,prev1,y,shade,nrm,x,shade.darkened(.143))
    prev0=x
    prev1=y
    shade=profile[k][2]
  var drum:=shoulder+U*.219*radius
  _gem(drum+n*.071,n,.101,.167,.089,BRASS)
  _gem(shoulder-U*.413*radius+n*(.273*radius),n,.111,.197,.087,GILT)
  _gem(shoulder-U*1.074*radius+n*.092,n,.112,.145,.068,BRASS)
  var ring:=p+U*(.15*h)+n*.027
  if tier>0:
   var reach:=t*.571*w
   stone.face(ring-reach,ring+reach,ring+reach+U*.061,PATINA,n,ring-reach+U*.061)
   _gem(ring+U*.029+n*.018,n,.117,.122,.083,BRASS)
 else:
  _gem(anchor,n,.317,.787,.112,BRASS)
  _gem(anchor+n*.063,n,.191,.471,.117,PATINA)

func _counter():
 # Fixed escutcheon seen through the original moving cage. The toothed
 # wheel marks seven bells. The two indicator rails bracket the lift door.
 var o:=Vector3(50.168,1.104,-8.)
 var n:=WEST
 _blind(o,n,1.706,4.174,2.619,.382,.447,false)
 _frieze(o+U*7.501-n*.246,n,5.819,.539,.734)
 var ordinary:=stone
 stone=inlay
 var t:=U.cross(n)
 var p:=o+U*4.31-n*.184
 var spokes:=14
 for j in spokes:
  var a:=TAU*j/spokes
  var b:=TAU*(j+1)/spokes
  var u:=t*cos(a)+U*sin(a)
  var v:=t*cos(b)+U*sin(b)
  var k:=p
  stone.face(k+u*.986,k+v*.986,k+v*1.129,BRASS,n,k+u*1.129)
  stone.face(k+u*.986,k+v*.986,k+v*.986-n*.184,SHALE,-(u+v),k+u*.986-n*.184)
  stone.face(k+u*1.129,k+v*1.129,k+v*1.129-n*.184,DARK,(u+v),k+u*1.129-n*.184)
  if not j%2:
   var edge:=n.cross(u)
   stone.block(p+u*.657-n*.103,Vector3(.138,.812,.159),BRASS,Basis(edge,u,-n))
   stone.block(p+u*1.158-n*.037,Vector3(.188,.263,.204),SAND,Basis(edge,u,-n))
   stone.prism(p+u*1.063,p+u*1.063+n*.113,.094,.081,SLATE,7)
 stone.prism(p-n*.319,p+n*.039,.36,.397,SHALE,14)
 stone.prism(p+n*.029,p+n*.077,.302,.273,BRASS,14)
 stone.prism(p+n*.059,p+n*.172,.228,.116,PATINA,7)
 for s:float in [-1.,1.]:
  var a:=o+t*(s*1.428)-n*.327
  stone.prism(a,a+U*4.47,.087,.087,BRASS,8)
  for j in 5:
   var c:=a+U*(.712+.819*j)
   stone.prism(c,c+U*.098,.142,.137,SHALE,8)
  var marker:=o+t*(s*.741)+U*.341-n*.231
  stone.prism(marker,marker+U*2.739,.024,.044,SHALE,6)
  _gem(marker+U*(1.01+s*.476),n,.184,.414,.127,GILT)
 _gem(o+U*6.041-n*.251,n,.168,.316,.118,BRASS)
 _gem(o+U*6.041-n*.145,n,.093,.223,.087,PATINA)
 # Two calibrated guides end underneath the upper landing.
 for side:float in [-1.,1.]:
  _gauge(o+t*(side*2.427)+n*.009,n,7.097)
  var top:=Vector3(48.68,9.813,-8.+side*1.766)
  stone.block(top,Vector3(2.90,.387,.304),DARK)
  stone.prism(top+X*1.586-U*2.181,top-X*1.119,.122,.078,SHALE,7,false)
  stone.prism(top+X*1.576-U*2.221,top-X*1.251,.037,.037,BRASS,5,false)
 stone=ordinary
 _lift_plinth()

func _lift_plinth():
 # Stops below the lowest lift floor (Y=.976). Four shoes receive the
 # old post toes at Y=-.48, without parenting any part of the moving lift.
 var floor0:=Vector3(45.5,-.591,-8.)
 stone.block(floor0,Vector3(3.712,.402,4.738),SHALE)
 stone.block(floor0-U*.211,Vector3(3.757,.094,4.781),BRASS)
 for s:float in [-1.,1.]:
  var p:=floor0+Z*(s*2.095)
  for t:float in [-1.,1.]:
   var boot:=p+X*(1.515*t)
   stone.prism(boot,boot+U*.577,.287,.22,EARTH,8)
   stone.prism(boot+U*.392,boot+U*.461,.273,.263,BRASS,8)
  stone.block(p+X*2.371-U*.37,Vector3(8.342,.544,.631),EARTH)
  stone.prism(p+X*6.734-U*5.51,p-X*1.16-U*.534,.777,.389,SHALE,8)
  stone.prism(p+X*.333-U*1.72,p+X*1.66-U*.62,.224,.147,BRASS,6)
 _rock(Vector3(52.875,-2.02,-8.14),Vector2(3.882,4.172),15.713,Vector2(3.953,-3.131),10,false,true)

func _viaduct():
 # The two raised gallery walls are carried by three smaller openings
 # and one deep, clear-spanning arch. No footing enters the stair volume.
 for side:float in [-1.,1.]:
  var n:=X*side
  var x:=65.+4.934*side
  var z:=5.5+10.216*side
  var left:=Vector3(x,-3.266,z)
  _run(left,n,20.432,3,3.73,3.483,.599,1.061,false)
  var pivot:=Vector3(x,1.102,5.501)
  _frieze(pivot-n*.439,n,21.274,.774,1.215)
  _arch(Vector3(x,-14.718,5.5),n,10.174,8.571,.921,1.48,true)
  for q:float in [-4.72,15.72]:
   _pier(Vector3(x,-15.488,q)-n*.786,n,9.164,1.861,1.914)
   var foot:=Vector3(x,-11.869,q)-n*.947
   _rock(foot,Vector2(2.217,2.56),9.781,Vector2(-side*1.684,4.05 if q>0 else -4.32),9,false,true)
  for q:float in [2.096,8.904]:
   var anchor:=Vector3(x,-6.672,q)-n*.417
   stone.block(anchor,Vector3(1.544,.797,1.783),EARTH)
   stone.block(anchor+U*.193,Vector3(1.617,.138,1.861),BRASS)
  for q:float in [-3.43,14.43]:
   var o:=Vector3(x,-5.859,q)
   stone.prism(o-n*.47+U*4.117,o-n*.586-U*2.788,.219,.119,DARK,8,false)
   var terminal:=o-n*.565-U*2.511
   stone.prism(terminal-U*.329,terminal+U*.427,.132,.172,EARTH,6,false)
   stone.prism(terminal+U*.376,terminal+U*.573,.193,.16,BRASS,6,false)
   _gem(terminal+n*.109,n,.183,.487,.129,GILT)
 for z:float in [-4.71,2.09,8.89,15.72]:
  var p:=Vector3(65.,-3.237,z)
  _frieze(p,Z,9.578,.587,.621)
  stone.prism(p-X*4.493,p+X*4.493,.138,.138,BRASS,7,false)
  for s:float in [-1.,1.]:
   var o:=p+X*(s*4.327)
   stone.prism(o-U*1.59,o-X*(s*2.266),.153,.117,SHALE,5,false)
 # Give the underside of the existing ramp a continuous soffit.
 var theta:=atan2(7.,21.)
 var long:=sqrt(490.)
 stone.block(Vector3(65.,6.39,5.5),Vector3(9.236,.391,long),DARK,Basis(X,theta))

# The original full ornament is removed by distance in Clerestory. A thin
# stone reveal within the wall gives the opening a silhouette at long range.
# Its local Z span is .024..091 m. The pane starts at .174, the lead at
# .161, and the outer faces of the splayed surround stand farther forward.
func _screens(land:Map):
 for d in land.castles:
  if d.pos.x<20. or d.k not in ["roof","gallery","wall"]:continue
  _backing(d)
  if d.k!="gallery":continue
  var size:Vector3=d.size
  var width:=maxf(size.x,size.z)
  var deep:=minf(size.x,size.z)
  var n:=Z if d.pos.z>26. else NORTH
  if size.z>size.x:n=WEST if d.pos.x<65. else X
  var s:=clampf((size.y-2.62)/6.95,.55,1.233)
  var t:=U.cross(n)
  var count:=maxi(1,floori(width/4.021))
  var center:Vector3=d.pos+n*(deep*.5+.086)+U*2.032
  for j in count:
   var p:=center+t*width*((j+.5)/count-.5)
   _jamb(p,n,s,2 if p.z< -4. else (1 if p.x>37. else 0))
   panes+=1

# A single batch encloses all reveals. When a sector of the old hall is
# dropped beyond 72 m its silhouette is preserved by this inset core.
# Each face is recessed within the corresponding existing wall or roof.
func _backing(d:Dictionary):
 var size:Vector3=d.size
 var p:Vector3=d.pos
 if d.k!="roof":
  var hull:=size+Vector3(-.114,1.331,-.114)
  tracery.block(p+U*(size.y*.5-.731),hull,EARTH)
  return
 var w:=maxf(size.x,size.z)
 var dep:=minf(size.x,size.z)
 var t:=X if size.x>size.z else NORTH
 var n:=t.cross(U)
 var center:=p+U*1.964
 var half_len:=t*(w*.5+.156)
 var span:=n*(dep*.5+.161)
 var h:=clampf(dep*.265,2.112,4.561)
 var peak:=center+U*(h-.119)
 tracery.block(p+U*.997,Vector3(size.x-.136,1.842,size.z-.136),SLATE)
 for sign0:float in [-1.,1.]:
  var edge:=center+span*sign0
  var normal:=(U+n*(h/(dep*.5+.277))*sign0).normalized()
  tracery.face(peak-half_len,edge-half_len,edge+half_len,SLATE,normal,peak+half_len)
  var end:=half_len*sign0
  tracery.face(center+end+span,center+end-span,peak+end,SAND,t*sign0)

func _jamb(p:Vector3,n:Vector3,s:float,style:int):
 var up:=U*s
 var t:=U.cross(n)*s
 var d:=n*s
 var pane:Color=[Color("102648"),Color("391126"),Color("132542")][style]
 var at0:=p+d*.024
 var low:=at0+up*.098
 var spring:=at0+up*3.487
 var r:=1.114
 tracery.face(low-t*r,low+t*r,spring+t*r,pane,n,spring-t*r)
 for sign0:float in [-1.,1.]:
  var u:=t*sign0
  var a:=spring+u*r
  var b:=spring+u*(r+.342)
  tracery.face(a,b,low+u*(r+.342),SAND,n,low+u*r)
  for j in range(1,5):
   var q:=float(j)*.25
   var w:=1.-q*q
   var h:=q*(1.4-.4*q)
   var x:=spring+u*(r*w)+up*(2.155*h)
   var y:=spring+u*((r+.342)*w)+up*(2.497*h)
   tracery.face(spring,a,x,pane,n)
   tracery.face(a,b,y,LIGHT if j%2 else SAND,n,x)
   a=x
   b=y
 var glow:Color=[Color("208cab"),Color("cb4a29"),Color("24a696")][style]
 var line:=p+d*.06
 var cross:=line+up*2.79
 var edge:=t*.065
 tracery.face(line-edge,line+edge,cross+edge,BRASS,n,cross-edge)
 tracery.face(cross-t*1.107-up*.052,cross+t*1.107-up*.052,cross+t*1.107+up*.052,BRASS,n,cross-t*1.107+up*.052)
 for side:float in [-1.,1.]:
  for row in 3:
   var k:=line+t*(side*.566)+up*(.586+.879*row)
   var tint:=glow if row!=1 else BRASS
   tracery.face(k-t*.436,k+up*.419,k+t*.436,tint,n,k-up*.419)
 var center:=p+d*.051+up*3.849
 var m:=6 if tier==0 else 8
 for j in m:
  var a:=TAU*j/m
  var b:=TAU*(j+1)/m
  var e0:=t*cos(a)+up*sin(a)
  var e1:=t*cos(b)+up*sin(b)
  tracery.face(center+e0*.659,center+e0*.884,center+e1*.884,BRASS,n,center+e1*.659)
  tracery.face(center,center+e0*.506,center+e1*.506,GILT if j%2 else glow,n)
 var jewel:=p+d*.089+up*5.078
 tracery.face(jewel-t*.216,jewel+up*.352,jewel+t*.216,GILT,n,jewel-up*.352)
 var lip:=p+d*.08
 tracery.face(lip-up*.104-t*1.505,lip-up*.104+t*1.505,lip+up*.114+t*1.505,SAND,n,lip+up*.114-t*1.505)

