extends SceneTree
## Isolate GPU costs in one running process. Does not change project settings.
var game
var t
var yard
var tasks=[]
var frame=-1
var begin=0
var n=0
var last=0
var count=18
func _init():call_deferred("setup")
func setup():
 game=load("res://Lab.tscn").instantiate()
 root.add_child(game)
 game.set_process(false);game.sound.mute(true)
 t=game.trial;t.toggle()
 yard=t.yard
 var args=OS.get_cmdline_user_args()
 tasks=["default","native2","native0","ortho2","ortho0","low","smallShadow","noGlory","noSun","noLights","noGrove","noTemples","noDistant","noGongs","noPaving"]
 if args.size()>1:tasks=Array(args[1].split(","))
 if args.size()>2:count=int(args[2])
 print("Test resolution ",root.size," MSAA ",root.msaa_3d," scale ",root.scaling_3d_scale)
 frame=0
func switches(name):
 match name:
  "native4":
   root.scaling_3d_scale=1.;root.msaa_3d=Viewport.MSAA_4X
  "native2":
   root.scaling_3d_scale=1.;root.msaa_3d=Viewport.MSAA_2X
  "native0":
   root.scaling_3d_scale=1.;root.msaa_3d=Viewport.MSAA_DISABLED
  "ortho2","ortho0":
   root.scaling_3d_scale=1.;root.msaa_3d=Viewport.MSAA_2X if name=="ortho2" else Viewport.MSAA_DISABLED
   yard.air.key.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
   yard.air.key.directional_shadow_max_distance=21.
  "low":
   root.scaling_3d_scale=.84;root.msaa_3d=Viewport.MSAA_DISABLED
  "smallShadow":
   RenderingServer.directional_shadow_atlas_set_size(2048,true)
  "noGlory":
   yard.air.key.shadow_blur=.0;yard.air.key.light_angular_distance=.0
  "noSun":yard.air.key.shadow_enabled=false
  "noBounce":t.bounce.visible=false
  "noPlayer":game.model.hide()
  "noBeams":yard.beams.hide()
  "noTrees":yard.grove.hide()
  "noFoliage":
   for obj in yard.grove.get_children():
    if obj.material_override is ShaderMaterial and obj.material_override.shader==yard.grove.FOLIAGE:obj.hide()
  "noSky":yard.air.view.background_mode=Environment.BG_COLOR
  "noUI":game.hud.hide()
  "static":game.model.hide();yard.hide();game.hud.hide()
  "soft":
   RenderingServer.directional_shadow_atlas_set_size(3072,true)
   root.scaling_3d_scale=.997
  "noLights":yard.lights.visible=false
  "noGrove":yard.grove.visible=false
  "noTemples":yard.temple.visible=false
  "noDistant":yard.horizon.visible=false
  "noGongs":
   for g in yard.gongs:g.root.scale=Vector3.ONE*.0001
  "noPaving":
   for obj in yard.get_children():
    if obj is MeshInstance3D:obj.visible=false
  "noPine":
   for obj in yard.grove.get_children():
    if str(obj.name).contains("leaf") or str(obj.name).contains("wood"):obj.hide()
  "noStone":
   for obj in yard.grove.get_children():
    if str(obj.name).contains("stump") or str(obj.name).contains("rock"):obj.hide()
  "noGrass":
   for obj in yard.grove.get_children():
    if str(obj.name).contains("grass") or str(obj.name).contains("fern"):obj.hide()
  "noCast":
   for obj in yard.grove.get_children():obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  "lod4":root.mesh_lod_threshold=4.
  "lod8":root.mesh_lod_threshold=8.
  "lod2":root.mesh_lod_threshold=2.
func _process(_dt):
 if frame<0:return false
 if n>=tasks.size():return true
 var key=tasks[n]
 if frame==0:switches(key)
 if frame==5:
  root.get_texture().get_image()
  begin=Time.get_ticks_usec()
 t.simulate(1./60.)
 game.hud.queue_redraw()
 RenderingServer.force_draw(false,1./60.)
 frame+=1
 if frame==count+5:
  root.get_texture().get_image()
  var ms=(Time.get_ticks_usec()-begin)/1000./count
  print("Test ",key," ms ",snappedf(ms,.01)," fps ",snappedf(1000./ms,.1)," draws ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)," prim ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)," VRAM MiB ",snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/(1024.*1024.),.1))
  frame=0;n+=1
 return false

