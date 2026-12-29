## Isolated 4-way authored foliage, same four cameras and one world, warm passes.
extends SceneTree
const Grove=preload("res://nature/grove.gd")
const Verge=preload("res://fair/verge.gd")
const Woods=preload("res://world/woodlands.gd")
const Art=preload("res://world/brush.gd")
const L=preload("res://fair/lanes.gd")
const Atlas=preload("res://core/atlas.gd")
var field=Node3D.new()
var brush=Art.new()
var forest=Woods.new()
var lanes=L.make()
var land=Atlas.new(lanes)
var plants=Verge.new()
var where=[]
var cameras=[]
var count:=0
var faults:=0
var steps=24
func test(v:bool,note:String):
 if v:count+=1
 else:faults+=1;printerr("FAIL ",note)
func _initialize():run.call_deferred()
func med(values):
 var a=values.duplicate()
 a.sort()
 return a[floori(float(a.size())*.5)]
func shots(stress:bool):
 var garden=[]
 if not stress:
  for p in lanes.parts:
   if p.type=="object" and p.k in Verge.KIND:garden.append([p,land.height(Vector2(p.x,p.z))])
 else:
  for i in 144:
   var x=(i%12-6)*2
   var z=(floori(i/12.)-6)*2
   garden.append([{"k":Verge.KIND[i%2],"x":x,"z":z,"rot":i%4},.0])
 return garden
func setup():
 var shared=World3D.new()
 var sky=Environment.new()
 sky.background_mode=Environment.BG_COLOR
 sky.background_color=Color("7299b1")
 sky.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 sky.ambient_light_color=Color("bfd7db")
 sky.ambient_light_energy=.589
 var light=DirectionalLight3D.new()
 light.shadow_enabled=true
 light.directional_shadow_max_distance=28.
 light.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 light.rotation=Vector3(-.928,.478,.063)
 light.light_energy=1.069
 for i in 4:
  var scene=SubViewport.new()
  scene.size=Vector2i(512,288)
  scene.world_3d=shared
  scene.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(scene)
  if i==0:
   scene.add_child(field)
   field.add_child(light)
   field.add_child(forest)
   forest.setup(land,1,4)
  where.append(scene)
  var camera=Camera3D.new()
  cameras.append(camera)
  camera.environment=sky
  camera.current=true
  camera.fov=56.
  scene.add_child(camera)
 var floor0=MeshInstance3D.new()
 floor0.mesh=PlaneMesh.new()
 floor0.mesh.size=Vector2(60.,60.)
 field.add_child(floor0)
func pose(i:int):
 var j=0
 for v in [Vector3(-4.,1.68,13.81),Vector3(7.3,1.77,12.74),Vector3(11.3,2.11,-9.13),Vector3(-12.43,1.83,-5.87)]:
  var cam=cameras[j]
  cam.position=v+Vector3(.61*sin(.137*i),.0,.64*cos(i*.173))
  cam.look_at([Vector3(-13.,.54,7.),Vector3(12.,.48,8.72),Vector3(-10.3,.81,1.81),Vector3(.0,.49,8.71)][j])
  test(cam.get_world_3d()==field.get_world_3d(),"same four-player world")
  j+=1
func draw():
 RenderingServer.force_draw(false,.01)
 # A single read fences the previous view submits, including their shadows.
 var image=where[-1].get_texture().get_image()
 test(image.get_size()==where[-1].size,"fourth view drawn")
func run():
 var args=OS.get_cmdline_user_args()
 if not args.is_empty():steps=clampi(int(args[0]),8,180)
 setup()
 var project=Node3D.new()
 field.add_child(project)
 var modern=Node3D.new()
 field.add_child(modern)
 for hard in [false,true]:
  var plan=shots(hard)
  plants.layout(modern,brush,forest.grove,plan,false,true)
  test(not plants.live.is_empty(),"has custom cells")
  for item in plan:
   var d=item[0]
   var p=Vector3(d.x,item[1],d.z)
   var a=d.rot*PI*.5
   if d.k=="rock":forest.authored(project,d.k,p,a,1.)
   else:brush.model(project,d.k,p,1.,a)
   brush.shadow(project,p,1.4 if d.k=="rock" else .963,.41)
  var measures=[[],[]]
  var batches=[[],[]]
  var prim=[[],[]]
  var names=["old","new"]
  for newer in [0,1,1,0]:
   modern.visible=newer==1
   project.visible=newer==0
   await process_frame
   for t in 6+steps:
    pose(t)
    var start=Time.get_ticks_usec()
    draw()
    var finish=Time.get_ticks_usec()
    if t<6:continue
    measures[newer].append((finish-start)/1e3)
    batches[newer].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
    prim[newer].append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
    if t%8==0:await process_frame
  for i in 2:
   test(med(batches[i])>0,"draw counters running")
   print("SPLIT ",names[i]," ",plan.size()," props / ",measures[i].size()," frames / ",med(batches[i])," total batches / ",med(prim[i])," prim / ",med(measures[i])," ms incl readback")
  test(med(batches[1])<med(batches[0]),"reduced submitted batches")
  for old in project.get_children():old.free()
  await process_frame
 print("SPLIT ",count," checks ",faults," failures")
 quit(int(faults>0))

