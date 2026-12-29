## Actual travel gear. Five fitted counterparts share one named skin, one
## finish and a single surface per selected outfit, including both shoes.
## The hero keeps ownership of every eye, hand and foot transform.
extends MeshInstance3D

const LIVERY = preload("res://outfit/Livery.glb")
const PARTS := { "jade":1, "cinder":2, "ward":4, "reed":8, "cleats":16 }
const ORDER := ["jade","cinder","ward","reed","cleats"]
const FIELDS := [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TANGENT,
 Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]
static var _panels: Dictionary = {}
static var _ensembles: Dictionary = {}
static var _pattern: Skin
static var _finish: StandardMaterial3D
var _rig: Skeleton3D
var _neck: int
var _head: int
var _left: int
var _head_axis: Vector3
var worn := 0
var _ready_to_wear := false

static func _unpack() -> void:
 if not _panels.is_empty():
  return
 var sample: Node3D = LIVERY.instantiate()
 var legacy := RenderingServer.get_current_rendering_method() == "gl_compatibility"
 for item: MeshInstance3D in sample.find_children("*","MeshInstance3D",true,false):
  var label := String(item.name)
  if not PARTS.has(label.trim_suffix("_low")):
   continue
  if not _pattern:
   _pattern = item.skin
   _finish = item.mesh.surface_get_material(0).duplicate()
   _finish.vertex_color_use_as_albedo = true
   _finish.cull_mode = BaseMaterial3D.CULL_DISABLED
   _finish.metallic_specular = .318
   _finish.normal_scale = .368
   _finish.metallic = .728
   _finish.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
   _finish.emission = Color.WHITE
   _finish.emission_energy_multiplier = .419
  var a := item.mesh.surface_get_arrays(0)
  if legacy:
   var colors: PackedColorArray = a[Mesh.ARRAY_COLOR]
   for j in colors.size():
    colors[j] = colors[j].linear_to_srgb()
   a[Mesh.ARRAY_COLOR] = colors
  _panels[label] = a
 sample.free()

static func _cut(bits: int) -> ArrayMesh:
 if _ensembles.has(bits):
  return _ensembles[bits]
 var batch := []
 for tag: String in ORDER:
  if (bits & int(PARTS[tag])) == 0:
   continue
  var a: Array = _panels[tag + ("_low" if (bits & 32) else "")]
  if batch.is_empty():
   batch.resize(Mesh.ARRAY_MAX)
   for k in FIELDS:
    batch[k] = a[k].duplicate()
   batch[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX].duplicate()
   continue
  var start: int = batch[Mesh.ARRAY_VERTEX].size()
  for k in FIELDS:
   batch[k].append_array(a[k])
  var idx: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
  for j in idx.size():
   idx[j] += start
  batch[Mesh.ARRAY_INDEX].append_array(idx)
 var dress := ArrayMesh.new()
 dress.resource_name = "Travelling ornaments " + str(bits)
 dress.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,batch)
 dress.surface_set_material(0,_finish)
 _ensembles[bits] = dress
 return dress

func setup(sk: Skeleton3D) -> void:
 visible = false
 cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 visibility_range_end = 14.
 visibility_range_end_margin = 1.
 extra_cull_margin = 2.31
 skeleton = get_path_to(sk)
 _rig = sk
 _neck = sk.find_bone("neck_01")
 _head = sk.find_bone("head")
 _left = sk.find_bone("upperarm_l")
 _head_axis = sk.get_bone_global_rest(_head).basis.inverse()*Vector3(-.551,.182,-.816)
 _ready_to_wear = true

func update_gear(fighter, near: bool = true) -> void:
 if not _ready_to_wear:
  return
 var bits := 0
 var equipped: Dictionary = fighter.slots
 var charm: String = equipped.get("护符","")
 var boot: String = equipped.get("足具","")
 bits = (int(PARTS.get(charm,0)) & 3) | (int(PARTS.get(boot,0)) & 24)
 if equipped.get("腕具","") == "ward":
  bits |= 4
 if bits and not near:
  bits |= 32
 if bits == worn:
  return
 worn = bits
 if bits == 0:
  hide()
  mesh = null
  return
 _unpack()
 skin = _pattern
 mesh = _cut(bits)
 show()


