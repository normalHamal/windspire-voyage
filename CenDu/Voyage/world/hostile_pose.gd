## Secondary motion for the five armoured enemy rigs. Character-local +Z is forward.
extends RefCounted

# As the torso folds the wrists follow their own shoulder arcs. A rearward
# world-space reach through the pole would swap the inside and outside of an elbow.
static func recoil(palm: Vector3, shoulder: Vector3, side: float, amount: float, guard_break: bool) -> Vector3:
 var right := side < .0
 var flare := 4.*amount*(1.-amount)
 var offset := Vector3(side*(.364 if right else .376),-.132 if right else -.226,.059 if right else .104)
 if guard_break:
  offset = Vector3(side*(.302 if right else .343),-.292 if right else -.217,.046 if right else .158)
 offset += Vector3(side*.072,.096,.042)*flare
 return palm.lerp(shoulder+offset,amount)

# Guide the palm around the cuirass. The pommel of the long sword and
# counterweight of the axe would cross the waist along a straight chord.
static func clear_hilt(kind: String, wind: float, slash: float, sweep: float, pierce: float, heavy: float) -> Vector3:
 var long_grip := kind=="boss" or kind=="elite"
 var arc := Vector3(-.335,.102,.211) if long_grip else Vector3(-.141,.054,.115)
 if kind=="boss":arc.x-=.053
 var offset := arc*sweep
 if not long_grip:return offset
 if pierce>.0:
  offset+=Vector3(-.154,.045,.086)*4.*wind*slash+Vector3(-.09,.0,.0)*wind
 else:
  var lift := 4.*(wind+slash)*(1.-wind-slash)
  offset+=Vector3(-.141,.031,.156)*lift
 if heavy>.0:
  var strong:=Vector3(-.173,.039,.135) if kind=="boss" else Vector3(-.101,.028,.074)
  offset+=strong*4.*wind*slash
 return offset

# Let each cuirass, helmet or quiver rest on the ground between the heels.
# Components are pelvis drop in metres, back pitch and neck pitch in radians.
const REST := {
 "guard": Vector3(.101,.047,.239), "elite": Vector3(.059,.045,.081),
 "boss": Vector3(.059,.044,.087), "scout": Vector3(.099,.055,-.052),
 "archer": Vector3(.066,.053,-.047),
}

# Extremal mesh points in the local coordinates of each rigid section.
const FOOTL := [
 Vector3(0.011827, -0.1016, -0.079523),
]
const FOOTR := [
 Vector3(-0.026268, -0.1016, -0.075709),
]
const GUARD_CLOAK := [
 Vector3(0.061825, -1.012246, -0.228391), Vector3(0.0, 0.035, -0.056),
 Vector3(0.135837, -0.919024, -0.268148), Vector3(0.286616, -0.975, -0.239568),
 Vector3(-0.011352, -0.969, -0.252833),
]
const GUARD_HEAD := [
 Vector3(-0.012751, 0.295662, -0.18259), Vector3(0.011416, 0.295693, -0.182589),
]
const ELITE_CLOAK := [
 Vector3(0.286616, -1.123, -0.239568), Vector3(0.0, 0.035, -0.056),
 Vector3(-0.179658, -1.130714, -0.226152), Vector3(0.135837, -1.067024, -0.268148),
 Vector3(0.061825, -1.160246, -0.228391), Vector3(-0.011352, -1.117, -0.252833),
 Vector3(0.037345, -1.164604, -0.217643), Vector3(-0.298883, -0.989, -0.235418),
 Vector3(-0.155762, -1.123149, -0.238813),
]
const ELITE_HEAD := [
 Vector3(-0.003, 0.299422, -0.17273),
]
const BOSS_CLOAK := [
 Vector3(0.352616, -1.26, -0.239568), Vector3(0.0, 0.035, -0.056),
 Vector3(-0.218158, -1.267714, -0.226152), Vector3(0.168837, -1.204024, -0.268148),
 Vector3(0.048345, -1.301604, -0.217643), Vector3(-0.011352, -1.254, -0.252833),
 Vector3(0.078325, -1.297246, -0.228391),
]
const BOSS_HEAD := [
 Vector3(0.245447, 0.301682, -0.171446), Vector3(-0.245447, 0.301682, -0.171446),
]
const SCOUT_RIBBON := [
 Vector3(-0.115293, -0.53327, -0.167085), Vector3(-0.07366, 0.012247, -0.025408),
 Vector3(0.017571, -0.174569, -0.062812), Vector3(-0.22849, -0.399216, -0.181433),
 Vector3(0.04794, 0.001048, 0.016452), Vector3(-0.038972, -0.46737, -0.144047),
 Vector3(-0.167939, -0.33927, -0.156756), Vector3(-0.04794, 0.000297, -0.025427),
 Vector3(0.029411, -0.137801, -0.046157), Vector3(-0.117346, -0.529811, -0.169822),
]
const ARCHER_CLOAK := [
 Vector3(-0.011352, -0.714, -0.252833), Vector3(0.0, 0.035, -0.056),
 Vector3(0.087837, -0.664024, -0.268148),
]

