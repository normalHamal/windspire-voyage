## Headless verification. Live rigs, camera positions, light adaptation and
## checked pose restoration. Output uses a streaming record per posture.
extends SceneTree
const Gallery=preload("res://folio/viewer.gd")
const Portrait=preload("res://world/portrait.gd")
const Residents=preload("res://world/locals.gd")
const TRACK=["head","eye_l","eye_r","lid_upper_l","lid_lower_l","lid_upper_r","lid_lower_r","face_brow_in_l","face_brow_in_r","face_brow_out_l","face_brow_out_r","face_cheek_l","face_cheek_r","face_ala_l","face_ala_r","face_corner_l","face_corner_r","face_jaw","neck_01"]
var show=Gallery.new()
var talk=Portrait.new()
var out:FileAccess
var saved:Dictionary={}
var checks:=0
var failures:PackedStringArray=[]
var poses:=0
var max_drift:=.0
var overhead:Array=[]
var selection:Array=[]
var checked:Dictionary={}
func _initialize():
 run.call_deferred()
func check(condition:bool,what:String):
 checks+=1
 if condition:return
 if failures.size()<18:push_error(what)
 failures.append(what)

func put_pose(t:Transform3D)->Array:
 var m=t.basis
 var p=t.origin
 return [m.x.x,m.y.x,m.z.x,p.x,m.x.y,m.y.y,m.z.y,p.y,m.x.z,m.y.z,m.z.z,p.z]
func snapshot(id:String,tag:String,module,camera:Camera3D):
 var s:Skeleton3D=module.rig
 s.force_update_all_bone_transforms()
 camera.force_update_transform()
 var raw=[]
 var bind=[]
 for key in TRACK:
  var idx:=s.find_bone(key)
  var t:=s.get_bone_global_pose(idx)
  check(t.is_finite(),id+" finite "+key)
  raw.append(put_pose(t))
  if not saved.has(id):bind.append(put_pose(s.get_bone_global_rest(idx)))
 if not saved.has(id):saved[id]=bind
 var target=camera.get_camera_transform()
 var material=module.pupil.glasses[0][4]
 var lids:Vector4=material.get_shader_parameter("lid_flex")
 var points=[]
 for i in 2:
  var site:Vector3=module.cornea[i]
  var eye:=s.get_bone_global_pose(s.find_bone("eye_l" if i==0 else "eye_r"))
  check(site.distance_to(eye.origin)<.009,id+" dome pivot")
  points.append([site.x,site.y,site.z])
 out.store_line(JSON.stringify([id,tag,module.attention,put_pose(s.global_transform),put_pose(target),raw,[lids.x,lids.y,lids.z,lids.w],points],"",true,true))
 poses+=1

func when(a,phase:float)->float:
 return (4.*(3.786+sin(a.offset)*.59)-a.offset+phase)/sqrt(a.pace)

func facial(s:Skeleton3D):
 var data=[]
 for key in TRACK:data.append(s.get_bone_pose(s.find_bone(key)))
 return data
func drift(s:Skeleton3D,reference)->float:
 var d:=.0
 var now=facial(s)
 for k in reference.size():
  d=maxf(d,now[k].origin.distance_to(reference[k].origin))
  for col in 3:d=maxf(d,now[k].basis[col].distance_to(reference[k].basis[col]))
 return d

func anatomy(c,id:String):
 var face=c.crease
 check(face.count>60 and face.target!=null,id+" outer fold")
 selection.append([id,face.count,face.cost])
 if checked.has(id):return
 checked[id]=c.firmness
 var before:ArrayMesh=face.source
 var after:ArrayMesh=face.target.mesh
 check(before!=after and before.get_surface_count()==after.get_surface_count(),id+" independent copy")
 for i in before.get_surface_count():
  check(before.surface_get_material(i)==after.surface_get_material(i),id+" material retained")
  var old=before.surface_get_arrays(i)
  var now=after.surface_get_arrays(i)
  for field in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES]:
   check(old[field]==now[field],id+" fixed topology "+str(field))
  var source:PackedFloat32Array=old[Mesh.ARRAY_WEIGHTS]
  var current:PackedFloat32Array=now[Mesh.ARRAY_WEIGHTS]
  check(source.size()==current.size(),id+" weight count")
  if source==current:continue
  var difference:=.0
  for v in range(0,source.size(),4):
   var total:=.0
   for j in 4:total+=source[v+j]-current[v+j]
   difference=maxf(difference,absf(total))
  check(difference<.00008,id+" normalisation "+str(difference))

