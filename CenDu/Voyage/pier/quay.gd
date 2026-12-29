## The post station has no camera, lights, collision or process loop.
## Place it at the base of the table with local +Y up and the entrance at +Z.
## Add this node, call setup() once, then pose(time_seconds) while playing.
extends Node3D
const ARCH="res://pier/portico.glb"
const SURFACE="res://pier/timber.gdshader"
const VEIL="res://pier/pennon.gdshader"
const CYCLE:=8.
const MAPS:={
 "wood":["dark_wooden_planks","diff"],
 "fibre":["dark_wooden_planks","nor_gl"],
 "resin":["dark_wooden_planks","arm"],
 "salt":["lichen_rock","diff"],
 "etch":["lichen_rock","nor_gl"],
 "stain":["lichen_rock","arm"],
 "mica":["dark_rock","diff"],
 "grain":["dark_rock","nor_gl"],
}
const GROUPS=["Jetty","Hall","Roof","Packages","Wind"]
var timber:ShaderMaterial
var pennon:ShaderMaterial
var parts:Dictionary={}
var elapsed:=.0
var weather:=.91
var strength:=1.
var roof_visible:=true
var built:Node3D

func setup()->void:
 if is_instance_valid(built):return
 var source:PackedScene=load(ARCH)
 timber=ShaderMaterial.new()
 timber.shader=load(SURFACE)
 for key in MAPS:
  var info:Array=MAPS[key]
  timber.set_shader_parameter(key,load("res://nature/%s/%s_%s_1k.jpg"%[info[0],info[0],info[1]]))
 timber.set_shader_parameter("damp",weather)
 pennon=ShaderMaterial.new()
 pennon.shader=load(VEIL)
 pennon.set_shader_parameter("flax",timber.get_shader_parameter("salt"))
 pennon.set_shader_parameter("breeze",strength)
 var open:Node3D=source.instantiate()
 open.name="Portico"
 built=open
 for item:MeshInstance3D in built.find_children("*","MeshInstance3D",true,false):
  var key:=String(item.name)
  parts[key]=item
  item.material_override=pennon if key=="Wind" else timber
  item.lod_bias=3.23
  if key=="Wind":
   item.extra_cull_margin=.277
   item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
 if parts.has("Roof"):parts.Roof.visible=roof_visible
 add_child(built)
 pose(elapsed)

func pose(t:float)->void:
 elapsed=fposmod(t,CYCLE)
 if pennon:pennon.set_shader_parameter("cycle",elapsed*(TAU/CYCLE))

## Optional storm intensity and cutaway controls for live cinematography.
func after_rain(amount:float,wind_strength:=1.)->void:
 weather=clampf(amount,.0,1.)
 strength=clampf(wind_strength,.0,1.22)
 if timber:timber.set_shader_parameter("damp",weather)
 if pennon:pennon.set_shader_parameter("breeze",strength)

func canopy(on:bool)->void:
 roof_visible=on
 if parts.has("Roof"):parts.Roof.visible=on

