## Static pose of the authored level, before any save, editor or input is opened.
## Surface attributes and every instance are read after the actual construction.
## The original Godot material programs are also evaluated on the GPU.
extends SceneTree
const J=preload("res://core/journey.gd")
const Garden=preload("res://world/garden.gd")
const Art=preload("res://world/brush.gd")
const B=J.B
const Omit=["lumen","brazier","seam","rose","eye","motes","scatter","vapour","glare"]
const Native=["foliage","grass","bark","rock","stump","teeth","ground","verge","pigment","strata"]
var level:=Garden.new()
var game:=J.new()
var brush:=Art.new()
var edition={"geometry":[],"draws":[],"areas":{},"lights":[],"bridges":[],"ranks":{},"sky":[]}
var bank={}
var points=0
var folder=""
var file:FileAccess
var probes=[]
var fail:=0
var used:=0
# Capture the construction seams before the renderer batches geometry.
# One logical site may occur in two disjoint ranges. A stone arch and its
# ornament always stay together, including when viewing one district alone.
class Rehearsal extends "res://world/undercroft.gd":
 var record:={}
 var last:=Vector3i.ZERO
 var region:=""
 func _record(site:String):
  var ends:=Vector3i(stone.indices.size(),cliff.ids.size(),inlay.indices.size())
  for k in 3:
   if ends[k]<=last[k]:continue
   var key:="Sanctuary/Undercroft/"
   if k==2:key+="Datum"
   else:key+=region+("/Masonry" if k==0 else "/Crag")
   if not record.has(key):record[key]=[]
   assert(last[k]%3==0 and ends[k]%3==0)
   record[key].append([last[k]/3,ends[k]/3,site])
  last=ends
 func _isle(site:Dictionary,depth:float,fall:float,lean:Vector2):
  region={"bell":"Vestry","drain":"Cistern","forge":"Cistern","choir":"Choir"}[site.id]
  super._isle(site,depth,fall,lean)
  _record(site.id)
 func _end(label:String):
  assert(label==region)
  _record({"Vestry":"bell","Cistern":"forge","Choir":"choir"}[label])
  super._end(label)
  last.x=0
  last.y=0
 func _channels():
  super._channels()
  _record("drain")
 func _counter():
  _record("choir")
  super._counter()
  _record("lift")

func capture_seams():
 var copy:=Rehearsal.new()
 var container:=Node3D.new()
 copy.build(container,game.land,2,brush)
 assert(copy.record.size()==7)
 var actual=level.get_node("Sanctuary/Undercroft")
 for path:String in copy.record:
  var location:=path.trim_prefix("Sanctuary/Undercroft/")
  var first=actual.get_node(location).mesh.surface_get_arrays(0)
  var second=copy.overall.get_node(location).mesh.surface_get_arrays(0)
  for id in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX]:
   if first[id]!=second[id]:push_error("Seam mismatch "+path);fail+=1
  assert(first[Mesh.ARRAY_INDEX].size()==copy.record[path][-1][1]*3)
 edition["seams"]=copy.record
 container.free()

func _initialize():begin.call_deferred()
func check(value,why:String):
 if not value:
  fail+=1
  if fail<12:printerr("CHECK ",why)
func vec(p:Vector3)->Array:return [p.x,p.y,p.z]
func matrix(t:Transform3D)->Array:return vec(t.basis.x)+vec(t.basis.y)+vec(t.basis.z)+vec(t.origin)
func visual(m:Material)->Dictionary:
 if m is ShaderMaterial:
  var details:={}
  for d in m.get_property_list():
   if not d.name.begins_with("shader_parameter/"):continue
   var k=d.name.get_file()
   var v=m.get(d.name)
   if v is Color:details[k]=[v.r,v.g,v.b,v.a]
   elif v is Texture2D:details[k]=v.resource_path
   elif typeof(v) in [TYPE_BOOL,TYPE_FLOAT,TYPE_INT]:details[k]=v
   elif v is Vector3:details[k]=vec(v)
   elif v is PackedVector4Array:
    details[k]=[]
    for item in v:details[k].append([item.x,item.y,item.z,item.w])
  var shader=m.shader.resource_path
  var id=shader.get_file().get_basename() if shader!="" else "local"
  return {"kind":id,"shader":shader,"args":details}
 if m is StandardMaterial3D:
  var data:={}
  for name0 in ["albedo_texture","normal_texture","roughness_texture","ao_texture"]:
   var ref=m.get(name0)
   if ref!=null:data[name0]=ref.resource_path
  var c=m.albedo_color
  data["color"]=[c.r,c.g,c.b,c.a]
  var path=data.get("albedo_texture","")
  return {"kind":"bark" if "bark" in path else ("stump" if "stump" in path else "rock"),"args":data}
 return {"kind":"pigment","args":{}}

