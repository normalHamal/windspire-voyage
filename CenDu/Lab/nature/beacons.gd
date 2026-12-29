extends Node3D
## Small camera-facing halos around the meshes, with one local light for
## the near coals. Visibility fades by distance per camera, also in split view.
const GLOW=preload("res://nature/glare.gdshader")
var batches={}
var lights=[]
func flare(pos,size=2.,hot=false):
 if not batches.has(hot):batches[hot]=[]
 var w=Vector3(size,size if not hot else size*1.117,size)
 batches[hot].append(Transform3D(Basis.from_scale(w),pos))
func firelight(pos,energy:float=.91,radius:float=3.11):
 var light=OmniLight3D.new();light.name="Hearth"
 light.light_color=Color("ff8d3d")
 light.light_energy=energy
 light.omni_range=radius;light.omni_attenuation=1.147
 light.light_specular=.84;light.position=pos
 light.distance_fade_enabled=true
 light.distance_fade_begin=15.4;light.distance_fade_length=6.97
 add_child(light)
 lights.append([light,energy,pos.x+pos.z*.47])
func build():
 for hot in batches:
  var items=batches[hot]
  var mat=ShaderMaterial.new()
  mat.shader=GLOW
  mat.set_shader_parameter("hue",Color("ff7222" if hot else "ff9435"))
  mat.set_shader_parameter("bloom",.384 if hot else .34)
  mat.set_shader_parameter("strength",.399 if hot else .342)
  mat.set_shader_parameter("flames",1.31 if hot else .0)
  var plane=QuadMesh.new();plane.size=Vector2.ONE
  var mm=MultiMesh.new()
  mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=plane;mm.instance_count=items.size()
  for i in items.size():mm.set_instance_transform(i,items[i])
  var obj=MultiMeshInstance3D.new()
  obj.multimesh=mm;obj.material_override=mat
  obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  obj.extra_cull_margin=2.
  add_child(obj)
  if hot:embers(items)
 batches.clear()
func embers(fires):
 var random=RandomNumberGenerator.new();random.seed=8433
 var plane=QuadMesh.new();plane.size=Vector2.ONE
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=plane;mm.use_custom_data=true;mm.instance_count=21*fires.size()
 var index=0
 for lamp in fires:
  var size0=lamp.basis.x.length()
  var p=lamp.origin-Vector3.UP*size0*.161
  for j in 21:
   mm.set_instance_transform(index,Transform3D(Basis.IDENTITY,p))
   mm.set_instance_custom_data(index,Color(random.randf(),random.randf(),random.randf(),random.randf()))
   index+=1
 var mat=ShaderMaterial.new()
 mat.shader=preload("res://nature/embers.gdshader")
 var obj=MultiMeshInstance3D.new()
 obj.multimesh=mm;obj.material_override=mat
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.extra_cull_margin=2.6
 add_child(obj)
func advance(t):
 for item in lights:
  var drift=t+item[2]
  item[0].light_energy=item[1]*(1.+.126*sin(3.317*drift)+.089*cos(11.41*drift))

