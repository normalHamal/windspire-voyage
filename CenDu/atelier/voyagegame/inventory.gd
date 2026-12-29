## A conservative, LOD-0 geometry inventory to accompany the release GPU timings.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const J=Field.J
const Vault=preload("res://core/vault.gd")
var field:=Field.new()
var sim:=J.new(4)
var speaker:=Field.Sound.new()
var cfg=Vault.DEFAULTS.duplicate()
var ports=Field.Ports.new()
var cache:Dictionary={}
func _initialize():run.call_deferred()
func run():
 cfg.quality=0 if "-low" in OS.get_cmdline_user_args() else 1
 root.add_child(speaker)
 root.add_child(field)
 field.setup(cfg,ports,speaker)
 ports.setup([-1,-2,1001,1002],cfg)
 var visits=[[.0,28.,.0,-.09,"sword"],[.0,-33.74,.0,-.088,"stick"],[37.49,25.25,PI*.5,-.082,"spear"],[.0,-62.67,.0,.083,"sword"]]
 for i in 4:
  var p=sim.players[i]
  var home=visits[i]
  p.pos=sim.land.position(home[0],home[1])
  p.yaw=home[2]
  p.body_yaw=p.yaw
  p.pitch=home[3]
  p.weapon=home[4]
  p.region=sim.land.region(p.xy())
  p.ground=sim.land.material(p.xy())
 sim.events.clear()
 field.start(sim)
 field.set_screen("play")
 for i in 18:field.draw_frame(.02,.02)
 for item in field.views:inspect(item.cam)
 cache.clear()
 field.clear()
 speaker.finish()
 await create_timer(.116).timeout
 field.queue_free()
 speaker.queue_free()
 await process_frame
 quit()

func facets(m:Mesh):
 if cache.has(m):return cache[m]
 var count:=0
 if m is ArrayMesh:
  for i in m.get_surface_count():
   count+=maxi(0,m.surface_get_array_index_len(i))/3
 else:count=m.get_faces().size()/3
 cache[m]=count
 return count

func covered(bounds:AABB,planes:Array)->bool:
 var h=bounds.size*.5
 var middle=bounds.get_center()
 for plane in planes:
  if plane.distance_to(middle)>h.dot(plane.normal.abs()):return false
 return true

func inspect(cam:Camera3D):
 var planes=cam.get_frustum()
 var groups:Dictionary={}
 var samples:=[]
 var all:=0
 var calls:=0
 for q in field.find_children("*","GeometryInstance3D",true,false):
  var n=q as GeometryInstance3D
  if not n or not n.is_visible_in_tree() or (n.layers&cam.cull_mask)==0:continue
  var box=n.global_transform*n.get_aabb()
  if box.size.length_squared()>.0005 and not covered(box,planes):continue
  var d=box.get_center().distance_to(cam.global_position)
  if n.visibility_range_end>0 and d>n.visibility_range_end:continue
  if n.visibility_range_begin>0 and d<n.visibility_range_begin:continue
  var m:Mesh
  var count=1
  if n is MeshInstance3D:m=n.mesh
  if n is MultiMeshInstance3D and n.multimesh:
   m=n.multimesh.mesh
   count=n.multimesh.instance_count
  if not m:continue
  var tris=facets(m)*count
  var path=String(n.get_path())
  var group="props"
  if field.sky.is_ancestor_of(n):group="sky"
  elif field.stage.fortress.is_ancestor_of(n):group="fort"
  elif field.stage.woods.is_ancestor_of(n):group="forest"
  elif field.stage.is_ancestor_of(n):group="map"
  elif field.fx.is_ancestor_of(n):group="fx"
  else:
   for index in field.bodies:
    if field.bodies[index].is_ancestor_of(n):group="hero" if field.bodies[index].actor.hero else "foes"
   for index in field.people:
    if field.people[index].is_ancestor_of(n):group="locals"
  if not groups.has(group):groups[group]=[0,0]
  all+=tris
  calls+=m.get_surface_count()
  groups[group][0]+=tris
  groups[group][1]+=m.get_surface_count()
  var details=[group,m.resource_name,count,n.name]
  if n.material_override and n.material_override is ShaderMaterial:details.append(n.material_override.shader.resource_path.get_file())
  samples.append([tris,d,details,path])
 samples.sort_custom(func(x,y):return x[0]>y[0])
 print("VIEW ",cam.global_position," ",all," ",calls," ",groups)
 for j in mini(samples.size(),25):
  var sample=samples[j]
  print(" TRI ",sample[0]," at ",snappedf(sample[1],.1)," ",sample[2]," ",sample[3].right(68))
