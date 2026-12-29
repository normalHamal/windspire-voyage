## Grip-space accessories for the 91-joint Cen Du rig.
## Add next to the GLB scene, call setup() once, then update_gear() after motion and IK.
extends Node3D

const CATALOGUE := ["Club", "Spear", "Shield", "Mirror", "Bow", "Arrow", "Flask", "Food"]
const GUARD := ["Guard_Raise", "Guard", "Parry", "Block_Light", "Block_Medium", "Block_Heavy"]
const HIDDEN := ["Roll", "Rise", "Fall", "Death"]
const USE := ["Drink", "Eat", "Cast_Wind", "Cast_Sun"]
const LEFT := Transform3D(
 Basis(Vector3(.760696,.649069,.007197),Vector3(-.386521,.444032,.808355),Vector3(.521482,-.617694,.588652)),
 Vector3(.552144,1.078635,.294788))
const RIGHT := Transform3D(
 Basis(Vector3(-.569987,-.684401,.454654),Vector3(.264245,.371256,.890137),Vector3(-.778003,.627507,-.030762)),
 Vector3(-.552144,1.078635,.294788))
const REST := Vector3(-.043,.058,0.)
const ARC_REST := Vector2(.665,.178)
const ARC_DRAW := Vector2(.5918,.2772)

static var _mesh_cache: Dictionary = {}
var rig: Skeleton3D
var blade: Node3D
var sheath: Node3D
var slots: Dictionary = {}
var strings: Array[MeshInstance3D] = []
var flex: Dictionary = {}
var left_index: int
var right_index: int
var left_anchor: Transform3D
var right_anchor: Transform3D
var bow_origin := Transform3D.IDENTITY
var arrow_nock := Vector3.ZERO
var arrow_point := Vector3.ZERO
var _used: Dictionary = {}
var _epoch := 0
var _joints: Dictionary = {}
var _grasp: Dictionary = {}
var _finger_rest: Dictionary = {}

# glTF encodes pigment in linear space. The compatibility renderer expects sRGB
# vertex colours. Keep one converted mesh per accessory across split screens.
static func _for_renderer(src: ArrayMesh) -> ArrayMesh:
 if RenderingServer.get_current_rendering_method() != "gl_compatibility":
  return src
 if _mesh_cache.has(src):
  return _mesh_cache[src]
 var result := ArrayMesh.new()
 result.resource_name = src.resource_name
 for j in src.get_blend_shape_count():
  result.add_blend_shape(src.get_blend_shape_name(j))
 result.blend_shape_mode = src.blend_shape_mode
 for i in src.get_surface_count():
  var arrays := src.surface_get_arrays(i)
  if arrays[Mesh.ARRAY_COLOR] != null:
   var dye: PackedColorArray = arrays[Mesh.ARRAY_COLOR]
   for j in dye.size():
    dye[j] = dye[j].linear_to_srgb()
   arrays[Mesh.ARRAY_COLOR] = dye
  var shapes := src.surface_get_blend_shape_arrays(i)
  result.add_surface_from_arrays(src.surface_get_primitive_type(i), arrays, shapes)
  result.surface_set_material(i, src.surface_get_material(i))
 _mesh_cache[src] = result
 return result

func setup(sk: Skeleton3D) -> void:
 rig = sk
 for key in ["lowerarm_l","upperarm_l","pelvis","spine_03","thigh_l","calf_l","foot_l"]:
  _joints[key] = sk.find_bone(key)
 _read_glove()
 left_index = sk.find_bone("hand_l")
 right_index = sk.find_bone("hand_r")
 assert(left_index >= 0 and right_index >= 0)
 left_anchor = sk.get_bone_global_rest(left_index).affine_inverse() * LEFT
 right_anchor = sk.get_bone_global_rest(right_index).affine_inverse() * RIGHT
 for obj in sk.get_parent().find_children("*", "MeshInstance3D", true, false):
  var label := (String(obj.name) + " " + String(obj.mesh.resource_name)).to_lower()
  if "sleet" in label:
   if "scabbard" in label:
    sheath = obj
   elif "blade" in label:
    blade = obj
 var folder: String = get_script().resource_path.get_base_dir()
 for tag in CATALOGUE:
  var path := folder.path_join(tag + ".glb")
  if not ResourceLoader.exists(path):
   push_warning("Missing accessory " + path)
   continue
  var item: Node3D = load(path).instantiate()
  add_child(item)
  item.visible = false
  slots[tag] = item
  for obj in item.find_children("*", "MeshInstance3D", true, false):
   if obj.mesh is ArrayMesh:
    obj.mesh = _for_renderer(obj.mesh)
   if obj.get_blend_shape_count() > 0:
    flex[tag] = obj
 var silk := StandardMaterial3D.new()
 silk.albedo_color = Color("d8bb87")
 silk.roughness = .58
 var cylinder := CylinderMesh.new()
 cylinder.top_radius = .00134
 cylinder.bottom_radius = .00134
 cylinder.height = 1.
 cylinder.radial_segments = 6
 cylinder.rings = 0
 cylinder.material = silk
 for j in 2:
  var strand := MeshInstance3D.new()
  strand.name = "UpperString" if j == 0 else "LowerString"
  strand.mesh = cylinder
  strand.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(strand)
  strand.visible = false
  strings.append(strand)

