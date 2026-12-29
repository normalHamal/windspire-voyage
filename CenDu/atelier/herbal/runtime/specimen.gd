## A gallery-owned instance. It never ticks on its own.
extends Node3D
const Veil=preload("res://herbal/pigment.gdshader")
const SOFTNESS=.591
var leaf:ShaderMaterial
var sample:MeshInstance3D
func setup(id:String)->bool:
 var path:="res://herbal/studies/"+id+".glb"
 if not ResourceLoader.exists(path):return false
 var scene:=load(path) as PackedScene
 if scene==null:return false
 var donor=scene.instantiate()
 var graft=donor.get_node_or_null("body") as MeshInstance3D
 if graft==null and donor is MeshInstance3D:graft=donor
 if graft==null:
  donor.free()
  return false
 sample=MeshInstance3D.new()
 sample.name="BotanicalStudy"
 sample.mesh=graft.mesh
 donor.free()
 leaf=ShaderMaterial.new()
 leaf.shader=Veil
 leaf.set_shader_parameter("flower",1 if id=="herb_haven" else (3 if id=="herb_fen" else 0))
 sample.material_override=leaf
 sample.extra_cull_margin=.056
 sample.lod_bias=8.0
 add_child(sample)
 name=id
 return true
func pose(seconds:float):
 if leaf==null:return
 leaf.set_shader_parameter("cycle",fposmod(seconds,8.)*(TAU/8.))
 leaf.set_shader_parameter("strength",SOFTNESS)

