## Cliff faces of the six main islands. The top ring is an exact subdivision
## of Garden's ground polygon. No vertex changes the island footprint or the
## Atlas height field. A private random stream keeps every tree and trap fixed.
extends "res://world/strata.gd"
const A=preload("res://world/brush.gd")
const Map=preload("res://core/atlas.gd")
const THEMES={
 # Seed, moisture, ground cover, exposed edge, vertical stretch, sun exposure.
 "haven":[73117,.273,.821,1.08,.94,1.12],
 "court":[75687,.114,.624,1.07,1.13,1.09],
 "fen":[70377,.69,.816,1.23,1.013,.962],
 "kiln":[75410,.153,.237,1.202,1.167,.993],
 "keep":[71117,.404,.585,.984,1.183,.991],
 "spire":[77773,.247,.296,1.042,1.224,1.107]}
# Depth, projection, ambient at this fracture, and falloff of green cover.
const LAYERS=[
 Vector4(0.,0.,.987,1.),Vector4(.069,.062,1.,.974),
 Vector4(.171,.148,.937,.812),Vector4(.282,.11,.618,.61),
 Vector4(.481,.386,.911,.671),Vector4(.734,.536,.973,.422),
 Vector4(.879,.419,.646,.312),Vector4(1.416,.731,.943,.352),
 Vector4(2.15,.604,.762,.283),Vector4(2.361,.357,.568,.261),
 Vector4(3.13,.659,.862,.215),Vector4(5.124,.492,.924,.041),
 Vector4(6.054,.004,.567,.035),Vector4(8.183,.34,.793,.038),
 Vector4(12.564,-.809,.773,.016),Vector4(15.321,-1.097,.683,.01),
 Vector4(17.312,-2.201,.518,.0),Vector4(22.51,-2.468,.657,.0),
 Vector4(28.517,-4.114,.536,.0),Vector4(34.43,-6.255,.471,.0)]
const LEVELS=[
 [0,2,3,5,6,7,9,11,13,14,17,19],
 [0,1,2,3,4,5,6,7,9,10,11,12,13,14,16,17,19],
 [0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19]]
var rungs:Array
var theme:Array
var world:Map
var surface:ShaderMaterial
var tier:int
var label:String
var records:Dictionary={}
var trees
var fronds:=IsleMesh.new()
var roots:=IsleMesh.new()
var thickness:=1.
var visible_faces:=0
var damp:=.0
var growth:=.0
var daylight:=1.
var overall:Node3D
var sprigs:ShaderMaterial
var stock:StandardMaterial3D
var trim_verts:=0
var leaf_count:=0

func build(parent:Node3D,land:Map,quality:int,grove):
 if land.custom:return
 world=land
 trees=grove
 tier=clampi(quality,0,2)
 rungs=LEVELS[tier]
 surface=shale()
 if tier>0:
  sprigs=trees.typed("ivy").duplicate()
  sprigs.set_shader_parameter("dawn",Color("b4cf9c"))
  sprigs.set_shader_parameter("dusk",Color("629491"))
  sprigs.set_shader_parameter("brightness",1.184)
  sprigs.set_shader_parameter("wind",.03)
  stock=trees.typed("bark").duplicate()
  stock.cull_mode=BaseMaterial3D.CULL_DISABLED
  stock.albedo_color=Color(1.216,1.261,1.309)
  stock.normal_scale=.913
 overall=A.group(parent,"Escarpments")
 for site in land.islands:
  if site.id not in THEMES:continue
  label=site.id
  theme=THEMES[label]
  dice.seed=theme[0]
  damp=theme[1]
  growth=theme[2]
  thickness=theme[3]
  daylight=theme[5]
  at=lift(site.p,site.h)
  cliff=IsleMesh.new()
  roots=IsleMesh.new()
  fronds=IsleMesh.new()
  _apron(site)
  records[label]=cliff
  var node:=A.mesh(overall,cliff.form(),surface,Vector3.ZERO,false)
  node.name=label.capitalize()
  visible_faces+=cliff.ids.size()/3
  # Per-island shells remain visible to the horizon. Smaller growth may
  # be distance-culled without opening a hole under the ground surface.
  if not roots.ids.is_empty():
   var wood:=A.mesh(node,roots.form(),stock,Vector3.ZERO,false)
   wood.name="Exposed cedar roots"
   wood.visibility_range_end=46.
   wood.visibility_range_end_margin=4.
  if not fronds.ids.is_empty():
   var leaves:=A.mesh(node,fronds.form(),sprigs,Vector3.ZERO,false)
   leaves.name="Trailing leaves"
   leaves.visibility_range_end=38.
   leaves.visibility_range_end_margin=3.
   leaves.extra_cull_margin=.214
  trim_verts+=roots.ids.size()/3
  leaf_count+=fronds.ids.size()/3
 visible_faces+=trim_verts+leaf_count
 if OS.get_environment("LEVEL")!="":print("ESCARP ",records.size()," islands, ",visible_faces," triangles, ",trim_verts," woody, ",leaf_count," ivy, quality ",tier)

