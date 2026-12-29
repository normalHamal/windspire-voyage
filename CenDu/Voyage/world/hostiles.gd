## The existing enemy puppet owns all IK, state transitions and hit clocks.
## Only replace its rigid mesh sections, retaining the far-pose cache and effects.
extends RefCounted

const Surface = preload("res://world/performer.gd")
const Contact = preload("res://shaders/contact.gdshader")
const NECK := Vector3(0.,1.581,.007)
const PORTRAIT_RANGE := 5.9
const FACES := ["scout", "archer"]
const TYPES := ["guard", "elite", "boss", "scout", "archer"]
static var _patterns: Dictionary = {}

var subject: Node3D
var pieces: Array[MeshInstance3D] = []
var pulse := ShaderMaterial.new()
var glowing := false

static func _pattern(key: String) -> Dictionary:
 if _patterns.has(key):
  return _patterns[key]
 var path := "res://hostiles/" + key + ".glb"
 if not ResourceLoader.exists(path):
  return {}
 var asset: PackedScene = load(path)
 if not asset:
  return {}
 var rig: Node3D = asset.instantiate()
 var cache := {}
 Surface.prepare(rig)
 for obj in rig.find_children("*","MeshInstance3D",true,false):
  if obj.mesh:
   var slot: String = str(obj.get_meta("section",String(obj.name)))
   cache[slot] = [obj.mesh, obj.transform]
 rig.free()
 _patterns[key] = cache
 return cache

func _metal(old: MeshInstance3D, entry: Array) -> void:
 old.material_override = null
 old.mesh = entry[0]
 old.extra_cull_margin = .14
 old.lod_bias = .9
 pieces.append(old)

func _item(tag: String) -> MeshInstance3D:
 var item: Node3D = subject.arrow if tag == "arrow" else subject.attachments.get(tag)
 if item:
  for node in item.get_children():
   if node is MeshInstance3D and String(node.name) == "body":
    return node
 return null

func _portrait(key: String, head: MeshInstance3D) -> void:
 # The original two light troops were modelled around a foot origin. Centre
 # their head rotations at the neck, then place each portrait in that frame.
 if head not in pieces:
  head.mesh = null
  head.material_override = null
 if subject.parts.has("gaze"):
  subject.parts.gaze.hide()
 for tier in ["head","mid"]:
  var data := _pattern(key+"-"+tier)
  var entry: Array = data.values()[0]
  var model := MeshInstance3D.new()
  model.name = "FaceNear" if tier=="head" else "FaceMid"
  model.mesh = entry[0]
  head.add_child(model)
  model.transform = Transform3D(Basis.IDENTITY,-NECK)*entry[1]
  if tier=="head":
   model.visibility_range_end = PORTRAIT_RANGE
  else:
   model.visibility_range_begin = PORTRAIT_RANGE
  pieces.append(model)

func setup(puppet) -> bool:
 var kind: String = puppet.actor.kind
 if kind not in TYPES:
  return false
 var costume := _pattern(kind)
 if costume.is_empty():
  return false
 if kind in FACES and (_pattern(kind+"-head").is_empty() or _pattern(kind+"-mid").is_empty()):
  return false
 subject = puppet
 pulse.shader = Contact
 # Verify the hand sockets and hinge labels before replacing any geometry.
 var targets := {}
 for tag: String in costume:
  var target: MeshInstance3D = _item(tag.trim_prefix("item_")) if tag.begins_with("item_") else puppet.parts.get(tag)
  if not is_instance_valid(target):
   push_warning("Missing guard fitting " + kind + "/" + tag)
   return false
  targets[tag] = target
 for tag in targets:
  _metal(targets[tag],costume[tag])
 var head: MeshInstance3D = puppet.parts.head
 head.position = NECK - Vector3(puppet.origin.body)
 puppet.origin.head = head.position
 if kind in FACES:
  _portrait(kind,head)
 elif kind=="boss":
  var gaze: MeshInstance3D = puppet.parts.gaze
  gaze.position = Vector3(0.,1.73,.15)-NECK
  puppet.origin.gaze = gaze.position
 return true

func advance(_dt: float, _t: float) -> void:
 var hit: float = subject.mat.get_shader_parameter("frost")
 var charge: float = subject.mat.get_shader_parameter("emission")
 var power := clampf(hit*1.08+charge*.56,.0,1.)
 var active := power>.004
 if active!=glowing:
  glowing = active
  for piece in pieces:
   piece.material_overlay = pulse if active else null
 if active:
  pulse.set_shader_parameter("power",power)

