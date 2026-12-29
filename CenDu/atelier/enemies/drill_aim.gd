## Standalone motion probe. Run only in the isolated rehearsal mirror.
extends SceneTree
const Fighter = preload("res://core/fighter.gd")
const Puppet = preload("res://world/puppet.gd")
const Brush = preload("res://world/brush.gd")

func _initialize():
 _probe.call_deferred()

func _probe():
 if ProjectSettings.get_setting("application/config/name","")!="Citadel Drill Offline":
  quit(2)
  return
 var brush = Brush.new()
 var p = Fighter.new()
 p.setup_enemy({"id":"archer00","k":"archer","pos":Vector3(-5.,1.,4.),"angle":.93},1)
 var rig = Puppet.new()
 root.add_child(rig)
 rig.build(brush,p,false)
 var tries := 0
 var visible := 0
 var peak := .0
 var axis_error := .0
 var near := 9.
 var far := .0
 var grip := .0
 var delta := .0
 var pole := ""
 var worst := ""
 var checks := 0
 var shaft := 9.
 var misses := ""
 var left:PackedVector3Array=rig.parts.handL.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
 var last := {}
 var samples := 0
 for view in [-.7,-.26,.0,.12,.61]:
  for pitch in [-.65,-.27,.0,.18,.53]:
   for gait in [0.,1.]:
    tries += 1
    p.attack("bolt")
    p.velocity=Vector2.ZERO
    rig.walk=gait
    rig.phase=.28*tries
    rig.pace=gait*2.71
    rig.stride=Vector2(cos(tries),sin(tries))
    var origin:Vector3=p.eye()-Vector3.UP*.065
    p.aim = origin+Vector3(.0,.0,7.).rotated(Vector3.RIGHT,-pitch).rotated(Vector3.UP,PI-p.yaw+view)
    var frames := ceili(p.duration*60.)
    for i in frames+1:
     p.elapsed=i/60.
     p.connected=p.elapsed>=p.start_hit
     rig.tick(1./60.,tries*.37+p.elapsed)
     samples += 1
     for k in ["armR","elbowR","handR","armL","elbowL","handL"]:
      var q:Quaternion = rig.parts[k].quaternion
      if i>0:
       var d:=rad_to_deg(q.angle_to(last[k]))
       if d>delta:
        delta=d
        pole="%s %d/%.3f pitch %.3f yaw %.3f gait %.1f" % [k,i,p.elapsed,pitch,view,gait]
      last[k]=q
     var bow:Node3D=rig.attachments.bow
     grip=maxf(grip,bow.global_position.distance_to(rig.parts.handL.to_global(Vector3(.0,-.065,.022))))
     if not rig.arrow.is_visible_in_tree():
      continue
     visible += 1
     var right:Vector3=rig.parts.handR.to_global(Vector3(.0,-.065,.022))
     var center:Vector3=rig.arrow.global_position
     peak=maxf(peak,right.distance_to(center))
     for line:Node3D in rig.strings:
      peak=maxf(peak,line.to_global(Vector3.UP*.5).distance_to(center))
     var b:Vector3=rig.arrow.position
     var miss:=Vector2(b.x,b.y).distance_to(Vector2(Puppet.HostilePose.SHELF.x,Puppet.HostilePose.SHELF.y))
     if miss>axis_error:
      worst="%d/%.3f pitch %.3f yaw %.3f gait %.1f" % [i,p.elapsed,pitch,view,gait]
      axis_error=miss
     var rel:Transform3D=rig.arrow.global_transform.affine_inverse()*rig.parts.handL.global_transform
     for vertex in left:
      var v:=rel*vertex
      if v.z<.0 and v.z>-.91:
       var gap:=Vector2(v.x,v.y).length()
       if gap<shaft:
        shaft=gap
        misses="%d/%.3f pitch %.3f yaw %.3f gait %.1f" % [i,p.elapsed,pitch,view,gait]
     near=minf(near,b.z)
     far=maxf(far,b.z)
    if p.connected:checks+=1
 print("CD Archer ",tries," aimed shots ",samples," poses visible ",visible," nock error mm ",peak*1000.," bow error mm ",grip*1000.)
 print("CD Archer shaft clearance mm ",1000.*shaft," at ",misses)
 print("CD Archer tuning mm ",axis_error*1000.," span ",near,"..",far," ",worst)
 print("CD Archer max angular step ",delta," degrees / 60 Hz ",pole)
 rig.free()
 quit(0 if checks==tries and visible>0 and peak<.00001 and grip<.00001 and shaft>.013 and axis_error<.00002 and delta<49. else 1)