static func use(site:Dictionary,land:Map)->bool:
 return (not land.custom) and site.id in THEMES

func _border(q:Dictionary)->PackedVector2Array:
 var side:=A.arc_rect(q.half,q.r,5,4.4)
 var edge:=PackedVector2Array()
 var interval:float=[1.729,1.163,.728][tier]
 for i in side.size():
  var a:=side[i]
  var b:=side[(i+1)%side.size()]
  var spans:=maxi(1,ceili(a.distance_to(b)/interval))
  for j in spans:
   var f:=.0 if j==0 else r(-.183,.183)
   edge.append(a.lerp(b,(j+f)/spans))
 return edge

func _bridge(p:Vector2)->float:
 # Pull the rim beneath a bridge abutment. Leave a clear corridor at both
 # ends of every sloping approach, including the narrow single-rail span.
 var clearance:=1.
 for q in world.spans:
  var d:=p-Map.B.flat(q.a)
  var run:=d.dot(q.axis)
  if run< -2.98 or run>q.length+2.98:continue
  var away:float=absf(d.cross(q.axis))-q.w*.5
  clearance=minf(clearance,smoothstep(.28,1.773,away))
 return clearance

func _apron(site:Dictionary):
 var edge:=_border(site)
 var n:=edge.size()
 var cols:=rungs.size()
 var previous:=-1
 var frame:=PackedVector3Array()
 var portals:=PackedFloat32Array()
 var cave:=PackedFloat32Array()
 var q0:=r(.0,TAU)
 var q1:=r(.0,TAU)
 for i in n:
  var prev:=edge[(i-1+n)%n]
  var p:=edge[i]
  var next:=edge[(i+1)%n]
  var d:=(prev.direction_to(p)+p.direction_to(next)).normalized()
  var out:=lift(d.orthogonal())
  var rim:=at+lift(p)
  var near:=_bridge(site.p+p)
  var strike:=sin(q0+.28*p.x+.541*p.y)
  var cut:=sin(q1+1.184*p.x-.801*p.y)
  var scale_l:=.975+.294*strike+.203*cut+r(-.174,.28)
  var scale_y:float=theme[4]*(1.+.179*cut+.129*strike+r(-.094,.126))
  var wet:=clampf(damp+.197*strike-.126*cut+r(-.08,.12),.0,1.)
  var pocket:=r(.61,.97)
  var crest:=clampf(growth+.174*cut+r(-.126,.145),.0,1.)
  var streak:=r(.814,1.062)
  var fracture:=r(-.21,.34)
  var hue:=r(.91,1.143)
  var basal:=.0
  frame.append(out)
  portals.append(near)
  cave.append(crest)
  for j in cols:
   var k:int=rungs[j]
   var layer:Vector4=LAYERS[k]
   var deep:=layer.x*scale_y
   var gap:=maxf(.018,deep-basal)
   var crimp:=r(-.164,.134)*gap
   basal=deep
   deep+=crimp if k else 0.
   var amount:=layer.y*thickness*scale_l
   if k>0 and k<6:
    amount+=minf(layer.x,.18)*(.3+cut*.27+strike*.33)
   var edge_noise:=minf(.22,layer.x*.21)
   var shift:=amount+r(-edge_noise,edge_noise)+fracture*sin(.608*deep)*smoothstep(.11,1.33,deep)
   if k>=14:
    shift=layer.y*clampf(scale_l,.664,1.37)+r(-.39,.63)
    shift=maxf(shift,-.823*minf(site.half.x,site.half.y))
   var width:=clampf(near+smoothstep(.348,3.92,deep)*.947,.0,1.)
   shift*=width
   var q:=rim+out*shift-U*deep
   if k==0:q=rim
   var nudge:=clampf(.151+fracture*.723,-.23,.37)
   var lighting:=layer.z*streak*hue*daylight
   if k in [3,6,9,12,16]:lighting*=pocket
   if k in [1,2,4,7,10,13]:lighting*=1.064
   var ring_up:=.78 if k==0 else (.38 if k in [1,4,7,10,13] else -.18)
   var normal:=(out+U*ring_up+lift(d)*nudge).normalized()
   cliff.point(q,normal,Color(wet,layer.w*crest,clampf(lighting,.158,.999),.0))
  if previous>=0:
   for k in cols-1:
    var j:=previous+k
    cliff.panel(j,j+cols,j+cols+1,j+1)
  previous=i*cols
 for k in cols-1:cliff.panel(previous+k,k,k+1,previous+k+1)
 _deposits(frame,portals,cave,cols)
 _verge(frame,portals,cave,cols)
 _cornice(frame,portals,cols)


