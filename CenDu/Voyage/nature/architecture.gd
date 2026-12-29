extends Node3D
## Modular gate, tower, embankment and courtyard dressing in a Y-up metric frame.
const Masonry=preload("res://nature/masonry.gd")
const RELIC=preload("res://nature/relic.gdshader")
## A subscriber can construct matching colliders before batching.
signal placed(label:String,geometry:Mesh,poses:Array)
var samples={}
var batches={}
var materials={}
var collections={}
func finish_wood(color,old,metal,rough,wear,scale0,strength,cylinder=false):
 var m=ShaderMaterial.new();m.shader=RELIC
 var path="res://nature/lichen_rock/lichen_rock_"
 if metal<.01:path="res://nature/dark_wooden_planks/dark_wooden_planks_"
 m.set_shader_parameter("patina_diff",load(path+"diff_1k.jpg"))
 m.set_shader_parameter("patina_nor",load(path+"nor_gl_1k.jpg"))
 m.set_shader_parameter("patina_arm",load(path+"arm_1k.jpg"))
 m.set_shader_parameter("fresh",Color(color))
 m.set_shader_parameter("aged",Color(old))
 m.set_shader_parameter("metal",metal);m.set_shader_parameter("gloss",rough)
 m.set_shader_parameter("wear",wear);m.set_shader_parameter("span",scale0)
 m.set_shader_parameter("strength",strength)
 m.set_shader_parameter("cylindrical",cylinder)
 return m
func finish(id):
 if id in materials:return materials[id]
 var mat
 match id:
  "ashlar":mat=Masonry.ashlar(3.11,Color(.83,.859,.858),.236)
  "stone":mat=Masonry.stone(2.11,Color(1.319,1.381,1.384),.146)
  "wall":mat=Masonry.wall(3.281,Color(.87,.94,.968),.242)
  "roof":mat=Masonry.tiles(2.9,Color(.519,.598,.642),.098)
  "ridge":mat=finish_wood("293537","596152",.09,.43,.73,.73,.341)
  "timber":mat=finish_wood("4b2a1e","856447",.0,.51,.867,1.23,.657)
  "ink":mat=finish_wood("191d20","685443",.68,.381,.85,.819,.327)
  "scarlet":mat=finish_wood("962d21","583227",.0,.379,.811,.78,.56)
  "lacquer":mat=finish_wood("6b2019","835037",.0,.29,.56,.916,.38)
  "brass":mat=finish_wood("f2c172","86613c",.829,.218,.76,.588,.193)
  "copper":mat=finish_wood("4d6962","366257",.637,.276,.85,.895,.267)
  "cloth":
   mat=ShaderMaterial.new()
   mat.shader=preload("res://nature/flag.gdshader")
   mat.set_shader_parameter("dye_noise",load("res://nature/lichen_rock/lichen_rock_diff_1k.jpg"))
  "embers":
   mat=StandardMaterial3D.new();mat.albedo_color=Color("ef6509")
   mat.emission_enabled=true;mat.emission=Color("ff4d0a");mat.emission_energy_multiplier=1.654
  "paper":
   mat=StandardMaterial3D.new();mat.albedo_color=Color("8d552e")
   mat.emission_enabled=true;mat.emission=Color("fb7726");mat.emission_energy_multiplier=.22
  "fire":
   mat=ShaderMaterial.new();mat.shader=preload("res://nature/paper_lantern.gdshader")
  _:mat=StandardMaterial3D.new()
 if mat is ShaderMaterial and mat.shader==Masonry.SURFACE:mat.set_shader_parameter("use_vertex_ao",true)
 materials[id]=mat
 return mat
func catalog(path):
 if path in collections:return
 var pack=load("res://nature/"+path+".glb").instantiate()
 var names=[]
 var nodes=pack.find_children("*","MeshInstance3D",true,false)
 if pack is MeshInstance3D:nodes.append(pack)
 for m in nodes:
  var id0=str(m.name)
  var parts=id0.split("_")
  var prefix=path if parts.size()==1 else parts[0]
  var id=prefix+"_"+parts[-1]
  samples[id]=[m.mesh,parts[-1]]
  names.append(id)
 collections[path]=names
 pack.free()
func add_asset(key,slot,pose,shadow=true):
 catalog(key)
 for id in collections[key]:
  if slot!="" and not id.begins_with(slot+"_"):continue
  var group=[id,shadow]
  if not batches.has(group):batches[group]=[]
  batches[group].append(pose)
func gate(pos,yaw,scale_factor=1.):
 add_asset("gate","",Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_factor),pos))
func tower(pos,yaw,scale_factor=1.,cast=false,far=false):
 add_asset("watchtower" if far else "tower","",Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_factor),pos),cast)
func passage(pos,yaw,scale_factor=1.,cast=true):
 add_asset("passage","",Transform3D(Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_factor),pos),cast)
func fixture(slot,pos,yaw=.0,scale_factor=1.,cast=true):
 var size=scale_factor if scale_factor is Vector3 else Vector3.ONE*scale_factor
 add_asset("fixtures",slot,Transform3D(Basis(Vector3.UP,yaw)*Basis.from_scale(size),pos),cast)
func build():
 for key in batches:
  var set=batches[key]
  var id=key[0];var src=samples[id]
  placed.emit(id,src[0],set)
  var obj
  if set.size()==1:
   obj=MeshInstance3D.new();obj.mesh=src[0];obj.transform=set[0]
  else:
   var mm=MultiMesh.new()
   mm.transform_format=MultiMesh.TRANSFORM_3D
   mm.mesh=src[0];mm.instance_count=set.size()
   for j in set.size():mm.set_instance_transform(j,set[j])
   obj=MultiMeshInstance3D.new();obj.multimesh=mm
  obj.material_override=finish(src[1])
  obj.name=id
  if not key[1]:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(obj)
 batches.clear()

