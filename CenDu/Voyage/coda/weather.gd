## Three lightweight layers separate reflected, primary and foreground geometry.
extends Node3D
const SKY=preload("res://coda/horizon.gdshader")
const SEAS=preload("res://coda/water.gdshader")
const HAZE=preload("res://coda/breath.gdshader")
const WINGS=preload("res://coda/farwings.gdshader")
const LENS=preload("res://coda/distance.gdshader")
const CLOTH=preload("res://coda/Weather.png")
var gallery:SubViewport
var lens:Camera3D
var mirror:SubViewport
var reflection:Camera3D
var backdrop:MeshInstance3D
var soft:=true
var aperture:=.00528
var falloff:=.954
var ocean:=ShaderMaterial.new()
var sky:=ShaderMaterial.new()
var wind:=ShaderMaterial.new()
var weather:Environment
var key:=DirectionalLight3D.new()
var horizontal:=MeshInstance3D.new()
var meadow:MeshInstance3D
var phase_materials:Array=[]
var floating:Array=[]
var mists:Array=[]
var reflections:=true
var vertical:=true
var mist:=true
var night:=false
var grade:=2
var latest:Dictionary={}
func setup(view:SubViewport,camera:Camera3D,dark:bool,quality:int):
 gallery=view
 lens=camera
 night=dark
 grade=quality
 horizon()
 sea()
 if not night:birds()
 cloudbanks()
 if grade>=2:install_reflection()
func horizon():
 var stage:=WorldEnvironment.new()
 weather=Environment.new()
 weather.background_mode=Environment.BG_COLOR
 weather.background_color=Color("243047") if night else Color("ebb181")
 weather.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 weather.ambient_light_color=Color("7995c7") if night else Color("bfd8eb")
 weather.ambient_light_energy=.337 if night else .545
 weather.tonemap_mode=Environment.TONE_MAPPER_ACES
 weather.tonemap_exposure=1.074
 weather.tonemap_white=5.5
 weather.fog_enabled=true
 weather.fog_mode=Environment.FOG_MODE_DEPTH
 weather.fog_depth_begin=5.63
 weather.fog_depth_end=192. if night else 185.
 weather.fog_depth_curve=1.252
 weather.fog_density=.604 if night else .711
 weather.fog_light_color=Color("50658d") if night else Color("eabf91")
 weather.fog_light_energy=.658 if night else .893
 weather.fog_sky_affect=.0
 stage.environment=weather
 add_child(stage)
 add_child(key)
 key.name="The last light" if night else "First dawn"
 key.light_color=Color("9cb9e3") if night else Color("ffd39a")
 key.light_energy=.576 if night else 1.157
 key.shadow_enabled=grade>0
 key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 key.directional_shadow_max_distance=19.8
 key.directional_shadow_fade_start=.79
 key.shadow_normal_bias=.53
 key.shadow_bias=.024
 key.shadow_opacity=.85 if night else .976
 key.shadow_blur=1.168
 var glimmer:=DirectionalLight3D.new()
 add_child(glimmer)
 glimmer.look_at(Vector3(-.571,-.23,-.363),Vector3.UP)
 glimmer.light_color=Color("f9af6c") if night else Color("ffecdd")
 glimmer.light_energy=.097 if night else .132
 glimmer.light_cull_mask=4
 var shroud:=SphereMesh.new()
 shroud.radius=277.
 shroud.height=554.
 shroud.radial_segments=28
 shroud.rings=14
 sky.shader=SKY
 sky.set_shader_parameter("weather",CLOTH)
 sky.set_shader_parameter("night",night)
 phase_materials.append(sky)
 var field:=MeshInstance3D.new()
 field.mesh=shroud
 field.name="The tide horizon"
 field.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 field.material_override=sky
 add_child(field)
func sea():
 var point:=PackedVector3Array()
 var index:=PackedInt32Array()
 var n:=156 if grade>0 else 86
 var m:=116 if grade>0 else 72
 for j in m+1:
  var v:float=2.*float(j)/m-1.
  var z:float=v*(9.316+pow(absf(v),3.26)*177.)+30.
  for i in n+1:
   var u:float=2.*float(i)/n-1.
   var x:float=u*(12.+pow(absf(u),3.31)*182.)
   point.push_back(Vector3(x,.0,z))
   if i>0 and j>0:
    var k=point.size()-1
    index.append_array(PackedInt32Array([k-n-2,k-n-1,k,k,k-1,k-n-2]))
 var source:=[]
 source.resize(Mesh.ARRAY_MAX)
 source[Mesh.ARRAY_VERTEX]=point
 source[Mesh.ARRAY_INDEX]=index
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,source)
 ocean.shader=SEAS
 ocean.set_shader_parameter("weather",CLOTH)
 ocean.set_shader_parameter("night",night)
 phase_materials.append(ocean)
 horizontal.name="Tide"
 horizontal.extra_cull_margin=2.
 horizontal.layers=2
 horizontal.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 horizontal.material_override=ocean
 horizontal.mesh=mesh
 add_child(horizontal)