# Targeted pose corrections. Rotation deltas act at anatomical joints only.
# Courier restores 'saved' before the next sample, including hit stop.
func _turn(id: int, turn: Quaternion, saved: Dictionary) -> void:
 var parent := _rig.get_bone_parent(id)
 var frame := _rig.get_bone_global_pose(parent).basis.get_rotation_quaternion()
 var current := _rig.get_bone_pose_rotation(id)
 if not saved.has(id):
  saved[id] = current
 _rig.set_bone_pose_rotation(id,(frame.inverse()*turn*frame*current).normalized())

# Clear the lower bow limb over a raised knee. Rotate at the shoulder,
# before the kit computes the grip and both string segments. Shoulder
# height bridges the crouch/stand cross-fade, including reverse walking.
func _carry_bow(shot: String, tick: float, saved: Dictionary) -> void:
 var tilt := .0
 var axis := Vector3.BACK
 match shot:
  "Crouch_Walk","Crouch_Idle","Crouch_Down","Crouch_Up","Idle","Walk","Run":
   var low := 1. - smoothstep(1.19,1.37,_rig.get_bone_global_pose(_left).origin.y)
   tilt = low*(.225 if shot=="Crouch_Walk" else .272)
   axis = Vector3(0.,.707,.707)
  "Landing":
   tilt = .199*smoothstep(.23,2.91,tick)*(1. - smoothstep(4.18,8.5,tick))
   axis = Vector3(0.,.737,.676)
  "Hit_Heavy":
   # During recoil the hand crosses the body. Keep it inside the knee
   # until the arm comes up, then let it swing clear of the thigh
   # before the arm settles back into the standing carry.
   tilt = -.138*smoothstep(31.6,37.,tick)*(1. - smoothstep(41.1,44.7,tick))
   tilt += .209*smoothstep(41.8,45.3,tick)*(1. - smoothstep(45.8,50.4,tick))
   axis = Vector3(0.,.206,.978)
 if absf(tilt)>.0001:
  _turn(_left,Quaternion(axis.normalized(),tilt),saved)

func apply_clearance(fighter, shot: String, tick: float, saved: Dictionary) -> void:
 if not _ready_to_wear:
  return
 if fighter.weapon=="bow":
  _carry_bow(shot,tick,saved)
 match shot:
  "Bow_Draw","Bow_Aim","Bow_Loose":
   if fighter.weapon!="bow":
    return
   var anchor := 1.
   if shot=="Bow_Draw":
    anchor = smoothstep(15.,30.5,tick)
   elif shot=="Bow_Loose":
    anchor = 1. - smoothstep(2.24,10.82,tick)
   if anchor<=.0001:
    return
   # Lean away from the nock at the base of the neck. The counter-turn
   # keeps the original head and eye direction at the top of the arc.
   var axis := _rig.get_bone_global_pose(_head).basis * _head_axis
   var covered: bool = fighter.slots.get("护符","")=="jade"
   # During the hold the draw hand rises and falls a few millimetres
   # with the breath. Stay close to the cheek through that whole cycle.
   var breathing := sin(TAU*tick/60.) if shot=="Bow_Aim" else .0
   var tilt := .435-.031*breathing if covered else .367-.024*breathing
   var turn := Quaternion(axis.normalized(),tilt*anchor)
   _turn(_neck,turn,saved)
   _turn(_head,turn.inverse(),saved)
  "Cast_Wind":
   var open := smoothstep(3.81,6.23,tick)*(1. - smoothstep(7.73,10.74,tick))
   if open>.0001:
    _turn(_left,Quaternion(Vector3(.941,.188,.12).normalized(),.26*open),saved)
  "Hit_Heavy":
   if fighter.weapon not in ["stick","spear"] or fighter.slots.get("护盾","") not in ["buckler","mirror"]:
    return
   var swing := smoothstep(12.3,18.12,tick)*(1. - smoothstep(19.7,31.1,tick))
   if swing>.0001:
    _turn(_left,Quaternion(Vector3(.532,.822,.167).normalized(),.568*swing),saved)

