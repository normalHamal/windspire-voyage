## Shared fittings of the hunters' hall. The portal shaft and moving cap
## share the exact rigid transform of the original arm. No duplicate clock.
extends RefCounted
const Art=preload("res://world/brush.gd")
static var _bodies:Dictionary={}
static var _patina:ShaderMaterial

static func body(key:String)->Mesh:
 if not _bodies.has(key):
  var root:Node=load("res://arcade/"+key+".glb").instantiate()
  var item:MeshInstance3D=root as MeshInstance3D
  if not item:item=root.get_node(key+"_body") as MeshInstance3D
  _bodies[key]=item.mesh
  root.free()
 return _bodies[key]

static func patina()->ShaderMaterial:
 if not _patina:
  _patina=Art.Wares.weathered(preload("res://arcade/foundry.gdshader"))
  for layer in ["granite","granite_relief"]:
   _patina.set_shader_parameter(layer,Art.Wares.surface().get_shader_parameter(layer))
 return _patina

static func place(parent:Node3D,key:String,position:Vector3,lod:=.943,shadows:=true,reach:=55.)->MeshInstance3D:
 var n:=Art.mesh(parent,body(key),patina(),position,shadows)
 n.name="Arcade_"+key
 n.lod_bias=lod
 n.visibility_range_end=reach
 return n

## The eastern keep and all authored or user-added devices use their existing
## construction. Only the two machines of this specific approach are changed.
static func gate_arm(device:Dictionary,custom:bool)->bool:
 return not custom and device.id in ["swing0","swing1"] and is_zero_approx(device.pos.x) and is_zero_approx(device.angle) and (is_equal_approx(device.pos.z,-15.35) or is_equal_approx(device.pos.z,-22.51))

static func frame(mount:Node3D):
 place(mount,"truss",Vector3.ZERO,.847,true,79.)

static func wheel(arm:Node3D):
 place(arm,"ratchet",Vector3.ZERO,.966,false,43.)

static func paired(artist:Art,parent:Node3D,key:String,poses:Array):
 var both:=artist.multimesh(parent,body(key),patina(),poses,false)
 both.name="Arcade_"+key
 both.lod_bias=.879
 both.visibility_range_end=42.

static func decorate(artist:Art,parent:Node3D,land):
 if land.custom:return
 var sides:=[]
 var springs:=[]
 for s in [-1.,1.]:
  var gallery:=Vector3(10.4715*s,3.,-37.82)
  sides.append(Transform3D(Basis(Vector3.UP,-s*PI*.5),gallery))
  var pier:=Vector3(float(s)*2.9045*1.843,3.12,-37.917)
  springs.append(Transform3D(Basis.IDENTITY,pier))
 paired(artist,parent,"tablets",sides)
 paired(artist,parent,"respond",springs)

static func cross_vault(parent:Node3D,centre:Vector3):
 place(parent,"ribs",centre,.834,false,52.)
 place(parent,"vigil",centre,.894,false,49.)
