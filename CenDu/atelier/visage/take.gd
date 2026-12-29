## Sample the gallery as played, with post-animation facial controls included.
## Each transform is local to its parent. A loop contains an exact end sample.
extends SceneTree
const Budget=preload("res://world/rig_budget.gd")
const V=preload("res://folio/viewer.gd")
const M=preload("res://visage/moods.gd")
const STEPS=120
const FINALE=720
const TIMELINE=[
 [0,0],[66,2],[135,4],[211,3],[274,6],[347,5],[434,7],[478,5],[497,0],[668,1],[707,0]]
# Frame, orbit, elevation, vertical span in metres, eye offset, horizontal offset
const MOVE=[
 [0,-61.,9.1,.751,-.104,-.031],
 [83,-29.,4.31,.453,-.047,-.017],
 [154,-14.,1.5,.393,-.039,-.018],
 [232,20.,-.73,.304,-.029,.008],
 [318,46.,.17,.347,-.038,.017],
 [412,32.,10.12,.429,-.043,.014],
 [492,15.,3.61,.341,-.015,.008],
 [544,3.,.92,.312,-.018,.0],
 [615,-19.,.67,.358,-.031,-.014],
 [720,-46.,-1.1,.641,-.083,-.026]]
const SELECT=[0,49,97,141,187,257,299,318,387,451,476,504,544,588,637,711]
var stage:=V.new()
var folder:=""
var movie:=false
var measure:=false
var marks:=false
var bones:=[]
var clips:=[]
var posebuf:=PackedByteArray()
var samples:=PackedFloat32Array()
var angles:=PackedFloat32Array()
var cursor:=0
var errors:=0
func _initialize():
 call_deferred("begin")
func ensure(ok:bool,what:String):
 if not ok:
  push_error(what)
  errors+=1
func begin():
 var args:=OS.get_cmdline_user_args()
 folder=args[0]
 measure=args.has("measure")
 movie=args.has("movie") or measure
 Budget.style=1 if movie and OS.get_environment("PORTRAIT_HAIR")=="guyan" else 0
 marks=args.has("preview")
 var size_x:=int(OS.get_environment("PORTRAIT_WIDTH"))
 if size_x<=0:size_x=1920
 root.add_child(stage)
 stage.setup(Vector2i(size_x,roundi(float(size_x)*.5625)))
 stage.clean=true
 stage.select("hero",0)
 for i in stage.eyes.get_bone_count():
  var tag=String(stage.eyes.get_bone_name(i))
  bones.append({"name":tag,"parent":stage.eyes.get_bone_parent(i),"bind":values(stage.eyes.get_bone_rest(i))})
 ensure(bones.size()==91,"skin joint count")
 samples.resize(7*bones.size())
 angles.resize(8)
 if not movie and not marks:
  for i in M.MAP.size():loop_take(i)
 await feature()
 if movie:
  var trace:=FileAccess.open(folder+"/record.dat",FileAccess.WRITE)
  trace.store_buffer(posebuf)
  trace.close()
  ensure(posebuf.size()==(FINALE*4*(7*91+8)), "one bone/camera record per movie image")
 if not movie and not marks:
  var bin:=FileAccess.open(folder+"/poses.dat",FileAccess.WRITE)
  bin.store_buffer(posebuf)
  bin.close()
  var json:=FileAccess.open(folder+"/timeline.json",FileAccess.WRITE)
  json.store_string(JSON.stringify({"bones":bones,"clips":clips,"rate":30,"keys":TIMELINE,"lines":[[494,565,"把信给我吧。"],[570,676,"风一来，咱们就出发。"]],"unit":"metre","camera":"position xyz quaternion xyzw fov"}, " "))
  json.close()
 print("TAKES ",cursor," frames ",clips.size()," clips ",errors," errors")
 stage.wipe()
 stage.free()
 await process_frame
 quit(0 if errors==0 else 1)
func values(t:Transform3D):
 var q=t.basis.orthonormalized().get_rotation_quaternion()
 return [t.origin.x,t.origin.y,t.origin.z,q.x,q.y,q.z,q.w]
func tpoint(data:PackedFloat32Array,where:int,t:Transform3D):
 var q:=t.basis.orthonormalized().get_rotation_quaternion()
 data[where]=t.origin.x;data[where+1]=t.origin.y;data[where+2]=t.origin.z
 data[where+3]=q.x;data[where+4]=q.y;data[where+5]=q.z;data[where+6]=q.w
