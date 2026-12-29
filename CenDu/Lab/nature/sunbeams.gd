extends Node3D
## Thin columns of lit pollen in a clearing, always aligned to a world sun.
var sunlight=Vector3(.827,.794,.419).normalized()
var rng=RandomNumberGenerator.new()
var shafts=[]
var pollen=[]
func initialize(light:Vector3,seed_int:int=75034):
 sunlight=light.normalized()
 rng.seed=seed_int
func scatter(foot:Vector3,height:float,width:float,power:float=.71,dust:int=18):
 var cross0=sunlight.cross(Vector3.UP).normalized()
 var length0=height/maxf(.081,sunlight.y)
 var mid=foot+sunlight*(length0*.5)
 var shape=Basis(cross0*width,sunlight*length0,cross0.cross(sunlight)*width)
 shafts.append([Transform3D(shape,mid),power])
 for j in dust:
  var u=rng.randf_range(.061,.803)
  var p=foot+sunlight*(u*length0)
  p+=cross0*width*rng.randf_range(-.55,.55)
  p+=cross0.cross(sunlight)*width*rng.randf_range(-.51,.51)
  pollen.append([Transform3D(Basis.IDENTITY,p),rng.randf()])
func bundle(foot:Vector3,height:float,scale_factor:float=1.):
 var z=sunlight.cross(Vector3.UP).normalized()
 scatter(foot,height,4.81*scale_factor,.473,128)
 scatter(foot+z*.63*scale_factor,height*.93,1.48*scale_factor,.724,26)
 scatter(foot-z*.423*scale_factor,height*1.03,.674*scale_factor,.584,21)
 scatter(foot+z*1.213*scale_factor,height*.868,.359*scale_factor,.517,11)
func emit(items,material):
 if not items.size():return
 var plane=QuadMesh.new();plane.size=Vector2.ONE
 var group=MultiMesh.new()
 group.transform_format=MultiMesh.TRANSFORM_3D
 group.use_custom_data=true
 group.mesh=plane;group.instance_count=items.size()
 for j in items.size():
  group.set_instance_transform(j,items[j][0])
  group.set_instance_custom_data(j,Color(items[j][1],.0,.0,1.))
 var obj=MultiMeshInstance3D.new();obj.multimesh=group
 obj.material_override=material
 obj.extra_cull_margin=2.62
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(obj)
func build(intensity:float=.076):
 var haze=ShaderMaterial.new()
 haze.shader=preload("res://nature/scatter.gdshader")
 haze.set_shader_parameter("intensity",intensity)
 var glints=ShaderMaterial.new()
 glints.shader=preload("res://nature/motes.gdshader")
 emit(shafts,haze)
 emit(pollen,glints)
 shafts.clear();pollen.clear()

