## Material atlas for each of the gently-sloped shoreline surfaces. The
## time-zero shader, actual bank colour weights, position and UV derivatives
## are evaluated in a dedicated GPU pass. No screen-space lighting is baked.
extends RefCounted
const TEXEL=100
const PAD=16
const VERTS=168
const KIND=["","","","Mud","Ice","Lava","Mineral"]
const LAYERS=["Base","Normal","ARM","Emission","Probe"]
var inputs:={}
var tree:SceneTree
var folder:String
var shader:=Shader.new()
var failures=0
func add(index:int,paint:ShaderMaterial,arrays:Array,tr:Transform3D):
 var surface=paint.get_shader_parameter("surface")
 if surface in [3,4,5,6]:
  assert(not inputs.has(surface) and tr.is_equal_approx(Transform3D.IDENTITY))
  inputs[surface]=[index,paint,arrays]

func program(src:ShaderMaterial):
 var code=src.shader.code.replace("render_mode cull_disabled;","""render_mode unshaded, fog_disabled, cull_disabled, depth_draw_opaque;
uniform float channel=0.;
""")
 code=code.replace("up=MODEL_NORMAL_MATRIX*NORMAL;","""up=vec3(0.,1.,0.);
 POSITION=vec4(UV.x*2.-1.,1.-UV.y*2.,UV2.x,.99999994);""")
 code=code.replace("CAMERA_POSITION_WORLD-wp","vec3(.0,2.4,.0)")
 var at=code.find(" NORMAL=normalize(mat3(VIEW_MATRIX)")
 assert(at>0)
 code=code.left(at)+"""
 vec3 nn=normalize(n+mound-n*dot(n,mound));
 if(channel<.5){
  ALBEDO=clamp(c*lightness*mix(1.,occlusion,.79),vec3(.0),vec3(1.));
 }else if(channel<1.5){
  ALBEDO=vec3(nn.x,-nn.z,nn.y)*.5+.5;
 }else if(channel<2.5){
  ALBEDO=vec3(1.,clamp(rough,.077,.979),0.);
 }else if(channel<3.5){
  ALBEDO=clamp(glow,vec3(.0),vec3(1.));
 }else{
  ALBEDO=vec3(.28+.585*UV,.29+.51*COLOR.r);
 }
}
"""
 shader.code=code
# Position nonrotated rectangles at corners. Find the largest uniform number
# of texels per metre that fits each power-of-two sheet.
func layout(bounds:Array,size:Vector2i)->Array:
 for density in range(TEXEL+20,32,-1):
  var order=[]
  var tiles=[]
  for i in bounds.size():
   var q=bounds[i]
   var w=maxi(128,ceili(q[2]*density/8.)*8+PAD*2)
   var h=maxi(128,ceili(q[3]*density/8.)*8+PAD*2)
   order.append([-h,-w,i])
  order.sort_custom(func(a,b):return a[0]<b[0] if a[0]!=b[0] else a[1]<b[1])
  var empty=true
  var occupied:Array[Rect2i]=[]
  tiles.resize(bounds.size())
  for d in order:
   var choices=[0]
   var rows=[0]
   for rectangle in occupied:
    choices.append(rectangle.end.x)
    rows.append(rectangle.end.y)
   rows.sort();choices.sort()
   var hit=false
   for y in rows:
    if hit:break
    for x in choices:
     var r=Rect2i(x,y,-d[1],-d[0])
     if r.end.x>size.x or r.end.y>size.y:continue
     var contact=false
     for p in occupied:
      if r.intersects(p):contact=true;break
     if not contact:
      occupied.append(r)
      tiles[d[2]]=r
      hit=true
      break
   if not hit:empty=false;break
  if empty:
   print("TEXELS ",density," px/m")
   return tiles
 assert(false,"Cannot fit shoreline rectangles")
 return []