# Reuse the authored local phalanx rotations on clips with a normally relaxed
# left hand. The AnimationPlayer continues to own elbow, wrist and all IK.
func _read_glove() -> void:
 var actor: Node = rig
 while actor.get_parent() != null and actor.get_parent() != get_parent():
  actor = actor.get_parent()
 var players := actor.find_children("*", "AnimationPlayer", true, false)
 if players.is_empty():
  return
 var source: AnimationPlayer = players[0]
 if not source.has_animation("Guard"):
  return
 var guard := source.get_animation("Guard")
 for i in guard.get_track_count():
  if guard.track_get_type(i) != Animation.TYPE_ROTATION_3D:
   continue
  var bone := String(guard.track_get_path(i).get_concatenated_subnames())
  if bone.ends_with("_l") and bone.get_slice("_",0) in ["thumb","index","middle","ring","pinky"]:
   var idx := rig.find_bone(bone)
   if idx >= 0:
    _grasp[idx] = guard.rotation_track_interpolate(i,0.)

func _close_hand(wanted: bool) -> void:
 if wanted:
  for idx in _grasp:
   var present := rig.get_bone_pose_rotation(idx)
   if not present.is_equal_approx(_grasp[idx]):
    _finger_rest[idx] = present
    rig.set_bone_pose_rotation(idx,_grasp[idx])
 elif not _finger_rest.is_empty():
  for idx in _finger_rest:
   if rig.get_bone_pose_rotation(idx).is_equal_approx(_grasp[idx]):
    rig.set_bone_pose_rotation(idx,_finger_rest[idx])
  _finger_rest.clear()

func _joint(frame: Transform3D, label: String) -> Vector3:
 return frame*rig.get_bone_global_pose(_joints[label]).origin

func _carry(frame: Transform3D, hand: Transform3D, sweep: float) -> Basis:
 # Set the shield normal between the outside and the forearm. A small
 # capsule clearance pass keeps the rim out of the shin and the elbow.
 var c := hand.origin
 var elbow := _joint(frame,"lowerarm_l")
 var arm := c.direction_to(elbow)*-1.
 var shoulder := _joint(frame,"upperarm_l")
 var hip := _joint(frame,"thigh_l")
 var knee := _joint(frame,"calf_l")
 var sternum := _joint(frame,"spine_03")
 var pelvis := _joint(frame,"pelvis")
 var foot := _joint(frame,"foot_l")
 var normal := (.71*arm+Vector3(.96,.0,.127)).normalized()
 normal.y *= .27
 normal = normal.lerp(Vector3(1.,.0,-.29).normalized(),sweep*.83).normalized()
 var centers := [Geometry3D.get_closest_point_to_segment(c,pelvis,sternum), shoulder,
  Geometry3D.get_closest_point_to_segment(c,shoulder,elbow),
  Geometry3D.get_closest_point_to_segment(c,hip,knee),knee,
  Geometry3D.get_closest_point_to_segment(c,knee,foot),elbow,elbow.lerp(c,.51)]
 const RADII := [.213,.129,.112,.145,.131,.119,.111,.091]
 for _i in 3:
  for i in centers.size():
   var v: Vector3 = centers[i]-c
   var d := v.length()
   var influence := 1.-smoothstep(.29,.366+RADII[i],d)
   if influence <= .0:
    continue
   var desired: float = .104-.092*minf(1.,d*d/.125)-RADII[i]
   var amount := (v.dot(normal)-desired)*influence
   if amount > 0.:
    normal = (normal-v*minf(1.29,amount/maxf(.018,d*d))).normalized()
 var edge := hand.basis.y.cross(normal)
 if edge.length_squared() < .0001:
  edge = Vector3.UP.cross(normal)
 edge = edge.normalized()
 return Basis(edge,normal.cross(edge),normal)

func _show(tag: String, xform: Transform3D) -> void:
 if not slots.has(tag):
  return
 var item: Node3D = slots[tag]
 item.transform = xform
 if not item.visible:
  item.visible = true
 _used[tag] = _epoch

func _stow() -> void:
 for tag in _used:
  if _used[tag] != _epoch and slots[tag].visible:
   slots[tag].visible = false
 if _used.get("Bow",-1) != _epoch:
  for strand in strings:
   if strand.visible:
    strand.visible = false

func _deform(tag: String, weight: float) -> void:
 if flex.has(tag):
  flex[tag].set_blend_shape_value(0, clampf(weight,0.,1.))

func _string(strand: MeshInstance3D, a: Vector3, b: Vector3) -> void:
 var span := b-a
 var r := Basis(Quaternion(Vector3.UP,span.normalized()))
 strand.transform = Transform3D(r.scaled_local(Vector3(1.,span.length(),1.)), (a+b)*.5)
 strand.visible = true

