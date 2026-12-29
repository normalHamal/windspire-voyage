## Visual cross-check of a generic, directly loaded GLB. No editor import,
## no game scripts or shader overrides. Each timed pair shows an actual pose.
extends SceneTree
const LOOKS=[
 ["05",Vector3(34.61,2.911,25.951),Vector3(47.4,3.98,24.79),23.7,[45,62]],
 ["06",Vector3(58.06,4.832,27.83),Vector3(73.69,6.98,28.66),20.3,[30,69]],
 ["07",Vector3(62.34,4.923,15.94),Vector3(65.63,8.937,1.46),22.6,[66,84]],
 ["08",Vector3(31.67,14.66,6.37),Vector3(45.47,8.37,-8.14),26.4,[79,182]],
 ["10",Vector3(57.68,11.9,-7.34),Vector3(63.739,16.496,-23.04),19.4,[54,158]]]
func _initialize():
 run.call_deferred()

func run():
 var path:=OS.get_cmdline_user_args()
 if path.size()!=2:
  push_error("Expected GLB and test directory")
  quit(1)
  return
 DirAccess.make_dir_recursive_absolute(path[1])
 var reader:=GLTFDocument.new()
 var state:=GLTFState.new()
 var code:=reader.append_from_file(path[0],state)
 if code!=OK:
  push_error(error_string(code))
  quit(1)
  return
 var top:=reader.generate_scene(state)
 root.add_child(top)
 var tracks:AnimationPlayer=top.find_children("*","AnimationPlayer",true,false)[0]
 tracks.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 tracks.play(tracks.get_animation_list()[0])
 var sky:=WorldEnvironment.new()
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color(.691,.801,.894)
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color(.864,.874,.924)
 env.ambient_light_energy=.787
 env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
 sky.environment=env
 root.add_child(sky)
 var sun:=DirectionalLight3D.new()
 sun.light_color=Color(1.,.906,.789)
 sun.light_energy=1.871
 sun.shadow_enabled=true
 sun.directional_shadow_max_distance=44.
 sun.rotation_degrees=Vector3(-53.,28.,.0)
 root.add_child(sun)
 var cam:=Camera3D.new()
 cam.current=true
 cam.keep_aspect=Camera3D.KEEP_WIDTH
 root.add_child(cam)
 # A real third-party viewer can supply its own rig. The imported binary's
 # emissive surfaces, albedo, packed normals and animation remain unaltered.
 var torch:=OmniLight3D.new()
 torch.light_color=Color(1.,.741,.412)
 torch.light_energy=4.6
 torch.omni_range=11.921
 cam.add_child(torch)
 torch.position=Vector3(-1.213,.9,-4.892)
 await process_frame
 for q in LOOKS:
  cam.position=q[1]
  cam.look_at(q[2])
  cam.fov=rad_to_deg(2.*atan(18./float(q[3])))
  cam.force_update_transform()
  cam.reset_physics_interpolation()
  for t in q[4]:
   tracks.seek(float(t-1)/30.,true)
   tracks.advance(0.)
   for i in 3:await process_frame
   RenderingServer.force_draw(false)
   var image:=root.get_texture().get_image()
   var filename:String=path[1]+"/"+q[0]+"_%03d.png"%t
   var result:=image.save_png(filename)
   if result!=OK:
    push_error(error_string(result))
    quit(1)
    return
   print("RENDER ",q[0]," ",t," ",image.get_size())
 quit()