func environment(c,id:String,index:int):
 anatomy(c,id)
 check(c.installed and c.rig!=null,id+" installation")
 check(c.pupil.glasses.size()==1,id+" individual shader")
 check(c.pupil.value.distance_to(c.pupil.MOODS[index])<.001,id+" opening light")
 if c.pupil.glasses.size()!=1:return
 var g=c.pupil.glasses[0]
 var old=g[3];var current=g[4]
 check(old.shader.resource_path=="res://shaders/cornea.gdshader",id+" original ocular material")
 check(current.shader.resource_path=="res://eyeline/umber.gdshader",id+" own ocular material")
 check(old!=current and current.get_shader_parameter("iris")==old.get_shader_parameter("iris") and current.get_shader_parameter("iris")!=null,id+" retained iris")
 check(current.get_shader_parameter("pigment")==old.get_shader_parameter("pigment"),id+" retained colour")
 check(current.get_shader_parameter("response").distance_to(c.pupil.value)<.001,id+" live exposure")

func profile(id:String):
 var c=show.visitor
 show.clean=true
 show.frozen=false
 show.orbit=false
 show.gaze=true
 show.atmosphere(0)
 show.select(id,0)
 check(show.actor.local_ready and show.eyes==c.rig,id+" gallery rig")
 environment(c,id,0)
 check(show.pupil.glasses.is_empty(),id+" no hero materials")
 var a=show.actor.local_actor
 for mode in 3:
  show.frame(mode,true)
  show.home(true)
  snapshot(id,"gallery_"+str(mode),c,show.lens)
 show.magnify(.014)
 show._angle=.0
 show._pitch=.027
 show.advance(.0)
 check(absf(show._span-.203)<.0001,id+" closest orbit")
 for phase in [.0,.013,.024,.029,.033,.037,.041,.045,.049,.053,.063,.073,.079,.087,.094,.104,.114,.124,.137,.151,.172,.298,.339,.411,.885,1.863]:
  show.clock=when(a,phase)
  show.advance(.0)
  snapshot(id,"blink_%.3f"%phase,c,show.lens)
 for view in [[-81,0],[-39,0],[-27,-13],[0,-16],[0,13],[21,3],[28,12],[41,17],[119,0],[155,62]]:
  show._angle=deg_to_rad(float(view[0]))
  show._pitch=deg_to_rad(float(view[1]))
  for phase in [.063,.114,.883]:
   show.clock=when(a,phase)
   show.advance(.0)
   if view[0]>90:check(c.attention<.001,id+" turn away")
   snapshot(id,"orbit_%s_%s_%.3f"%[view[0],view[1],phase],c,show.lens)
 show.home(true)
 show.gaze=false
 show.advance(.0)
 check(c.attention<.001,id+" no eye contact")
 snapshot(id,"free",c,show.lens)
 show.gaze=true
 show._angle=.1
 show.advance(.0)
 show.frozen=true
 var note=facial(c.rig)
 var held=show.clock
 for i in 32:show.advance(1./60.)
 var delta=drift(c.rig,note)
 max_drift=maxf(max_drift,delta)
 check(held==show.clock and delta<.000024,id+" still pause (%s)"%delta)
 for k in 4:
  show.atmosphere(k)
  show.advance(1./60.)
  check(c.pupil.value.distance_to(c.pupil.MOODS[k])<.00001,id+" frozen light")
  check(held==show.clock,id+" no time step during pause")
  check(drift(c.rig,note)<.000024,id+" no face drift while lighting")
 show.frozen=false
 show.clean=false
 show.trigger()
 for k in [2,1,3,0]:
  show.atmosphere(k)
  for i in 63:
   show.advance(1./30.)
   if i in [0,4,14,42]:snapshot(id,"act_%s_%s"%[k,i],c,show.lens)
  check(c.pupil.value.distance_to(c.pupil.MOODS[k])<.008,id+" adapting light")
 check(show.beat<.0,id+" recovery")
 var shader=c.pupil.glasses[0][4]
 var prior=c.pupil.glasses[0][3]
 var original=prior.get_shader_parameter("response")
 var start=Time.get_ticks_usec()
 for i in 80:
  c.restore()
  c.process(show.lens,show.clock,1./60.,true)
 overhead.append((Time.get_ticks_usec()-start)/80.)
 check(shader!=prior and original==prior.get_shader_parameter("response"),id+" shared material not mutated")
 show.wipe()
 check(not c.installed and c.pupil.glasses.is_empty() and c.original.is_empty(),id+" deactivation")

