## One façade pass per material group. Neither camera nor water are created here.
## Anchor at the waterline, with the sea in +Z. Supply the same clock to all views.
extends Node3D
const EARTH:="res://harbor/oldport.glb"
const STONE:="res://harbor/masonry.gdshader"
const GLASS:="res://harbor/casement.gdshader"
const CLOTH:="res://harbor/windward.gdshader"
const HAZE:="res://harbor/aureole.gdshader"
const FAR:="res://harbor/soundings.gdshader"
const CYCLE:=14.
const BOAT:=Vector3(30.87,.0,-.629)
const COUNT:=813
const LAST:=[102,239,325,423,557,670,813]
const TEXTURES:={
 "timber":["dark_wooden_planks","diff"],
 "fibres":["dark_wooden_planks","nor_gl"],
 "ashlar":["old_stone_wall_02","diff"],
 "chisel":["old_stone_wall_02","nor_gl"],
 "roofing":["clay_roof_tiles_02","diff"],
 "tile_cut":["clay_roof_tiles_02","nor_gl"],
 "salt":["lichen_rock","diff"],
 "etching":["lichen_rock","nor_gl"]
}
const PARTS:=["Tidewall","Stilts","Houses","Canopies","Traces","Mullions","LitWindows","Beacon","Sampan","SampanLight","Tenders","Landing","Float","Pennants","Mist","SampanMist","Soundings"]
var parts:Dictionary={}
var masonry:ShaderMaterial
var windows:ShaderMaterial
var cloth:ShaderMaterial
var aura:ShaderMaterial
var farshore:ShaderMaterial
var built:Node3D
var grade:=2
var elapsed:=.0
var night_mix:=.0
var level:=.0
var sea:=.0

## The 813 panes have consecutive numbers 1…813 on separate physical walls.
static func ignition(number:int)->float:
 return .984*float(clampi(number,1,COUNT)-1)/float(COUNT-1)
static func glow(number:int,wave:float)->float:
 var first:=ignition(number)
 return smoothstep(first,first+.016,clampf(wave,.0,1.))
static func lit(wave:float)->int:
 return clampi(ceili(clampf(wave,.0,1.)*float(COUNT-1)/.984),0,COUNT)

func setup(quality:int=2)->void:
 grade=clampi(quality,0,2)
 if is_instance_valid(built):
  details(grade)
  return
 var source:PackedScene=load(EARTH)
 masonry=ShaderMaterial.new()
 masonry.shader=load(STONE)
 for item in TEXTURES:
  var names:Array=TEXTURES[item]
  masonry.set_shader_parameter(item,load("res://nature/%s/%s_%s_1k.jpg"%[names[0],names[0],names[1]]))
 windows=ShaderMaterial.new()
 windows.shader=load(GLASS)
 cloth=ShaderMaterial.new()
 cloth.shader=load(CLOTH)
 cloth.set_shader_parameter("salt",masonry.get_shader_parameter("salt"))
 aura=ShaderMaterial.new()
 aura.shader=load(HAZE)
 farshore=ShaderMaterial.new()
 farshore.shader=load(FAR)
 farshore.set_shader_parameter("salt",masonry.get_shader_parameter("salt"))
 built=source.instantiate()
 built.name="Guiting"
 for part:MeshInstance3D in built.find_children("*","MeshInstance3D",true,false):
  var key:=String(part.name)
  parts[key]=part
  match key:
   "LitWindows","SampanLight":
    part.material_override=windows
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   "Mist","SampanMist":
    part.material_override=aura
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   "Soundings":
    part.material_override=farshore
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   "Pennants":
    part.material_override=cloth
    part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    part.extra_cull_margin=.681
   _:
    part.material_override=masonry
  part.lod_bias=2.68
 add_child(built)
 details(grade)
 pose(elapsed,night_mix,level,sea)

func details(quality:int)->void:
 grade=clampi(quality,0,2)
 if not is_instance_valid(built):return
 for key in parts:
  var part:MeshInstance3D=parts[key]
  part.visible=grade>0 or (key!="Traces" and key!="Pennants")
  if key in ["Mist","SampanMist"]:part.visible=grade>0 and night_mix>.001 and level>.0
  if key in ["LitWindows","SampanLight","Pennants","Mist","SampanMist","Soundings"]:continue
  var cast:bool=grade>0 and key in ["Houses","Canopies","Beacon","Landing","Sampan"]
  if grade==2 and key in ["Stilts","Traces","Tenders","Tidewall"]:cast=true
  part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func pose(seconds:float,night:float,wave:float,tide:float=.0)->void:
 elapsed=fposmod(seconds,CYCLE)
 night_mix=clampf(night,.0,1.)
 level=clampf(wave,.0,1.)
 sea=clampf(tide,-.166,.166)
 if not is_instance_valid(built):return
 var theta:=elapsed*(TAU/CYCLE)
 masonry.set_shader_parameter("cycle",theta)
 masonry.set_shader_parameter("night",night_mix)
 masonry.set_shader_parameter("wave",level)
 masonry.set_shader_parameter("tide",sea)
 windows.set_shader_parameter("cycle",theta)
 windows.set_shader_parameter("night",night_mix)
 windows.set_shader_parameter("wave",level)
 farshore.set_shader_parameter("night",night_mix)
 aura.set_shader_parameter("cycle",theta)
 aura.set_shader_parameter("night",night_mix)
 aura.set_shader_parameter("wave",level)
 var damp:=grade>0 and night_mix>.001 and level>.0
 if parts.Mist.visible!=damp:parts.Mist.visible=damp;parts.SampanMist.visible=damp
 cloth.set_shader_parameter("cycle",theta)
 cloth.set_shader_parameter("night",night_mix)
 # The graduated ruler stays put, only the copper needle moves with the tide.
 parts.Float.position.y=sea
 parts.Tenders.position.y=sea+.037*sin(3.*theta+.521)
 var roll:=Basis(Vector3.RIGHT,.021*cos(3.*theta+.47))*Basis(Vector3.BACK,.0086*sin(2.*theta))
 var heave:=Vector3(.018*sin(3.*theta),sea+.037*cos(theta*4.+.927),.031*cos(theta*2.))
 var sailing:=Transform3D(roll,BOAT+heave-roll*BOAT)
 parts.Sampan.transform=sailing
 parts.SampanLight.transform=sailing
 parts.SampanMist.transform=sailing


