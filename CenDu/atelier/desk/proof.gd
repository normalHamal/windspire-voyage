## Run only on a graphical driver, never writes to the in-game gallery.
extends SceneTree
const Paper=preload("res://desk/stationery.gd")
func _initialize():call_deferred("main")
func main():
 var args:=OS.get_cmdline_user_args()
 var folder:=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 var sheet=Paper.new()
 root.add_child(sheet)
 sheet.setup()
 var seals=load("res://signets/seals.gd") if ResourceLoader.exists("res://signets/seals.gd") else null
 for i in 7:
  sheet.prepare(i,seals.print_texture(Paper.Story.ORDER[i]) if seals else null)
  sheet.impression(seals!=null)
  await process_frame
  for j in 2:
   sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
   await RenderingServer.frame_post_draw
  var image=sheet.get_texture().get_image()
  assert(image.get_size()==sheet.DIMS)
  var key=Paper.Story.ORDER[i]
  var path=folder.path_join(key+".png")
  assert(image.save_png(path)==OK)
  print(key,": ",image.get_size())
 sheet.close()
 sheet.queue_free()
 await process_frame
 quit()
