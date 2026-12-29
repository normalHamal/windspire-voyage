## GLES lifecycle regression. Exercise instant dismiss, then normal viewing.
extends SceneTree
const Film=preload("res://invest/film.gd")
const Cards=preload("res://desk/ritual.gd")
const Story=preload("res://core/chronicle.gd")
func _initialize():call_deferred("cycle")
func cycle():
 var a:=OS.get_cmdline_user_args()
 var repeat:=4
 var start=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)
 for i in 4:await process_frame
 for k in repeat:
  var desk="tray" in a
  var seen="draw" in a or ("some" in a and k%2==0)
  var film=Cards.new() if desk else Film.new()
  root.add_child(film)
  if desk:
   film.build({Story.ORDER[0]:true},0,Vector2i(512,288),1)
   film.update_image()
  else:
   film.setup(Story.ORDER[k],k%2,Vector2i(512,288),1)
   film.seek(6.28)
  if seen:
   await RenderingServer.frame_post_draw
   for j in 2:await process_frame
  film.finish()
  film.queue_free()
  for j in 5:await process_frame
  print("TURNOVER ",k," ",seen," ",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED)-start)
 for j in 3:await process_frame
 quit()