const HEAD := {"guard":GUARD_HEAD, "elite":ELITE_HEAD, "boss":BOSS_HEAD}
const DRAPE := {"guard":GUARD_CLOAK, "elite":ELITE_CLOAK, "boss":BOSS_CLOAK, "scout":SCOUT_RIBBON, "archer":ARCHER_CLOAK}

# The inner pleats can reach the uphill side while turning or blocking.
const HEM := {
 "guard":GUARD_CLOAK+[Vector3(-.179658,-.982714,-.226152),Vector3(.037345,-1.016604,-.217643),Vector3(-.203525,-.968985,-.210534)],
 "elite":ELITE_CLOAK+[Vector3(-.203525,-1.116985,-.210534)],
 "boss":BOSS_CLOAK+[Vector3(-.247525,-1.253985,-.210534)],
 "scout":SCOUT_RIBBON, "archer":ARCHER_CLOAK
}

static func _minimum(t: Transform3D, points: Array) -> float:
 var y := INF
 for point: Vector3 in points:
  y = minf(y,(t*point).y)
 return y

static func settle(rig, fall: float, road: Dictionary) -> void:
 var kind: String = rig.actor.kind
 var parts: Dictionary = rig.parts
 var root: Transform3D = rig.silhouette.transform
 var body: Transform3D = root*parts.body.transform
 if fall > .0:
  # The animation pivot is independent of the simulation's feet and hitbox.
  var right: Transform3D = root*parts.thighR.transform*parts.shinR.transform*parts.footR.transform
  var left: Transform3D = root*parts.thighL.transform*parts.shinL.transform*parts.footL.transform
  var low := minf(_minimum(right,FOOTR),_minimum(left,FOOTL))
  if not road.is_empty() and road.weight<1.:
   low = INF
  if HEAD.has(kind):
   low = minf(low,_minimum(body*parts.head.transform,HEAD[kind]))
  if kind == "boss":
   # The four long rays can rotate through the entire circle.
   var wheel: Transform3D = body*parts.halo.transform
   var axis := wheel.basis.transposed().y
   var rim := .492*Vector2(axis.x,axis.y).length()+maxf(.009*axis.z,-.0274*axis.z)
   low = minf(low,wheel.origin.y-rim)
  var lift := maxf(.0,.00095-low)
  rig.silhouette.position.y += lift
  body.origin.y += lift
 var garment: Node3D = parts.ribbon if kind=="scout" else parts.cloak
 var frame: Transform3D = body*garment.transform
 var up := frame.basis.transposed().y
 var fold := .0
 var gather := 1.
 for point: Vector3 in DRAPE[kind]:
  var constant := frame.origin.y+point.x*up.x-.0021
  var along := point.y*up.y+point.z*up.z
  if constant+along>=.0:
   continue
  var slope := point.y*up.z-point.z*up.y
  if fall>.0 and slope<-.015:
   # Solve the required hem angle at the shoulder strap.
   var limit := clampf(-constant/sqrt(along*along+slope*slope),-1.,1.)
   fold = minf(fold,atan2(slope,along)+acos(limit))
  elif point.y*up.y<-.01:
   # Gather the cloth along its length if the torso compresses upright.
   gather = minf(gather,(constant+point.z*up.z)/(-point.y*up.y))
 if not road.is_empty() and road.weight<1.:
  # During a fall the hem can touch the uphill side before the shoulders.
  var model: Transform3D = road.offset*frame
  var axis: Vector3 = road.axis
  for point: Vector3 in HEM[kind]:
   var vertex: Vector3 = model*point*road.scale
   var s: float = road.s+axis.dot(vertex)
   var level: float = (clampf(s,.0,road.length)-road.height)*road.grade+road.lip
   var margin: float = vertex.y+road.above-level-.003
   if margin>=.0:
    continue
   var tilt: float = road.grade if s>.0 and s<road.length else .0
   var shift: float = -point.y*(model.basis.y.y-tilt*axis.dot(model.basis.y))*road.scale
   if shift>.02:
    gather = minf(gather,1.+margin/shift)
 if fold<-.00001:
  garment.basis = garment.basis*Basis(Vector3.RIGHT,maxf(-.72,fold))
 if gather<.99999:
  garment.scale = Vector3(1.,maxf(gather,.67),1.)
 if fall>.0 and not road.is_empty():
  rig.silhouette.transform=road.offset*rig.silhouette.transform