func _deposits(frame:PackedVector3Array,clearance:PackedFloat32Array,moss:PackedFloat32Array,cols:int):
 # Vertical joints split the rim into packs of dipping greywacke. A few
 # separate, smaller spalls catch the underside light between those packs.
 var window:int=[4,4,3][tier]
 for i in frame.size():
  var n:=frame[i]
  var rib:=U.cross(n)
  var start:=cliff.pos[cols*i]
  var b:=cliff.pos[i*cols+rungs.find(5)]
  var margin:=clearance[i]
  if margin>.26:
   if dice.randf()<( .623 if label=="kiln" else .436):
    var width:=r(.364,.86)*(.71+.29*margin)
    var tip:=b+U*r(-.23,.1)
    var depth:=r(.239,.791)*margin
    var height:=r(.82,2.86)
    crag(tip,n,width,height,depth,moss[i])
   if tier>0 and dice.randf()<.663:
    var scale0:=r(.147,.441)
    var upper:=start.lerp(b,r(.52,.77))
    crag(upper+n*.06,n,scale0,r(.34,1.347),scale0*.82,moss[i])
   if tier>0 and moss[i]>.37 and dice.randf()<.13*moss[i]:
    var beam:=r(.73,2.162)*(1.223 if label=="fen" else 1.)
    runner(b+n*r(.122,.184),n,beam,tier)
    if tier>1 and dice.randf()<.54:
     runner(b+n*r(.118,.23)+rib*r(-.34,.347),n,beam*r(.319,.573),1)
  if i%window!=0:continue
  var shallow:=cliff.pos[i*cols+rungs.find(7)]
  var deep:=cliff.pos[i*cols+rungs.find(11)]
  var depth:=r(.53,1.687)
  var width:=r(.53,1.432)
  var length:=r(3.405,10.357)
  if margin>.221:
   crag(shallow+n*.147-U*r(.26,.72),n,width,length,depth*margin,.446*moss[i])
  crag(deep+n*r(.17,.357),n,r(.681,1.574),r(6.07,13.774),r(.613,1.71),.187*moss[i])
  if tier>0:
   var cross:=deep-U*length*r(.52,1.139)
   if dice.randf()<.647:crag(cross,n,r(.846,1.653),r(4.43,17.337),r(.727,1.443),0.)
   if margin>.396 and dice.randf()<.776:
    var p:=shallow+rib*r(-.51,.567)
    crag(p+n*r(.087,.503),n,r(.246,.63),r(2.118,5.374),r(.324,.829)*margin,moss[i]*.345)


