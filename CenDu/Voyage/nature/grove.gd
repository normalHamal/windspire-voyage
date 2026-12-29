extends Node3D
## Meter-scale plants. Independent spatial cells allow hardware instancing and
## per-viewport distance culling to coexist in a large split-screen world.
const FOLIAGE=preload("res://nature/foliage.gdshader")
const GRASS=preload("res://nature/grass.gdshader")
const STEMS="res://nature/plants.glb"
const IVY="res://nature/ivy.glb"
const FERNS="res://nature/fern_02/fern_02_1k.gltf"
const STUMPS="res://nature/tree_stump_01/tree_stump_01_2k.gltf"
const STONES="res://nature/rock_moss_set_01/rock_moss_set_01_2k.gltf"
const STREAMS={
 "pine":["cedar/pine_tree_01_twig_","2k","dcefd6","96ae92",1.68,.27,.048],
 "cedar":["fir_tree_01/fir_tree_01_twig_","1k","cae5c2","a1b39f",1.346,.278,.045],
 "ash":["jacaranda_tree/jacaranda_tree_leaves_","1k","ffb342","cb3f14",2.353,.326,.062],
 "fern":["fern_02/textures/fern_02_","1k","f0efb7","88a67d",1.14,.426,.021],
 "ivy":["island_tree_02/island_tree_02_leaves_","1k","d4e273","70915e",1.417,.397,.037],
 "litter":["island_tree_02/island_tree_02_leaves_","1k","ffa537","a9391b",1.774,.51,.0]}
## Local transforms before cell rebasing, useful for colliders and clearance checks.
signal placed(label:String,geometry:Mesh,poses:Array)
var random=RandomNumberGenerator.new()
var cell_size:=18.
## Compact scans are baked from the originals by atelier/forest_lod.gd.
## Set compact=false before placing props for high-resolution close-ups.
var compact:=true
var cast:=true
var reach:=1.
var meshes={}
var groups={}
var surfaces={}
var loaded={}
func initialize(seed_int:int=53642):
 random.seed=seed_int
func fetch(path):
 if path in loaded:return
 if compact and path!=STEMS:
  var names=[]
  if path==STONES:
   for i in range(1,7):names.append("rock_moss_set_01_rock0"+str(i))
  if path==STUMPS:names.append("tree_stump_01")
  if path==FERNS:
   for tag in ["a","b","c","d"]:names.append("fern_02_"+tag)
  if names.size()>0 and ResourceLoader.exists("res://nature/lod/"+names[0]+".res"):
   for slot in names:meshes[slot]=load("res://nature/lod/"+slot+".res")
   loaded[path]=true
   return
 var scene=load(path).instantiate()
 var nodes=scene.find_children("*","MeshInstance3D",true,false)
 if scene is MeshInstance3D:nodes.append(scene)
 for obj in nodes:
  var label=str(obj.name)
  var lod="res://nature/lod/"+label+".res"
  if compact and label.ends_with("_wood") and ResourceLoader.exists(lod):meshes[label]=load(lod)
  else:meshes[label]=obj.mesh
 scene.free()
 loaded[path]=true
func typed(key):
 if key in surfaces:return surfaces[key]
 var m
 if STREAMS.has(key):
  var data=STREAMS[key]
  var prefix="res://nature/"+data[0]
  var suffix="_"+data[1]+".jpg"
  m=ShaderMaterial.new();m.shader=FOLIAGE
  m.set_shader_parameter("pigment",load(prefix+"diff"+suffix))
  m.set_shader_parameter("cutout",load(prefix.replace("/textures","")+"alpha"+suffix))
  m.set_shader_parameter("dawn",Color(data[2]))
  m.set_shader_parameter("dusk",Color(data[3]))
  m.set_shader_parameter("brightness",float(data[4]))
  m.set_shader_parameter("cutoff",float(data[5]))
  m.set_shader_parameter("wind",float(data[6]))
  m.set_shader_parameter("has_weights",key!="fern")
  m.set_shader_parameter("oblique",key not in ["fern","litter","ivy"])
  m.set_shader_parameter("needle_crop",key=="pine")
  m.set_shader_parameter("autumn",key in ["litter","ash"])
  if key in ["fern","pine"]:
   m.set_shader_parameter("veins",load(prefix+"nor_gl"+suffix))
  else:m.set_shader_parameter("micro",.0)
 elif key=="grass":
  m=ShaderMaterial.new();m.shader=GRASS
 elif key=="bark":
  m=StandardMaterial3D.new()
  m.albedo_texture=load("res://nature/japanese_cedar_bark/japanese_cedar_bark_diff_1k.jpg")
  m.albedo_color=Color(1.38,1.43,1.41)
  m.roughness_texture=load("res://nature/japanese_cedar_bark/japanese_cedar_bark_arm_1k.jpg")
  m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
  m.ao_enabled=true;m.ao_texture=m.roughness_texture
  m.normal_enabled=true
  m.normal_texture=load("res://nature/japanese_cedar_bark/japanese_cedar_bark_nor_gl_1k.jpg")
  m.normal_scale=.76
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  m.vertex_color_use_as_albedo=true
 elif key in ["stone","stump"]:
  var prefix="res://nature/rock_moss_set_01/textures/rock_moss_set_01_" if key=="stone" else "res://nature/tree_stump_01/textures/tree_stump_01_"
  m=StandardMaterial3D.new()
  m.albedo_texture=load(prefix+"diff_2k.jpg")
  m.roughness_texture=load(prefix+("rough_2k.jpg" if key=="stone" else "arm_2k.jpg"))
  m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
  if key=="stump":m.ao_enabled=true;m.ao_texture=m.roughness_texture
  m.normal_enabled=true
  m.normal_texture=load(prefix+"nor_gl_2k.jpg")
  m.normal_scale=.76;m.metallic_specular=.37
  m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  m.albedo_color=Color(.91,.99,.948)
 surfaces[key]=m
 return m
