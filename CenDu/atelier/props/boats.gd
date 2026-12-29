extends SceneTree
## Local boat study under the game's day and evening light. The old launch
## uses its previous shader and accessory meshes. Distributed assets never
## reference the comparison fixture or add a second camera to play.
const Air=preload("res://nature/air.gd")
const Highlands=preload("res://nature/highlands.gd")
const Brush=preload("res://world/brush.gd")
const Wares=preload("res://artifacts/wares.gd")
const Lake="""
shader_type spatial;
uniform sampler2D water:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec2 p;
void vertex(){
 p=VERTEX.xz;
 VERTEX.y+=sin(1.814*p.x+2.113*p.y+TIME)*.069+cos(3.491*p.x-p.y*2.391+TIME*1.319)*.029;
}
void fragment(){
 vec2 a=texture(water,p*.071+vec2(.039,-.071)*TIME).rg*2.-1.;
 vec2 b=texture(water,p*.113+vec2(-.061,.023)*TIME).rg*2.-1.;
 NORMAL=normalize(NORMAL+vec3(a*.239+b*.186,.0));
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
 ALBEDO=mix(vec3(.047,.202,.216),vec3(.209,.482,.551),rim);
 METALLIC=.369;ROUGHNESS=.292;SPECULAR=.51;
}
"""
var hall=Node3D.new()
var air=Air.new()
var camera=Camera3D.new()
var ridge
var brush
var packet
var views={}
var shots=[]
var label="ships"
var mode="near"
var taking=-1
var frame=0
var errors=0
var dim=false
var times=0.
func _init():call_deferred("setup")
func check(ok,item):
 if not ok:
  print("FAIL ",item);errors+=1
func inspect_weights(part,key):
 # Verify the imported streams too. UVs can be quantized by some importers.
 var streams=part.mesh.surface_get_arrays(0)
 var pos:PackedVector3Array=streams[Mesh.ARRAY_VERTEX]
 var pigment:PackedColorArray=streams[Mesh.ARRAY_COLOR]
 var wind:PackedVector2Array=streams[Mesh.ARRAY_TEX_UV]
 var ids:PackedInt32Array=streams[Mesh.ARRAY_INDEX]
 check(pos.size()==wind.size() and pos.size()==pigment.size(),key+" vertex streams")
 var box=part.get_aabb()
 var collapsed=0
 var broken=0
 var moving=0
 var clearance=1.
 for i in pos.size():
  if pigment[i].b<.5:continue
  var amplitude=Vector3(.022,Vector2(.012,.026).length(),Vector2(.112,.039).length())*wind[i].length()
  var margin=(pos[i]-box.position).min(box.end-pos[i])-amplitude
  clearance=minf(clearance,minf(margin.x,minf(margin.y,margin.z)))
  if amplitude.z>.012:moving+=1
 for j in range(0,ids.size(),3):
  var a:int=ids[j];var b:int=ids[j+1];var c:int=ids[j+2]
  if (pos[b]-pos[a]).cross(pos[c]-pos[a]).length_squared()<1e-17:collapsed+=1
  if absf(pigment[b].r-pigment[a].r)>.026 or absf(pigment[c].r-pigment[a].r)>.026:broken+=1
 print("Imported ",key," moving ",moving," clearance ",clearance," collapsed ",collapsed," families ",broken)
 check(clearance>.0,key+" culling bounds")
 check(moving>20,key+" wind UVs")
 check(collapsed==0,key+" triangle area after import")
 check(broken==0,key+" material family after import")
