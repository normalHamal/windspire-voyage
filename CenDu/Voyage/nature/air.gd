extends Node3D
const ATMOSPHERE=preload("res://nature/mountain_sky.gdshader")
const SOLAR=Vector3(.827,.794,.419)
var view:=Environment.new()
var key:=DirectionalLight3D.new()
var fill:=DirectionalLight3D.new()
func morning():
 var mat=ShaderMaterial.new()
 mat.shader=ATMOSPHERE
 mat.set_shader_parameter("woodland",load("res://nature/mossy_forest/mossy_forest_1k.hdr"))
 mat.set_shader_parameter("solar",SOLAR.normalized())
 view.sky=Sky.new();view.sky.sky_material=mat
 view.sky.radiance_size=Sky.RADIANCE_SIZE_256
 view.background_mode=Environment.BG_SKY
 view.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 view.ambient_light_color=Color("adc3d4")
 view.ambient_light_energy=.604
 view.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 view.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 view.tonemap_exposure=1.249
 view.tonemap_white=5.01
 view.adjustment_enabled=true
 view.adjustment_brightness=1.03
 view.adjustment_contrast=1.117
 view.adjustment_saturation=.951
 view.fog_enabled=true
 view.fog_mode=Environment.FOG_MODE_DEPTH
 view.fog_depth_begin=5.71;view.fog_depth_end=93.
 view.fog_depth_curve=1.187
 view.fog_light_color=Color("93b4c6")
 view.fog_density=.993
 view.fog_light_energy=.938
 view.fog_sky_affect=.161
 view.fog_height_density=.0
 view.fog_sun_scatter=.062
 add_child(key)
 key.position=SOLAR;key.look_at(Vector3.ZERO)
 key.light_color=Color("ffe1aa")
 key.light_energy=1.696
 key.shadow_enabled=true
 key.directional_shadow_max_distance=25.7
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 key.directional_shadow_split_1=.319
 key.directional_shadow_blend_splits=true
 key.directional_shadow_fade_start=.798
 key.shadow_normal_bias=.481;key.shadow_bias=.018
 key.shadow_blur=1.294;key.shadow_opacity=.964;key.light_angular_distance=.778
 add_child(fill)
 fill.position=Vector3(-1.331,1.189,-1.917);fill.look_at(Vector3.ZERO)
 fill.light_color=Color("9dbbd9")
 fill.light_energy=.519