func mesh_entry(m:Mesh,part:int,paint:Material,desc:Dictionary,tr:Transform3D)->int:
 var ident=Vector3i(m.get_instance_id()&0x7fffffff,part,(paint.get_instance_id()&0x7fffffff) if paint else 0)
 if bank.has(ident):return bank[ident]
 var a=m.surface_get_arrays(part)
 var n=a[0].size()
 var info={"label":m.resource_name,"source":m.resource_path.split("::")[0],
  "part":part,"start":file.get_position(),"vertices":n,"streams":{},"design":desc,
  "primary":matrix(tr),"colour":-1}
 for kind in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX]:
  if a[kind]==null:continue
  var buf=a[kind].to_byte_array()
  info.streams[kind]=[file.get_position(),buf.size()]
  file.store_buffer(buf)
 var qty=(a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] else n)
 info["triangles"]=qty/3
 check(qty%3==0 and n>2,"empty or non-triangle geometry")
 if desc.kind not in Native and paint is ShaderMaterial:
  info.colour=points
  probes.append([paint,a,tr,points,n,desc.kind])
  points+=n
 var key=edition.geometry.size()
 if desc.kind=="ground":pools.add(key,paint,a,tr)
 edition.geometry.append(info)
 bank[ident]=key
 return key

func find(node:Node):
 if node==level.boroughs:
  for child in node.get_children():
   if child is Node3D:edition.sky.append([str(child.name),matrix(child.global_transform)])
  return
 if str(node.name)=="Escarpments":return
 if node is Light3D and node.is_visible_in_tree():
  var col=node.light_color
  edition.lights.append([vec(node.global_position),[col.r,col.g,col.b],node.light_energy])
 if node is GeometryInstance3D and node.is_visible_in_tree() and node.visibility_range_begin<=.01:
  var m:Mesh
  var count=1
  if node is MeshInstance3D:m=node.mesh
  if node is MultiMeshInstance3D and node.multimesh:
   m=node.multimesh.mesh
   count=node.multimesh.instance_count
   if node.multimesh.visible_instance_count>=0:count=mini(count,node.multimesh.visible_instance_count)
  if m and count>0:
   for part in m.get_surface_count():
    var paint=node.material_override
    if not paint and node is MeshInstance3D:paint=node.get_surface_override_material(part)
    if not paint:paint=m.surface_get_material(part)
    var desc=visual(paint)
    if desc.kind=="lumen" and desc.args.get("face_camera",false) and node is MeshInstance3D:
     edition.lights.append([vec(node.global_position),desc.args.get("color",[1.,.5,.1,1.]),clampf(node.global_basis.get_scale().x,.1,3.)])
    if desc.kind in Omit:continue
    var instances=[]
    var parent:Transform3D=node.global_transform
    var primary=parent
    for i in count:
     var t=parent*node.multimesh.get_instance_transform(i) if node is MultiMeshInstance3D else parent
     if absf(t.basis.determinant())<1.e-10:continue
     if instances.is_empty():primary=t
     instances.append(matrix(t))
    if instances.is_empty():continue
    var mesh_id=mesh_entry(m,part,paint,desc,primary)
    var label=str(level.get_path_to(node))
    edition.draws.append({"source":label,"geometry":mesh_id,"instances":instances})
    edition.ranks[desc.kind]=edition.ranks.get(desc.kind,0)+instances.size()
    used+=instances.size()
 for child in node.get_children():find(child)
func travel(p:Node3D)->Array:
 var h=p.global_transform
 var q=h.basis.get_rotation_quaternion()
 return vec(h.origin)+[q.x,q.y,q.z,q.w]+vec(h.basis.get_scale())
func capture_movement():
 # Preserve each hinge as a real local rotation so its axle and blade
 # stay attached. Position the hinge at the actual gameplay pivot.
 var tracks=[]
 var A=preload("res://core/atlas.gd")
 for key in level.traps:
  var trap:Dictionary=level.traps[key]
  var d:Dictionary=trap.data
  var root_path=str(level.get_path_to(trap.obj))
  var period=TAU/(1.88 if d.k=="hammer" else 2.19)
  var samples=[]
  for i in 121:
   samples.append(A.angle_at(d,period*float(i)/120.))
  var home=trap.obj.global_transform*Transform3D(Basis(Vector3.BACK,-samples[0]),Vector3.ZERO)
  tracks.append({"kind":d.k,"path":root_path,"name":str(key),"home":matrix(home),"period":period,"values":samples})
 var boats=[]
 for ship in level.vessels:
  var vessel:Node3D=ship[0]
  var item={"kind":"ship","name":"windsail%02d"%(boats.size()+1),"path":str(level.get_path_to(vessel)),"period":32.0,"values":[]}
  boats.append(item)
  tracks.append(item)
 # Use game transforms directly. No physics or input is simulated.
 for i in 481:
  level.tick(float(i)/15.,.0)
  for j in boats.size():boats[j].values.append(travel(level.vessels[j][0]))
 level.tick(.0,.0)
 edition["movement"]=tracks
 print("DRIVES ",tracks.size()," mechanisms and vessels")

