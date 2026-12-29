## The native Skeleton3D is authoritative for poses, blends, grips and collisions.
## On Apple OpenGL the cost of a separate skinning pass for every surface can
## dominate a shared screen. Stream the same final affine transforms directly
## to the vertex stage on reduced levels. Unsupported assets remain native.
extends RefCounted
const PAINT=preload("res://shaders/joint_stream.gdshader")
const LIMIT:=96
static var cache:Dictionary={}
var rig:Skeleton3D
var table:Skin
var inverse:Array[Transform3D]=[]
var slots:=PackedInt32Array()
var rows:=PackedVector4Array()
var sources:Dictionary={}
var bindings:Dictionary={}
var power=.0
var active:=false

static func allowed()->bool:
 var args=OS.get_cmdline_user_args()
 if "--voyage-native-skin" in args:return false
 if RenderingServer.get_current_rendering_method()!="gl_compatibility":return false
 return OS.get_name()=="macOS" or "--voyage-joints" in args

static func _component(slot:int)->Vector4:
 var mask=Vector4.ZERO
 if slot>=0 and slot<4:mask[slot]=1.
 else:mask=Vector4(.299,.587,.114,0.)
 return mask

func _dye(src:StandardMaterial3D)->ShaderMaterial:
 if bindings.has(src):return bindings[src]
 var m:=ShaderMaterial.new()
 m.shader=PAINT
 var glint=src.resource_name.begins_with("Iris")
 m.set_shader_parameter("diffuse",src.albedo_texture)
 m.set_shader_parameter("normal_tex",src.normal_texture)
 m.set_shader_parameter("has_normal",src.normal_enabled and src.normal_texture!=null)
 m.set_shader_parameter("rough_tex",src.roughness_texture)
 m.set_shader_parameter("metal_tex",src.metallic_texture)
 m.set_shader_parameter("rough_channel",_component(src.roughness_texture_channel))
 m.set_shader_parameter("metal_channel",_component(src.metallic_texture_channel))
 m.set_shader_parameter("paint",src.albedo_color)
 m.set_shader_parameter("rough",.226 if glint else src.roughness)
 m.set_shader_parameter("metal",src.metallic)
 m.set_shader_parameter("spec",.22 if glint else src.metallic_specular)
 m.set_shader_parameter("relief",src.normal_scale)
 m.set_shader_parameter("colored",src.vertex_color_use_as_albedo and not glint)
 m.set_shader_parameter("lens",glint)
 if src.resource_name.begins_with("Hair cards"):m.set_shader_parameter("scissor",src.alpha_scissor_threshold)
 bindings[src]=m
 return m

static func _repack(src:ArrayMesh)->ArrayMesh:
 if cache.has(src):return cache[src]
 if src.get_blend_shape_count()>0 or src.get_surface_count()==0:return null
 var packed:=ArrayMesh.new()
 packed.resource_name=src.resource_name
 for i in src.get_surface_count():
  var m:=src.surface_get_material(i) as StandardMaterial3D
  if not m or m.emission_enabled or m.next_pass!=null:return null
  if m.transparency!=BaseMaterial3D.TRANSPARENCY_DISABLED and not m.resource_name.begins_with("Hair cards"):return null
  var data:=src.surface_get_arrays(i)
  if data[Mesh.ARRAY_CUSTOM0]!=null or data[Mesh.ARRAY_CUSTOM1]!=null:return null
  if data[Mesh.ARRAY_BONES]==null or data[Mesh.ARRAY_WEIGHTS]==null:return null
  if data[Mesh.ARRAY_WEIGHTS].size()!=data[Mesh.ARRAY_VERTEX].size()*4:return null
  if data[Mesh.ARRAY_BONES].size()!=data[Mesh.ARRAY_WEIGHTS].size():return null
  data[Mesh.ARRAY_CUSTOM0]=PackedFloat32Array(Array(data[Mesh.ARRAY_BONES]))
  data[Mesh.ARRAY_CUSTOM1]=data[Mesh.ARRAY_WEIGHTS]
  data[Mesh.ARRAY_WEIGHTS]=null
  data[Mesh.ARRAY_BONES]=null
  var flags=(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)|(Mesh.ARRAY_CUSTOM_RGBA_FLOAT<<Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT)
  packed.add_surface_from_arrays(src.surface_get_primitive_type(i),data,[],{},flags)
  if packed.get_surface_count()<=i:return null
 cache[src]=packed
 return packed

func install(model:Node3D)->bool:
 if not allowed():return false
 var parts:Dictionary={}
 for view in model.find_children("*","MeshInstance3D",true,false):
  var obj:=view as MeshInstance3D
  if not obj.skin:continue
  if obj.transform!=Transform3D.IDENTITY or not obj.mesh is ArrayMesh:return false
  if not table:
   rig=obj.get_parent() as Skeleton3D
   table=obj.skin
   if not rig or table.get_bind_count()>LIMIT:return false
   for j in table.get_bind_count():
    var id:=rig.find_bone(table.get_bind_name(j))
    if id<0:id=table.get_bind_bone(j)
    if id<0 or id>=rig.get_bone_count():return false
    slots.append(id)
    inverse.append(table.get_bind_pose(j))
  if obj.skin!=table or obj.get_parent()!=rig:return false
  var geo:=_repack(obj.mesh)
  if not geo:return false
  parts[obj]=geo
 if parts.is_empty():return false
 rows.resize(LIMIT*3)
 for obj in parts:
  var src:ArrayMesh=obj.mesh
  sources[obj]=src
  obj.skeleton=NodePath()
  obj.skin=null
  obj.mesh=parts[obj]
  obj.material_overlay=null
  for i in src.get_surface_count():
   obj.set_surface_override_material(i,_dye(src.surface_get_material(i)))
 active=true
 upload()
 return true

func upload():
 if not active:return
 for j in slots.size():
  var t:Transform3D=rig.get_bone_global_pose(slots[j])*inverse[j]
  var a=t.basis
  var k=j*3
  rows[k]=Vector4(a.x.x,a.y.x,a.z.x,t.origin.x)
  rows[k+1]=Vector4(a.x.y,a.y.y,a.z.y,t.origin.y)
  rows[k+2]=Vector4(a.x.z,a.y.z,a.z.z,t.origin.z)
 for m in bindings.values():m.set_shader_parameter("bones",rows)

func feedback(value:float):
 if not active or is_equal_approx(value,power):return
 power=value
 for m in bindings.values():m.set_shader_parameter("impulse",value)

func restore():
 for obj in sources:
  for i in obj.mesh.get_surface_count():obj.set_surface_override_material(i,null)
  obj.mesh=sources[obj]
  obj.skeleton=NodePath("..")
  obj.skin=table
 sources.clear()
 bindings.clear()
 inverse.clear()
 slots.clear()
 rig=null
 table=null
 active=false
 power=.0