func render(surface:int,slot:Array,stats:Dictionary):
 var m:ShaderMaterial=slot[1]
 var a:Array=slot[2].duplicate(true)
 var pts:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var inds:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var n=pts.size()/VERTS
 var dim=Vector2i(2048,2048 if surface in [4,5] else 1024)
 var grid=Vector2(dim)
 var pins=[]
 var uv=PackedVector2Array()
 var depth=PackedVector2Array()
 var boxes=[]
 var frames=[]
 uv.resize(n*VERTS)
 depth.resize(n*VERTS)
 depth.fill(Vector2(.75,.0))
 assert(pts.size()==VERTS*n and inds.size()==n*216)
 for i in n:
  var lo=pts[VERTS*i]
  var hi=lo
  for j in range(i*VERTS,(i+1)*VERTS):
   lo=lo.min(pts[j]);hi=hi.max(pts[j])
  var span=hi-lo
  assert(span.x>0 and span.z>0 and span.y<.00001)
  boxes.append([lo.x,lo.z,span.x,span.z])
 var rects=layout(boxes,dim)
 for i in n:
  var r:Rect2i=rects[i]
  var tile=Vector2(r.position)
  var extent=Vector2(r.size)
  var lo=Vector3(boxes[i][0],pts[i*VERTS].y,boxes[i][1])
  var span=Vector3(boxes[i][2],0.,boxes[i][3])
  frames.append([r.position.x,r.position.y,r.size.x,r.size.y])
  for j in range(i*VERTS,(i+1)*VERTS):
   var st=Vector2((pts[j].x-lo.x)/span.x,(pts[j].z-lo.z)/span.z)
   uv[j]=(tile+Vector2.ONE*PAD+st*(extent-Vector2.ONE*(2*PAD)))/grid
  # World-space margin for texture filtering along the curved bank.
  var k=pts.size()
  for q in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
   var b=(q*extent-Vector2.ONE*PAD)/(extent-Vector2.ONE*(2*PAD))
   var p=lo+Vector3(b.x*span.x,0,b.y*span.z)
   pts.append(p)
   uv.append((tile+q*extent)/grid)
   depth.append(Vector2(.145,.0))
   a[Mesh.ARRAY_COLOR].append(Color.BLACK)
   a[Mesh.ARRAY_NORMAL].append(Vector3.UP)
  for v in [0,1,2,0,2,3]:inds.append(k+v)
  pins.append(r.get_center())
 a[Mesh.ARRAY_VERTEX]=pts;a[Mesh.ARRAY_INDEX]=inds
 a[Mesh.ARRAY_TEX_UV]=uv;a[Mesh.ARRAY_TEX_UV2]=depth
 a[Mesh.ARRAY_TANGENT]=null
 var mesh=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
 var coat=ShaderMaterial.new()
 coat.shader=shader
 for d in m.get_property_list():
  if d.name.begins_with("shader_parameter/"):
   var value=m.get(d.name)
   if value!=null:coat.set_shader_parameter(d.name.get_file(),value)
 coat.set_shader_parameter("clock",0.)
 var view=SubViewport.new()
 view.size=dim;view.own_world_3d=true
 view.transparent_bg=true;view.use_debanding=false
 view.render_target_update_mode=SubViewport.UPDATE_DISABLED
 tree.root.add_child(view)
 var cam=Camera3D.new()
 view.add_child(cam);cam.position=Vector3(0.,140.,1.)
 cam.look_at(Vector3.ZERO,Vector3.FORWARD)
 cam.make_current()
 var obj=MeshInstance3D.new()
 obj.mesh=mesh;obj.material_override=coat
 obj.ignore_occlusion_culling=true
 obj.custom_aabb=AABB(Vector3(-500.,-500.,-500.),Vector3.ONE*1000.)
 view.add_child(obj)
 await tree.process_frame
 var flip=false
 var files=[]
 for layer in [4,0,1,2,3]:
  coat.set_shader_parameter("channel",float(layer))
  for tick in 3 if layer==4 else 2:
   view.render_target_update_mode=SubViewport.UPDATE_ONCE
   RenderingServer.force_draw(false)
   await tree.process_frame
  var pic=view.get_texture().get_image()
  if layer==4:flip=pic.get_pixel(35,35).g>.55 or pic.get_pixel(35,35).a<.5
  if flip:pic.flip_y()
  if layer==4:
   for p in pins:
    var pixel=pic.get_pixelv(p)
    var at=Vector2(p)/Vector2(dim)
    if absf(pixel.r-.28-.585*at.x)>.019 or absf(pixel.g-.28-.585*at.y)>.019 or pixel.b<.746:
     push_error("Shore atlas address "+str([p,pixel,at,flip]))
     failures+=1
   continue
  pic.convert(Image.FORMAT_RGB8)
  var label=KIND[surface]+"."+LAYERS[layer]+".jpg"
  files.append(label)
  if pic.save_jpg(folder+"/"+label,.948)!=OK:failures+=1
 stats[str(surface)]={"geometry":slot[0],"per_zone":VERTS,"pixels":[dim.x,dim.y],"frames":frames,"padding":PAD,"bounds":boxes,"textures":files}
 print("FLOOR ",KIND[surface]," zones ",n," ",dim," ",flip," errors ",failures)
 view.queue_free()
 await tree.process_frame
func bake(host:SceneTree,path:String)->int:
 tree=host;folder=path
 program(inputs[3][1])
 var info:={}
 for s in [3,4,5,6]:await render(s,inputs[s],info)
 var file=FileAccess.open(folder+"/banks.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(info))
 file.close()
 return failures

