## Compare Godot mesh data independent of generated container UIDs.
extends SceneTree

func _initialize():
 var roots=OS.get_cmdline_user_args()
 if roots.size()!=2:
  quit(2)
  return
 for who in ["ling","lou"]:
  var src=ResourceLoader.load(roots[0].path_join(who+".res"),"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE)
  var dst=ResourceLoader.load(roots[1].path_join(who+".res"),"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE)
  if not src or not dst or src.resource_name!=dst.resource_name or src.get_surface_count()!=1 or dst.get_surface_count()!=1:
   quit(3)
   return
  if src.get_meta_list()!=dst.get_meta_list() or src.surface_get_arrays(0)!=dst.surface_get_arrays(0):
   quit(4)
   return
  for marker in src.get_meta_list():
   if src.get_meta(marker)!=dst.get_meta(marker):
    quit(5)
    return
  print("Identical mesh and profiles ",who)
 quit()

