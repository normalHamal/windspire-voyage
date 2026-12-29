## Compare the actual near costume to each reduced single-draw model.
## In windowed mode with ATLAS_REVIEW, this also captures paired views.
extends SceneTree
const Byways=preload("res://world/byways.gd")
const Surface=preload("res://world/performer.gd")
const Locals=preload("res://world/locals.gd")
var box:Node3D
var camera:Camera3D
var folder:=""
var art:=false
var matches:=0
var failed:=0
var checks:=0
var totals:=[0,0,0,0]
var cap:=0
var targets:=[]
var samples:=[]
var light:DirectionalLight3D

func expect(test:bool,why:String):
 checks+=1
 if test:return
 printerr("FAIL ",why)
 failed+=1
func _initialize():
 folder=OS.get_environment("ATLAS_REVIEW")
 art=DisplayServer.get_name()!="headless" and not folder.is_empty()
 if art:DirAccess.make_dir_recursive_absolute(folder)
 run.call_deferred()
func setup():
 camera=Camera3D.new()
 root.add_child(camera)
 camera.current=true
 camera.fov=31.
 camera.position=Vector3(0.,1.156,4.27)
 camera.look_at(Vector3(0.,1.04,0.),Vector3.UP)
 camera.environment=Environment.new()
 var env=camera.environment
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("526168")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("d1e5f7")
 env.ambient_light_energy=.564
 light=DirectionalLight3D.new()
 root.add_child(light)
 light.rotation_degrees=Vector3(-36,-28,0)
 light.light_color=Color("fff4e1")
 light.light_energy=1.39
 var back=DirectionalLight3D.new()
 root.add_child(back)
 back.rotation_degrees=Vector3(-11,137,0)
 back.light_color=Color("c2ecff")
 back.light_energy=.721
 root.msaa_3d=Viewport.MSAA_2X
func take(label:String):
 if not art:return
 for tick in 3:await process_frame
 RenderingServer.force_draw(false,1./60.)
 var im=root.get_texture().get_image()
 expect(im.save_png(folder.path_join("stand_"+label+".png"))==OK,"write "+label)
 print("BYWAYS ",label," visible ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
func pair(key:String,x:float):
 var actor=Locals.new()
 box.add_child(actor)
 if not actor.setup(key):
  expect(false,"missing "+key)
  return
 var item=Byways.place(box,key)
 if not item:
  expect(false,"missing silhouette "+key)
  return
 var time:float=fposmod(1.12-actor.offset,3.786+sin(actor.offset)*.59)/sqrt(actor.pace)
 actor.advance(.0,time,.0,-.048,.0,.0)
 actor.rig.force_update_all_bone_transforms()
 actor.position.x=x-.48
 item.position.x=x+.48
 var surface:Mesh=item.mesh
 expect(surface.get_surface_count()==1,key+" one draw")
 expect(surface.get_meta("tiers",[]).size()==4,key+" recorded index sets")
 expect(item.material_override==Byways.shared,key+" one material")
 var sheet=Byways.shared.get_shader_parameter("portraits")
 expect(sheet!=null and sheet.get_size()==Vector2(768,768),key+" skin and iris sheet")
 var close=actor.find_children("*","MeshInstance3D",true,false)[0]
 var head:String=surface.get_meta("signature","")
 expect(head==String(close.name),key+" same source")
 var sizes=surface.get_meta("source_counts",[])
 var source_size=0
 for i in close.mesh.get_surface_count():
  var n:int=close.mesh.surface_get_array_index_len(i)
  expect(i<sizes.size() and sizes[i]==n,key+" same clothing "+str(i))
  source_size+=n/3
 var coverage=surface.get_meta("worst_iou",[])
 expect(coverage.size()==3 and coverage[0]>.94 and coverage[1]>.93 and coverage[2]>.91,key+" projected silhouette overlap")
 var counts=surface.get_meta("tiers")
 expect(counts[0]==source_size,key+" triangle metadata")
 expect(counts[1]==surface.surface_get_array_index_len(0)/3,key+" first level")
 expect(counts[1]<11100 and counts[2]<9000 and counts[3]<7900,key+" limit")
 for i in 4:
  totals[i]+=counts[i]
  if i>0:expect(counts[i]<counts[i-1],key+" progressively smaller")
 var data=surface.surface_get_arrays(0)
 expect(data[Mesh.ARRAY_BONES]==null and data[Mesh.ARRAY_WEIGHTS]==null,key+" no skinning")
 var bounds=surface.get_aabb()
 expect(absf(bounds.position.y)<=.040 and bounds.end.y>1.67 and bounds.end.y<2.09,key+" sole and crown "+str(bounds))
 var finite:=true
 var valid:=true
 var pos=data[Mesh.ARRAY_VERTEX]
 for point in pos:
  if not point.is_finite():finite=false
 for n in data[Mesh.ARRAY_NORMAL]:
  if not n.is_finite() or n.length_squared()<.7:finite=false
 for idx in data[Mesh.ARRAY_INDEX]:
  if idx<0 or idx>=pos.size():valid=false
 expect(finite,key+" finite")
 expect(valid,key+" valid")
 samples.append([actor,item])
 matches+=1
func run():
 setup()
 var queue=Array(OS.get_cmdline_user_args())
 if queue.is_empty():queue=Locals.TRAITS.keys()
 var count=queue.size()
 while not queue.is_empty():
  box=Node3D.new()
  root.add_child(box)
  var key=queue.pop_front()
  var name=key
  pair(key,0. if queue.is_empty() else -1.)
  if not queue.is_empty():
   var key2=queue.pop_front()
   name+="_"+key2
   pair(key2,1.)
  if art:
   root.mesh_lod_threshold=1.
   await take(name)
   root.mesh_lod_threshold=23.
   await take(name+"_street")
   root.mesh_lod_threshold=96.
   await take(name+"_far")
  samples.clear()
  box.queue_free()
  await process_frame
  Surface._surfaces.clear()
  Surface._shared.clear()
  Surface._looks.clear()
 print("CROWD ",matches," people, ",checks," checks, ",failed," failures. Triangles ",totals)
 quit(int(failed>0 or matches!=count))