# Project the low armour contacts onto the uphill axis. These are the
# gauntlets, rear of the helm, quiver edge and heels in unscaled metres.
const CONTACT := [
 Vector2(-.827,-1.044), Vector2(.47,-1.059), Vector2(-.218,-1.823),
 Vector2(-.493,-1.625), Vector2(-.26,-.017), Vector2(.215,-.214)
]

static func grade(rig, fall: float) -> Dictionary:
 var land = rig.floor_at
 var p: Vector2 = rig.actor.xy()
 if land.spans.is_empty() or (not land.floor_cells.is_empty() and land.floor_cells.has(land.cell(p))):
  return {}
 var scale: float = rig.base.scale.y
 for slab in land.spans:
  var gradient: float = (slab.b.y-slab.a.y)/slab.length
  if gradient<.001:
   continue
  var axis: Vector2 = slab.axis
  var delta := p-Vector2(slab.a.x,slab.a.z)
  var s := delta.dot(axis)
  var length: float = slab.length
  if s< -2.8*scale or s>length+2.2*scale or absf(delta.cross(axis))>slab.w*.5:
   continue
  var ground: float = land.height(p)
  var above: float = rig.actor.pos.y-ground
  if above<-.08 or above>.38:
   return {}
  if absf(ground-slab.a.y-gradient*clampf(s,.0,length))>.002:
   continue
  var rise: Vector3 = rig.basis.transposed()*Vector3(axis.x,.0,axis.y)
  var dir := Vector2(rise.x,rise.z)
  var lo := .0
  var hi := .0
  for point: Vector2 in CONTACT:
   var d := dir.dot(point)
   lo = minf(lo,d)
   hi = maxf(hi,d)
  if rig.actor.kind=="boss":
   var wheel := dir.dot(Vector2(-.208,-1.637))
   var fringe := dir.dot(Vector2(.327,-.285))
   lo = minf(minf(lo,wheel-.496),fringe)
   hi = maxf(maxf(hi,wheel+.496),fringe)
  lo *= scale
  hi *= scale
  var reach := 2.79 if rig.actor.action=="attack" else .83
  if s + maxf(hi,reach*scale)<=.0 or s + minf(lo,-.67*scale)>=length:
   continue
  # A foot on the landing and a shoulder on the ramp need a secant at
  # the lower end and a tangent through the seam at the upper end.
  var tangent := gradient
  var lift := .0
  if s + lo<.0:
   for j in 3:
    var along := s*sqrt(1.+tangent*tangent)
    var top := minf(hi,(length-s)*sqrt(1.+tangent*tangent))
    tangent = gradient*clampf((along+top)/maxf(.001,top-lo),.0,1.)
   var c := 1./sqrt(1.+tangent*tangent)
   var end := minf(hi*c,length-s)
   lift = maxf(-tangent*lo*c,gradient*s+(gradient-tangent)*end)-gradient*clampf(s,.0,length)
  elif s + hi>length:
   var edge := length-s
   tangent *= clampf((edge-lo)/(hi-lo),.0,1.)
   lift = maxf((gradient-tangent)*edge,-tangent*edge)
  # garden._crossing builds 0.191 m slabs centred 0.082 m below the grade.
  var lip := .0955*sqrt(1.+gradient*gradient)-.082
  var mix := smoothstep(.0,.576,fall)
  var normal := (Vector3.UP-rise*tangent).normalized()
  var tilt := Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,normal),mix)
  var on_road := smoothstep(-.095,.0,minf(s+hi,length-s-lo))
  var correction := Transform3D(Basis(tilt),Vector3.UP*((lift+lip*on_road)*mix/scale))
  return {"offset":correction,"s":s,"height":clampf(s,.0,length),"lip":lip,"grade":gradient,
   "axis":rise,"weight":mix,"length":length,"scale":scale,"above":above}
 return {}


