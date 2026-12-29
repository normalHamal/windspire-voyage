## Four real viewports share the same grass instances. Compare a normal and
## an upward angle in one draw pass. The wind phase is locked on both sides.
extends SceneTree
const Art=preload("res://world/brush.gd")
const Garden=preload("res://world/garden.gd")
const J=preload("res://core/journey.gd")
const Third=preload("res://world/third_person.gd")
const B=preload("res://core/book.gd")
const Turf=preload("res://nature/grass.gdshader")
const CASES=[
 ["post",-2.753508,24.525879,.08498,.345],
 ["gate",5.087368,24.552277,127.67679,.459],
 ["market",4.536340,-2.913915,192.62142,.339],
 ["fen",-28.61915,10.567478,284.43969,.459],
 ["cane",-2.854,24.44,.08498,.399],
 ["step",-2.715,24.632,.08498,.341],
 ["start",.0,28.,.0,.318],
 ["directions",-2.578,24.562,-.031,.348]]
var scene=Garden.new()
var sim=J.new(1)
var actor=sim.players[0]
var world=World3D.new()
var views=[]
var cams=[]
var guides=[]
var boom=Third.new()
var lens=Camera3D.new()
var checks=0
var fails=0
var headless=false
var folder=""
var time=1.923
var comparisons=[]
var same=0
var changed=0
var active=0
static func locked(shader_text,phase):
 var m=ShaderMaterial.new()
 var shader=Shader.new()
 shader.code=shader_text.replace("TIME",str(phase))
 m.shader=shader
 return m
static func prior(shader_text):
 var start=shader_text.find(" // Only a low, upward orbit")
 var stop=shader_text.find(" tone=mix")
 assert(start>0 and stop>start)
 return shader_text.substr(0,start)+shader_text.substr(stop)
func valid(v,line):
 checks+=1
 if not v:
  if fails<10:printerr("FAIL ",line)
  fails+=1
func make():
 root.add_child(boom)
 root.add_child(lens)
 boom.build(null,actor,lens,sim)
 boom.amplitude=.0
 boom.bob_enabled=false
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("142138")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_energy=.82
 env.ambient_light_color=Color("dddfe6")
 for i in 4:
  var v=SubViewport.new()
  v.size=Vector2i(448,252)
  v.world_3d=world
  v.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  root.add_child(v)
  views.append(v)
  var cam=Camera3D.new()
  v.add_child(cam)
  cam.current=true
  cam.cull_mask=1<<(i%2)
  cam.environment=env
  cam.near=.048
  cams.append(cam)
 views[0].add_child(scene)
 scene.build(Art.new(),sim,2)
 var m1=locked(prior(Turf.code),time)
 var m2=locked(Turf.code,time)
 valid(m1.shader.code!=m2.shader.code,"independent programs")
 var expected=folder+"/QA/pre_grass.gdshader"
 if FileAccess.file_exists(expected):
  valid(prior(Turf.code)==FileAccess.get_file_as_string(expected),"matches original vertex shader")
 for part in scene.woods.grove.get_children():
  if not part is MultiMeshInstance3D:continue
  var m=part.material_override
  if not m is ShaderMaterial or m.shader!=Turf:continue
  for i in 2:
   var g=MultiMeshInstance3D.new()
   g.multimesh=part.multimesh
   g.material_override=m1 if i==0 else m2
   g.layers=1<<i
   g.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   views[0].add_child(g)
   g.transform=part.global_transform
   g.force_update_transform()
   guides.append(g)
 valid(guides.size()==96,"48 pairs")
 scene.hide()
func pose(row,idx,pitch):
 var place=Vector2(row[1],row[2])
 actor.pos=B.v3(place,sim.land.height(place))
 actor.yaw=row[3]
 actor.body_yaw=row[3]
 actor.pitch=pitch
 actor.grounded=true
 boom.reset()
 boom.tick(.016,1.43,1.77777)
 for x in [idx,idx+1]:
  cams[x].transform=lens.transform
  cams[x].fov=lens.fov
  cams[x].force_update_transform()
 valid(cams[idx].transform==cams[idx+1].transform,"identical optics")
func inspect(row,pitch):
 pose(row,0,pitch)
 pose(row,2,row[4])
 if headless:return
 RenderingServer.force_draw(false,.01)
 RenderingServer.force_draw(false,.01)
 var pix=[]
 var draws=[]
 for v in views:
  var img=v.get_texture().get_image()
  valid(img.get_size()==v.size,"image")
  pix.append(img.get_data())
  draws.append(v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
 var daily=pix[0]==pix[1]
 var crossing=pix[2]!=pix[3]
 valid(draws[0]==draws[1] and draws[2]==draws[3],"identical batch counts")
 valid(daily,"normal image changed at "+str(row[0])+" / "+str(pitch))
 same+=int(daily)
 changed+=int(crossing)
 active+=int(draws[0]>0)
 comparisons.append([row[0],pitch,daily,crossing,draws])
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 headless=DisplayServer.get_name()=="headless"
 make()
 for row in CASES:
  for theta in [-.29,-.192,-.076,.012,.083]:inspect(row,theta)
 if not headless:
  valid(active>=35,"visible source grass")
  valid(changed>=15,"active compressed grass")
  var file=FileAccess.open(folder+"/QA/"+args[1]+".json",FileAccess.WRITE)
  file.store_string(JSON.stringify(comparisons," "))
  file.close()
 print("Four shared cameras with locked wind. ",same," ordinary pairs identical, ",active," populated, ",changed," low pairs different. ",checks," checks, ",fails," faults")
 for v in views:v.free()
 boom.free()
 lens.free()
 quit(fails)