# Stems are solid tubes with a transported frame. Vary the width on two
# sides to flatten an exposed root against the cliff before it splits.
func _twig(path:PackedVector3Array,size:float,side:Vector3,branches:int=5,shade:float=.928):
 var refined:=PackedVector3Array()
 for i in path.size()-1:
  var front:=path[i]
  var back:=path[i+1]
  var before:=path[maxi(i-1,0)]
  var next:=path[mini(i+2,path.size()-1)]
  var count:=1 if size<.016 else (2 if size<.054 or tier<2 else 3)
  for j in count:
   var t:=float(j)/count
   var p:=front.cubic_interpolate(back,before,next,t)
   refined.append(p+side*size*.073*sin(7.614*(i+t)))
 refined.append(path[-1])
 path=refined
 var length:=.0
 var old:=-1
 var axis:=side
 var u:=axis
 for k in path.size():
  var t:=float(k)/(path.size()-1)
  var centre:=path[k]
  if k>0:length+=centre.distance_to(path[k-1])
  var forward:=path[maxi(0,k-1)].direction_to(path[mini(k+1,path.size()-1)])
  u=u.slide(forward)
  if u.length_squared()<.008:u=forward.cross(U if absf(forward.y)<.913 else X)
  u=u.normalized()
  var v:=forward.cross(u).normalized()
  var width:=size*pow(1.-.956*t,1.147)*(1.+.117*sin(t*13.621))
  var first:=roots.pos.size()
  for i in branches+1:
   var a:=TAU*i/branches
   var normal:=u*cos(a)+v*sin(a)
   var lum:=clampf(shade*(.74+.163*sin(a)+.148*cos(2.*a)+.156*t),.217,.998)
   roots.point(centre+(u*cos(a)+v*sin(a)*.812)*width,normal,Color(lum*.886,lum*.973,lum,1.),Vector2(float(i)*size*7.6/branches,length*.831))
  if old>=0:
   for i in branches:
    var j:=i+1
    roots.panel(old+i,first+i,first+j,old+j)
  old=first

func _grove(top:Vector3,b:Vector3,out:Vector3,power:float):
 var direction:=1. if dice.randf()<.5 else -1.
 var side:=out.cross(U)*direction
 var stretch:=r(.424,1.214)*power
 var size:=r(.043,.082)*power
 var lo:=Vector3(b.x,top.y,b.z)
 var start:=top-out*size*.42-U*size*.641
 var neck:=top.lerp(lo,.56)+side*stretch*.133-U*(size+.04)
 var elbow:=lo+out*size*.71-U*r(.214,.367)+side*.32*stretch
 var joint:=b+out*size*.781+side*.189*stretch
 var crown:=joint-U*r(.237,.47)+out*r(.169,.46)-side*.128*stretch
 var bend:=crown-U*stretch*.477+side*stretch*.391-out*.079
 var end:=bend-side*.097+out*.103-U*stretch*.673
 var route:=PackedVector3Array([start,neck,elbow,joint,crown,bend,end,end+side*.093+out*.026-U*.31])
 _twig(route,size,side)
 _twig(PackedVector3Array([elbow,elbow+side*.31-U*.133,joint+side*.504+out*.152,
  crown+side*.519,crown+side*.67-out*.167-U*.21,crown+side*.611-out*.262-U*.362]),size*.563,side,4,.87)
 _twig(PackedVector3Array([joint,joint-side*.073-U*.141,joint-side*.209+out*.197-U*.254,
  crown-side*.47+U*.082,crown-side*.627-U*.347+out*.124]),size*.548,out,4,.74)
 if tier>1:
  _twig(PackedVector3Array([bend,bend-side*.121+U*.133,bend-side*.231+out*.079+U*.044,
   bend-side*.396-U*.185]),size*.237,side,4)
  _twig(PackedVector3Array([crown,crown+out*.043-U*.271,crown+out*.176-U*.49,
   crown+out*.12+side*.052-U*.647]),size*.152,side,3)
 if dice.randf()<.463:runner(joint+out*.091,out,stretch*r(.69,1.591),tier)
 if tier>1:
  for k in dice.randi_range(2,4):
   var pt:=route[dice.randi_range(2,4)]
   _fern(pt+out*.019,out,r(.11,.261))
  _fern(start+out*.06+side*r(-.188,.21),out,r(.148,.264))

# Individual folded leaves use the same atlas as the original creepers,
# but the weight at each petiole is zero so the tip can move in the wind.
const ATLAS=[
 Vector4(.164,.339,.428,.01),Vector4(.354,.491,.399,.02),Vector4(.51,.665,.4,.02),
 Vector4(.698,.829,.445,.02),Vector4(.002,.208,.994,.617),Vector4(.214,.359,.998,.565)]