func install_reflection():
 # Reflect the visible stone, timber and sky. Explicitly exclude the
 # receiving plane to avoid ever sampling a surface into itself.
 mirror=SubViewport.new()
 mirror.name="Window reflection"
 mirror.handle_input_locally=false
 mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
 mirror.msaa_3d=Viewport.MSAA_DISABLED
 add_child(mirror)
 reflection=Camera3D.new()
 mirror.add_child(reflection)
 reflection.cull_mask=5
 reflection.near=.08
 reflection.far=445.
 reflection.current=true
 if night:install_focus()
 resize()
func install_focus():
 # The letter is <1 m from the camera and the nearest street is >26 m
 # away. Use that air gap instead of an extra full-resolution colour
 # buffer. The reflection target is idle for this shot and can be reused.
 backdrop=MeshInstance3D.new()
 backdrop.name="Windows beyond the lift"
 backdrop.layers=8
 backdrop.position=Vector3(.0,.0,-10.21)
 var plane:=QuadMesh.new()
 plane.size=Vector2(32.,21.)
 var dof:=ShaderMaterial.new()
 dof.shader=LENS
 backdrop.material_override=dof
 backdrop.mesh=plane
 backdrop.visible=false
 backdrop.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 lens.add_child(backdrop)

func set_focus(use:bool):
 lens.cull_mask=12 if use else 7
 if not backdrop:return
 var dof:ShaderMaterial=backdrop.material_override
 backdrop.visible=use
 if not use:
  reflection.cull_mask=5
  dof.set_shader_parameter("beyond",null)
  return
 reflection.cull_mask=3
 reflection.global_transform=lens.global_transform
 reflection.fov=lens.fov
 reflection.force_update_transform()
 reflection.reset_physics_interpolation()
 dof.set_shader_parameter("beyond",mirror.get_texture())
 dof.set_shader_parameter("aperture",aperture)
 dof.set_shader_parameter("falloff",falloff)
 mirror.render_target_update_mode=SubViewport.UPDATE_ONCE

func resize():
 if not mirror:return
 var width=clampi(roundi(float(gallery.size.x)*.364),260,636)
 mirror.size=Vector2i(width,roundi(float(width)*float(gallery.size.y)/float(gallery.size.x)))
func pose_reflection(d:Dictionary):
 var can_draw=reflections and mirror!=null and d.shot!=2 and (not night or d.shot==1)
 var close=soft and backdrop!=null and d.shot==2
 set_focus(close)
 horizontal.visible=night or d.shot!=2
 ocean.set_shader_parameter("mirror",can_draw)
 if not can_draw:
  if mirror:
   if not close:mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
   ocean.set_shader_parameter("harbour",null)
  return
 reflection.cull_mask=5
 var p:Vector3=d.eye
 var q:Vector3=d.focus
 p.y=d.tide*2.-p.y
 q.y=d.tide*2.-q.y
 reflection.global_position=p
 reflection.look_at(q,Vector3.UP)
 reflection.fov=lens.fov
 reflection.force_update_transform()
 reflection.reset_physics_interpolation()
 mirror.render_target_update_mode=SubViewport.UPDATE_ONCE
 ocean.set_shader_parameter("harbour",mirror.get_texture())
 ocean.set_shader_parameter("reverse_vertical",vertical)
func gauze(parent:Node3D,centre:Vector3,span:Vector2,mode:int,strength:float,layer:=6)->MeshInstance3D:
 var m:=ShaderMaterial.new()
 m.shader=HAZE
 m.render_priority=layer
 m.set_shader_parameter("weather",CLOTH)
 m.set_shader_parameter("night",night)
 m.set_shader_parameter("mode",mode)
 m.set_shader_parameter("alpha",strength)
 phase_materials.append(m)
 var item:=MeshInstance3D.new()
 parent.add_child(item)
 item.layers=2 if mode==1 else 4
 item.name=["Steam","Sea mist","Lantern bloom"][mode]
 item.position=centre
 item.scale=Vector3(span.x,span.y,1.)
 item.material_override=m
 item.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 item.mesh=QuadMesh.new()
 item.extra_cull_margin=1.8
 return item
