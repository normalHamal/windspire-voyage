## A self-contained seven-district ceremony hall. Distances in metres.
## Camera, illumination, actors, stamp and playback belong to the host.
extends Node3D

const SEAT := Vector3(-.083,1.171,0.)
const ORDER := ["haven","court","fen","kiln","bell","keep","spire"]
const CRAFT := ["Post","Oath","Reed","Ember","Chime","Feather","Crown"]
const TINTS := ["31717c","963728","4a765e","803a2c","966137","284663","634971"]
const SHADOWS := ["214050","482728","1e443c","452532","47322c","162b43","302643"]
const FILES := ["res://invest_hall/stand.glb","res://invest_hall/pavilion.glb"]
const OUTLOOK := ["Promontories","Daybreak","Passage"]
const BELLS := ["PortBell","BowBell"]

var _wood:ShaderMaterial
var _nodes:Dictionary = {}
var _exterior:=true
var _seconds:=.0
var _cut:=false
var district:="haven"

func _enter_models()->void:
 _wood=ShaderMaterial.new()
 _wood.shader=load("res://invest_hall/grain.gdshader")
 _wood.set_shader_parameter("lacquer",load("res://invest_hall/grain.png"))
 _wood.set_shader_parameter("chisel",load("res://invest_hall/facet.png"))
 _wood.set_shader_parameter("grille",load("res://invest_hall/west.png"))
 for file in FILES: _append(file)

func _append(file:String)->void:
  if not ResourceLoader.exists(file): return
  var source:PackedScene=load(file)
  var group:=source.instantiate()
  add_child(group)
  for mesh:MeshInstance3D in group.find_children("*","MeshInstance3D",true,false):
   var label:=str(mesh.name)
   _nodes[label]=mesh
   mesh.material_override=_wood
   if label not in ["Counter","Offering"]:
    mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   if label=="Sashes": mesh.extra_cull_margin=.16

func setup(key:String="haven")->void:
 if not _wood: _enter_models()
 var id:=maxi(0,ORDER.find(key))
 district=ORDER[id]
 _wood.set_shader_parameter("threads",Color(TINTS[id]))
 _wood.set_shader_parameter("fold",Color(SHADOWS[id]))
 _refresh()
 seek(_seconds)

func set_exterior(enabled:bool)->void:
 _exterior=enabled
 if _wood: _refresh()

## Sectioned preview. Uses a dedicated capped mesh, so arbitrary ghost overrides work.
## A fully assembled cinematic never loads the cut mesh.
func cutaway(enabled:bool)->void:
 _cut=enabled
 if _wood: _refresh()

func _refresh()->void:
 if _cut and not _nodes.has("Skirt"):
  _append("res://invest_hall/skirt.glb")
 _wood.set_shader_parameter("window_light",_exterior and not _cut)
 var craft:String=CRAFT[ORDER.find(district)]
 for label in _nodes:
  var draw:bool
  if _cut: draw=label in ["Ground","Counter","Offering","Skirt"]
  elif label=="Skirt": draw=false
  elif label in OUTLOOK: draw=_exterior
  elif label in CRAFT: draw=label==craft
  else: draw=true
  _nodes[label].visible=draw

func builder(enabled:bool=true)->void:
 set_exterior(not enabled)

func seek(seconds:float)->void:
 _seconds=seconds
 if not _wood: return
 _wood.set_shader_parameter("playhead",seconds)
 for i in BELLS.size():
  var label:String=BELLS[i]
  if not _nodes.has(label): continue
  var t:=seconds+i*1.761
  _nodes[label].rotation=Vector3(.041*sin(2.784*t),.12*sin(1.087*t),.061+.052*cos(2.726*t)+.017*cos(4.126*t))
