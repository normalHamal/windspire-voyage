## The theatre has a private World3D and a single physical seal. Its world
## transform comes from just one performer at a time during their common rest.
extends SubViewport
const Bearer=preload("res://invest_hero/bearer.gd")
const Witness=preload("res://invest_resident/grantor.gd")
const Hall=preload("res://invest_hall/atrium.gd")
const Matrices=preload("res://signets/seals.gd")
const CameraRoll=preload("res://invest/angles.gd")
const HINGE:=3.5
const REST:=Vector3(-.083,1.171,.0)
var region:=""
var hairstyle:=0
var high:=false
var defocus:=true
var lens:=Camera3D.new()
var filter:MeshInstance3D
var iris:=ShaderMaterial.new()
var courier:=Bearer.new()
var resident:=Witness.new()
var place:=Hall.new()
var seal:Node3D
var roll
var world:=preload("res://desk/panes.gd").new()
var key_light:DirectionalLight3D
var lamps:=[]
var actual:=-1.
func setup(key:String,style:int,resolution:Vector2i,quality:int=1):
 region=key
 hairstyle=style
 high=quality>0
 own_world_3d=true
 size=resolution
 render_target_update_mode=UPDATE_ALWAYS
 render_target_clear_mode=CLEAR_MODE_ALWAYS
 msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 positional_shadow_atlas_size=0
 add_child(place)
 place.setup(key)
 add_child(resident)
 resident.setup(key)
 add_child(courier)
 courier.setup(key,style)
 seal=Matrices.create(key)
 add_child(seal)
 illuminate()
 add_child(lens)
 lens.near=.012
 lens.far=96.
 lens.current=true
 if high:
  filter=MeshInstance3D.new()
  var quad:=QuadMesh.new()
  quad.size=Vector2(2.,2.)
  filter.mesh=quad
  filter.position.z=-.22
  filter.extra_cull_margin=2.
  filter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  iris.shader=preload("res://photo/diaphragm.gdshader")
  iris.render_priority=-121
  filter.material_override=iris
  lens.add_child(filter)
 roll=CameraRoll.new(self)
 roll.move(.0)

func sun(source:Vector3,tint:String,strength:float,cast:bool)->DirectionalLight3D:
 var body:=DirectionalLight3D.new()
 body.light_color=Color(tint)
 body.light_energy=strength
 body.shadow_enabled=cast
 if cast:
  body.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  body.directional_shadow_max_distance=5.91
  body.shadow_normal_bias=.41
  body.shadow_bias=.04
  body.shadow_blur=1.167
 add_child(body)
 body.look_at(-source)
 lamps.append(body)
 return body

func illuminate():
 var atmosphere:=Environment.new()
 atmosphere.background_mode=Environment.BG_SKY
 world.level=Sky.RADIANCE_SIZE_128
 atmosphere.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 atmosphere.ambient_light_color=Color("c4d6e2")
 atmosphere.ambient_light_energy=.425
 atmosphere.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 atmosphere.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 atmosphere.tonemap_white=3.03
 atmosphere.tonemap_exposure=1.046
 world.environment=atmosphere
 add_child(world)
 key_light=sun(Vector3(-.867,.736,-1.049),"ffe9d9",.657,high)
 sun(Vector3(.26,.43,-.51),"c1d7f8",.431,false)
 sun(Vector3(-.252,.534,.871),"ffe2c3",.913,false)

func position_at(t:float):
 if actual==t:return
 actual=t
 place.seek(t)
 resident.seek(t)
 courier.seek(t)
 seal.transform=resident.die() if t<HINGE else courier.die()
func seek(t:float):
 roll.move(clampf(t,.0,CameraRoll.LENGTH))
func finish():
 render_target_update_mode=UPDATE_DISABLED
 roll=null
