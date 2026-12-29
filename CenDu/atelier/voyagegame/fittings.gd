## Verify every rigid draw in the three presentation levels against native
## skin transforms at both endpoints and the centre of all 47 actions.
extends SceneTree
const J=preload("res://core/journey.gd")
const P=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
var checks=0
var faults=0
var figure=P.new()
var hero=J.Fighter.new().setup(0,Vector3.ZERO,.214)
func yes(condition,message):
 checks+=1
 if condition:return
 if faults<12:printerr("FAIL ",message)
 faults+=1
func _initialize():run.call_deferred()
func run():
 root.add_child(figure)
 figure.build(Art.new(),hero)
 var c=figure.courier
 var ref=c.Actor.instantiate()
 var source=ref.find_children("*","Skeleton3D",true,false)[0]
 var resources={}
 for m in source.find_children("*","MeshInstance3D",true,false):
  if "Sleet" in str(m.name):resources[m.name]=m
 for level in [0,1,2,0]:
  c.budget.install(level)
  var loader=c.budget.fittings
  var palette=c.budget.stream
  var expected_native=level==0 or not palette.allowed()
  yes(palette.active!=expected_native,"stream mode at level "+str(level))
  print("level ",level," active ",palette.active," surfaces ",palette.bindings.size())
  var tracks=loader.tracks
  yes(tracks.size()==3,"sword, scabbard, hair accessories")
  var testpoints=[]
  for obj in tracks:
   var joint=tracks[obj][0]
   var inv=tracks[obj][1]
   yes(not obj.skin,"rigid prop has no bound skin")
   yes(obj.layers==figure.layer,"camera layer")
   for k in obj.mesh.get_surface_count():
    var source_data=obj.mesh.surface_get_arrays(k)
    yes(source_data[Mesh.ARRAY_BONES]==null,"no unused bone data")
    yes(source_data[Mesh.ARRAY_WEIGHTS]==null,"no unused weights")
   if not resources.has(obj.name):continue
   var raw=resources[obj.name]
   var slot=-1
   for j in raw.skin.get_bind_count():
    if raw.skin.get_bind_name(j)==c.skeleton.get_bone_name(joint):slot=j
   yes(slot>=0,"bind slot")
   yes(raw.skin.get_bind_pose(slot).is_equal_approx(inv),"same inverse bind")
   for j in raw.mesh.get_surface_count():
    var data=raw.mesh.surface_get_arrays(j)
    var live=obj.mesh.surface_get_arrays(j)
    yes(data[Mesh.ARRAY_VERTEX]==live[Mesh.ARRAY_VERTEX],"source positions")
    yes(data[Mesh.ARRAY_INDEX]==live[Mesh.ARRAY_INDEX],"source topology")
    var i=int(data[Mesh.ARRAY_VERTEX].size()/2)
    var e=data[Mesh.ARRAY_VERTEX][i]
    testpoints.append([obj,joint,e,raw.skin.get_bind_pose(slot)*e])
  for shot in c.A.clips:
   var animation=c.player.get_animation(shot)
   c.player.play(shot,0.)
   for t in [.0,.5,1.]:
    c.player.seek(animation.length*t,true)
    c.skeleton.force_update_all_bone_transforms()
    loader.apply()
    palette.upload()
    if palette.active:
     var v=Vector3(-.894,1.772,.077)
     var xyzw=Vector4(v.x,v.y,v.z,1.)
     for k in [0,1,17,21,34,57,81,90]:
      var frame=c.skeleton.get_bone_global_pose(palette.slots[k])*palette.inverse[k]
      var x=palette.rows[k*3].dot(xyzw)
      var y=palette.rows[k*3+1].dot(xyzw)
      var z=palette.rows[k*3+2].dot(xyzw)
      yes((frame*v).distance_to(Vector3(x,y,z))<.000001,"palette row "+str(k)+" "+shot)
    for q in testpoints:
     var expected=c.skeleton.get_bone_global_pose(q[1])*q[3]
     var actual=q[0].transform*q[2]
     yes(actual.distance_to(expected)<.000003,"exact pose "+shot+" "+str(t))
  await process_frame
 ref.free()
 figure.queue_free()
 await process_frame
 print("Fittings ",checks," exact binding checks / ",faults," failures")
 quit(1 if faults else 0)