# When a fall begins, keep the knees on the original IK chain while the
# visual root gradually assumes the slope. Four sole corners clear joins.
const SOLE := [
 Vector3(-.077,-.102,-.085), Vector3(.077,-.102,-.085),
 Vector3(-.077,-.102,.228), Vector3(.077,-.102,.228)
]

static func shoe(rig, road: Dictionary, ankle: Transform3D) -> Transform3D:
 var root: Transform3D = road.offset*rig.silhouette.transform
 var axis: Vector3 = road.axis
 var scale: float = road.scale
 var s: float = road.s
 var length: float = road.length
 var g: float = road.grade
 var mix: float = (1.-road.weight)*(1.-rig.air)
 var at := s+axis.dot(root*ankle.origin)*scale
 var tilt := g*smoothstep(-.13,.13,at)*(1.-smoothstep(length-.13,length+.13,at))
 var normal := (Vector3.UP-axis*tilt).normalized()
 var q := Quaternion.IDENTITY.slerp(Quaternion(Vector3.UP,normal),mix)
 ankle.basis = root.basis.transposed()*Basis(q)*root.basis*ankle.basis
 var rise:float = g*(clampf(at,.0,length)-road.height)
 var lip: float = road.lip*smoothstep(-.34,-.269,minf(at,length-at)/scale)
 ankle.origin.y += (rise+lip)*mix/scale
 var model := root*ankle
 var adjust := .0
 for v: Vector3 in SOLE:
  var point := (model*v)*scale
  var along := s+axis.dot(point)
  var ground: float = g*(clampf(along,.0,length)-road.height)+lip
  var slope := g if along>.0 and along<length else .0
  if at>length-.28*scale:
   # A sole straddling the crest also rests on its narrow central ridge.
   ground = g*(length-road.height)+tilt*(along-length)+lip
   slope = tilt
  var margin:float = ground-point.y-road.above
  if margin>.0:
   var velocity := root.basis.y.y-slope*axis.dot(root.basis.y)
   adjust=maxf(adjust,margin/maxf(.35,velocity))
 ankle.origin.y += adjust/scale
 return ankle


# Preserve the exact horizontal radius of the warning circle. A tilted
# circular mesh alone would shorten it uphill. Split a crossing into two
# or three planar strips only when the disk overlaps an end of the ramp.
static func disk(node: MeshInstance3D, road: Dictionary, radius: float, plane: Mesh) -> void:
 if road.is_empty():
  node.mesh=plane
  node.basis=Basis.IDENTITY.scaled(Vector3.ONE*radius)
  return
 var s: float = road.s
 var length: float = road.length
 var gradient: float = road.grade
 var x: Vector3 = road.axis
 var frame := Basis(x,Vector3.UP,x.cross(Vector3.UP))
 if absf(s)>=radius and absf(s-length)>=radius:
  if s>.0 and s<length:
   frame.x.y=gradient
  node.mesh=plane
 else:
  var stamp := Vector3(s/radius,length/radius,gradient)
  if not node.mesh is ArrayMesh or not stamp.is_equal_approx(node.get_meta("grade",Vector3.ZERO)):
   var shape := ArrayMesh.new()
   var cut := PackedFloat32Array([-1.])
   if absf(s)<radius:
    cut.append(-s/radius)
   if absf(s-length)<radius:
    cut.append((length-s)/radius)
   cut.append(1.)
   var vertices := PackedVector3Array()
   var uv := PackedVector2Array()
   var triangles := PackedInt32Array()
   for i in cut.size():
    var dx := cut[i]
    var height: float = (clampf(s+dx*radius,.0,length)-road.height)*gradient/radius
    vertices.append(Vector3(dx,height,-1.))
    vertices.append(Vector3(dx,height,1.))
    uv.append(Vector2(.5+.5*dx,.0))
    uv.append(Vector2(.5+.5*dx,1.))
    if i>.0:
     var j := 2*i
     triangles.append_array(PackedInt32Array([j-2,j-1,j,j,j-1,j+1]))
   var arrays: Array = []
   arrays.resize(Mesh.ARRAY_MAX)
   arrays[Mesh.ARRAY_VERTEX]=vertices
   arrays[Mesh.ARRAY_TEX_UV]=uv
   arrays[Mesh.ARRAY_INDEX]=triangles
   shape.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   node.set_meta("grade",stamp)
   node.mesh=shape
 node.basis=frame.scaled(Vector3.ONE*radius)

