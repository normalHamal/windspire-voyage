## Reflect the same pair of lights in every animated eye. Geometry, pigment
## and eyelid coverage continue to come from the character mesh.
extends RefCounted
const Surface=preload("res://shaders/cornea.gdshader")
const Sumi=preload("res://shaders/sumi.gdshader")
static var library={}
static func coat(actor:Node3D):
 for child in actor.find_children("*","MeshInstance3D",true,false):
  var mesh:Mesh=child.mesh
  if not mesh:continue
  for i in mesh.get_surface_count():
   var m=mesh.surface_get_material(i)
   if not m is StandardMaterial3D:continue
   if m.resource_name.begins_with("Skin |") and mesh.surface_get_array_len(i)>12500 and m.albedo_texture and m.normal_texture and m.roughness_texture:
    if not library.has(m):
     var s=ShaderMaterial.new()
     s.shader=preload("res://visage/velvet.gdshader")
     s.resource_name=m.resource_name
     s.set_shader_parameter("complexion",m.albedo_texture)
     s.set_shader_parameter("pores",m.normal_texture)
     s.set_shader_parameter("gloss",m.roughness_texture)
     library[m]=s
    child.set_surface_override_material(i,library[m])
    continue
   if m.resource_name=="CD | Jet" and "Skin and eyes" in mesh.resource_name and mesh.surface_get_array_len(i)>14000:
    if not library.has(m):
     var layer=ShaderMaterial.new()
     layer.resource_name="Wet rim"
     layer.shader=preload("res://visage/meniscus.gdshader")
     layer.set_shader_parameter("pigment",m.albedo_color)
     library[m]=layer
    child.set_surface_override_material(i,library[m])
    continue
   if not (m.resource_name.begins_with("Iris") and m.albedo_texture):continue
   if not library.has(m):
    var pass0=ShaderMaterial.new()
    pass0.shader=Sumi if "Skin and eyes" in mesh.resource_name else Surface
    pass0.set_shader_parameter("iris",m.albedo_texture)
    pass0.set_shader_parameter("pigment",m.albedo_color)
    library[m]=pass0
   child.set_surface_override_material(i,library[m])

