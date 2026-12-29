## The restored machinery of Hanging Bell. Every motion is read from the same
## Clockwork instance as the original interactions. Distances in metres.
extends RefCounted
const Art = preload("res://world/brush.gd")
const Aperture = preload("res://bellworks/aperture.gd")
const HUB := 15.94
const AXIS := 2.085
const PITCH := .16
const TURN := 10.0 * PITCH
const RADIUS := TURN / PI
const INLET := AXIS - RADIUS
const OUTLET := AXIS + RADIUS
const CAP := 4.155
const EYE := 1.028
const LINKS := 95
const SUM := 2.0 * HUB - (LINKS - 11) * PITCH - CAP - EYE

static var meshes:Dictionary = {}
var aperture := Aperture.new()
var hoist:Node3D
var counter:MeshInstance3D
var pulleys:MultiMesh
var slings:MultiMesh
var last_level := INF
var economical := false

static func shape(key:String) -> Mesh:
 if not meshes.has(key):
  var asset:PackedScene = load("res://bellworks/" + key + ".glb")
  var base:Node = asset.instantiate()
  var part:MeshInstance3D = base as MeshInstance3D
  if not part: part = base.get_node(key + "_body") as MeshInstance3D
  meshes[key] = part.mesh
  base.free()
 return meshes[key]

func casting(parent:Node, key:String, pos:Vector3, reach:float, casts:=false) -> MeshInstance3D:
 var mat := aperture.material
 var ob := Art.mesh(parent,shape(key),mat,pos,casts and not economical)
 ob.name = "Foundry_" + key
 ob.visibility_range_end = reach
 ob.lod_bias = .539 if economical else .896
 return ob

func repeated(parent:Node, key:String, count:int, reach:float, bounds:AABB) -> MultiMesh:
 var group := MultiMesh.new()
 group.transform_format = MultiMesh.TRANSFORM_3D
 group.mesh = shape(key)
 group.instance_count = count
 var ob := MultiMeshInstance3D.new()
 ob.multimesh = group
 ob.material_override = aperture.material
 ob.name = "Foundry_" + key
 ob.custom_aabb = bounds
 ob.lod_bias = .496 if economical else .871
 ob.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 ob.visibility_range_end = reach
 parent.add_child(ob)
 return group

func build_lift(parent:Node3D, start:Vector3) -> MeshInstance3D:
 var body := casting(parent,"carriage",start,87.0,true)
 hoist = Art.group(parent,"Twin hoist",Vector3(start.x,0.0,start.z))
 casting(hoist,"headworks",Vector3.ZERO,93.0,true)
 counter = casting(hoist,"ballast",Vector3.ZERO,76.0)
 pulleys = repeated(hoist,"sheave",2,82.0,AABB(Vector3(-.66,HUB-.62,-2.72),Vector3(1.32,1.24,5.44)))
 slings = repeated(hoist,"smallink" if economical else "link",LINKS*2,58.0,
   AABB(Vector3(-.095,3.82,-2.69),Vector3(.19,12.81,5.38)))
 follow(start.y)
 return body

## Ninety-four pitches between the two end pins. Ten describe half a
## circle. At the tangent points both position and direction are continuous.
## The two chain flights share a single instanced draw even in four views.
func follow(height:float) -> void:
 if height == last_level: return
 last_level = height
 counter.position.y = SUM - height
 var lift := height + CAP
 var stroke := (height - 1.4) / RADIUS
 for k in 2:
  var side := -1.0 if k==0 else 1.0
  pulleys.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT,stroke*side),Vector3(0.0,HUB,AXIS*side)))
 # Place a full rigid link along the chord between adjacent contacts.
 # The two adjacent straight flights meet with no gap or stretching.
 var previous := Vector2.ZERO
 for j in LINKS+1:
  var d := lift + PITCH * (j-.5) - HUB
  var next := Vector2(HUB + d,INLET)
  if d >= TURN:
   next = Vector2(HUB + TURN - d,OUTLET)
  elif d > 0.0:
   var phase := d / RADIUS
   next = Vector2(HUB + RADIUS*sin(phase),AXIS - RADIUS*cos(phase))
  if j > 0:
   var i := j-1
   var mid := (previous+next)*.5
   var direction := previous.direction_to(next)
   for k in 2:
    var side := -1.0 if k==0 else 1.0
    var axis := Vector3(0.0,direction.x,side*direction.y)
    var normal := Vector3(0.0,-side*direction.y,direction.x)
    var rotation := Basis(Vector3.RIGHT,axis,normal) if i%2==0 else Basis(normal,axis,Vector3.LEFT)
    slings.set_instance_transform(k*LINKS+i,Transform3D(rotation,Vector3(0.0,mid.x,mid.y*side)))
  previous = next

func fixture(parent:Node3D, brush:Art, d:Dictionary, gears:Dictionary) -> void:
 var p:Vector3 = d.pos
 var q := Basis(Vector3.UP,d.angle)
 if d.k == "chain":
  var key := "westchain" if d.id == "rope" else "eastchain"
  # Approach each chain from the open channel. The western anchor sits
  # under the turret, so a short projecting sill carries its exposed face.
  # The exposed side follows the fifteen-degree facet of the tower skirt.
  if key == "westchain":
   p.z += 1.029
  var face := Basis(Vector3.UP,PI/12. if key=="westchain" else PI)
  var front := face.z
  casting(parent,key,p,38.0).basis = face
  brush.light(parent,p+Vector3.UP*1.344+front*.086,.427,Art.MINT,.91,0.0,true,true).visibility_range_end = 24.0
  return
 var pivot := p + Vector3.UP*1.025
 if d.k == "call":
  casting(parent,"press",p,33.0,true).basis = q
  brush.light(parent,pivot+Vector3.UP*.117,.337,Art.MINT).visibility_range_end = 24.0
  return
 var bases := {"counter":"unlock","diverter":"sluice","clutch":"brake"}
 casting(parent,bases[d.id],p,43.0,true).basis = q
 var key := "wheel" if d.id == "diverter" else "handle"
 var stem := casting(parent,key,pivot,43.0,true)
 var spark := brush.light(stem,Vector3.UP*.767,.385,Color("ffae32"),1.0,0.0,true,true)
 var glow := brush.light(parent,pivot,.333,Art.MINT)
 gears[d.id] = [stem,q,spark,glow]

func battery(parent:Node3D, brush:Art, d:Dictionary) -> Array:
 var p:Vector3 = d.pos
 var axis:Vector3 = d.dir
 var q := Basis(Vector3.UP.cross(axis),Vector3.UP,axis)
 var tile := casting(parent,"footplate",p,48.0)
 tile.basis = q
 var light := brush.light(parent,p+Vector3.UP*.143,1.056,Color(1.0,.23,.052,.917),.218,.84,false)
 var flash := brush.light(parent,d.start+axis*.426,.791,Color(1.0,.442,.05,.945))
 var rack := casting(parent,"rack",d.start,48.0,true)
 rack.basis = q
 var keeper := casting(rack,"keeper",Vector3.ZERO,48.0)
 return [tile,p.y,light,flash,keeper]

## Draw the catch up against the spring until the Clockwork discharge.
## Releasing takes four frames at 60 Hz, then the tile may rise on its own.
static func tension(delay:float) -> float:
 if delay >= 2.18:
  return .098 * smoothstep(0.0,.34,2.52-delay)
 return .098 * smoothstep(2.113,2.18,delay)
