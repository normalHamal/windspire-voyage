## Gallery and speaking portrait only. A private material softens the point
## where each native lock meets the forehead. The sparse companion hairs
## follow the head bone with one draw and no additional simulation.
extends RefCounted
const Silk=preload("res://tresses/silk.gdshader")
const Edge=preload("res://tresses/edge.gdshader")
var target:MeshInstance3D
var sample:ArrayMesh
var mount:MeshInstance3D
var veil:ShaderMaterial
var under:Material
var details:ShaderMaterial
var skin:=-1
var cards:=-1
var cost:=0

func clear():
 if is_instance_valid(target) and cards>=0 and veil and target.get_surface_override_material(cards)==veil:
  target.set_surface_override_material(cards,under)
 if is_instance_valid(mount):mount.free()
 target=null
 mount=null
 sample=null
 veil=null
 under=null
 details=null
 skin=-1
 cards=-1
 cost=0

func compatible(input:ArrayMesh,index:int,expected:int,marks:PackedVector4Array)->bool:
 if input.surface_get_array_len(index)!=expected:return false
 var points:PackedVector3Array=input.surface_get_arrays(index)[Mesh.ARRAY_VERTEX]
 for mark in marks:
  var id:=int(mark.x)
  if id<0 or id>=points.size():return false
  if points[id].distance_squared_to(Vector3(mark.y,mark.z,mark.w))>.000000000004:return false
 return true

func open(body:MeshInstance3D):
 clear()
 var then:=Time.get_ticks_usec()
 var mesh:ArrayMesh=body.mesh
 var id:=""
 for i in mesh.get_surface_count():
  var material:=mesh.surface_get_material(i)
  if not material:continue
  var label:=material.resource_name
  if label.begins_with("Complexion | "):
   id=label.trim_prefix("Complexion | ")
   skin=i
  elif label=="Hair cards | Silk":cards=i
 if id.is_empty() or id=="mu" or skin<0 or cards<0:return
 var path:="res://tresses/"+id+".res"
 if not ResourceLoader.exists(path):return
 var layer=load(path) as ArrayMesh
 if not layer or layer.resource_name!="Tresses | "+id:return
 var size:Vector2i=layer.get_meta("original_count")
 if not compatible(mesh,skin,size.x,layer.get_meta("skin")):return
 if not compatible(mesh,cards,size.y,layer.get_meta("cards")):return
 var material:=body.get_active_material(cards) as StandardMaterial3D
 if not material or not material.albedo_texture:return
 var bone:=body.get_node_or_null(body.skeleton) as Skeleton3D
 if not bone or bone.find_bone("head")<0:return
 var index:int=layer.get_meta("head")
 if not body.skin or index>=body.skin.get_bind_count() or body.skin.get_bind_name(index)!="head":return
 target=body
 sample=layer
 under=body.get_surface_override_material(cards)
 var look:Vector3=sample.get_meta("look")
 veil=ShaderMaterial.new()
 veil.shader=Silk
 veil.resource_name="Fine cards | "+id
 veil.set_shader_parameter("fibres",material.albedo_texture)
 veil.set_shader_parameter("dye",material.albedo_color)
 veil.set_shader_parameter("onset",look.x)
 veil.set_shader_parameter("shine",look.y)
 details=ShaderMaterial.new()
 details.shader=Edge
 details.resource_name="Fine locks | "+id
 details.render_priority=2
 details.set_shader_parameter("dye",sample.get_meta("silk"))
 details.set_shader_parameter("shine",look.y)
 cost=Time.get_ticks_usec()-then

func paint(surface:int,arrays:Array):
 if not sample:return
 if surface==cards:
  arrays[Mesh.ARRAY_TEX_UV2]=sample.get_meta("profile")
 elif surface==skin and arrays[Mesh.ARRAY_COLOR]:
  var tint:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
  var linear:=RenderingServer.get_current_rendering_method()!="gl_compatibility"
  var affected:PackedVector2Array=sample.get_meta("contact")
  for stamp in affected:
   var i:=int(stamp.x)
   var shade:=Color(1.-stamp.y*.927,1.-stamp.y,1.-stamp.y*1.021)
   if linear:shade=shade.srgb_to_linear()
   tint[i]*=shade
  arrays[Mesh.ARRAY_COLOR]=tint

func attach():
 if not sample or not is_instance_valid(target):return
 var then:=Time.get_ticks_usec()
 var rig:=target.get_node_or_null(target.skeleton) as Skeleton3D
 if not rig:return
 target.set_surface_override_material(cards,veil)
 mount=MeshInstance3D.new()
 mount.name="Temple hairs"
 mount.mesh=sample
 mount.material_override=details
 mount.skin=target.skin
 mount.skeleton=target.skeleton
 mount.layers=target.layers
 mount.extra_cull_margin=target.extra_cull_margin
 mount.transform=target.transform
 mount.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 target.get_parent().add_child(mount)
 cost+=Time.get_ticks_usec()-then
