## The frozen counterpart of the current resident materials. Cast members and
## visitors of a given role reuse the same geometry, including in the editor.
extends RefCounted
const Coating=preload("res://shaders/byways.gdshader")
static var shared:ShaderMaterial
static func place(parent:Node3D,role:String)->MeshInstance3D:
	var path:="res://assets/lod/guest_"+role+".res"
	if not ResourceLoader.exists(path):return null
	var asset:=load(path) as ArrayMesh
	if not asset or asset.get_surface_count()!=1:return null
	if not shared:
		shared=ShaderMaterial.new()
		shared.shader=Coating
		var portraits:=load("res://assets/lod/portrait_sheet.res") as Image
		if portraits:shared.set_shader_parameter("portraits",ImageTexture.create_from_image(portraits))
	var stand:=MeshInstance3D.new()
	stand.name="Visitor"
	stand.mesh=asset
	stand.material_override=shared
	stand.visibility_range_end=41.
	stand.lod_bias=1.62
	parent.add_child(stand)
	return stand