func save_pose():
 # The gallery applies live hand contacts after FK. Export the underlying
 # pose so the blade and the armature keep their authored local axes.
 var hold=stage.actor.courier.contacts.hands
 for i in bones.size():
  var t:=stage.eyes.get_bone_pose(i)
  if hold.offsets.has(i):t.basis=Basis(hold.offsets[i])
  if hold.sword_back and i==hold.blade:t=hold.unturned
  if not t.is_finite() or absf(t.basis.determinant()-1.)>.001:ensure(false,"pose transform")
  tpoint(samples,i*7,t)
 tpoint(angles,0,stage.lens.global_transform)
 angles[7]=stage.lens.fov
 posebuf.append_array(samples.to_byte_array())
 posebuf.append_array(angles.to_byte_array())
 cursor+=1
func configure(i:int):
 stage.select("hero",0)
 stage.gaze=true
 stage.clean=true
 stage.actor.courier.rest=.61
 stage.fighter.anim_seed=.0
 stage.acting.next(i,true)
 stage.frame(2,true)
 stage.orbit=false
func frame_at(angle:float,elevation:float,height:float,cut:float,dx:float,dt:float):
 stage._angle=deg_to_rad(angle)
 stage._pitch=deg_to_rad(elevation)
 stage._aim=stage._eye_position+Vector3(.0,cut,-.053)
 stage._aim+=Vector3(cos(stage._angle),.0,-sin(stage._angle))*dx
 stage._target=stage._aim
 stage._default_span=height
 stage._span=height
 stage.advance(dt)
 stage.lens.force_update_transform()
 stage.eyes.force_update_all_bone_transforms()
func loop_take(k:int):
 configure(k)
 var t0:=cursor
 var start:=posebuf.size()
 var end:=0
 for i in STEPS:
  stage.actor.courier.rest=fposmod(.61+i/30.,4.)
  stage.acting.time=i/30.
  stage.clock=stage.acting.time
  frame_at(.0,2.04,.437,-.031,.0,.0)
  save_pose()
  if i==0:end=posebuf.size()
 posebuf.append_array(posebuf.slice(start,end))
 cursor+=1
 clips.append({"key":M.MAP[k].key,"title":M.MAP[k].title,"length":STEPS,"first":t0,"loop":true})
 print("LOOP ",clips.back().key," element ",t0)
func motion(t:int):
 var i:=1
 while i<MOVE.size()-1 and t>MOVE[i][0]:i+=1
 var a0:Array=MOVE[maxi(0,i-2)]
 var a:Array=MOVE[i-1]
 var b:Array=MOVE[i]
 var b1:Array=MOVE[mini(MOVE.size()-1,i+1)]
 var mix:=inverse_lerp(float(a[0]),float(b[0]),t)
 var track:=[]
 for k in range(1,a.size()):
  track.append(cubic_interpolate(a[k],b[k],a0[k],b1[k],mix))
 return track
func feature():
 configure(0)
 var edge:=0
 var t0:=cursor
 for i in FINALE+1:
  if edge<TIMELINE.size() and i==TIMELINE[edge][0]:
   stage.acting.next(TIMELINE[edge][1]-stage.acting.state)
   edge+=1
  # The same silent articulation used by the interactive letter rehearsal.
  # Fit the performance inside the existing twenty-four second take.
  stage.acting.speech_at=float(i-480)/30. if i>=480 and i<=714 else -1.
  var path=motion(i)
  frame_at(path[0],path[1],path[2],path[3],path[4],.0 if i==0 else 1./30.)
  if movie or marks:
   if i==0 and not measure:
    for j in 3:
     await process_frame
     RenderingServer.force_draw(false,1./30.)
   if i<FINALE and (movie or SELECT.has(i)):
    var shot=folder+"/face_%04d.png"%i
    if not measure and (marks or OS.get_environment("PORTRAIT_RETAKE")=="1" or not FileAccess.file_exists(shot)):
     await process_frame
     stage.render_target_update_mode=SubViewport.UPDATE_ONCE
     RenderingServer.force_draw(false,1./30.)
     var im:=stage.get_texture().get_image()
     var temp=folder+"/partial.png"
     ensure(im.save_png(temp)==OK,"raster")
     ensure(DirAccess.rename_absolute(temp,shot)==OK,"plate")
     if marks or i%15==0:print("SHOT ",i," / ",FINALE," ",im.get_size())
    if movie:save_pose()
    else:cursor+=1
  else:save_pose()
 clips.append({"key":"Return","title":"归信","length":FINALE,"first":t0,"loop":false})
