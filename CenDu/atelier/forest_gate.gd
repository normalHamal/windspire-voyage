extends SceneTree
const G=preload("res://nature/grove.gd")
const MaterialSet=preload("res://nature/masonry.gd")
var world=Node3D.new()
var camera=Camera3D.new()
var grove
var frame=-1
var views=[
 [Vector3(0,4,-18),Vector3(0,4,0),45.],
 [Vector3(1,2.3,-10),Vector3(0,3.4,0),45.],
 [Vector3(-5,1.7,-12),Vector3(0,3.6,0),54.]]
var n=0
var id=""
func _init():call_deferred("prepare")
func prepare():
 root.add_child(world)
 id=OS.get_cmdline_user_args()[0]
 var box=load("res://src/lightbox.gd").new()
 world.add_child(camera);world.add_child(box)
 box.setup(camera)
 box.backdrop.hide();box.shadow.hide()
 for m in box.get_children():
  if m is MeshInstance3D:m.hide()
 var shrine=load("res://nature/architecture.gd").new()
 world.add_child(shrine)
 shrine.gate(Vector3.ZERO,.0)
 shrine.tower(Vector3(11,.0,17.),.46,.91)
 shrine.build()
 var floor0=MeshInstance3D.new()
 var gg=PlaneMesh.new();gg.size=Vector2(44.,46.)
 floor0.mesh=gg
 floor0.material_override=MaterialSet.rock()
 world.add_child(floor0)
 frame=0
func _process(_time):
 if frame<0:return false
 if n>=views.size():
  world.queue_free()
  return true
 var row=views[n]
 if frame==0:
  camera.position=row[0];camera.look_at(row[1]);camera.fov=row[2]
 RenderingServer.force_draw(false,1./60.)
 if frame==6:
  var file=ProjectSettings.globalize_path("res://../.work/shots/"+id+"_"+str(n)+".png")
  var result=root.get_texture().get_image().save_png(file)
  print("Test ",n," ",result)
  frame=-1;n+=1
 frame+=1
 return false

