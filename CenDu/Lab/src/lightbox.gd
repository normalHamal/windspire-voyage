extends Node3D

var env := Environment.new()
var backdrop: MeshInstance3D
var shadow: MeshInstance3D
var floor_plate:=MeshInstance3D.new()
var key: DirectionalLight3D

func lighting(dir: Vector3, color: String, strength: float, cast=false) -> DirectionalLight3D:
 var light=DirectionalLight3D.new()
 add_child(light)
 light.position=dir
 light.look_at(Vector3.ZERO,Vector3.UP)
 light.light_color=Color(color)
 light.light_energy=strength
 light.shadow_enabled=cast
 light.directional_shadow_max_distance=5.3
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 light.shadow_normal_bias=2.04
 light.shadow_bias=0.069
 light.shadow_blur=1.7
 light.shadow_opacity=.611
 light.light_angular_distance=1.5
 return light

func setup(camera:Camera3D):
 var world=WorldEnvironment.new()
 add_child(world)
 world.environment=env
 env.background_mode=Environment.BG_SKY
 env.sky=Sky.new()
 var mat=ProceduralSkyMaterial.new()
 mat.sky_top_color=Color("#577994")
 mat.sky_horizon_color=Color("#ece6dc")
 mat.ground_horizon_color=Color("#9e8d76")
 mat.ground_bottom_color=Color("#1d2730")
 mat.sky_curve=.283
 mat.sun_angle_max=2.
 env.sky.sky_material=mat
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("#ccd9e6")
 env.ambient_light_energy=.38
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=1.025
 env.tonemap_white=5.
 key=lighting(Vector3(-2.81,1.82,2.84),"#ffe3c2",.842,true)
 lighting(Vector3(1.84,.09,2.69),"#b4e1ff",.374)
 lighting(Vector3(1.42,2.84,-2.13),"#9fd2ff",1.35)
 lighting(Vector3(-1.42,.63,-1.82),"#fb9f6b",.49)
 backdrop=MeshInstance3D.new()
 backdrop.mesh=QuadMesh.new()
 backdrop.mesh.size=Vector2(84,66)
 backdrop.material_override=ShaderMaterial.new()
 backdrop.material_override.shader=preload("res://shaders/sky.gdshader")
 backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 camera.add_child(backdrop)
 backdrop.position.z=-18.
 floor_plate.mesh=PlaneMesh.new()
 floor_plate.mesh.size=Vector2(10,10)
 floor_plate.material_override=ShaderMaterial.new()
 floor_plate.material_override.shader=preload("res://shaders/ground.gdshader")
 floor_plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(floor_plate)
 floor_plate.position.y=-.002
 shadow=MeshInstance3D.new()
 shadow.mesh=PlaneMesh.new()
 shadow.mesh.size=Vector2(1.81,1.384)
 var blob=GradientTexture2D.new()
 blob.gradient=Gradient.new()
 blob.gradient.offsets=PackedFloat32Array([0.,.29,.56,1.])
 blob.gradient.colors=PackedColorArray([Color(.01,.016,.019,.73),Color(.01,.016,.019,.456),Color(.01,.016,.019,.174),Color(.01,.016,.019,.0)])
 blob.fill=GradientTexture2D.FILL_RADIAL
 blob.fill_from=Vector2(.5,.5)
 blob.fill_to=Vector2(.5,1)
 blob.width=128;blob.height=128
 var dark=StandardMaterial3D.new()
 dark.albedo_texture=blob
 dark.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 dark.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 dark.render_priority=1
 shadow.material_override=dark
 shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 add_child(shadow)
 shadow.position=Vector3(.063,.0001,.037)


const SETUPS=[
 ["晴窗","608183","0e191f",["fff4e5","b7d6f5","b1ddff","f6b683"],[.711,.286,1.632,.642],"c4d4da",.364],
 ["秋照","975839","1b161b",["ffdeb8","be9a98","a3c8fb","ffc46b"],[.886,.167,1.43,1.102],"dbcfc3",.248],
 ["月色","485776","060d20",["b8d4ff","9bb9ec","91b1ff","ffd5a3"],[.639,.178,2.38,1.16],"a5bfdf",.329],
 ["柔光","8c979c","2b3139",["fff3ec","e8efff","c1dcff","fff1df"],[.565,.238,.894,.232],"dce4e4",.496]]
func set_mood(i):
 var s=SETUPS[i]
 var sheet=backdrop.material_override
 sheet.set_shader_parameter("focus_color",Color(s[1]))
 sheet.set_shader_parameter("rim_color",Color(s[2]))
 var suns=find_children("*","DirectionalLight3D",false,false)
 for j in suns.size():
  suns[j].light_color=Color(s[3][j]);suns[j].light_energy=s[4][j]
 env.ambient_light_color=Color(s[5])
 env.ambient_light_energy=s[6]

