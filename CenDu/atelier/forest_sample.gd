extends SceneTree
const G=preload("res://nature/grove.gd")
const MaterialSet=preload("res://nature/masonry.gd")
var world=Node3D.new()
var camera=Camera3D.new()
var grove=G.new()
var frame=-1
var views=[
 [Vector3(0,4,-18),Vector3(0,4,0),45.],
 [Vector3(2,1.34,-6),Vector3(0,1.,0),44.],
 [Vector3(0,6,-9),Vector3(-4,7,1),47.]]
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
 world.add_child(grove);grove.initialize()
 grove.pine(Vector3(-6.,0.,.0),11.,.84)
 grove.cedar(Vector3(.0,.0,2.),11.,.15)
 grove.ash(Vector3(6.,0.,.0),10.,.0)
 for j in 6:
  var a=float(j)
  grove.rock(Vector3(-7.+2.4*a,0.,-.488),.71,a,j)
  grove.fern(Vector3(-5.8+1.8*a,.0,-2.21),1.35,a,j)
  grove.grass(Vector3(-5.8+1.8*a,.0,-1.51),1.87,47)
  grove.leaves(Vector3(-5.1+2.03*a,.0,-3.1),1.1,16,1.,true)
 grove.stump(Vector3(-1.,.0,-3.),1.,.58)
 grove.build()
 for j in 5:
  var obj=MeshInstance3D.new();var geo=BoxMesh.new();geo.size=Vector3(4.2,2.77,1.)
  obj.mesh=geo;obj.position=Vector3((j-2.)*4.,.98,6.)
  obj.material_override=[MaterialSet.wall(),MaterialSet.ashlar(),MaterialSet.stone(),MaterialSet.tiles(),MaterialSet.timber()][j]
  world.add_child(obj)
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

