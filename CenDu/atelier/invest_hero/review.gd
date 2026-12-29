## Private contact viewer. The production Bearer adds no camera, light or props.
extends SceneTree
const Bearer=preload("res://invest_hero/bearer.gd")
const Seals=preload("res://signets/seals.gd")
var camera:=Camera3D.new()
var stage:=Node3D.new()
var actor:=Bearer.new()
var stamp:Node3D
func _init():call_deferred("shoot")

func matte(hex:String,metal:=.0)->StandardMaterial3D:
 var m:=StandardMaterial3D.new()
 m.albedo_color=Color(hex)
 m.roughness=.693
 m.metallic=metal
 return m

func object(mesh:Mesh,at:Vector3,paint:Material):
 var ins:=MeshInstance3D.new()
 ins.mesh=mesh
 ins.position=at
 ins.material_override=paint
 stage.add_child(ins)

func key(pos:Vector3,hex:String,power:float,depth:=false):
 var src:=DirectionalLight3D.new()
 src.light_color=Color(hex)
 src.light_energy=power
 stage.add_child(src)
 src.shadow_enabled=depth
 src.directional_shadow_max_distance=3.1
 src.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
 src.shadow_bias=.047
 src.shadow_normal_bias=.49
 src.shadow_blur=1.85
 src.look_at_from_position(pos,Vector3.ZERO)

func cylinder(r:float,h:float,y:float,tone:String,metal:=.0):
 var tray:=CylinderMesh.new()
 tray.top_radius=r
 tray.bottom_radius=r
 tray.height=h
 tray.radial_segments=64
 object(tray,Vector3(-.083,y,.0),matte(tone,metal))

func setup(label:String,style:int):
 root.add_child(stage)
 stage.add_child(actor)
 actor.setup(label,style)
 stamp=Seals.create(label)
 stage.add_child(stamp)
 var env:=Environment.new()
 env.background_mode=Environment.BG_SKY
 var sk:=Sky.new()
 var backdrop:=ShaderMaterial.new()
 backdrop.shader=preload("res://desk/room.gdshader")
 sk.sky_material=backdrop
 sk.process_mode=Sky.PROCESS_MODE_QUALITY
 sk.radiance_size=Sky.RADIANCE_SIZE_128
 env.sky=sk
 env.reflected_light_source=Environment.REFLECTION_SOURCE_SKY
 env.tonemap_white=3.03
 env.background_color=Color("395365")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c4d6e2")
 env.ambient_light_energy=.425
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 env.tonemap_exposure=1.046
 var we:=WorldEnvironment.new()
 we.environment=env
 stage.add_child(we)
 var top:=BoxMesh.new()
 top.size=Vector3(1.24,.073,.404)
 object(top,Vector3(.0,1.0485,.0),matte("713e2b"))
 cylinder(.044,.059,1.1155,"223543")
 cylinder(.04408,.002,1.134,"ac8852",.64)
 cylinder(.04403,.0023,1.089,"8a673d",.62)
 var floor0:=BoxMesh.new()
 floor0.size=Vector3(5.,.12,5.)
 object(floor0,Vector3(.0,-.06,.0),matte("475967"))
 key(Vector3(-.867,.736,-1.049),"ffe9d9",.657,true)
 key(Vector3(.26,.43,-.51),"c1d7f8",.431)
 key(Vector3(-.252,.534,.871),"ffe2c3",.913)
 stage.add_child(camera)
 camera.near=.003
 camera.far=12.
 camera.current=true
 camera.fov=33.
 root.msaa_3d=Viewport.MSAA_4X

func frame(f:float,view:String):
 actor.seek((f-1.)/30.)
 stamp.global_transform=actor.die()
 var s:=stamp.global_position
 var h:=actor.eye()
 var p:Vector3
 var aim:Vector3
 camera.fov=32.
 match view:
  "side":
   p=Vector3(1.25,1.38,.50)
   aim=Vector3(.0,1.388,-.238)
  "full":
   p=Vector3(2.45,1.12,1.236)
   aim=Vector3(.0,.96,-.293)
   camera.fov=44.
  "portrait","portrait0","portrait1":
   if view=="portrait0":actor.hair_mode(0)
   if view=="portrait1":actor.hair_mode(1)
   var phase:=clampf((f-182.)/64.,.0,1.)
   var u:=lerpf(phase,smoothstep(.0,1.,phase),.472)
   p=Vector3(.259,1.631,.092).lerp(Vector3(.145,1.674,.107),u)
   aim=Vector3(-.004,1.66,-.459).lerp(h,.768)+Vector3(-.027,-.016,.0)
   camera.fov=lerpf(25.2,22.6,u)
  "high":
   p=h+Vector3(.03,.094,.521)
   aim=h+Vector3(.0,.06,.0)
   camera.fov=25.
  "temple":
   p=h+Vector3(.29,.005,.352)
   aim=h+Vector3(.017,.029,.0)
   camera.fov=22.
  "head":
   p=h+Vector3(.189,-.123,.446)
   aim=h+Vector3(.0,.012,.0)
   camera.fov=41.
  "reverse":
   p=h+Vector3(-.356,-.051,-.492)
   aim=h+Vector3(.0,-.108,.0)
   camera.fov=53.
  "near":
   p=s+Vector3(.231,.056,.083)
   aim=s+Vector3(.0,.033,.0)
   camera.fov=38.
  "over":
   p=s+Vector3(.052,.333,.258)
   aim=s+Vector3(-.012,.0,-.036)
   camera.fov=38.
  "clasp":
   p=s+Vector3(-.236,.047,.231)
   aim=s+Vector3(.0,.042,-.018)
   camera.fov=35.
  "close":
   p=s+Vector3(.138,-.007,-.075)
   aim=s+Vector3(.0,.005,.0)
   camera.fov=36.
  _:
   aim=h.lerp(s,.52)
   p=aim+Vector3(.52,.063,.364)
   camera.fov=44.
 camera.look_at_from_position(p,aim)
 await process_frame
 await RenderingServer.frame_post_draw

func shoot():
 var args=OS.get_cmdline_user_args()
 if args.size()<4:
  printerr("Choose an output directory, region, hair and frame:view list.")
  quit(1)
  return
 var folder:String=args[0]
 var common:String=args[1]+"_"+args[2]+"_"
 DirAccess.make_dir_recursive_absolute(folder)
 setup(args[1],int(args[2]))
 await process_frame
 await process_frame
 for cue in args[3].split(","):
  var parts:=cue.split(":")
  var f:=float(parts[0])
  var view:=parts[1]
  await frame(f,view)
  var name:=common+parts[0]+"_"+view+".png"
  var image:=root.get_texture().get_image()
  assert(image.get_width()>=560)
  var result:=image.save_png(folder.path_join(name))
  if result!=OK:quit(1);return
  print("SHOT_OK ",name," ",image.get_size())
 quit()
