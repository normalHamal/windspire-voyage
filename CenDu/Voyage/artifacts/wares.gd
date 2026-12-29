extends RefCounted
## Factory for expedition props, regional workshops and flying boats.
## Returns a fresh, unparented root. Meshes and the material stay shared.
const PATINA=preload("res://artifacts/patina.gdshader")
const POSTROAD=preload("res://artifacts/postroad.gdshader")
const STREET=["flag","pillar","broken"]
const FREIGHT=preload("res://artifacts/freight.gdshader")
const COVER=preload("res://artifacts/drapery.gdshader")
const FLEET=preload("res://artifacts/fleet.gdshader")
const TYPES=["axe","hammer","chest","letterbox","camp","lantern",
 "scrivener","apothecary","anvil","font","folio","orrery","wheelshop","airmail","ferry","airmail_far","crate"]+STREET
static var _prefabs:Dictionary={}
static var _metal:ShaderMaterial
static var _fleet:ShaderMaterial
static var _cover:ShaderMaterial
static var _street:ShaderMaterial
static var _freight:ShaderMaterial
static func surface()->ShaderMaterial:
 if _metal:return _metal
 _metal=ShaderMaterial.new()
 _metal.shader=PATINA
 for map in [["scale_iron","lichen_rock","diff"],["scale_relief","lichen_rock","nor_gl"],["scale_arm","lichen_rock","arm"],
   ["timber","dark_wooden_planks","diff"],["timber_relief","dark_wooden_planks","nor_gl"],
   ["granite","dark_rock","diff"],["granite_relief","dark_rock","nor_gl"]]:
  _metal.set_shader_parameter(map[0],load("res://nature/%s/%s_%s_1k.jpg"%[map[1],map[1],map[2]]))
 return _metal
static func fleet()->ShaderMaterial:
 if _fleet:return _fleet
 _fleet=ShaderMaterial.new()
 _fleet.shader=FLEET
 for group in [["salt","lichen_rock"],["wood","dark_wooden_planks"]]:
  for suffix in ["diff","nor_gl","arm"]:
   var tex=load("res://nature/%s/%s_%s_1k.jpg"%[group[1],group[1],suffix])
   _fleet.set_shader_parameter(group[0]+"_"+suffix,tex)
 return _fleet

static func weathered(program:Shader)->ShaderMaterial:
 var sample=ShaderMaterial.new()
 sample.shader=program
 var original=fleet()
 for group in ["salt","wood"]:
  for kind in ["diff","nor_gl","arm"]:
   var uniform_name=group+"_"+kind
   sample.set_shader_parameter(uniform_name,original.get_shader_parameter(uniform_name))
 return sample

static func freight()->ShaderMaterial:
 if not _freight:_freight=weathered(FREIGHT)
 return _freight

static func cloth()->ShaderMaterial:
 if not _cover:_cover=weathered(COVER)
 return _cover

static func postroad()->ShaderMaterial:
 if _street:return _street
 _street=weathered(POSTROAD)
 for layer in ["granite","granite_relief"]:
  _street.set_shader_parameter(layer,surface().get_shader_parameter(layer))
 return _street

static func trade_wind(t:float):
 if _cover:_cover.set_shader_parameter("clock",t)
 if _street:_street.set_shader_parameter("clock",t)

static func craft(key:String)->Node3D:
 if key not in TYPES:return null
 if not _prefabs.has(key):
  var path="res://artifacts/"+key+".glb"
  if not ResourceLoader.exists(path):return null
  _prefabs[key]=load(path)
 var result:Node3D=_prefabs[key].instantiate()
 if result is MeshInstance3D:
  var part=result
  result=Node3D.new()
  result.add_child(part)
 result.name=key
 for child in result.get_children():
  if child is MeshInstance3D:
   var obj:=child as MeshInstance3D
   obj.name=String(obj.name).trim_prefix(key+"_")
   var ship:=key in ["airmail","ferry","airmail_far"]
   var booth:=key in ["scrivener","apothecary"]
   if ship:obj.material_override=fleet()
   elif booth:obj.material_override=cloth()
   elif key=="crate":obj.material_override=freight()
   elif key in STREET:obj.material_override=postroad()
   else:obj.material_override=surface()
   obj.lod_bias=1.07 if ship else (1.22 if booth else .817)
   if obj.name in ["spark","sky"] or key=="airmail_far":obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return result

