## Read the actual belltower and the seven-place palette in Voyage.
extends SceneTree
const J=preload("res://core/journey.gd")
const Art=preload("res://world/brush.gd")
const Fort=preload("res://world/citadel.gd")
func _initialize():
 call_deferred("run")
func run():
 var art=Art.new()
 var game=J.new()
 var f=Fort.new()
 var shell=PackedVector3Array()
 root.add_child(f)
 f.build(art,game,2)
 for q in f.bells:
  var p:Vector3=q.global_position
  if p.z> -75.:continue
  print(q.name," pivot ",p," ",q.transform," parent ",q.get_parent().transform)
  for child in q.get_parent().get_children():
   if child is MeshInstance3D:
    print("Mesh ",child.name," ",child.get_aabb()," world ",child.global_transform*child.get_aabb()," tris ",child.mesh.get_faces().size()/3)
    if child==q:continue
    shell.append_array(child.global_transform*child.mesh.get_faces())
    # Record the nearest layer of stone around the span.
    var heights:={}
    for v in child.mesh.get_faces():
     var pos:Vector3=child.global_transform*v
     if p.x<0. and pos.y>16.0 and pos.x> -5.06:
      var station:=Vector3(snappedf(pos.x,.05),snappedf(pos.y,.05),snappedf(pos.z,.05))
      heights[station]=1
    if heights.size()>0:
     var coords=heights.keys()
     coords.sort()
     var file:=FileAccess.open(OS.get_environment("CANTICLE_WORK")+"/supports.txt",FileAccess.WRITE)
     for row in coords:file.store_line(str(row))
     file.close()
     print("Cores ",coords.size())
 var tracery:=PackedVector3Array()
 var window:=PackedVector3Array()
 # Dedicated-server MultiMesh transforms are identity. Recreate the
 # attachment matrices from the same instance records used by place().
 for m in game.land.castles:
  if m.pos.z> -79. or m.k not in ["glass","belfry"]:continue
  var p:Vector3=m.pos
  if m.k=="glass" and absf(p.x)<.1 and absf(p.z+81.52)<.07:
   var at:=Transform3D(Basis(Vector3.UP,m.angle).scaled(Vector3.ONE*m.s),p)
   var source:=f.glass.GLASS[f._seal(p)] as String
   window.append_array(at*f.glass._asset(source).get_faces())
  elif m.k=="belfry" and absf(absf(p.x)-7.032)<.04 and absf(p.z+86.04)<.08:
   for face in 4:
    var at:=Transform3D(Basis(Vector3.UP,m.angle+face*TAU/4.).scaled(Vector3.ONE*m.s),p)
    tracery.append_array(at*f.glass._asset("belfry_crown").get_faces())
 for pair in [["tracery",tracery],["window",window]]:
  var outfile:=FileAccess.open(OS.get_environment("CANTICLE_WORK")+"/"+pair[0]+".bin",FileAccess.WRITE)
  outfile.store_buffer(pair[1].to_byte_array())
  outfile.close()
  print("DECOR ",pair[0]," ",pair[1].size()/3)
 var out:=FileAccess.open(OS.get_environment("CANTICLE_WORK")+"/towers.bin",FileAccess.WRITE)
 out.store_buffer(shell.to_byte_array())
 out.close()
 print("Face samples ",shell.size()/3)
 for z in game.land.castles:
  if z.pos.z< -77. and z.pos.x<=0:print(z)
 f.free()
 quit()