func begin():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 var dry=args.has("dry")
 root.add_child(level)
 level.build(brush,game,2)
 level.tick(.0,.0)
 for a in game.land.islands:
  var foot={"at":[a.p.x,a.h,a.p.y],"radius":a.r,"half":[a.half.x,a.half.y]}
  if a.id not in edition.areas:
   edition.areas[a.id]=foot.duplicate()
   edition.areas[a.id].merge({"title":game.land.NAMES.get(a.id,a.id),"parts":[]})
  edition.areas[a.id].parts.append(foot)
 for a in edition.areas.values():
  if a.parts.size()==1:continue
  var min0=Vector2.INF
  var max0=-Vector2.INF
  for d in a.parts:
   var p=Vector2(d.at[0],d.at[2])
   var h=Vector2(d.half[0],d.half[1])
   min0=min0.min(p-h)
   max0=max0.max(p+h)
  var h=(max0-min0)*.5
  var p=(max0+min0)*.5
  a.at=[p.x,a.at[1],p.y]
  a.half=[h.x,h.y]
  a.radius=0.
 for s in game.land.spans:edition.bridges.append([s.id,vec(s.a),vec(s.b),s.w,s.k])
 file=FileAccess.open(folder+"/local.bin",FileAccess.WRITE)
 find(level)
 file.close()
 capture_seams()
 capture_movement()
 edition["points"]=points
 print("LEVEL ",edition.geometry.size()," geometries, ",used," instances, ",points," material samples")
 var report=FileAccess.open(folder+"/local.json",FileAccess.WRITE)
 report.store_string(JSON.stringify(edition))
 report.close()
 level.hide()
 if not dry:
  await bake()
  fail+=await pools.bake(self,folder)
 level.queue_free()
 await process_frame
 await process_frame
 print("CARTOGRAPHY ",fail," failures")
 quit(1 if fail else 0)

# The shader's material selection, palettes, wear, painted heraldry and colour
# textures remain in use. Rasterise a point per vertex in a private viewport
# with an orthographic clip coordinate. Lighting is deferred to the destination.
var sheets:={}
var pools=preload("shallows.gd").new()
func substitute(source:String,pattern:String,replacement:String)->String:
 var find0=RegEx.new()
 find0.compile(pattern)
 return find0.sub(source,replacement,true)
func palette(material:ShaderMaterial)->Shader:
 if sheets.has(material.shader):return sheets[material.shader]
 var code=material.shader.code
 code=substitute(code,"render_mode[^;]+;","")
 code=code.replace("shader_type spatial;","""shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform vec3 atlas_origin;
uniform float atlas_layer;
varying highp vec3 atlas_address;
""")
 code=substitute(code,"\\bTIME\\b","(0.)")
 code=code.replace("discard;","{}")
 var pivot=code.find("void fragment")
 if pivot<0:push_error("fragment unavailable "+material.shader.resource_path)
 var begin=code.find("void vertex")
 if begin<0:
  code=code.insert(pivot,"void vertex(){}\n")
  begin=code.find("void vertex")
 var end=code.find("{",begin)
 var balance=1
 while balance>0:
  end+=1
  if code[end]=="{":balance+=1
  elif code[end]=="}":balance-=1
 code=code.insert(end,"""
 float atlas_id=atlas_origin.x+float(VERTEX_ID);
 atlas_address=(72.+vec3(mod(atlas_id,128.),mod(floor(atlas_id/128.),128.),floor(atlas_id/16384.)))/255.;
 vec2 pixel_id=vec2(mod(atlas_id,atlas_origin.y),floor(atlas_id/atlas_origin.y))+.5;
 vec2 two=pixel_id/atlas_origin.yz;
 POSITION=vec4(two.x*2.-1.,1.-two.y*2.,.0,1.);
 POINT_SIZE=1.;
 """)
 var first=code.find("{",code.find("void fragment"))
 var last=code.rfind("}")
 var body=code.substr(first+1,last-first-1)
 for target in ["ALBEDO","METALLIC","ROUGHNESS","AO","EMISSION","SPECULAR","NORMAL_MAP_DEPTH","NORMAL_MAP","BACKLIGHT","RIM","AO_LIGHT_AFFECT"]:
  body=substitute(body,"\\b"+target+"\\b","plate_"+target)
 code=code.left(first+1)+"""
 vec3 plate_ALBEDO=vec3(1.);
 vec3 plate_EMISSION=vec3(0.);
 vec3 plate_NORMAL_MAP=vec3(.5,.5,1.);
 vec3 plate_BACKLIGHT=vec3(0.);
 float plate_ROUGHNESS=.82;
 float plate_METALLIC=.0;
 float plate_SPECULAR=.5;
 float plate_AO=1.;
 float plate_RIM=.0;
 float plate_AO_LIGHT_AFFECT=.0;
 float plate_NORMAL_MAP_DEPTH=1.;
 """+body+"""
 if(atlas_layer<.5){
  ALBEDO=plate_ALBEDO;
 }else if(atlas_layer<1.5){
  ALBEDO=vec3(plate_AO,plate_ROUGHNESS,plate_METALLIC);
 }else if(atlas_layer<2.5){
  ALBEDO=sqrt(clamp(plate_EMISSION*.42,vec3(0.),vec3(1.)));
 }else{
  ALBEDO=atlas_address;
 }
 if(atlas_layer<2.5){ALBEDO=(64.+clamp(ALBEDO,0.,1.)*191.)/255.;}
}
"""
 if OS.get_environment("LEVEL_SHADER_SOURCE")=="1":
  var store=FileAccess.open(folder+"/"+material.shader.resource_path.get_file(),FileAccess.WRITE)
  store.store_string(code)
  store.close()
 var newshader=Shader.new()
 newshader.code=code
 sheets[material.shader]=newshader
 return newshader
