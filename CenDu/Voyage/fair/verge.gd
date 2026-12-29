## Garden cuttings for authored cells only. Fixed scenery still goes through
## Woodlands.anchor(), preserving its seed stream, transforms and materials.
extends RefCounted
const Grove=preload("res://nature/grove.gd")
const TOPIARY="res://fair/goldenberry.glb"
const LEAF=preload("res://fair/sprig.gdshader")
const KIND=["rock","shrub"]
static var _stone:Mesh
static var _edge:Mesh
static var _plant:Mesh
static var _bud:Mesh
static var _skin:ShaderMaterial
var live:={}

static func _cut(grove:Grove,k:String)->void:
	if k=="rock":
		if _stone:return
		grove.fetch(Grove.STONES)
		var src:Mesh=grove.meshes["rock_moss_set_01_rock04"]
		var chips:Mesh=grove.meshes["rock_moss_set_01_rock03"]
		var frame:=Transform3D(Basis.from_scale(Vector3(.678,.996,.676)),Vector3(-.119,.371,-.131))
		var mix:=SurfaceTool.new()
		mix.begin(Mesh.PRIMITIVE_TRIANGLES)
		mix.append_from(src,0,frame)
		_edge=mix.commit()
		# Compact local blocks form one continuous stone silhouette. Roots
		# and edges may sit below the ground on the raised wood tiles.
		for q in [Vector4(.417,.094,.312,.358),Vector4(-.428,.048,.39,.271)]:
			var rot:=Basis(Vector3.UP,.572 if q.x>0. else -1.073)
			var base:=Transform3D(rot*Basis.from_scale(Vector3(q.w,q.w*(1.284 if q.x>0. else .865),q.w)),Vector3(q.x,q.y,q.z))
			mix.append_from(chips,0,base)
		_stone=mix.commit()
	elif _plant==null:
		var root:Node3D=load(TOPIARY).instantiate()
		for obj:MeshInstance3D in root.find_children("*","MeshInstance3D",true,false):
			if obj.name=="canes":_plant=obj.mesh
			elif obj.name=="copse":_bud=obj.mesh
		root.free()
		_skin=ShaderMaterial.new()
		_skin.shader=LEAF
		var forest:ShaderMaterial=grove.typed("ivy")
		_skin.set_shader_parameter("pigment",forest.get_shader_parameter("pigment"))
		_skin.set_shader_parameter("mask",forest.get_shader_parameter("cutout"))
		_skin.set_shader_parameter("stem",load("res://nature/japanese_cedar_bark/japanese_cedar_bark_diff_1k.jpg"))

static func source(grove:Grove,k:String,low:=false)->Mesh:
	_cut(grove,k)
	if k=="rock":return _edge if low else _stone
	return _bud if low else _plant
static func material(grove:Grove,k:String)->Material:
	_cut(grove,k)
	if k=="rock":return grove.typed("stone")
	return _skin
static func preview(grove:Grove,k:String)->MeshInstance3D:
	var item:=MeshInstance3D.new()
	item.name=k
	item.mesh=source(grove,k)
	item.material_override=material(grove,k)
	item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return item

func _mount(parent:Node,brush,grove:Grove,row:Dictionary)->Node3D:
	var root:=Node3D.new()
	var key:String=row.key
	root.name="Foliage_"+key
	parent.add_child(root)
	var poses:Array=row.poses
	var mat:=material(grove,key)
	var bounds:=AABB(poses[0].origin,Vector3.ZERO)
	for t:Transform3D in poses:bounds=bounds.expand(t.origin)
	bounds=AABB(bounds.position-Vector3(1.,.361,1.),bounds.size+Vector3(2.,2.,2.))
	if row.editor:
		var batch:MultiMeshInstance3D=brush.multimesh(root,source(grove,key,row.dense),mat,poses,false)
		batch.custom_aabb=bounds
	else:
		var turn:=13. if row.cheap else 18.
		var close:MultiMeshInstance3D=brush.multimesh(root,source(grove,key),mat,poses,not row.cheap)
		close.custom_aabb=bounds
		close.visibility_range_end=turn
		var distant:MultiMeshInstance3D=brush.multimesh(root,source(grove,key,true),mat,poses,false)
		distant.custom_aabb=bounds
		distant.visibility_range_begin=turn
		distant.visibility_range_end=(69. if key=="rock" else 35.)*(.824 if row.cheap else 1.)
	return root

func layout(parent:Node,brush,grove:Grove,cuttings:Array,editor:bool,cheap:bool):
	var planned:={}
	for item in cuttings:
		var d:Dictionary=item[0]
		var pose:=Transform3D(Basis(Vector3.UP,d.rot*PI*.5),Vector3(d.x,item[1],d.z))
		var key:=Vector3i(floori(d.x/12.),floori(d.z/12.),KIND.find(d.k))
		if not planned.has(key):
			planned[key]={"key":d.k,"poses":[],"editor":editor,"cheap":cheap,"dense":cuttings.size()>64}
		planned[key].poses.append(pose)
	for key in live.keys():
		if not planned.has(key) or live[key].desc!=planned[key]:
			live[key].node.hide()
			live[key].node.queue_free()
			live.erase(key)
	for key in planned:
		if live.has(key):continue
		var row:Dictionary=planned[key]
		live[key]={"desc":row,"node":_mount(parent,brush,grove,row)}


