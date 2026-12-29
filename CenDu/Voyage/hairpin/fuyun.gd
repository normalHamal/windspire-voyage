## Select Fuyun before vellus, rigid fittings and streaming.
## Uses only the original ArrayMesh and built-in Godot types. Geometry data
## is cached by source mesh and level and never mutates that source.
extends RefCounted
const FILES=["res://hairpin/Fuyun.res","res://hairpin/Fuyun_low.res"]
const FINE="Fuyun | Fine silk"
const CARDS="Hair cards | Fuyun"
const ATLAS="Hair cards | Cinder"
static var _cache:Dictionary={}

static func mount(src:ArrayMesh,level:int=0)->ArrayMesh:
 if not src or src.get_meta("groom","")=="Fuyun":return src
 var tier:=0 if level<=0 else 1
 if _cache.has(src) and _cache[src].has(tier):return _cache[src][tier]
 var library:Dictionary={}
 for i in src.get_surface_count():
  var m:=src.surface_get_material(i) as StandardMaterial3D
  if m:library[m.resource_name]=m
 if library.has(CARDS):
  library[ATLAS]=library[CARDS]
  if tier==0:return src
 # A non-hero, an already prepared array or an incompatible future source.
 if not library.has(ATLAS) or not library.has("Hair roots | black tea"):return src
 if not ResourceLoader.exists(FILES[tier]):return src
 var data:=load(FILES[tier]) as ArrayMesh
 if not data or data.get_meta("groom","")!="Fuyun":return src
 var keys:PackedStringArray=data.get_meta("materials",PackedStringArray())
 if keys.size()!=data.get_surface_count() or bool(data.get_meta("vellus",false))!=(tier==0):return src
 for key in keys:
  if key!=CARDS and key!=FINE and not library.has(key):return src
 var hair:=data.duplicate(false) as ArrayMesh
 hair.resource_name=src.resource_name
 for i in keys.size():
  var key:=keys[i]
  var m:StandardMaterial3D
  if key==FINE:
   m=StandardMaterial3D.new()
   m.resource_name=key
   m.cull_mode=BaseMaterial3D.CULL_DISABLED
   m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
   m.vertex_color_use_as_albedo=true
   m.vertex_color_is_srgb=false
   m.metallic_specular=.129
   m.roughness=.671
   m.render_priority=1
  elif key==CARDS:
   m=library[ATLAS].duplicate(false)
   m.resource_name=key
  elif key=="CD | Inlay":
   m=library[key].duplicate(false)
   m.resource_name=key
   m.metallic=.70
   m.roughness=.53
  else:m=library[key]
  hair.surface_set_material(i,m)
 if not _cache.has(src):_cache[src]={}
 _cache[src][tier]=hair
 return hair

## Apply only to the portrait cut. The lightweight cut must retain its
## StandardMaterial3D so the couch renderer can stream skeletal surfaces.
static func sheen(src:Material, vertex_count:int)->Material:
 if not src is StandardMaterial3D or vertex_count<=17000 or src.resource_name!=CARDS:return src
 var highlights:=ShaderMaterial.new()
 highlights.resource_name=src.resource_name
 highlights.shader=preload("res://hairpin/filament.gdshader")
 highlights.set_shader_parameter("atlas",src.albedo_texture)
 return highlights
