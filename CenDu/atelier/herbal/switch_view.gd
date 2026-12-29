## Compare the near and simplified patches in two real simultaneous viewports.
extends SceneTree
const Border=preload("res://herbal/border.gd")
const Atlas=preload("res://core/atlas.gd")
var views=[]
var eyes=[]
var world=World3D.new()
var field=Border.new()
var checks=0
var failures=0
var out=""
var head=false
var samples=[]
func confirm(v,msg):
 checks+=1
 if not v:
  failures+=1
  if failures<=12:printerr("FAIL ",msg)
func make(profile):
 for i in 2:
  var v=SubViewport.new()
  v.size=Vector2i(416,256)
  v.world_3d=world
  v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  v.msaa_3d=Viewport.MSAA_DISABLED
  root.add_child(v)
  views.append(v)
  if i==0:
   v.add_child(field)
   field.setup(Atlas.new(),profile[0],profile[1])
   field.reserve([])
   field.pose(3.019)
  var e=Environment.new()
  e.background_mode=Environment.BG_COLOR
  e.background_color=Color("01111a")
  e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
  e.ambient_light_energy=.77
  e.ambient_light_color=Color("eaf1e8")
  var camera=Camera3D.new()
  v.add_child(camera)
  camera.current=true
  camera.fov=49.7
  camera.environment=e
  eyes.append(camera)
  confirm(v.world_3d==field.get_world_3d(),"shared world")
func count(v):return v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
func tris(v):return v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
func draw():
 if head:return []
 for cam in eyes:cam.force_update_transform()
 RenderingServer.force_draw(false,.016)
 RenderingServer.force_draw(false,.016)
 var stats=[]
 for v in views:
  var im=v.get_texture().get_image()
  confirm(im.get_size()==v.size,"readback")
  stats.append([count(v),tris(v)])
 return stats
func inspect(row):
 for site in field.rows:
  for v in site.layers:v.visible=site==row
 var light=row.layers.size()==1
 var middle=row.bounds.get_center()
 var change=row.layers[0].visibility_range_end
 var end=row.layers[-1].visibility_range_end
 var cases=[[.433*change,change+.15],[change+.031,change-.039],[end-.064,end+.073],[end+2.09,change*.637],[change,change-.0001]]
 if light:cases=[[.38*end,end-.000017],[end+.000016,end+.18],[end-.071,end+.12]]
 else:
  for micron in [.00000042,.00000091,.00000177,.0000041,.0000094]:
   cases.append([change+micron,change-micron])
 var expected=[]
 for layer in row.layers:
  var mm=layer.multimesh
  var tests=mm.mesh.surface_get_arrays(0)[Mesh.ARRAY_INDEX].size()/3
  expected.append(tests*mm.instance_count)
 var lines=[]
 for j in cases.size():
  var pair=cases[j]
  for i in 2:
   var from=middle+Vector3.BACK*pair[i]
   eyes[i].look_at_from_position(from,middle,Vector3.UP)
  var stats=draw()
  lines.append(stats)
  if head:continue
  for i in 2:
   var eta=pair[i]
   var calls=stats[i][0]
   var n=stats[i][1]
   var id=row.id+" view "+str(i)+" at "+str(eta)+" m"
   if eta>end:
    confirm(calls==0,id+" still visible "+str(calls))
   else:
    confirm(calls==1,id+" expected one draw got "+str(calls))
    if light:confirm(n==expected[0],id+" triangles "+str(n))
    elif abs(eta-change)>.005:confirm(n==expected[0 if eta<change else 1],id+" triangles "+str(n)+" expected "+str(expected))
    else:confirm(n in expected,id+" gap at boundary")
 samples.append([row.id,expected,lines])
 if head:print(row.id," source geometry ",expected)
 else:print(row.id," ",expected," ",lines[0]," ",lines[2]," ",lines[-1])
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 out=args[0]
 head=DisplayServer.get_name()=="headless"
 for profile in [[2,1],[1,2],[2,2],[1,4],[0,4]]:
  if not views.is_empty():
   eyes=[]
   views=[]
   field=Border.new()
   world=World3D.new()
  print("Quality/seats ",profile)
  make(profile)
  for row in field.rows:inspect(row)
  for v in views:v.free()
 var file=FileAccess.open(out+"/QA/switch_"+str(args[1])+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify(samples," ",true))
 file.close()
 print("Herbarium transitions ",checks," checks and ",failures," faults")
 quit(failures)


