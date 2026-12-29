## Portable glTF import smoke test. This project has no game scripts or shaders.
extends SceneTree
var count=0
var faults=0
var gap=.0
func test(value,caption):
 count+=1
 if not value:
  if faults<8:printerr("FAIL ",caption)
  faults+=1
func _initialize():run.call_deferred()
func run():
 var catalog=JSON.parse_string(FileAccess.get_file_as_string("res://Catalog.json"))
 for record in catalog.items:
  var scene=load("res://"+record.asset)
  test(scene!=null,record.id)
  if scene==null:continue
  var instance=scene.instantiate()
  root.add_child(instance)
  var parts=instance.find_children("*","MeshInstance3D",true,false)
  var clocks=instance.find_children("*","AnimationPlayer",true,false)
  test(parts.size()==int(record.sections),"branches")
  test(clocks.size()==1,"one clip")
  if clocks.is_empty():
   instance.free()
   continue
  var total=0
  var slots=0
  for part in parts:
   test(part.mesh.get_blend_shape_count()==6,"six wind channels")
   for i in part.mesh.get_surface_count():
    var m=part.mesh.surface_get_material(i)
    test(m!=null and m.albedo_texture!=null,"embedded anatomy")
    test(m!=null and m.vertex_color_use_as_albedo,"local colour")
    total+=part.mesh.surface_get_arrays(i)[Mesh.ARRAY_INDEX].size()/3
    slots+=1
  test(total==int(record.tris),"triangles")
  var player=clocks[0]
  test(player.has_animation("Sea breeze"),"clip name "+str(player.get_animation_list()))
  if player.has_animation("Sea breeze"):
   var animation=player.get_animation("Sea breeze")
   test(is_equal_approx(animation.length,8.),"eight seconds")
   player.play("Sea breeze")
   for t in [.0,.3,1.5,5.9,7.3]:
    player.seek(t,true)
    for part in parts:
     for i in 6:
      var phi=[1.,2.,5.][i/2]*TAU*t/8.
      var expected=.5+.5*(cos(phi) if i%2==0 else sin(phi))
      var error=absf(part.get_blend_shape_value(i)-expected)
      gap=maxf(gap,error)
      test(error<.0014,"wind "+str([record.id,t,i,part.get_blend_shape_value(i),expected]))
  print(record.id," branches ",parts.size()," slots ",slots," triangles ",total," clip ",player.get_animation_list())
  instance.free()
 print("Portable glTF ",count," checks and ",faults," faults. Largest sampled error ",gap)
 quit(faults)

