## Physical writing surface. All lengths, including the 48 mm impression, use metres.
extends Node3D
const Paper=preload("res://desk/stationery.gd")
const Wood=preload("res://desk/oak.gdshader")
const Soft=preload("res://desk/shade.gdshader")
const Panes=preload("res://desk/panes.gd")
const PAGE:=Vector3(.187,.0038,.006)
const TURN:=-.084
const BOX:=Vector3(-.142,.00162,-.007)
const POT:=Vector3(.038,.0,.042)
const COVER:=Vector3(.044,.0,-.051)
var sheet
var spot:Node3D
var stage:MeshInstance3D
var shade:MeshInstance3D
var soft:ShaderMaterial
var sizes:={}
var paint:={}
func colour(code:String,rough:=.72,metal:=.0)->StandardMaterial3D:
 var key:=[code,rough,metal]
 if not paint.has(key):
  var m:=StandardMaterial3D.new()
  m.albedo_color=Color(code)
  m.roughness=rough
  m.metallic=metal
  paint[key]=m
 return paint[key]
func patch(stock:int,l:String,r:String)->ShaderMaterial:
 var m:=ShaderMaterial.new()
 m.shader=Wood
 m.set_shader_parameter("stock",stock)
 m.set_shader_parameter("dark",Color(l))
 m.set_shader_parameter("high",Color(r))
 return m
func view(obj:Node3D,shape:Mesh,m:Material,point:Vector3,turn:=.0)->MeshInstance3D:
 var mesh:=MeshInstance3D.new()
 obj.add_child(mesh)
 mesh.mesh=shape
 mesh.position=point
 mesh.rotation.y=turn
 mesh.material_override=m
 return mesh
func cube(obj:Node3D,point:Vector3,extent:Vector3,m:Material,turn:=.0)->MeshInstance3D:
 if not sizes.has(extent):
  var shape:=BoxMesh.new()
  shape.size=extent
  sizes[extent]=shape
 return view(obj,sizes[extent],m,point,turn)
func post(obj:Node3D,bottom:Vector3,delta:Vector3,lo:float,hi:float,m:Material,segments:=20):
 var shape:=CylinderMesh.new()
 shape.top_radius=hi
 shape.bottom_radius=lo
 shape.height=delta.length()
 shape.radial_segments=segments
 shape.rings=1
 var part:=view(obj,shape,m,bottom+delta*.5)
 part.quaternion=Quaternion(Vector3.UP,delta.normalized())
 return part
func ambient(p:Vector3,span:Vector2,value:=.741,roll:=.56,roundness:=.0)->MeshInstance3D:
 var material:=ShaderMaterial.new()
 material.shader=Soft
 material.set_shader_parameter("strength",value)
 material.set_shader_parameter("extent",roll)
 material.set_shader_parameter("roundness",roundness)
 var shape:=PlaneMesh.new()
 shape.size=span
 var part:=view(self,shape,material,p)
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 return part
func sun(towards:Vector3,light:Color,weight:float,is_key:=false):
 var lamp:=DirectionalLight3D.new()
 add_child(lamp)
 lamp.light_color=light
 lamp.light_energy=weight
 lamp.look_at(towards,Vector3.UP)
 if is_key:
  lamp.shadow_enabled=true
  lamp.shadow_bias=.066
  lamp.shadow_normal_bias=1.43
  lamp.shadow_blur=1.78
  lamp.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  lamp.directional_shadow_max_distance=1.185
  lamp.directional_shadow_fade_start=.84
  lamp.light_angular_distance=1.55
 return lamp
func studio():
 var holder=Panes.new()
 var scene=Environment.new()
 scene.background_mode=Environment.BG_SKY
 scene.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 scene.ambient_light_color=Color("dddbe3")
 scene.ambient_light_energy=.32
 scene.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 scene.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 scene.tonemap_white=3.82
 scene.tonemap_exposure=1.055
 holder.environment=scene
 add_child(holder)
 sun(Vector3(.887,-.97,-.36),Color("ffdfb0"),1.06,true)
 sun(Vector3(-.67,-.62,.82),Color("cce8ff"),.53)
 sun(Vector3(.295,-.37,.928),Color("ffba71"),.21)