func bake():
 var w=1024
 var h=ceili(float(points)/w)
 var screen=SubViewport.new()
 screen.size=Vector2i(w,h)
 screen.transparent_bg=true
 screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
 screen.own_world_3d=true
 screen.use_debanding=false
 root.add_child(screen)
 var cam=Camera3D.new()
 cam.position=Vector3(3.,11.,12.)
 cam.near=.02
 cam.far=1000.
 screen.add_child(cam)
 cam.make_current()
 var materials=[]
 for probe in probes:
  var origin:ShaderMaterial=probe[0]
  var coat=ShaderMaterial.new()
  coat.shader=palette(origin)
  for prop in origin.get_property_list():
   var name0=prop.name
   if name0.begins_with("shader_parameter/"):
    var data=origin.get(name0)
    if data!=null:coat.set_shader_parameter(name0.get_file(),data)
  coat.set_shader_parameter("atlas_origin",Vector3(float(probe[3]),float(w),float(h)))
  materials.append(coat)
  var batch=probe[1].duplicate(false)
  batch[Mesh.ARRAY_INDEX]=null
  var stream=ArrayMesh.new()
  stream.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS,batch)
  var surface=MeshInstance3D.new()
  surface.mesh=stream
  surface.material_override=coat
  surface.ignore_occlusion_culling=true
  surface.custom_aabb=AABB(Vector3(-1200.,-1200.,-1200.),Vector3(2400.,2400.,2400.))
  screen.add_child(surface)
  surface.transform=probe[2]
 await process_frame
 var flip=false
 for sheet in [3,0,1,2]:
  for paint in materials:paint.set_shader_parameter("atlas_layer",float(sheet))
  for times in 3 if sheet==3 else 2:
   screen.render_target_update_mode=SubViewport.UPDATE_ONCE
   RenderingServer.force_draw(false)
   await process_frame
  var image=screen.get_texture().get_image()
  if image==null:push_error("No GPU available");fail+=1;break
  image.convert(Image.FORMAT_RGBA8)
  if sheet==3:flip=image.get_pixel(0,0).g8!=72 or image.get_pixel(0,0).b8!=72
  if flip:image.flip_y()
  var data=image.get_data()
  if sheet==3:
   var mismatch=0
   var blank=0
   for j in points:
    var k=j*4
    var code0=(data[k]-72)+128*(data[k+1]-72)+16384*(data[k+2]-72)
    if code0!=j or data[k+3]<250:
     if mismatch<4:print("Vertex mismatch ",j," got ",code0," alpha ",data[k+3])
     mismatch+=1
     if data[k+3]<250:blank+=1
   print("Material address validation ",points," vertices, ",mismatch," errors, ",blank," missing, flip ",flip)
   check(mismatch==0,"probe indexing")
   var gpu=FileAccess.open(folder+"/verify.bin",FileAccess.WRITE)
   gpu.store_buffer(data)
   gpu.close()
  else:
   var dest=FileAccess.open(folder+"/layer%d.bin"%sheet,FileAccess.WRITE)
   dest.store_buffer(data.slice(0,points*4))
   dest.close()
  print("PLATE ",sheet," ",screen.size)
 screen.queue_free()

