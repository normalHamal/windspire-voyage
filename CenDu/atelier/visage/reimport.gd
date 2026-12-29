## Load the portable GLB with fresh resources. Test evaluated animation, not the
## accessor arrays alone. Run the film first, followed by each loop without resets.
extends SceneTree

var maximum:=0.
var worst:=""
var sampled:=0
func _initialize():
 call_deferred("inspect")
func fail(why:String):
 push_error(why)
 quit(1)
func measure(tr:Transform3D,poses:PackedFloat32Array,n:int,tag:String):
 var loc:=Vector3(poses[n],poses[n+1],poses[n+2])
 var q:=Quaternion(poses[n+3],poses[n+4],poses[n+5],poses[n+6])
 var r:=tr.basis.get_rotation_quaternion()
 var diff:=maxf(tr.origin.distance_to(loc),sqrt(minf((r-q).length_squared(),(r+q).length_squared())))
 sampled+=1
 if diff>maximum:
  maximum=diff
  worst=tag
func inspect():
 var project:=OS.get_cmdline_user_args()[0]
 var glb:=project+"/model/Visage/CenDu.Visage.glb"
 var src:=project+"/.work/visage/take/"
 if not FileAccess.file_exists(src+"timeline.json"):src=project+"/atelier/visage/samples/"
 var db=JSON.parse_string(FileAccess.get_file_as_string(src+"timeline.json"))
 var rows:=FileAccess.get_file_as_bytes(src+"poses.dat").to_float32_array()
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 if doc.append_from_file(glb,state)!=OK:return fail("glTF decoding")
 var rig:=doc.generate_scene(state,30.,false,false)
 if not rig:return fail("scene creation")
 root.add_child(rig)
 var sk:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
 var lens:Camera3D=rig.find_children("*","Camera3D",true,false)[0]
 var player:AnimationPlayer=rig.find_children("*","AnimationPlayer",true,false)[0]
 if sk.get_bone_count()!=91 or player.get_animation_list().size()!=9:return fail("rig or action count")
 var lookup:=[]
 for b in db.bones:
  var i:=sk.find_bone(b.name)
  if i==-1:return fail("unbound joint "+b.name)
  lookup.append(i)
 var slots:Array=db.clips
 slots.push_front(slots.pop_back())
 for take in slots:
  var key:String="Visage_"+take.key
  var n:=int(take.length)
  if not player.has_animation(key):return fail("missing "+key)
  var clip:=player.get_animation(key)
  if absf(clip.length-n/30.)>.0001:return fail("duration "+key)
  player.play(key)
  for t in n+1:
   player.seek(t/30.,true)
   var base=(int(take.first)+t)*(91*7+8)
   for j in 91:
    var id=lookup[j]
    measure(sk.get_bone_pose(id),rows,base+j*7,"%s %s %d"%[key,sk.get_bone_name(id),t])
   measure(lens.global_transform,rows,base+91*7,key+" lens "+str(t))
  print("GLB ",key," ",clip.length," s, tracks ",clip.get_track_count()," max ",maximum," at ",worst)
 rig.free()
 print("GLB evaluated ",sampled," bone and camera poses, max component norm ",maximum," at ",worst)
 if maximum>.000025:return fail("pose drift")
 if sampled!=1689*92:return fail("sample count")
 await process_frame
 quit()