# Leading edges in the same item frame as the original grip. Swing and
# impact clocks are unchanged. Only a grounded edge redirects the arm.
const EDGE := {
 "guard": [Vector3(-.114,1.265,.005)],
 "elite": [Vector3(.0,1.793,.006)],
 "scout": [Vector3(-.123,1.076,.0),Vector3(-.203,1.05,.0),Vector3(-.014,1.045,.0),Vector3(-.255,1.011,.0)],
 "boss": [Vector3(.0,1.46,.0),Vector3(-.286,1.403,.0),Vector3(.286,1.403,.0),
    Vector3(-.187,1.396,.032),Vector3(.187,1.396,.032),Vector3(-.267,1.357,.032),Vector3(.267,1.357,.032),
    Vector3(-.359,1.354,.0),Vector3(.359,1.354,.0),Vector3(-.42,1.286,.0),Vector3(.42,1.286,.0)]
}
const LOWER := {
 "guard": Vector3(.0,-.564,.158), "elite": Vector3(.0,-.564,.158),
 "boss": Vector3(.0,-.452,.09), "archer": Vector3(.0,-.746,.199)
}

static func _margin(road: Dictionary, v: Vector3) -> float:
 var s: float = road.s+v.dot(road.axis)*road.scale
 var g: float = road.grade
 var lip: float = road.lip*smoothstep(-.112,.0,minf(s,road.length-s))
 var slab: float = g*(clampf(s,.0,road.length)-road.height)+lip
 return (slab-road.above+.006)/road.scale-v.y

static func guide(rig, road: Dictionary, left: Vector3, item: Basis) -> Vector3:
 var key: String = rig.actor.kind
 if not LOWER.has(key):
  return left
 var root: Transform3D = road.offset*rig.silhouette.transform
 var v: Vector3 = root*(left+item*LOWER[key])
 var margin := _margin(road,v)
 if margin>-.007:
  left.y+=minf(.28,margin+.009)
 return left

static func strike(rig, road: Dictionary, item: Transform3D) -> Transform3D:
 var root: Transform3D = road.offset*rig.silhouette.transform
 var body: Transform3D = rig.parts.body.transform
 var palm: Transform3D = root*item
 var shoulder: Vector3 = body*rig.origin.armR
 var pivot := root*shoulder
 var probes: Array = EDGE[rig.actor.kind]
 var line: Vector3 = palm*probes[0]-pivot
 var axis := line.cross(Vector3.UP).normalized()
 if axis.length_squared()<.99:
  return item
 var angle := .0
 var turn := Basis.IDENTITY
 for i in 4:
  var step := .0
  for v: Vector3 in probes:
   var ray := turn*(palm*v-pivot)
   var tip := pivot+ray
   var margin := _margin(road,tip)
   if margin<=.0:
    continue
   var s: float = road.s+tip.dot(road.axis)*road.scale
   var normal := Vector3.UP
   if s>.0 and s<road.length:
    normal -= road.axis*road.grade
   var rate := axis.cross(ray).dot(normal)
   if rate>.15:
    step=maxf(step,margin/rate)
  if step<.0001:
   break
  angle = minf(.76,angle+minf(.33,step))
  turn=Basis(axis,angle)
 if angle>.0:
  # Rotate the entire solved chain about the shoulder. The original palm,
  # elbow pole and pommel stay in the same frame even during a spinning cut.
  var local := root.basis.transposed()*turn*root.basis
  var upper: Node3D = rig.parts.armR
  upper.basis=body.basis.transposed()*local*body.basis*upper.basis
  item.basis=local*item.basis
  item.origin=shoulder+local*(item.origin-shoulder)
 return item