func conversation(id:String):
 var c=talk.visitor
 for zoom in [false,true]:
  talk.show_actor(id,zoom)
  environment(c,id,0)
  check(c.rig==talk.actor.local_actor.rig,id+" speech rig")
  var a=talk.actor.local_actor
  for phase in [.063,.114,.36,.879,1.702,2.011,2.69]:
   talk.time=when(a,phase)
   talk.sentence=1.5
   talk.advance(.0,true)
   snapshot(id,("near_" if zoom else "talk_")+"%.3f"%phase,c,talk.camera)
  talk.time=.97
  talk.sentence=.0
  for i in 154:
   talk.advance(1./30.,true)
   if i in [0,3,18,37,59,76,94,111,126,153]:
    snapshot(id,("still_" if zoom else "live_")+str(i),c,talk.camera)
  check(talk.actor.reading<.001,id+" sentence release")
 talk.release()
 check(not c.installed and c.pupil.glasses.is_empty(),id+" speech clear")

func hero():
 talk.show_actor("hero",false)
 check(talk.actor.courier!=null and not talk.visitor.installed,"pause remains courier")
 talk.release()
 await process_frame
 show.select("hero",0)
 check(show.actor.courier!=null and not show.visitor.installed and show.pupil.glasses.size()>0,"gallery remains courier")
 show.frame(3,true)
 show.express(1)
 show.advance(.02)
 check(show.pupil.glasses[0][4].shader.resource_path=="res://shaders/sumi.gdshader","hero material")
 show.wipe()
 show.select("guard",1)
 check(not show.visitor.installed and show.eyes==null,"enemy unaffected")
 show.wipe()

func run():
 var args=OS.get_cmdline_user_args()
 var dest=args[0]
 DirAccess.make_dir_recursive_absolute(dest)
 out=FileAccess.open(dest.path_join("trace.jsonl"),FileAccess.WRITE)
 root.add_child(show)
 show.setup(Vector2i(1280,720))
 root.add_child(talk)
 talk.setup(804)
 for id in Residents.TRAITS:
  if args.size()>1 and not "all" in args and not id in args:continue
  profile(id)
  conversation(id)
  await process_frame
  print(id,"  poses ",poses," checks ",checks," failures ",failures.size())
 if "hero" in args:await hero()
 show.free()
 talk.free()
 out.close()
 var note={"keys":TRACK,"bind":saved,"checks":checks,"poses":poses,"issues":Array(failures),"paused_drift":max_drift,"microseconds":overhead,"copy":selection,"fold":checked}
 out=FileAccess.open(dest.path_join("skeleton.json"),FileAccess.WRITE)
 out.store_string(JSON.stringify(note,"",true,true))
 out.close()
 print("EYELINE ",poses," poses, ",checks," checks, ",failures.size()," failures. Pause drift ",max_drift)
 quit(1 if failures.size()>0 else 0)

