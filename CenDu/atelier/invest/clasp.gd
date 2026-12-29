## Export the same chased relief that appears over the breastplate in game.
extends SceneTree
const Insignia=preload("res://world/insignia.gd")
func _initialize():
 Insignia.craft()
 var mesh=Insignia.piece
 var parts=mesh.surface_get_arrays(0)
 var vertices:PackedVector3Array=parts[Mesh.ARRAY_VERTEX]
 var colors:PackedColorArray=parts[Mesh.ARRAY_COLOR]
 var indices:PackedInt32Array=parts[Mesh.ARRAY_INDEX]
 var stream=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 for i in range(0,indices.size(),3):
  for j in [0,2,1]:
   var slot=indices[i+j]
   var p=vertices[slot]
   var tint=colors[slot].srgb_to_linear()
   for x in [p.x,p.y,p.z,tint.r,tint.g,tint.b]:stream.store_float(x)
 stream.close()
 print("RELIEF ",indices.size()/3," triangles")
 quit()
