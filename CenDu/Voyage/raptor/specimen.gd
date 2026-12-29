## Exhibition and airborne models share the rig axes and action names.
## All players are MANUAL. The caller owns the clock.
extends RefCounted

const FEATHER=preload("res://raptor/feather.gdshader")
const FLIGHT=preload("res://raptor/flight.gdshader")
const PUPIL_L=Vector3(.03709,.0422,.246827)
const PUPIL_R=Vector3(-.03709,.0422,.246827)
const CENTER=Vector3(.0,-.004,-.0485)
const WINGSPAN=1.692
const REST_BOX=AABB(Vector3(-.847,-.098,-.39),Vector3(1.694,.189,.683))
const AIR_BOX=AABB(Vector3(-.96,-.91,-.55),Vector3(1.92,1.82,1.09))
static var finishes:Dictionary={}
static var wing_paint:ShaderMaterial
static func create(clip:String="Soar")->Node3D:
 return _spawn("windfalcon",clip,true)
static func airborne(nearby:bool)->Node3D:
 return _spawn("slipstream" if nearby else "highwind","Passage",false)
static func _spawn(file:String,clip:String,detail:bool)->Node3D:
 var scene:PackedScene=load("res://raptor/"+file+".glb")
 var model:Node3D=scene.instantiate()
 var mesh:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
 var anim:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
 mesh.custom_aabb=AIR_BOX
 if detail:
  mesh.lod_bias=9.
  for i in mesh.mesh.get_surface_count():
   var original:BaseMaterial3D=mesh.mesh.surface_get_material(i)
   mesh.set_surface_override_material(i,_finish(original))
 else:
  if wing_paint==null:
   wing_paint=ShaderMaterial.new()
   wing_paint.shader=FLIGHT
  mesh.material_override=wing_paint
  mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 anim.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 for name in anim.get_animation_list():
  var a=anim.get_animation(name)
  if a.loop_mode!=Animation.LOOP_LINEAR:a.loop_mode=Animation.LOOP_LINEAR
 if anim.has_animation(clip):
  anim.play(clip)
  anim.seek(0.,true)
 return model
static func _finish(source:BaseMaterial3D)->ShaderMaterial:
 var key=source.resource_name
 if finishes.has(key):return finishes[key]
 var m=ShaderMaterial.new()
 m.resource_name=key
 m.shader=FEATHER
 var k={"Pupil":1,"Iris":2,"Shadow":3,"Horn":4}.get(key,0)
 var shine={"Pupil":.304,"Iris":.209,"Shine":.075,"Horn":.327,"Cere":.217,"Silk":.203}.get(key,.157)
 m.set_shader_parameter("part",k)
 m.set_shader_parameter("gloss",source.roughness)
 m.set_shader_parameter("shine",shine)
 m.set_shader_parameter("sheen",.048 if key in ["Plumes","Down","Vanes"] else .0)
 m.set_shader_parameter("emission",1. if key=="Shine" else .0)
 if source.albedo_texture:
  m.set_shader_parameter("grain",source.albedo_texture)
  m.set_shader_parameter("has_grain",true)
 finishes[key]=m
 return m