func cloudbanks():
 var rand:=RandomNumberGenerator.new()
 rand.seed=771014
 if night:
  for i in range(22 if grade else 10):
   var centre=Vector3(rand.randf_range(-36.,35.),rand.randf_range(3.41,8.17),rand.randf_range(12.,26.3))
   var width=rand.randf_range(12.,29.)
   var height=rand.randf_range(3.24,8.81)
   mists.append(gauze(self,centre,Vector2(width,height),1,.574,2))
  for j in range(8 if grade else 4):
   var site=Vector3(rand.randf_range(-4.,4.),rand.randf_range(3.64,6.13),rand.randf_range(31.,34.6))
   var size=Vector2(rand.randf_range(4.9,7.2),rand.randf_range(1.93,3.1))
   var veil=gauze(self,site,size,1,.638,3)
   mists.append(veil)
   floating.append(veil)
 else:
  for i in range(9 if grade else 4):
   var site=Vector3(rand.randf_range(-51.,42.),rand.randf_range(.307,1.91),rand.randf_range(1.48,11.))
   var size=Vector2(rand.randf_range(9.,26.),rand.randf_range(.81,3.47))
   mists.append(gauze(self,site,size,1,.264,2))
func birds():
 meadow=MeshInstance3D.new()
 var v:=PackedVector3Array()
 var c:=PackedColorArray()
 var h:=PackedVector2Array()
 var t:=PackedInt32Array()
 for i in range(13):
  var p=Vector3(-17.+1.68*i,4.51+.762*absf(6.-i)+1.102*sin(i*2.361),9.6+.843*i)
  for side in [-1.,1.]:
   var j=v.size()
   for k in range(8):
    var s=float(k)/7.
    var x=.06-.13*s+.033*sin(s*PI)
    var y=.121*sin(s*PI)-.076*pow(s,3.)
    var z=side*s*.427
    var width=(1.-s)*.135+.063*sin(s*PI)+.008
    v.push_back(p+Vector3(x,y,z))
    v.push_back(p+Vector3(x-width,y+.021*sin(s*PI),z))
    var bright=.916-.727*smoothstep(.7,.93,s)
    c.push_back(Color(bright,.0,.0,float(i)/13.))
    c.push_back(Color(bright*.83,.0,.0,float(i)/13.))
    h.push_back(Vector2(p.x,p.z))
    h.push_back(Vector2(p.x,p.z))
    if k>0:
     var q=j+k*2
     t.append_array(PackedInt32Array([q-2,q-1,q,q,q-1,q+1]))
 var arrays=[]
 arrays.resize(Mesh.ARRAY_MAX)
 arrays[Mesh.ARRAY_VERTEX]=v
 arrays[Mesh.ARRAY_COLOR]=c
 arrays[Mesh.ARRAY_INDEX]=t
 arrays[Mesh.ARRAY_TEX_UV2]=h
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 wind.shader=WINGS
 meadow.mesh=mesh
 meadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 meadow.material_override=wind
 meadow.extra_cull_margin=14.
 meadow.name="The first gulls"
 add_child(meadow)
 phase_materials.append(wind)
func seek(d:Dictionary):
 latest=d
 for m in phase_materials:m.set_shader_parameter("phase",d.phase)
 for v in mists:v.visible=mist and d.shot!=2
 for v in floating:v.visible=mist and d.shot==0
 sky.set_shader_parameter("sun",d.sun)
 ocean.set_shader_parameter("tide",d.tide)
 ocean.set_shader_parameter("landing",.0 if night else d.contact)
 ocean.set_shader_parameter("deck",d.landing)
 ocean.set_shader_parameter("sun",d.sun)
 ocean.set_shader_parameter("port_lights",d.wave)
 key.look_at(-Vector3(d.sun.x,.543 if night else .247,d.sun.z),Vector3.UP)
 key.force_update_transform()
 key.directional_shadow_max_distance=8.53 if d.shot==2 else (102. if night and d.shot==1 else 29.5)
 pose_reflection(d)
func _exit_tree():
 if is_instance_valid(backdrop):
  var dof:ShaderMaterial=backdrop.material_override
  dof.set_shader_parameter("beyond",null)
 if mirror:ocean.set_shader_parameter("harbour",null)

