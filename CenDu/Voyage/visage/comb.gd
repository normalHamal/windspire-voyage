## A close-range supplementary groom. One skinned surface for the original full
## head. The joint index is read from the root of its own swept hair cards.
extends RefCounted
const Fuzz=preload("res://visage/vellus.glb")
const LIMIT=23000
const FIBRES="Hair cards | Cinder"
static var brush:StandardMaterial3D
static func mist(a:Array,_linear:bool):
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var col:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
 if p.size()<LIMIT:return -1
 var root:=-1
 for i in p.size():
  if p[i].z<.016 or p[i].y<1.69 or uv[i].y<.675:continue
  var t=1.-uv[i].y
  if root<0 and p[i].z>.139 and t<.025:root=ids[i*4]
  var curve:=.078 if uv[i].x<.749 else .126
  var fade:=smoothstep(.0,curve,t)
  col[i].a=lerpf(.092,1.,fade)
 a[Mesh.ARRAY_COLOR]=col
 return root
static func feather(m:ArrayMesh,bone:int,linear:bool):
 if bone<0:return
 var item=Fuzz.instantiate()
 var group=item.find_children("*","MeshInstance3D",true,false)
 if item is MeshInstance3D:group.push_front(item)
 assert(group.size()==1)
 var src:ArrayMesh=group[0].mesh
 if brush==null:
  brush=StandardMaterial3D.new()
  brush.resource_name="CenDu | Vellus"
  brush.cull_mode=BaseMaterial3D.CULL_DISABLED
  brush.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
  brush.vertex_color_use_as_albedo=true
  brush.vertex_color_is_srgb=false
  brush.metallic_specular=.129
  brush.roughness=.756
  brush.render_priority=1
 var a:=src.surface_get_arrays(0)
 var points:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var col:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var bones:=PackedInt32Array()
 bones.resize(points.size()*4)
 var skin:=PackedFloat32Array()
 skin.resize(bones.size())
 for i in points.size():
  bones[4*i]=bone
  skin[4*i]=1.
  if not linear:col[i]=col[i].linear_to_srgb()
 a[Mesh.ARRAY_BONES]=bones
 a[Mesh.ARRAY_WEIGHTS]=skin
 a[Mesh.ARRAY_COLOR]=col
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 m.surface_set_material(m.get_surface_count()-1,brush)
 item.free()

# Tag the new meniscus and lashes at rest, before joint motion.
static func tear(a:Array,linear:bool):
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var col:PackedColorArray=a[Mesh.ARRAY_COLOR]
 if p.size()<14000:return
 # The lower meniscus, duct and lower lashes share the original surface.
 # Tag them in reference space so the specular edge follows every blink.
 var rim:=PackedVector2Array()
 rim.resize(p.size())
 for i in p.size():
  var cc:Color=col[i] if linear else col[i].srgb_to_linear()
  var site:=p[i]
  var kind:=.0
  if cc.r>.294:kind=1.
  elif cc.r>.19 and site.y>1.755:kind=2.
  elif cc.r<.052 and site.y<1.7606:kind=3.
  rim[i]=Vector2(kind,site.x*1000.)
 a[Mesh.ARRAY_TEX_UV2]=rim
# Cylindrical coordinates in bind space for the oblique planes of the face.
# Across the left and right jaw the original portrait passes into the ear.
# A separate parameterisation keeps fine surface detail attached while blinking.
static func mantle(a:Array):
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 if p.size()<=12500:return
 var atlas:=PackedVector2Array()
 atlas.resize(p.size())
 for i in p.size():
  atlas[i]=Vector2(atan2(p[i].x,p[i].z-.047)*.101,p[i].y-1.64)
 a[Mesh.ARRAY_TEX_UV2]=atlas

