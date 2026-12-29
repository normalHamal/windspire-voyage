## Anchors are relative to the centre of the box's footprint. +Z faces the player.
## The caller owns the clock, lighting, signets, effects and desk.
extends Node3D

const PLACES := ["haven","court","fen","kiln","bell","keep","spire"]
const MOUTH := Vector3(.0,.021,.0)
const HINGE := Vector3(.0,.0395,-.080)
const CLASP := Vector3(.0,.054,.08136)
const REST := 121.
const CASE_FILE := "res://sealcase/coffer.glb"
const PAD_FILE := "res://sealcase/paste.glb"
const CAP_FILE := "res://sealcase/cover.glb"

var anchors:Array[Node3D] = []
var lid:Node3D
var latch:Node3D
var amount := .0

static func seat(index:int)->Vector3:
 assert(index>=0 and index<7)
 if index<4:
  return Vector3((index-1.5)*.061,.039,-.032)
 return Vector3((index-5)*.061,.039,.032)

static func dip()->Vector3:
 return MOUTH + Vector3.UP*.026

static func _load_part(key:String,path:String)->Node3D:
 var item:=Node3D.new()
 item.name=key
 if ResourceLoader.exists(path):
  var source:PackedScene=load(path)
  var asset:=source.instantiate()
  item.add_child(asset)
  var finish:=ShaderMaterial.new()
  finish.shader=load("res://sealcase/inlay.gdshader")
  finish.set_shader_parameter("lacquer",load("res://sealcase/garden.png"))
  finish.set_shader_parameter("chisel",load("res://sealcase/poise.png"))
  for mesh:MeshInstance3D in item.find_children("*","MeshInstance3D",true,false):
   mesh.material_override=finish
 return item

static func ink()->Node3D:
 return _load_part("Vermilion",PAD_FILE)

static func cap()->Node3D:
 return _load_part("Porcelain",CAP_FILE)

func slot(index:int)->Node3D:
 if anchors.is_empty(): setup()
 return anchors[index]

func setup()->void:
 if not anchors.is_empty(): return
 for index in 7:
  var anchor:=Node3D.new()
  anchor.name="Seat_%s"%PLACES[index]
  anchor.position=seat(index)
  anchors.append(anchor)
  add_child(anchor)
 var item:=_load_part("SevenSeals",CASE_FILE)
 add_child(item)
 lid=item.find_child("Hood",true,false)
 latch=item.find_child("Tongue",true,false)
 pose(amount)

## 0 fastened · .16 unhooked · 1 fully open. Reversible, no animation player required.
func pose(value:float)->void:
 amount=clampf(value,.0,1.)
 if not is_instance_valid(lid): return
 var q:=smoothstep(.16,1.,amount)
 var a:=-deg_to_rad(REST)*q
 var b:=-deg_to_rad(49.*smoothstep(.0,.16,amount)-42.*smoothstep(.25,.84,amount))
 lid.rotation.x=a
 latch.rotation.x=b