func deposit(id,kind,xform,max_distance,shadow=true):
 var origin=xform.origin
 var bucket=Vector2i(floori(origin.x/cell_size),floori(origin.z/cell_size))
 var key=[id,kind,bucket,cast and shadow,max_distance]
 if not groups.has(key):groups[key]=[]
 groups[key].append(xform)
func basis_for(scale_factor,a):
 var size=scale_factor if scale_factor is Vector3 else Vector3.ONE*scale_factor
 return Basis(Vector3.UP,a)*Basis.from_scale(size)
func rock(pos:Vector3,scale_factor=1.,yaw_rad=0.,variant:int=-1):
 fetch(STONES)
 var n=variant%6+1 if variant>=0 else random.randi_range(1,6)
 deposit("rock_moss_set_01_rock0"+str(n),"stone",Transform3D(basis_for(scale_factor,yaw_rad),pos),62.)
func fern(pos:Vector3,scale_factor=1.,yaw_rad=0.,variant:int=-1):
 fetch(FERNS)
 var v=variant%4 if variant>=0 else random.randi_range(0,3)
 deposit("fern_02_"+["a","b","c","d"][v],"fern",Transform3D(basis_for(scale_factor,yaw_rad),pos),29.)
func stump(pos:Vector3,scale_factor=1.,yaw_rad=0.):
 fetch(STUMPS)
 deposit("tree_stump_01","stump",Transform3D(basis_for(scale_factor,yaw_rad),pos),36.)
func pine(pos:Vector3,height_metres:float=11.,yaw_rad:float=0.,variant:int=-1):
 plant(pos,height_metres,yaw_rad,"pine",variant if variant>=0 else random.randi_range(0,1))
func cedar(pos:Vector3,height_metres:float=11.,yaw_rad:float=0.):
 plant(pos,height_metres,yaw_rad,"cedar",0)
func ash(pos:Vector3,height_metres:float=11.,yaw_rad:float=0.):
 plant(pos,height_metres,yaw_rad,"ash",0)
func plant(pos,height_metres,yaw_rad,kind,variant):
 fetch(STEMS)
 var name0=kind+"_"+str(variant%2)
 var w=random.randf_range(.89,1.22)
 var t=Transform3D(basis_for(Vector3(w,1.,w)*(height_metres/11.),yaw_rad),pos)
 deposit(name0+"_wood","bark",t,87.)
 deposit(name0+"_leaf",kind,t,87.)
func vine(pos:Vector3,scale_factor=1.,yaw_rad=.0,variant:int=-1):
 fetch(IVY)
 var id="vine_"+str(variant%2 if variant>=0 else random.randi_range(0,1))
 var pose=Transform3D(basis_for(scale_factor,yaw_rad),pos)
 deposit(id+"_stem","bark",pose,26.,false)
 deposit(id+"_leaf","ivy",pose,26.,false)
func grass(pos:Vector3,radius:float,n:int,size:float=1.):
 fetch(STEMS)
 for i in n:
  var a=random.randf_range(.0,TAU)
  var q=pos+Vector3(cos(a),.0,sin(a))*radius*sqrt(random.randf())
  var w=random.randf_range(.59,1.51)*size
  var v=random.randi_range(0,7)
  var key="grass_"+str(0 if v<4 else 1 if v==4 else 2)
  deposit(key,"grass",Transform3D(basis_for(w,a),q),23.,false)
func leaves(pos:Vector3,radius:float,n:int,size:float=1.,dense=false):
 fetch(STEMS)
 for i in n:
  var a=random.randf_range(.0,TAU)
  var q=pos+Vector3(cos(a),.0,sin(a))*radius*sqrt(random.randf())
  var w=random.randf_range(.61,1.17)*size
  var key="leaves_"+str(random.randi_range(0,1) if dense else random.randi_range(2,3))
  deposit(key,"litter",Transform3D(basis_for(w,a),q),21.,false)
func build():
 for item in groups:
  var id=item[0]
  if not meshes.has(id):
   push_error("Field mesh %s was not imported. Available: %s"%[id,meshes.keys()])
   continue
  var xforms=groups[item]
  placed.emit(id,meshes[id],xforms)
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=meshes[id]
  mm.instance_count=xforms.size()
  var p=item[2]
  var center=Vector3(p.x+.5,0.,p.y+.5)*cell_size
  for j in xforms.size():
   var pose=xforms[j]
   pose.origin-=center
   mm.set_instance_transform(j,pose)
  var node=MultiMeshInstance3D.new()
  node.multimesh=mm;node.position=center;node.name=id
  node.material_override=typed(item[1])
  node.visibility_range_end=item[4]*reach
  node.visibility_range_end_margin=2.7
  node.lod_bias=.87
  node.extra_cull_margin=.21
  if not item[3]:node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(node)
 groups.clear()

