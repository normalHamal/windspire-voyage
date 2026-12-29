## Portable G-buffer material setup for the Cen Du interchange mesh.
## Meshes are cached per dye, not per camera or frame. Skin and equipment can
## be shared by all four split-screen players.
extends RefCounted

const DYES = [
 ["114958","20687a","bb2725","982327"],
 ["4c4037","846445","eba448","bf511b"],
 ["132949","2f5588","94baff","4265ae"],
 ["422643","724071","f6a1bc","aa406e"]
]
const Vellus=preload("res://visage/comb.gd")
const Temple=preload("res://visage/temple.gd")
const Palm=preload("res://visage/palm.gd")
static var _surfaces:Dictionary={}
static var _looks:Dictionary={}
# All fourteen tunics use one achromatic weave. A dye remains part of its mesh.
static var _shared:Dictionary={}
const GARMENTS={
 "Journey | Metal":["metal",.38,.94],
 "Journey | Leather":["hide",.49,1.],
 "Journey | Cloth":["twill",.34,.947]
}

static func fabric(color:Color,player:int)->Color:
 if player==0:return color
 # Remap chroma before applying the shadow already baked into the cloth.
 # These coefficients distinguish lighter piping from the main woven panel.
 var pick:=-1
 var value:=1.
 if color.r>color.g*1.8 and color.r>color.b*1.8:
  pick=2 if color.g>color.b*.981 else 3
  value=color.r/(.7333 if pick==2 else .5961)
 elif color.b>color.r*2.14 and color.g>color.r*2.2 and color.b>.093:
  pick=1 if color.r>.245*color.b else 0
  value=color.b/(.4784 if pick==1 else .3451)
 if pick<0:return color
 var target=Color(DYES[player][pick])*clampf(value,.247,1.18)
 target.a=color.a
 return target

static func look(src:Material)->Material:
 if not src is StandardMaterial3D:return src
 if _looks.has(src):return _looks[src]
 var key=src.resource_name
 var pooled=(key.begins_with("Journey | ") or key=="Hair cards | Silk")
 if pooled and _shared.has(key):return _shared[key]
 var m=src.duplicate() as StandardMaterial3D
 m.resource_name=src.resource_name
 if pooled:_shared[key]=m
 else:_looks[src]=m
 if m.albedo_texture:m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 if m.normal_texture:m.normal_scale=minf(m.normal_scale,.412)
 if m.resource_name.begins_with("Complexion"):
  m.albedo_color=Color("e7dddc")
  m.metallic_specular=.178
  m.roughness=.586
 if m.resource_name=="Journey | Roots":
  m.metallic_specular=.155
  m.roughness=.742
 if m.resource_name=="Journey | Metal":
  m.albedo_color=Color("d9d6cf")
  m.metallic_specular=.31
 if m.resource_name=="Journey | Soft":
  m.albedo_color=Color("d5d1ce")
  m.metallic_specular=.202
 if m.resource_name=="Journey | Cloth":
  m.albedo_color=Color("d5d1ce")
  m.metallic_specular=.189
  m.roughness=.687
 if m.resource_name=="Journey | Leather":
  m.albedo_color=Color("d5cec8")
  m.metallic_specular=.239
 if GARMENTS.has(key):
  var weave=GARMENTS[key]
  var dir="res://residents/"+weave[0]
  var nm=dir+"_normal.png"
  var orm=dir+"_orm.png"
  if ResourceLoader.exists(nm) and ResourceLoader.exists(orm):
   m.normal_texture=load(nm)
   m.normal_enabled=true
   m.normal_scale=weave[1]
   m.roughness_texture=load(orm)
   m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
   m.roughness=weave[2]
 if m.resource_name.begins_with("Skin"):
  m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
  m.metallic=.0; m.metallic_specular=.246
  m.albedo_color=Color("f4e7e4")
  m.roughness=1.
  m.normal_scale=.782
 if m.resource_name.begins_with("Hair"):
  m.metallic_specular=.191
  m.albedo_color=Color("e2d9d7")
  m.roughness=.602
 if m.resource_name.begins_with("Hair cards"):
  m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
  var atlas=m.albedo_texture.get_image()
  if atlas and not atlas.has_mipmaps() and not atlas.is_empty():
   if atlas.is_compressed():atlas.decompress()
   atlas.generate_mipmaps()
   m.albedo_texture=ImageTexture.create_from_image(atlas)
  m.alpha_antialiasing_edge=.127
  m.alpha_scissor_threshold=.336
  m.alpha_antialiasing_mode=0
  m.cull_mode=BaseMaterial3D.CULL_DISABLED
 if m.resource_name.begins_with("Enamel |"):
  m.metallic_specular=.063
  m.roughness=.693
  m.albedo_color=Color("b9b4b1")
 if m.resource_name.begins_with("Iris"):
  m.metallic_specular=.34
  m.albedo_color=Color("dad4d2")
  m.roughness=.189
 if m.resource_name=="CD | Jet":
  m.albedo_color=Color("ceb8b4");m.metallic_specular=.19
 if m.resource_name=="CD | Weave":
  m.albedo_color=Color("d8d6d7");m.metallic_specular=.264
 return m

static func mesh_for(src:ArrayMesh,player:int)->ArrayMesh:
 if _surfaces.has(src) and _surfaces[src].has(player):
  return _surfaces[src][player]
 if not _surfaces.has(src):_surfaces[src]={}
 var linear=RenderingServer.get_current_rendering_method()!="gl_compatibility"
 var result=ArrayMesh.new()
 result.resource_name=src.resource_name
 var follicle:=-1
 for i in src.get_surface_count():
  var arrays=src.surface_get_arrays(i)
  var m=look(src.surface_get_material(i))
  if arrays[Mesh.ARRAY_COLOR]!=null:
   var dye:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
   var cloth=player>0 and m and m.resource_name=="CD | Weave"
   if not linear or cloth:
    for j in dye.size():
     var c=dye[j].linear_to_srgb()
     if cloth:c=fabric(c,player)
     dye[j]=c.srgb_to_linear() if linear else c
    arrays[Mesh.ARRAY_COLOR]=dye
  if m and m.resource_name.begins_with("Skin |"):Vellus.mantle(arrays)
  if m and m.resource_name==Vellus.FIBRES:follicle=Vellus.mist(arrays,linear)
  if m and m.resource_name=="CD | Jet" and "Skin and eyes" in src.resource_name:Vellus.tear(arrays,linear)
  result.add_surface_from_arrays(src.surface_get_primitive_type(i),arrays)
  m=preload("res://hairpin/fuyun.gd").sheen(m,src.surface_get_array_len(i))
  result.surface_set_material(i,m)
 if follicle>=0:Vellus.feather(result,follicle,linear)
 Temple.fine(result,linear)
 Palm.fine(result,linear)
 _surfaces[src][player]=result
 return result

static func prepare(model:Node3D,player_index:int=0)->void:
 for mi in model.find_children("*","MeshInstance3D",true,false):
  if not mi.mesh is ArrayMesh or mi.has_meta("prepared"):continue
  mi.extra_cull_margin=3.4
  var cloth="clothing" in (mi.name+" "+mi.mesh.resource_name).to_lower()
  mi.mesh=mesh_for(mi.mesh,posmod(player_index,4) if cloth else 0)
  mi.set_meta("prepared",true)