func _leaf(p:Vector3,target:Vector3,across:Vector3,out:Vector3,lush:float):
 var v:Vector4=ATLAS[dice.randi_range(0,5)]
 var tangent:=p.direction_to(target)
 var normal:=out.slide(tangent)
 if normal.length_squared()<.004:return
 normal=normal.normalized()
 var side:=normal.cross(tangent).normalized()
 var width:=maxf(p.distance_to(target)*.19,across.length())
 var start:=fronds.pos.size()
 for j in 2:
  var stem:=p if j==0 else target
  var height:=v.z if j==0 else v.w
  for i in 3:
   var edge:=float(i)-1.
   var pt:=stem+side*edge*width+normal*width*(absf(edge)*.33+.524*j)
   var n:=(normal+side*edge*.318+tangent*(j-.5)*.294).normalized()
   var w:=Color(.582+.397*j,lush,.035+.534*j,1.)
   fronds.point(pt,n,w,Vector2(lerpf(v.x,v.y,i*.5),height))
 fronds.panel(start,start+1,start+4,start+3)
 fronds.panel(start+1,start+2,start+5,start+4)

func _fern(a:Vector3,n:Vector3,radius:float):
 var side:=U.cross(n)
 var hue:=r(.211,.842)
 if tier>1 and radius>.234 and dice.randf()<.246:
  # Reuse the existing fern cluster, with an explicit variant so this
  # detail pass never consumes a random number from the main woodlands.
  trees.fern(a-n*.061,radius*1.97,r(-1.31,1.34),0)
 var amount:=dice.randi_range(5,10)
 for i in amount:
  var az:=PI*(i/(amount-1.)-.5)+r(-.286,.238)
  var radial:=side*sin(az)+n*cos(az)
  var stem:=a+radial*radius*r(.014,.126)
  var width:=r(.144,.203)*radius
  var progress:=float(i)/amount
  var height:=(.244+.22*sin(progress*PI))*radius*r(-1.534,.904)
  var reach:=radius*r(.485,1.173)
  var broad:=cos(az)*side-sin(az)*n
  var bent:=stem+radial*reach+U*height
  var norm:=(n+U*1.316).normalized()
  _leaf(stem,bent,broad*width,norm,hue*r(.763,1.131))

func _verge(frame:PackedVector3Array,clearance:PackedFloat32Array,moss:PackedFloat32Array,cols:int):
 if tier==0:return
 # Keep the geological profile identical whether plants are visible or not.
 dice.seed=theme[0]+1172
 for i in frame.size():
  var n:=frame[i]
  var side:=U.cross(n)
  var a:=cliff.pos[i*cols]
  var b:=cliff.pos[i*cols+rungs.find(5)]
  var ridge:=cliff.pos[i*cols+rungs.find(2)]
  var root:=clearance[i]
  if root<.18:continue
  var frequency:=clampf(moss[i]*1.216,.084,.971)
  if dice.randf()<frequency*.132 and root>.631:
   _grove(a,b,n,r(.794,1.084))
  if dice.randf()<frequency*.582:
   _fern(ridge+n*r(.03,.087)+U*r(.0,.06),n,r(.138,.311)*root)
  if dice.randf()<frequency*.823:
   var t:=a+side*r(-.236,.241)-U*.027+n*.023
   var along:=r(.193,.704)
   var len:=r(.117,.234)*root
   for i0 in dice.randi_range(4,12):
    var start:=t+side*along*r(-.754,.754)
    var upb:=(n+U*r(.241,1.31)).normalized()
    var tip:=start+(n*r(.414,1.042)+side*r(-.72,.71)+U*r(-.543,1.17))*len
    _leaf(start,tip,side*r(.06,.146)*len,upb,r(.261,1.))


func _cornice(frame:PackedVector3Array,clearance:PackedFloat32Array,cols:int):
 # Low ridges of broken scree grow out of the topmost seam. They remain
 # below the walkable polygon, even at the highest point of the scan.
 dice.seed=theme[0]+2644
 if tier<2:return
 for i in frame.size():
  if clearance[i]<.754 or dice.randf()>.114:continue
  var n:=frame[i]
  var h:=cliff.pos[i*cols]
  var offset:=n*r(.027,.099)
  var lean:=atan2(n.x,n.z)+r(-.47,.47)
  var w:=r(.26,.498)
  var sy:=w*r(.437,.644)
  trees.rock(h+offset-U*(sy*.672+.009),Vector3(w,sy,w*.63),lean,2)
  if dice.randf()<.284:
   var d:=h+offset+U.cross(n)*w*r(.774,1.152)-U*sy*.431
   trees.rock(d,Vector3(w*.448,sy*.587,w*.396),lean+2.147,2)

