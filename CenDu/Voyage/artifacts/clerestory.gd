extends Node3D
## Place in the same local space as the gallery. The gate, lancet and
## tower ornaments fit over their corresponding structural meshes.
## Variants are the messenger bird, the gear and the seven bells.
const GLAZE=preload("res://artifacts/clerestory.gdshader")
const GLASS=["glass_dove","glass_wheel","glass_chime"]
const PALETTES=[
 ["102448","154573","1886a4","6cced7","ed8e26","df3823",.984],
 ["300f26","70182d","c23c23","e49847","fcac36","e32513",1.078],
 ["0d1c41","1d426d","168989","56dbbe","f0ae37","f75123",1.122]]
const TONES=["lower","middle","upper","clear","gold","sparks"]
static var _surfaces:Dictionary={}
static var _meshes:Dictionary={}
var _groups:Dictionary={}

static func _material(variant:int)->ShaderMaterial:
 if _surfaces.has(variant):return _surfaces[variant]
 var mat=ShaderMaterial.new()
 mat.shader=GLAZE
 for row in [["stone_diff","mossy_sandstone","diff"],["stone_nor","mossy_sandstone","nor_gl"],
   ["stone_arm","mossy_sandstone","arm"],["tarnish","lichen_rock","diff"],["relief","lichen_rock","nor_gl"]]:
  mat.set_shader_parameter(row[0],load("res://nature/%s/%s_%s_1k.jpg"%[row[1],row[1],row[2]]))
 var palette=PALETTES[variant]
 for i in TONES.size():mat.set_shader_parameter(TONES[i],Color(palette[i]))
 mat.set_shader_parameter("transmission",palette[6])
 _surfaces[variant]=mat
 return mat

static func _asset(key:String)->Mesh:
 if _meshes.has(key):return _meshes[key]
 var path="res://artifacts/"+key+".glb"
 if not ResourceLoader.exists(path):return null
 var model:Node3D=load(path).instantiate()
 var part:MeshInstance3D=model as MeshInstance3D
 if not part:
  var children=model.find_children("*","MeshInstance3D",true,false)
  if not children.is_empty():part=children[0] as MeshInstance3D
 if part:_meshes[key]=part.mesh
 model.free()
 return _meshes.get(key)

func place(kind:String,pos:Vector3,yaw:float,scale_float:float,variant:int=0)->void:
 if scale_float<=0. or kind not in ["glass","gatehouse","lancet","belfry"]:return
 variant=clampi(variant,0,2)
 var cell_size:=19. if kind=="glass" else 25.
 var sector:=Vector2i(floori(pos.x/cell_size),floori(pos.z/cell_size))
 var entry:=[kind,variant,sector,scale_float>=1.48]
 if not _groups.has(entry):_groups[entry]=[]
 var sides:=1 if kind=="glass" else (4 if kind=="belfry" else 2)
 for face in sides:
  var basis:=Basis(Vector3.UP,yaw+face*TAU/sides).scaled(Vector3.ONE*scale_float)
  _groups[entry].append(Transform3D(basis,pos))

func build()->void:
 for key in _groups:
  var kind:String=key[0]
  var variant:int=key[1]
  var file:String=GLASS[variant] if kind=="glass" else kind+"_crown"
  var model=_asset(file)
  if model==null:continue
  var parts:Array=_groups[key]
  var multi=MultiMesh.new()
  multi.transform_format=MultiMesh.TRANSFORM_3D
  multi.mesh=model
  multi.instance_count=parts.size()
  for i in parts.size():multi.set_instance_transform(i,parts[i])
  var group=MultiMeshInstance3D.new()
  group.name=file
  group.multimesh=multi
  group.material_override=_material(variant)
  group.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  group.lod_bias=.84
  group.visibility_range_end=(49. if key[3] else 36.) if kind=="glass" else 52.
  if kind=="lancet":group.visibility_range_end=32.
  group.visibility_range_end_margin=2.4
  add_child(group)
 _groups.clear()

