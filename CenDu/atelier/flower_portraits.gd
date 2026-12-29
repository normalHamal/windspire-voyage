## Render the control icons directly from the GLB specimens, no flat proxies.
extends SceneTree
const Theatre=preload("res://folio/viewer.gd")
const Herb=preload("res://herbal/herbarium.gd")
var view:=Theatre.new()
func _initialize():
 call_deferred("run")
func run():
 var dest=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(dest)
 root.add_child(view)
 view.setup(Vector2i(448,448))
 view.transparent_bg=true
 view.clean=true
 for key in Herb.ORDER:
  view.select(key,6)
  assert(not view.failed)
  view.studio.env.background_mode=Environment.BG_COLOR
  view.studio.env.background_color=Color(0.,.0,.0,.0)
  view.studio.backdrop.hide()
  view.studio.floor_plate.hide()
  view.studio.shadow.hide()
  view.frame(1,true)
  view._default_span=float({"herb_haven":.576,"herb_fen":.483,"herb_bell":.322,"herb_court":.415,"herb_kiln":.702,"herb_keep":.547,"herb_spire":.589}[key])
  if key=="herb_bell":
   view._aim=view.botany.center()
  view._target=view._aim
  view._span=view._default_span
  view.advance(.0)
  for r in 3:
   await process_frame
   RenderingServer.force_draw(false,1./60.)
  var shot=view.get_texture().get_image()
  var limit=shot.get_used_rect()
  assert(limit.size.x>130 and limit.size.y>110)
  shot.fix_alpha_edges()
  shot.resize(208,208,Image.INTERPOLATE_LANCZOS)
  if shot.save_png(dest.path_join(key+".png"))!=OK:
   push_error(key)
   quit(1)
   return
  print(key," ",limit," ",shot.get_format())
 view.wipe()
 view.free()
 await process_frame
 quit()
