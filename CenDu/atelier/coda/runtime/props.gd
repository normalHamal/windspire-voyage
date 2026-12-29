## Bind the authored table, hand-written post and three independent pieces
## of the hoist. Only the selected branch is loaded.
extends Node3D
const SURFACE=preload("res://coda/lacquer.gdshader")
const RIG=preload("res://coda/clockwork.gd")
const MORNING="res://coda/Dawn.glb"
const NIGHT="res://coda/Watch.glb"
var model:Node3D
var tray:Node3D
var car:Node3D
var wheel:Node3D
var cord:Node3D
var board:Node3D
var landing:Node3D
var weather
var night:=false
var cache:Dictionary={}
var lamps:Array=[]
var vapour:Array=[]
var grade:=2
func assign(stock:StandardMaterial3D)->ShaderMaterial:
 var label:=stock.resource_name.trim_prefix("Coda | ")
 if cache.has(label):return cache[label]
 var surface:=ShaderMaterial.new()
 surface.shader=SURFACE
 surface.resource_name=stock.resource_name
 var height=.000284
 var gain=1.
 match label:
  "sail","rope","velvet":height=.0016
  "map":height=.000711;gain=.731
  "cedar","pearwood":height=.00212;gain=.924
  "plaster":height=.0086
  "copper","brass","iron":height=.0028;gain=1.253
  "bread":height=.00189;gain=1.051 if night else .912
  "peel","leaves":height=.0012;gain=1.064
  "enamel","tea":height=.00004
 if stock.albedo_texture:
  surface.set_shader_parameter("swatch",stock.albedo_texture)
  surface.set_shader_parameter("mapped",true)
 surface.set_shader_parameter("metal",stock.metallic)
 surface.set_shader_parameter("rough",stock.roughness)
 surface.set_shader_parameter("midnight",night)
 surface.set_shader_parameter("luminous",label=="lamp")
 surface.set_shader_parameter("letter",label=="message")
 surface.set_shader_parameter("woven",label in ["sail","map","velvet","rope"])
 surface.set_shader_parameter("painted",label in ["map","message","paper","enamel","bread"])
 surface.set_shader_parameter("gain",gain)
 surface.set_shader_parameter("relief",height if grade else .0)
 cache[label]=surface
 return surface

func glow(parent:Node3D,p:Vector3,size:float,charge:float,reach:float,shade:Color):
 var strength=.226 if night else .073
 var q=weather.gauze(parent,p,Vector2(size,size),2,strength,5)
 if grade==0:q.visible=false
 if charge<=0.:return
 var light:=OmniLight3D.new()
 parent.add_child(light)
 light.position=p
 light.light_color=shade
 light.light_energy=charge
 light.light_cull_mask=4
 light.omni_attenuation=1.088
 light.omni_range=reach
 light.shadow_enabled=false
 lamps.append([light,charge,float(lamps.size())*.763])
func steam(parent:Node3D,where:Vector3,scale_factor:float,strength:float):
 var size=Vector2(.138,.213)*scale_factor
 var source=weather.gauze(parent,where+Vector3(.0,size.y*.496,.0),size,0,strength,7)
 vapour.append(source)
func setup(sky,dark:bool,quality:int)->bool:
 weather=sky
 night=dark
 grade=quality
 var path=NIGHT if night else MORNING
 if not ResourceLoader.exists(path):return false
 var prefab=load(path)
 if prefab==null:return false
 model=prefab.instantiate()
 add_child(model)
 position=RIG.ORIGIN
 for mesh:MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
  mesh.layers=4
  for i in mesh.mesh.get_surface_count():
   var stock=mesh.mesh.surface_get_material(i) as StandardMaterial3D
   if stock:mesh.set_surface_override_material(i,assign(stock))
 if night:
  tray=model.find_child("Cargo",true,false)
  cord=model.find_child("Ropes",true,false)
  car=model.find_child("Carrier",true,false)
  wheel=model.find_child("Wheel",true,false)
  if not tray or not car or not wheel or not cord:return false
  glow(tray,Vector3(.404,.557,-.113),.58,.739,1.107,Color("ffbf70"))
  glow(car,Vector3(-.901,1.779,-.457),.95,.874,2.827,Color("ffb362"))
  glow(car,Vector3(.901,1.779,-.457),.95,.346,1.96,Color("ffad5a"))
  # A small bounce from the reading side helps keep the ink legible.
  var light:=OmniLight3D.new()
  car.add_child(light)
  light.position=Vector3(-.228,.946,.327)
  light.light_color=Color("ffdbac")
  light.light_energy=.343
  light.omni_attenuation=.737
  light.omni_range=1.35
  light.light_cull_mask=4
  for i in [-1.,1.]:
   for k in [-1.,1.]:
    glow(self,Vector3(1.729*i,RIG.RISE+1.351,2.371*k),1.53,.0,1.,Color.WHITE)
  steam(tray,Vector3(-.301,.777,-.028),.874,.481)
  steam(tray,Vector3(-.152,.711,.101),.927,.451)
  steam(tray,Vector3(-.059,.729,.018),.813,.391)
 else:
  board=model.find_child("FirstBreakfast",true,false)
  landing=model.find_child("FirstLanding",true,false)
  if not board or not landing:return false
  steam(board,Vector3(-.681,.056,.249),.857,.419)
  steam(board,Vector3(.492,.056,-.426),.81,.277)
  steam(board,Vector3(.749,.056,.386),.886,.412)
  steam(board,Vector3(.511,.145,-.265),1.18,.341)
  glow(landing,Vector3(3.272,1.874,-3.381),.518,.0,.0,Color.WHITE)
 return true

func seek(d:Dictionary):
 if not night and grade>=2 and d.shot<2:
  for swatch in cache.values():swatch.set_shader_parameter("waterline",d.tide)
 if night:
  car.position.y=d.lift
  cord.position.y=d.lift+3.055
  cord.scale.y=maxf(.071,RIG.AXLE-cord.position.y)
  wheel.rotation.x=d.wheel
  for entry in lamps:
   entry[0].light_energy=entry[1]*(1.+.043*sin(entry[2]+d.phase*TAU*3.)+.023*cos(entry[2]*3.31+d.phase*TAU*7.))
 else:
  position.y=d.landing
 for item in vapour:item.visible=grade!=0 and d.shot!=0