# Nock in the centre serving. The shaft clears the left gauntlet and the
# side of the riser. The right palm keeps this point until the actual loose.
const BOW_REST := Vector3(-.27,2.71,-.071)
const SHELF := Vector3(.032,.076,.0)
const REST_STRING := Vector3(.0,.03,.176)
const SEAT_END := .362
const PULL_END := .866

static func archery(rig, lead: float, left: Vector3, right: Vector3) -> Dictionary:
 var p = rig.actor
 var time: float = p.elapsed
 var phase := time/lead
 var pull := smoothstep(SEAT_END,PULL_END,phase)
 var sit := smoothstep(.0,SEAT_END,phase)
 var lift := smoothstep(.0,.72,phase)
 var relax := smoothstep(lead+.133,p.duration-.021,time)
 var follow := smoothstep(lead,lead+.102,time)
 var shoulder: Vector3 = rig.parts.body.transform*rig.origin.armL
 var neck: Transform3D = rig.parts.body.transform*rig.parts.head.transform
 var cheek := neck*Vector3(-.125,.107,.137)
 var brace := Vector3(-.029,1.177,.318)
 var carry := 4.*pull*(1.-pull)
 var nock := brace.lerp(cheek,pull)+Vector3(-.026,.019,.116)*carry
 # Mirror the gravity allowance of the projectile. Only pose data uses this
 # direction. Keep sharp turns inside the two arms' shared reach.
 var aim: Vector3 = p.aim-(p.eye()-Vector3.UP*.065)
 aim.y += 2.92*pow(aim.length()/17.5,2.)
 aim = rig.basis.transposed()*aim
 var horizontal := Vector2(aim.x,aim.z).length()
 var pitch: float = p.pitch if horizontal<.02 else atan2(aim.y,horizontal)
 var tilt := lerpf(-.206,clampf(pitch,-.38,.34),pull)
 var yaw := clampf(atan2(aim.x,aim.z),-.31,.31)*pull if horizontal>.02 else .0
 var sight := Basis(Vector3.UP,yaw)*Basis(Vector3.RIGHT,-tilt)
 var bow := sight*Basis.from_euler(Vector3(.0,PI,-.131))
 var wrist_l := Vector3(-1.422,0.,.14)
 var wrist_r := Vector3(-1.565,.0,-.145)
 var grip := nock-bow*SHELF
 var wrist := Basis.from_euler(wrist_l)*Vector3(.0,.065,-.022)
 var forward := -bow.z
 var d := grip+wrist-shoulder
 var reach: float = -rig.origin.elbowL.y-rig.origin.handL.y-.003
 var axis := d.dot(forward)
 var span := sqrt(maxf(.0,reach*reach-d.length_squared()+axis*axis))-axis
 var depth := lerpf(.232,.585,pull)
 grip += forward*minf(depth,maxf(.18,span))
 nock += Vector3(-.063,.022,-.073)*follow
 nock += Vector3(-.151,.012,.118)*4.*relax*(1.-relax)
 var hold := sit*(1.-relax)
 var elbow_r := Vector3(-1.,-.91,-1.).lerp(Vector3(-1.6,.051,-.76),lift*(1.-relax))
 elbow_r += Vector3(-.761,-.341,.698)*sit*(1.-pull)*(1.-relax)
 elbow_r += Vector3(-.6,-.07,.54)*carry
 var elbow_l := Vector3(1.,-.91,-1.).lerp(Vector3(1.41,-1.1,-.33),lift*(1.-relax))
 var set_bow := Basis.from_euler(BOW_REST).slerp(bow,hold)
 return {"bow":set_bow,"left":left.lerp(grip,hold),"right":right.lerp(nock,hold),
  "wrist_l":Vector3(-.657,.0,.14).lerp(wrist_l,hold),"wrist_r":Vector3(-1.11,.0,-.145).lerp(wrist_r,hold),
  "elbow_l":elbow_l,"elbow_r":elbow_r}

static func serving(time: float, lead: float, fingers: Vector3) -> Vector3:
 var since := maxf(.0,time-lead)
 var hold := smoothstep(SEAT_END-.084,SEAT_END,time/lead)*(1.-smoothstep(.0,.031,since))
 var spring := .023*sin((since-.031)*134.)*exp(-31.*(since-.031)) if since>.031 else .0
 return REST_STRING.lerp(fingers,hold)-Vector3.BACK*spring

