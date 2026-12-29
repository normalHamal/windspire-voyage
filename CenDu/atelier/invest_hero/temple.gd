## A small second layer of short and medium strands for close-ups. Call on
## the newly assembled mesh, before it enters the material/attachment cache.
extends RefCounted
const FILAMENTS=preload("Filigree.res")
const LABEL="CenDu | Temple silk"

static func fine(m:ArrayMesh,linear:bool):
 var slot:=-1
 var layer:=-1
 for i in m.get_surface_count():
  var paint:=m.surface_get_material(i)
  if not paint:continue
  if paint.resource_name==LABEL:return
  if paint.resource_name in ["Guyan | Fine silk","CenDu | Vellus"]:
   if m.surface_get_array_len(i)>24000:layer=i
 if layer<0:return
 var palette:=m.surface_get_arrays(layer)
 var points:PackedVector3Array=palette[Mesh.ARRAY_VERTEX]
 var ids:PackedInt32Array=palette[Mesh.ARRAY_BONES]
 for i in points.size():
  if points[i].z>.127 and points[i].y>1.787 and points[i].y<1.858:
   slot=ids[4*i]
   break
 if slot<0:return
 var a:Array=FILAMENTS.surface_get_arrays(0)
 var n:int=a[Mesh.ARRAY_VERTEX].size()
 var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var joints:=PackedInt32Array()
 joints.resize(4*n)
 var w:=PackedFloat32Array()
 w.resize(4*n)
 for i in n:
  joints[4*i]=slot
  w[4*i]=1.
  if not linear:c[i]=c[i].linear_to_srgb()
 a[Mesh.ARRAY_BONES]=joints
 a[Mesh.ARRAY_WEIGHTS]=w
 a[Mesh.ARRAY_COLOR]=c
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 m.surface_set_material(m.get_surface_count()-1,FILAMENTS.surface_get_material(0))
