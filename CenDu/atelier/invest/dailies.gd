## Obtain full render-target frames, independently of the desktop and campaign save.
## -- /directory width style (all|district) frame,frame,… [flat] [dry] [grade]
extends SceneTree
const Film=preload("res://invest/film.gd")
const Seals=preload("res://signets/seals.gd")
var folder:=""
var args:=OS.get_cmdline_user_args()
func _initialize():call_deferred("main")
func main():
 folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 var w:=int(args[1])
 var keys:Array=Seals.ORDER if args[3]=="all" else Array(args[3].split(","))
 var pics:=args[4].split(",")
 for key in keys:
  var film:=Film.new()
  root.add_child(film)
  var size:=Vector2i(w,roundi(w*9./16.))
  film.setup(key,int(args[2]),size,2 if not "low" in args else 0)
  film.defocus=not "flat" in args
  if "dry" in args:film.key_light.shadow_enabled=false
  if "grade" in args:
   film.lamps[1].light_energy=.683
   film.world.environment.ambient_light_energy=.53
   film.sun(Vector3(.54,.31,.79),"ffdaaf",.49,false)
  if "door" in args:film.place.builder(true)
  for j in 4:await process_frame
  for code in pics:
   var idx:=int(code)
   film.seek(float(idx-1)/30.)
   if "door" in args:
    film.lens.position=Vector3(7.1,2.54,(idx-1)*.12)
    film.lens.look_at(Vector3(.0,2.12,.0))
    film.lens.fov=56.
    film.filter.visible=false
   await process_frame
   await RenderingServer.frame_post_draw
   var img:=film.get_texture().get_image()
   if img==null:quit(3);return
   var file:=folder.path_join("%s_%03d.png"%[key,idx])
   var status:=img.save_png(file)
   if status!=OK:quit(2);return
   print("FRAME   ",key,"  ",idx,"    ",film.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)," calls   ",file.get_file())
  film.finish()
  film.queue_free()
  await process_frame
 print("PRINTED ",keys.size()*pics.size()," renders")
 quit()
