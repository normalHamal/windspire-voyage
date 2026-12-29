## Studio contact sheets. Run in the small standalone project, no game scene.
extends SceneTree

const Seals=preload("res://signets/seals.gd")
var view:SubViewport
var pivot:Node3D
var cam:Camera3D
var env:Environment
var px:=800
var folder:String
var oversample:=2
var failures:int=0
var lights:Array[DirectionalLight3D]=[]
var SCALE:=24.

func _initialize():
 call_deferred("play")

func lamp(axis:Vector3,watts:float,tint:Color):
 var light:=DirectionalLight3D.new()
 view.add_child(light)
 light.position=axis.normalized()*3.
 light.look_at(Vector3.ZERO,Vector3.UP)
 light.light_color=tint
 light.light_energy=watts
 lights.append(light)

func setup():
 view=SubViewport.new()
 view.size=Vector2i(px,px)*oversample
 view.own_world_3d=true
 view.transparent_bg=true
 view.msaa_3d=Viewport.MSAA_4X
 view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(view)
 var sky:=WorldEnvironment.new()
 env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color(0.,0.,0.,0.)
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("dfedff")
 env.ambient_light_energy=.564
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 sky.environment=env
 view.add_child(sky)
 cam=Camera3D.new()
 cam.near=.015
 cam.far=20.
 view.add_child(cam)
 cam.make_current()
 pivot=Node3D.new()
 view.add_child(pivot)
 pivot.scale=Vector3.ONE*SCALE
 lamp(Vector3(-.56,.77,.544),.882,Color("ffe3c1"))
 lamp(Vector3(.8,.12,.34),.431,Color("d8eaff"))
 lamp(Vector3(.22,.63,-.8),1.077,Color("fff2d7"))
 lamp(Vector3(-.336,-.86,.32),.692,Color("fff2df"))


func photograph(key:String,i:int,angle:String,item:Node3D):
 var az:=deg_to_rad(float([9,22,17,26,17,12,13][i]))
 var tilt:=deg_to_rad(17.7)
 var center:=Vector3(0,-.003,0)
 var extent:=.0665
 var front:=Vector3.UP
 var die:=angle=="wet" or angle=="dry"
 if angle=="back":
  az=deg_to_rad(-153.1)
  tilt=deg_to_rad(19.1)
 elif angle=="tilt":
  az=deg_to_rad(18.)
  tilt=deg_to_rad(-47.1)
  center=Vector3(0,-.005,0)
  extent=.078
 elif angle=="side":
  az=deg_to_rad(69.)
  tilt=deg_to_rad(25.)
  center=Vector3(0,-.001,0)
  extent=.073
 elif angle=="fit":
  az=.0
  tilt=.0
  center=Vector3.ZERO
 if die:
  center=Vector3(0,Seals.TOUCH,0)
  extent=.050
  front=Vector3.FORWARD
 var direction:=Vector3(sin(az)*cos(tilt),sin(tilt),cos(az)*cos(tilt))
 if die:direction=Vector3.DOWN
 cam.set_orthogonal(extent*SCALE,.01,20.)
 cam.position=center*SCALE+direction*4.
 cam.look_at(center*SCALE,front)
 cam.force_update_transform()
 cam.reset_physics_interpolation()
 var pigment:=1. if angle=="wet" or angle=="tilt" else .0
 Seals.inked(item,pigment)
 RenderingServer.force_draw(false)
 await process_frame
 await RenderingServer.frame_post_draw
 var data:=view.get_texture().get_image()
 if not data or data.get_size()!=view.size:
  failures+=1
  return
 data.convert(Image.FORMAT_RGBA8)
 # SubViewport MSAA resolves into premultiplied RGBA. Filter while
 # premultiplied, then convert once to the straight-alpha PNG convention.
 if oversample>1:data.resize(px,px,Image.INTERPOLATE_BILINEAR)
 var bytes:=data.get_data()
 for channel in range(3,bytes.size(),4):
  var a:=bytes[channel]
  if a==0 or a==255:continue
  for j in range(channel-3,channel):
   bytes[j]=clampi(roundi(float(bytes[j])*255./a),0,255)
 data.set_data(px,px,false,Image.FORMAT_RGBA8,bytes)
 var code:=data.save_png(folder.path_join(key+"_"+angle+".png"))
 if code!=OK:failures+=1
 print("Photo ",key," ",angle," ",data.get_size()," ",code)

func play():
 var args:=OS.get_cmdline_user_args()
 folder=args[0]
 px=int(args[1])
 if px<700:oversample=1
 DirAccess.make_dir_recursive_absolute(folder)
 setup()
 var select:=OS.get_environment("SEAL_KEYS")
 var allow:=Array(select.split(",",false))
 for i in Seals.ORDER.size():
  var key:String=Seals.ORDER[i]
  if not allow.is_empty() and not allow.has(key):continue
  var item:=Seals.create(key)
  if not item:
   failures+=1
   continue
  pivot.add_child(item)
  for j in range(2,args.size()):
   await photograph(key,i,args[j],item)
  pivot.remove_child(item)
  item.free()
 view.queue_free()
 await process_frame
 print("Studio done ",failures," failure(s)")
 quit(0 if not failures else 45)

