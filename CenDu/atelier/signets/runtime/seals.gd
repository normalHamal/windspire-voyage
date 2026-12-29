## The seven copper matrices. Each is a single indexed surface, loaded on demand.
## Right-handed metres. Local +Z faces the keeper. -Z is the top of the page.
extends RefCounted
const ORDER=["haven","court","fen","kiln","bell","keep","spire"]
const SIZE:=.052
const TOUCH:= -.026
const PRINT_SIZE:=.048
const CUT=preload("res://signets/damask.gdshader")
const GRAIN=preload("res://signets/Grain.png")
const NAMES=["朝海白鸟","两面誓灯","芦根双盏","霜心初炭","无声十三","悬盔苍隼","天轮空席"]

static func create(key:String)->Node3D:
 if key not in ORDER:return null
 var path:="res://signets/"+key+".glb"
 if not ResourceLoader.exists(path):return null
 var block:=load(path) as PackedScene
 if not block:return null
 var root:=block.instantiate() as Node3D
 if not root:return null
 var crafted:=ShaderMaterial.new()
 crafted.resource_name="Verdict · "+key
 crafted.shader=CUT
 crafted.set_shader_parameter("temper",GRAIN)
 crafted.set_shader_parameter("dye",.0)
 var pieces=root.find_children("*","MeshInstance3D",true,false)
 if root is MeshInstance3D:pieces.append(root)
 if pieces.size()!=1:
  root.free()
  return null
 var metal:MeshInstance3D=pieces[0]
 metal.material_override=crafted
 root.name="Seal_"+key
 root.set_meta("signet_key",key)
 root.set_meta("signet_material",crafted)
 return root

static func print_texture(key:String)->Texture2D:
 if key not in ORDER:return null
 var path:="res://signets/ink/"+key+".png"
 if not ResourceLoader.exists(path):return null
 return load(path) as Texture2D

static func inked(root:Node3D,amount:float):
 if not is_instance_valid(root) or not root.has_meta("signet_material"):return
 var metal:=root.get_meta("signet_material") as ShaderMaterial
 if metal:
  metal.set_shader_parameter("dye",clampf(amount,.0,1.))