func _draw(nock: Vector3) -> float:
 # Solve the bow's two moving string lengths. An offset nock contributes
 # to both legs. Linear character interpolation does not stretch the string.
 var low := .0
 var high := 1.
 for i in 9:
  var f := (low+high)*.5
  var tip := ARC_REST.lerp(ARC_DRAW,f)
  var upper := Vector3(0.,tip.x,-tip.y)
  var lower := Vector3(0.,-tip.x,-tip.y)
  if nock.distance_to(upper) + nock.distance_to(lower) > 1.33:
   low = f
  else:
   high = f
 return (low+high)*.5

func _bow(clip: String, tick: float, left: Transform3D, right: Transform3D) -> void:
 var engage := 0.
 var pull := 0.
 var release := false
 match clip:
  "Bow_Draw":
   engage = smoothstep(.1,6.9,tick)
   pull = smoothstep(5.,7.,tick)
  "Bow_Aim":
   engage = 1.
   pull = 1.
  "Bow_Loose":
   engage = 1.-smoothstep(5.8,14.,tick)
   pull = 1.-smoothstep(2.,4.05,tick)
   release = tick > 2.
 var bow := left
 var passive := Basis(Vector3.RIGHT,.794)
 bow.basis = passive.slerp(left.basis.orthonormalized(),engage)
 bow_origin = bow
 _show("Bow",bow)
 var nock := Vector3(0.,.037,-.178)
 if pull > .0:
  var seat := bow.affine_inverse() * right.origin
  if release:
   seat = Vector3(-.043,.058,-.580)
  nock = nock.lerp(seat,pull)
 var weight := _draw(nock) if pull > .0 else .0
 _deform("Bow",weight)
 var tip := ARC_REST.lerp(ARC_DRAW,weight)
 arrow_nock = bow * nock
 _string(strings[0], bow*Vector3(0.,tip.x,-tip.y),arrow_nock)
 _string(strings[1], bow*Vector3(0.,-tip.x,-tip.y),arrow_nock)
 if pull <= .0 or release:
  return
 var axis := (bow*REST-arrow_nock).normalized()
 var edge := axis.cross(bow.basis.y).normalized()
 var aim := Basis(edge,axis,edge.cross(axis))
 arrow_point = arrow_nock + axis*.784
 _show("Arrow",Transform3D(aim,arrow_nock))

func _raise_tip(right: Transform3D, reach: float) -> Transform3D:
 # Shared run and crouch clips were keyed for the shorter sword.
 # Preserve the grip pivot, while keeping the longer spear clear of the floor.
 var shaft := right.basis.y.normalized()
 var min_y := clampf((.059-right.origin.y)/reach,-.999,.999)
 if shaft.y >= min_y:
  return right
 var flat := Vector3(shaft.x,0.,shaft.z).normalized()
 if flat.length_squared() < .5:
  flat = Vector3.BACK
 var better := flat*sqrt(1.-min_y*min_y) + Vector3.UP*min_y
 right.basis = Basis(Quaternion(shaft,better))*right.basis
 return right

func update_gear(fighter, clip: String, tick: float) -> void:
 if not is_instance_valid(rig):
  return
 var weapon: String = fighter.weapon
 var visible_now := clip not in HIDDEN
 var guard := clip in GUARD
 _close_hand(visible_now and clip not in USE and not guard and weapon in ["stick","spear","bow"] and not clip.begins_with("Bow_"))
 if blade:
  blade.visible = visible_now and weapon == "sword" and clip not in USE
 if sheath:
  sheath.visible = visible_now and weapon == "sword"
 _epoch += 1
 if not visible_now:
  _stow()
  return
 var frame := global_transform.affine_inverse()*rig.global_transform
 var right := frame*rig.get_bone_global_pose(right_index)*right_anchor
 var left := frame*rig.get_bone_global_pose(left_index)*left_anchor
 if clip in USE:
  if clip == "Eat":
   _show("Food",right)
   _deform("Food",smoothstep(10.9,13.,tick))
  elif clip == "Drink":
   _show("Flask",right)
  _stow()
  return
 match weapon:
  "stick":
   _show("Club",right)
  "spear":
   _show("Spear",_raise_tip(right,1.756))
  "bow":
   if not guard:
    _bow(clip,tick,left,right)
 if guard or weapon in ["stick","spear"]:
  var cover := 1. if guard else 0.
  if clip == "Guard_Raise":
   cover = smoothstep(3.,6.,tick)
  var sweep := .0
  if clip == "Club_01":
   sweep = smoothstep(6.8,9.,tick)*(1.-smoothstep(10.,12.,tick))
  var rest := _carry(frame,left,sweep) if cover < .999 else left.basis
  left.basis = rest.slerp(left.basis.orthonormalized(),cover)
  _show("Mirror" if fighter.has("mirror") else "Shield",left)
 _stow()

