extends RefCounted
## Single material bank for the market, shared by the editor and every player.
const Catalog=preload("res://fair/catalog.gd")
const Wares=preload("res://artifacts/wares.gd")
const Program=preload("res://fair/loom.gdshader")
static var _skins:ShaderMaterial
static var _kits:Dictionary={}

static func fabric()->ShaderMaterial:
	if _skins:return _skins
	var original=Wares.surface()
	_skins=ShaderMaterial.new()
	_skins.shader=Program
	for key in ["scale_iron","scale_arm","scale_relief","timber","timber_relief","granite","granite_relief"]:
		_skins.set_shader_parameter(key,original.get_shader_parameter(key))
	return _skins

static func sample(key:String,far:=false)->Mesh:
	var file=key+("_far" if far else "")
	if _kits.has(file):return _kits[file]
	var model:Node3D=load("res://fair/"+file+".glb").instantiate()
	var piece:MeshInstance3D=model as MeshInstance3D
	if not piece:piece=model.find_children("*","MeshInstance3D",true,false)[0]
	_kits[file]=piece.mesh
	model.free()
	return _kits[file]

static func object(key:String,far:=false)->MeshInstance3D:
	var obj=MeshInstance3D.new()
	obj.name=key
	obj.mesh=sample(key,far)
	obj.material_override=fabric()
	obj.lod_bias=1.024
	return obj

static func wind(time:float):
	if _skins:_skins.set_shader_parameter("clock",time)

# A cell contributes its transform to one 16 m block and one shop type.
# Refresh only dirty blocks. Shadows and the high shelf detail drop together.
# In the overhead editor, use one batch per visible block, at any zoom.
var cache:Dictionary={}

func _mount(parent:Node,artist,key:String,row:Dictionary)->Node3D:
	var root:=Node3D.new()
	root.name=key
	parent.add_child(root)
	var poses:Array=row.poses
	var bounds:=AABB(poses[0].origin,Vector3.ZERO)
	for xform:Transform3D in poses:bounds=bounds.expand(xform.origin)
	bounds=AABB(bounds.position-Vector3(1.03,.083,1.03),bounds.size+Vector3(2.06,4.18,2.06))
	if row.editor:
		var batch:MultiMeshInstance3D=artist.multimesh(root,sample(key,row.dense),fabric(),poses,false)
		batch.custom_aabb=bounds
		batch.lod_bias=.912
	else:
		var switch_at:float=15.5 if row.cheap else 21.
		var detail:MultiMeshInstance3D=artist.multimesh(root,sample(key),fabric(),poses,not row.cheap)
		detail.custom_aabb=bounds
		detail.lod_bias=1.016
		detail.visibility_range_end=switch_at
		var skyline:MultiMeshInstance3D=artist.multimesh(root,sample(key,true),fabric(),poses,false)
		skyline.custom_aabb=bounds
		skyline.lod_bias=.713
		skyline.visibility_range_begin=switch_at
		skyline.visibility_range_end=66. if row.cheap else 86.
	return root

func layout(parent:Node,brush,shops:Array,editor:bool,cheap:bool)->void:
	var order:={}
	for item in shops:
		var d:Dictionary=item[0]
		var pose:=Transform3D(Basis(Vector3.UP,d.rot*PI*.5),Vector3(d.x,item[1],d.z))
		var block:=Vector3i(floori(d.x/16.),floori(d.z/16.),Catalog.ORDER.find(d.k))
		if not order.has(block):
			order[block]={"key":d.k,"poses":[],"editor":editor,"cheap":cheap,"dense":editor and shops.size()>72}
		order[block].poses.append(pose)
	for block in cache.keys():
		if not order.has(block) or cache[block].desc!=order[block]:
			cache[block].node.hide()
			cache[block].node.queue_free()
			cache.erase(block)
	for block in order:
		if cache.has(block):continue
		var row:Dictionary=order[block]
		cache[block]={"desc":row,"node":_mount(parent,brush,row.key,row)}

