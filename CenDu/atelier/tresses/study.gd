## Draw native museum views using the same shoulder rig, lens, input limits,
## lighting moods and hair as an in-game portrait. No save data is loaded.
extends SceneTree
const Gallery=preload("res://folio/viewer.gd")
const Residents=preload("res://world/locals.gd")
const STOPS=[
 # tag, phase, orbit degrees, elevation radians, vertical span, mood, pan
 ["day",.883,-21.,.039,.329,0,Vector2.ZERO],
 ["forehead",.883,-21.,.039,.203,0,Vector2(.0,.081)],
 ["turn",.883,34.,.031,.274,0,Vector2(.0,.046)],
 ["top",.68,-8.,.379,.318,0,Vector2(.0,.072)],
 ["ear",1.716,-69.,.014,.265,0,Vector2(.0,.044)],
 ["evening",1.447,2.,.048,.361,1,Vector2(.0,.029)],
 ["night",2.14,46.,-.028,.384,2,Vector2(.0,.012)],
 ["overcast",1.20,-28.,.079,.382,3,Vector2(.0,.047)],
 ["knot",.883,142.,.271,.377,0,Vector2(.0,.031)],
 ["side",.623,74.,-.029,.231,0,Vector2(.0,.026)],
 ["line",.883,0.,.014,.216,0,Vector2(.0,.079)],
 ["middle",.883,0.,.014,.395,0,Vector2(.0,.021)],
 ["context",.883,-21.,.039,.597,0,Vector2.ZERO]
]
const TRY=[
 ["plain",.956,1.,1.,1.06,.745,2],
 ["softer",.976,.636,.884,1.16,.824,-1],
 ["full",1.021,.84,1.47,1.292,.816,2],
 ["cards",.956,.52,.813,.0,.714,-1],
 ["matte",.982,.777,.951,1.215,.795,2]
]
var g=Gallery.new()
var destination:String
var rendering:bool
var arm_proof:bool
var frames:Dictionary={}
var layers:Dictionary={}
func _initialize():
 run.call_deferred()
func observe(id:String,entry:Array):
 var a=g.actor.local_actor
 g.atmosphere(entry[5])
 g.clock=(4.*(3.786+sin(a.offset)*.59)-a.offset+entry[1])/sqrt(a.pace)
 g.gaze=true
 g._angle=deg_to_rad(entry[2])
 g._pitch=entry[3]
 g._pan=entry[6]
 g._zoom=1.
 g.magnify(entry[4]/g._default_span)
 g.advance(.0)
 g.eyes.force_update_all_bone_transforms()
 g.lens.force_update_transform()
 g.lens.reset_physics_interpolation()
 var stamp=id+"_"+entry[0]
 var head:Transform3D=g.eyes.global_transform*g.eyes.get_bone_global_pose(g.eyes.find_bone("head"))
 frames[stamp]=[pose(g.lens.get_camera_transform()),pose(head),g.lens.fov,g.clock,g._span,g.light_id]
 if not rendering:return
 await process_frame
 for _i in 2:RenderingServer.force_draw(false,1./60.)
 var im=g.get_texture().get_image()
 assert(im and im.get_width()==g.size.x and im.get_height()==g.size.y)
 var file=destination.path_join(stamp+".png")
 assert(im.save_png(file)==OK)
 print("SHOT ",stamp," ",g.size)
func pose(t:Transform3D)->Array:
 var p=t.origin
 var b=t.basis
 return [b.x.x,b.y.x,b.z.x,p.x,b.x.y,b.y.y,b.z.y,p.y,b.x.z,b.y.z,b.z.z,p.z]