func setup():
 var args=OS.get_cmdline_user_args()
 if args.size()>0:label=args[0]
 if args.size()>1:mode=args[1]
 brush=Brush.new()
 root.add_child(hall)
 hall.add_child(air);air.morning()
 # Use the same light directions, exposure and bias as the playable scene.
 air.view.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 air.view.tonemap_mode=Environment.TONE_MAPPER_LINEAR
 air.view.tonemap_exposure=1.
 air.view.tonemap_white=1.
 air.view.adjustment_enabled=false
 air.view.ambient_light_energy=.504
 air.view.ambient_light_color=Color("d1dfef")
 air.view.fog_light_color=Color("aebfc4")
 air.view.fog_depth_begin=5.97
 air.view.fog_depth_end=114.1
 air.view.fog_depth_curve=.886
 air.view.fog_density=.928
 air.view.fog_sky_affect=.092
 air.view.fog_sun_scatter=.157
 air.key.light_energy=1.032
 air.key.light_color=Color("ffdfb7")
 air.key.rotation_degrees=Vector3(-39.,57.5,.0)
 air.key.shadow_bias=.069
 air.key.shadow_normal_bias=1.52
 air.key.shadow_blur=1.
 air.key.light_angular_distance=.0
 air.key.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
 air.key.directional_shadow_max_distance=36.
 air.key.directional_shadow_split_1=.246
 air.fill.rotation_degrees=Vector3(-42.,-63.,.0)
 air.fill.light_color=Color("c2d9f3")
 air.fill.light_energy=.204
 if mode=="low":
  air.key.shadow_enabled=false
  air.fill.visible=false
 hall.add_child(camera);camera.environment=air.view
 camera.current=true;camera.near=.071;camera.far=147.
 for key in ["airmail","ferry","airmail_far"]:
  var ship=Wares.craft(key)
  check(ship!=null,key)
  if not ship:continue
  check(ship.get_parent()==null,key+" free root")
  check(ship.get_child_count()==1,key+" single body")
  var part=ship.get_node("body")
  check(part.material_override==Wares.fleet(),key+" shared material")
  check(part.mesh.get_surface_count()==1,key+" single draw")
  check(part.position.is_zero_approx(),key+" shape origin")
  if mode=="check":inspect_weights(part,key)
  var count=part.mesh.surface_get_array_index_len(0)/3
  print("Boat ",key," ",part.get_aabb()," tri ",count)
  check(count<=(1200 if key=="airmail_far" else 11000),key+" geometry")
  if key=="airmail_far":check(part.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,key+" no shadows")
  views[key]=ship;hall.add_child(ship)
  var second=Wares.craft(key)
  check(second.get_node("body").mesh==part.mesh,key+" shared mesh")
  second.free()
 if errors>0:quit(errors);return
 # Twenty instances share a single simplified shape and one draw call.
 var fleet=Node3D.new()
 var poses=[]
 for j in 4:
  for i in 5:
   var s=.84+.27*(.5+.5*sin(i*1.113+j*2.07))
   var p=Vector3((i-2.)*10.11+cos(j*1.91)*2.84,1.69+3.4*j+1.73*cos(i*2.031+j*1.461),-7.72*j+cos(i*1.12)*.79)
   poses.append(Transform3D(Basis(Vector3.UP,-.24+.721*cos(j*3.11+i*1.974)).scaled(Vector3.ONE*s),p))
 var far=views.airmail_far.get_node("body")
 var group=brush.multimesh(fleet,far.mesh,far.material_override,poses,false)
 check(group.multimesh.instance_count==20,"fleet transforms")
 hall.add_child(fleet);views.fleet=fleet
 if mode=="check":
  print("Test errors ",errors);quit(errors);return
 ridge=Highlands.new()
 hall.add_child(ridge);ridge.valley(4851)
 ridge.position.y=-4.261
 var horizon=PlaneMesh.new()
 horizon.size=Vector2(161.,161.)
 horizon.subdivide_width=143;horizon.subdivide_depth=143
 var water=ShaderMaterial.new();water.shader=Shader.new();water.shader.code=Lake
 water.set_shader_parameter("water",load("res://nature/lichen_rock/lichen_rock_nor_gl_1k.jpg"))
 Brush.mesh(hall,horizon,water,Vector3(0,-1.69,0),false)
 var front=["packet","airmail",Vector3(5.912,4.661,10.967),Vector3(.0,3.218,.0),34.361]
 var hero=["moor","airmail",Vector3(-.89,1.194,14.671),Vector3(2.976,2.39,.15),44.718]
 var herbal=["tea","ferry",Vector3(4.753,3.611,7.548),Vector3(.0,1.266,.0),29.891]
 var profile=["side","airmail",Vector3(-4.486,2.381,10.398),Vector3(.0,3.134,.0),36.507]
 var dusk=["dusk","airmail",Vector3(-4.996,3.936,10.287),Vector3(.0,3.089,.0),36.61]
 var flotilla=["fleet","fleet",Vector3(2.959,4.513,23.871),Vector3(.0,7.713,-10.834),32.917]
 match mode:
  "compare":
   if ResourceLoader.exists("res://world/packet.gd"):
    packet=load("res://world/packet.gd")
   for key in ["airmail","ferry"]:
    var before=brush.model(hall,key,Vector3.ZERO,1.,.0,packet.surface(key=="airmail") if packet else brush.weather.material("guild"))
    if packet:packet.adorn(before,key=="airmail",brush)
    views["old_"+key]=before
   var old_fleet=Node3D.new()
   var old_part=views.old_airmail.get_child(0)
   brush.multimesh(old_fleet,old_part.mesh,old_part.material_override,poses,false)
   hall.add_child(old_fleet);views.old_fleet=old_fleet
   for row in [hero,front,herbal,profile,flotilla,dusk]:
    var old_row=row.duplicate()
    old_row[0]="old_"+row[0]
    old_row[1]="old_"+row[1]
    shots.append(old_row)
    shots.append(row)
  "detail":
   shots=[
    ["sail","airmail",Vector3(1.935,3.643,6.381),Vector3(.06,3.991,.377),39.751],
    ["turn","airmail",Vector3(-4.138,3.187,-11.611),Vector3(.041,3.221,.0),35.147],
    ["bow","airmail",Vector3(5.916,2.345,4.873),Vector3(2.761,1.684,.0),31.37],
    ["bow_low","airmail",Vector3(6.62,1.227,1.127),Vector3(2.656,1.641,.0),36.517],
    ["helm","airmail",Vector3(-4.911,3.017,2.816),Vector3(-1.849,1.34,.0),33.14],
    ["lead","airmail",Vector3(-1.647,2.619,2.44),Vector3(-1.816,1.177,-.066),33.997],
    ["deck","airmail",Vector3(-5.67,4.68,-.715),Vector3(-1.244,1.293,.0),39.265],
    ["flank","airmail",Vector3(11.007,4.18,1.713),Vector3(.0,3.098,.0),37.94],
    ["paddle","ferry",Vector3(2.22,1.396,4.556),Vector3(.163,1.261,.0),32.11],
    ["herbs","ferry",Vector3(3.006,2.631,2.915),Vector3(.866,1.337,.0),39.511],
    ["cloth","ferry",Vector3(-3.537,4.897,-6.649),Vector3(.0,1.163,.0),29.754],
    ["under","ferry",Vector3(-4.319,-.66,6.674),Vector3(.0,1.22,.0),30.014]]
  "wind":
   for i in range(5):
    shots.append(["sail_"+str(i),"airmail",Vector3(2.396,4.12,5.127),Vector3(.15,4.161,.391),43.54])
  _:
   shots=[front,hero,herbal,profile,["river","ferry",Vector3(-3.462,2.573,7.93),Vector3(.24,1.129,.0),29.117],
    ["light","airmail_far",Vector3(5.912,4.661,10.967),Vector3(.0,3.218,.0),34.361],flotilla,dusk]
 taking=0
func _process(dt):
 if taking<0:return false
 if taking>=shots.size():
  print("Test errors ",errors)
  quit(errors);return false
 var row=shots[taking]
 if frame==0:
  camera.position=row[2];camera.fov=row[4];camera.look_at(row[3])
  for key in views:views[key].visible=key==row[1]
  if row[0].ends_with("dusk") and not dim:
   air.key.light_energy=.461
   air.key.light_color=Color("ffbc6d")
   air.fill.light_energy=.31
   air.view.ambient_light_energy=.37
   air.view.ambient_light_color=Color("9cb1cc")
   air.view.fog_light_color=Color("9b8077")
   dim=true
 times+=dt
 var step=23 if mode=="wind" else 3
 if mode!="wind" or frame==step:RenderingServer.force_draw(false,.514 if mode=="wind" else 1./60.)
 if frame==step:
  var dir=ProjectSettings.globalize_path("res://../shots")
  DirAccess.make_dir_recursive_absolute(dir)
  var out=dir+"/"+label+"_"+row[0]+".png"
  var status=root.get_texture().get_image().save_png(out)
  print("Test ",row[0]," ",status)
  check(status==OK,row[0]+" image")
  taking+=1;frame=-1
 frame+=1
 return false

