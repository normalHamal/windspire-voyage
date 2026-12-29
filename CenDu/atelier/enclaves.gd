## Render the in-game skyline separately for silhouettes and builder regression tests.
extends SceneTree
const District=preload("res://world/boroughs.gd")
const Art=preload("res://world/brush.gd")
var set0:=District.new()
var host:=SubViewport.new()
var view:=Camera3D.new()
var path:=""
var checks:=0
var failed:=0
func check(test:bool,key:String):
 checks+=1
 if not test:
  failed+=1
  push_error(key)
func _initialize():call_deferred("run")
func run():
 var args:=OS.get_cmdline_user_args()
 path=args[0]
 var width:=int(OS.get_environment("ISLAND_WIDTH")) if OS.get_environment("ISLAND_WIDTH")!="" else 1200
 var low:=args.has("cheap")
 var press:=args.has("folio")
 root.add_child(host)
 host.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 host.disable_3d=false
 host.transparent_bg=true
 host.size=Vector2i(width,roundi(float(width)*.809))
 if press:host.size=Vector2i(width,roundi(float(width)*1.211))
 host.msaa_3d=Viewport.MSAA_4X
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("526579")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("cad9ed")
 env.ambient_light_energy=.564
 view.environment=env
 host.add_child(view)
 view.current=true
 view.fov=32.
 var sun:=DirectionalLight3D.new()
 host.add_child(sun)
 sun.rotation_degrees=Vector3(-36.,37.,0)
 sun.light_color=Color("ffe3bd")
 sun.light_energy=1.14
 sun.shadow_enabled=true
 sun.shadow_opacity=.659
 sun.directional_shadow_fade_start=.86
 sun.directional_shadow_max_distance=66.
 sun.shadow_normal_bias=.578
 var fill:=DirectionalLight3D.new()
 host.add_child(fill)
 fill.rotation_degrees=Vector3(-21.,-131.,0.)
 fill.light_color=Color("addcff")
 fill.light_energy=.551
 var kit:=Art.new()
 host.add_child(set0)
 var t:=Time.get_ticks_usec()
 set0.build(kit,low)
 print("SKYLINE build ",(Time.get_ticks_usec()-t)/1000.," ms")
 check(set0.hamlets.size()==District.HILLS.size(),"population")
 var base_faces:=0
 var lod_faces:=0
 for k in District.HILLS.size():
  var card:Array=District.HILLS[k]
  var island:Node3D=set0.hamlets[k]
  check(island.name==card[0],"name")
  check(island.position.is_equal_approx(card[1]),"world centre")
  check(island.visible,"visible")
  var area_faces:=0
  var near_faces:=0
  for body in island.get_children():
   if not body is MeshInstance3D:continue
   var data:Array=body.mesh.surface_get_arrays(0)
   var corners:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
   var normals:PackedVector3Array=data[Mesh.ARRAY_NORMAL]
   var ids:PackedInt32Array=data[Mesh.ARRAY_INDEX]
   check(ids.size()%3==0,"triangles")
   check(normals.size()==corners.size(),"normals")
   check(body.get_aabb().size.is_finite(),"extents")
   var wrong:=0
   for j in normals.size():
    if (not normals[j].is_normalized()) or not corners[j].is_finite():wrong+=1
   check(wrong==0,"%s: %d malformed vertices"%[card[0],wrong])
   if body.visibility_range_end>=60.:area_faces+=ids.size()/3
   else:near_faces+=ids.size()/3
  print(card[0]," skyline ",area_faces," near ",near_faces)
  base_faces+=area_faces
  lod_faces+=near_faces
  var at:Vector3=card[1]
  set0.reserve([{"x":at.x,"z":at.z}])
  for j in set0.hamlets.size():
   var hill:Node3D=set0.hamlets[j]
   var gap:=Vector2(at.x,at.z).distance_to(Vector2(hill.position.x,hill.position.z))
   var safe:=gap>float(District.HILLS[j][2])*float(District.HILLS[j][3])+4.46
   check(safe==hill.visible,"%s overlap %s"%[card[0],hill.name])
   for branch in hill.get_children():check(branch.is_visible_in_tree()==safe,"detached foliage or wheel")
  set0.reserve([])
 print("Borough mesh ",base_faces," plus ",lod_faces," near")
 for node in set0.hamlets:node.visible=false
 set0.tick(2.456,"")
 var i:=-1
 for node in set0.hamlets:
  i+=1
  var q:Array=District.HILLS[i]
  if not args.has("*") and not args.has(String(node.name)):continue
  node.visible=true
  var xform:=node.transform
  node.transform=Transform3D.IDENTITY
  var yaw:float=deg_to_rad(-22. if i%2==0 else 28.)
  var tilt:=.418
  var focus:=Vector3.UP*(2.937 if i in [2,3,4,5,8] else 4.054)
  var radius:float=40.783 if i in [2,3,4,5] else 46.143
  if i==8 or i==9 or i==10:radius=51.796
  if i in [7,8,9,10]:focus.y+=1.554
  if i==8:focus.y+=2.519
  for body in node.get_children():
   if body is GeometryInstance3D:body.visibility_range_end=.0
  if args.has("outline"):
   tilt=.154
   focus.y=-.23
   radius=61.917
  view.position=focus+radius*Vector3(sin(yaw)*cos(tilt),sin(tilt),cos(yaw)*cos(tilt))
  view.look_at(focus)
  if press:
   view.projection=Camera3D.PROJECTION_ORTHOGONAL
   view.size=55. if i in [4,6,7] else 47.35
   var dir:=view.position-focus
   view.position=dir.normalized()*41.+Vector3.UP*(1.472 if i in [6,7] else (-4.543 if i==4 else -2.138))
   view.far=120.
  view.force_update_transform()
  for step in 2:await process_frame
  RenderingServer.force_draw(false)
  var photo:=host.get_texture().get_image()
  if press:
   var rect:=photo.get_used_rect()
   var full:=Rect2i(Vector2i.ZERO,photo.get_size())
   print(node.name," ",rect)
   check(full.encloses(rect.grow(3)),str(node.name)+" not cropped")
   photo=photo.get_region(rect.grow(12).intersection(full))
  var file:=path+"/isle_"+str(node.name)+".png"
  check(photo.save_png(file)==OK,"preview")
  node.transform=xform
  node.visible=false
 print("ISLAND ",checks," checks, ",failed," failures.")
 await process_frame
 quit(0 if not failed else 1)

