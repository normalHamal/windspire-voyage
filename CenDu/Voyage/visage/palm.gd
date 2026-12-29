## Padded leather, pressed on the underside of the existing dorsal guard.
## Bind indices refer to the 91-bone interchange rig. One draw at portrait LOD.
extends RefCounted
const BODY=preload("Backing.res")

static func fine(m:ArrayMesh,linear:bool):
 if not "CenDu | Clothing" in m.resource_name or m.has_meta("glove_backing"):return
 var hide:Material
 for i in m.get_surface_count():
  var layer:=m.surface_get_material(i)
  if layer and layer.resource_name=="CD | Leather" and m.surface_get_array_len(i)>17500:
   hide=layer
   break
 if not hide:return
 var a:Array=BODY.surface_get_arrays(0)
 if not linear:
  var tint:PackedColorArray=a[Mesh.ARRAY_COLOR]
  for i in tint.size():tint[i]=tint[i].linear_to_srgb()
  a[Mesh.ARRAY_COLOR]=tint
 m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 m.surface_set_material(m.get_surface_count()-1,hide)
 m.set_meta("glove_backing",true)