func brush():
 var pen:=Node3D.new()
 pen.position=Vector3(.309,.0079,-.044)
 pen.rotation.y=.312
 add_child(pen)
 var shaft:=colour("622d1a",.297)
 var ferrule:=colour("e4ab59",.265,.84)
 var horn:=colour("191c18",.247,.18)
 var ivory:=colour("e6d6b3",.53)
 var down:=Vector3.BACK
 post(pen,Vector3.FORWARD*.135,down*.228,.00615,.006,shaft)
 for spec in [[-.137,.021,.00672],[-.104,.0016,.00639],[-.109,.001,.00648],[.069,.033,.0075],[.059,.002,.00635]]:
  post(pen,down*float(spec[0]),down*float(spec[1]),spec[2],spec[2],horn)
 for t in [-.133,-.119,-.116,.064,.068,.076,.09,.1]:
  post(pen,down*t,down*.00117,.00766,.00766,ferrule)
 post(pen,down*.102,down*.0116,.00655,.007,ivory)
 post(pen,down*.1136,down*.014,.007,.0045,colour("8a7b61",.754))
 post(pen,down*.1276,down*.018,.0045,.00021,horn)
 for j in 29:
  var a:=TAU*j/29.
  var v:=Vector3(sin(a),cos(a),.0)
  post(pen,down*.111+v*.0069,down*.022-v*.0036,.00036,.00011,ivory if j%4!=0 else horn,5)

func lay(folio):
 sheet=folio
 studio()
 var walnut:=patch(0,"21110d","89472e")
 var indigo:=patch(1,"061f25","336269")
 var aged:=colour("af773b",.431,.714)
 cube(self,Vector3(0.,-.018,.0),Vector3(4.4,.036,4.28),walnut)
 for z in [-.398,-.197,.196,.397]:
  cube(self,Vector3(.0,.00014,z),Vector3(1.35,.00029,.00183),colour("1f130e"))
  cube(self,Vector3(.0,.00011,z+.0011),Vector3(1.35,.00025,.00051),colour("a86340"))
 # Hemmed woven runner, piqued with two brass threads at its right edge.
 cube(self,Vector3(-.328,.00081,.0),Vector3(.65,.00162,1.67),indigo)
 for x in [-.351,-.323,-.315,-.0244,-.019,-.0132,-.0112]:
  cube(self,Vector3(x,.00165,.0),Vector3(.00068,.00017,1.28),aged)
 for j in range(-16,17):
  cube(self,Vector3(-.335,.00169,.028*j),Vector3(.0104,.000193,.0104),aged,PI*.25)
  cube(self,Vector3(-.335,.00181,.028*j),Vector3(.0064,.000193,.0064),indigo,PI*.25)
 var under:=ambient(BOX+Vector3(.003,.00024,-.003),Vector2(.319,.194),.82,.764,.096)
 under.rotation.y=-.021
 ambient(POT+Vector3(.0,.00036,.0),Vector2.ONE*.091,.751,.604,1.)
 ambient(COVER+Vector3(.003,.00026,.0),Vector2.ONE*.089,.694,.569,1.)
 # A lightly staggered stack of deckle-edged envelopes and the top sheet.
 spot=Node3D.new()
 add_child(spot)
 spot.position=PAGE
 spot.rotation.y=TURN
 var drop:=ambient(Vector3(PAGE.x+.003,.00025,PAGE.z-.002),Vector2(.18,.23),.747,.869,.031)
 drop.rotation.y=TURN
 for i in 4:
  var paper:=colour(["89643c","e9c78a","b39774","ede1bc"][i],.929)
  var dir:=1. if i%2==0 else -1.
  cube(spot,Vector3(.00115*dir,-.003345+.000879*i,.00086*dir),Vector3(.154,.00085,.207),paper,.021*dir)
 var leaf:=PlaneMesh.new()
 leaf.size=Paper.METRES
 var face:=StandardMaterial3D.new()
 face.albedo_texture=sheet.get_texture()
 face.albedo_color=Color("d2cabb")
 face.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR
 face.roughness=.921
 face.metallic_specular=.168
 stage=view(spot,leaf,face,Vector3.ZERO)
 shade=ambient(PAGE+Vector3(.0,.00025,.0),Vector2.ONE*.077,.548,.22,1.)
 shade.visible=false
 soft=shade.material_override
 brush()
func drop_shadow(centre:Vector3):
 # Darken within 40 mm of either surface, only at the actual die location.
 var q:=spot.to_local(centre)
 var h:=q.y-.026
 var near:=absf(q.x)<.052 and absf(q.z)<.066 and h<.069
 var pad:=Vector2(centre.x-POT.x,centre.z-POT.z)
 var at_pad:=pad.length()<.0147 and centre.y<.09
 shade.visible=near or at_pad
 if not shade.visible:return
 shade.position=Vector3(centre.x,PAGE.y+.00026 if near else .0213,centre.z)
 var grow:=1.-clampf((h if near else centre.y-.047)/.068,.0,1.)
 soft.set_shader_parameter("strength",.435*grow)
 shade.scale=Vector3.ONE*(1.512-.648*grow)
func release():
 stage.material_override=null
 sheet=null