func run():
 var args=OS.get_cmdline_user_args()
 assert(not args.is_empty())
 destination=args[0]
 arm_proof="register" in args
 rendering=DisplayServer.get_name()!="headless"
 DirAccess.make_dir_recursive_absolute(destination)
 root.add_child(g)
 g.setup(Vector2i(1792,1248) if "large" in args else Vector2i(896,624))
 g.clean=true
 var selection:Array=[]
 for entry in STOPS:
  if entry[0] in args:selection.append(entry)
 if "stability" in args:
  selection.clear()
  for i in 20:
   var rec=STOPS[0].duplicate()
   rec[0]="step%02d"%i
   rec[6]=Vector2(clampi(i-2,0,16)*.329/float(g.size.y)/16.,.0194)
   selection.append(rec)
 elif selection.is_empty():selection=STOPS
 var tries=TRY if "palette" in args else []
 for id in Residents.TRAITS.keys():
  if not "all" in args and not id in args:continue
  g.select(id,0)
  assert(not g.failed and g.actor.local_ready and g.visitor.installed)
  g.frame(2,true)
  var layer=g.visitor.crease.get("hair")
  if layer and layer.sample:
   layers[id]=[layer.sample.resource_name,layer.cost,layer.cards,layer.skin,layer.sample.surface_get_array_index_len(0)/3]
  if arm_proof and layer and layer.sample:
   var note:MeshInstance3D=layer.mount
   var proof:=ShaderMaterial.new()
   proof.shader=Shader.new()
   proof.shader.code="shader_type spatial;render_mode unshaded,cull_disabled,blend_mix,depth_draw_never,depth_test_disabled; void fragment(){ALBEDO=vec3(.013,1.,.025); ALPHA=1.;}"
   proof.render_priority=123
   note.material_override=proof
   var source:=note.mesh
   var unpacked:=ArrayMesh.new()
   var arrays:=source.surface_get_arrays(0)
   unpacked.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   var manual:=ArrayMesh.new()
   arrays[Mesh.ARRAY_WEIGHTS]=null
   arrays[Mesh.ARRAY_BONES]=null
   manual.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
   var plain:=MeshInstance3D.new()
   plain.mesh=manual
   plain.material_override=proof
   plain.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   g.add_child(plain)
   plain.hide()
   for v in selection:
    note.mesh=source
    note.show()
    plain.hide()
    await observe(id+"_file",v)
    note.mesh=unpacked
    await observe(id+"_open",v)
    note.hide()
    var index:int=source.get_meta("head")
    plain.global_transform=g.eyes.global_transform*g.eyes.get_bone_global_pose(g.eyes.find_bone("head"))*note.skin.get_bind_pose(index)
    plain.show()
    await observe(id+"_placed",v)
   plain.free()
   g.wipe()
   await process_frame
   continue
  if "open" in args and layer and layer.sample:
   var full:=ArrayMesh.new()
   full.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,layer.sample.surface_get_arrays(0))
   layer.mount.mesh=full
  var native_shader:Shader
  var fallback:Shader
  if layer and layer.veil and not tries.is_empty():
   native_shader=layer.veil.shader
   fallback=Shader.new()
   fallback.code=native_shader.code.split("void light()")[0]
  for v in selection:
   if tries.is_empty() or not layer or not layer.veil:
    await observe(id,v)
    continue
   var hue:Vector3=layer.sample.get_meta("look")
   for trial in tries:
    var alternative:Shader=fallback if trial[0]=="matte" else native_shader
    if alternative!=layer.veil.shader:
     var swatch=layer.veil.get_shader_parameter("fibres")
     var dye=layer.veil.get_shader_parameter("dye")
     layer.veil.shader=alternative
     layer.veil.set_shader_parameter("fibres",swatch)
     layer.veil.set_shader_parameter("dye",dye)
     layer.veil.set_shader_parameter("onset",hue.x)
    layer.veil.set_shader_parameter("value",trial[1])
    layer.veil.set_shader_parameter("feather",trial[2])
    layer.veil.set_shader_parameter("shine",hue.y*trial[3])
    layer.details.set_shader_parameter("shine",hue.y*trial[3])
    layer.details.set_shader_parameter("strength",trial[4])
    layer.details.set_shader_parameter("pigment",trial[5])
    layer.details.render_priority=trial[6]
    await observe(id+"_"+trial[0],v)
  g.wipe()
  await process_frame
 var out=FileAccess.open(destination.path_join("studio.json"),FileAccess.WRITE)
 out.store_string(JSON.stringify({"frames":frames,"details":layers}," ",true,true))
 out.close()
 g.free()
 print("TRESSES ",frames.size()," views, ",layers.size()," near heads")
 quit()
