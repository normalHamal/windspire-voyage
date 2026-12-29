## Pose sampler for the independent full-mesh floor test.
## The packet layout is documented in terrain.py. No save files are opened.
extends SceneTree
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
const A=preload("res://core/arsenal.gd")
const Puppet=preload("res://world/puppet.gd")
const Brush=preload("res://world/brush.gd")
const Atlas=preload("res://core/atlas.gd")
const TAKES={"Roll":"roll","Fall":"down","Rise":"rise","Death":"dead","Hit_Heavy":"hurt"}
const SAMPLE={"Roll":Vector2i(6,15),"Fall":Vector2i(13,33),"Rise":Vector2i(0,8),"Death":Vector2i(17,51),"Hit_Heavy":Vector2i(5,24)}
var atlas:=Atlas.new()
var rig:=Puppet.new()
var p:=F.new()
var file:FileAccess
var joints:FileAccess
var seams:=false
var retain:=false
var repeated:=0
var mismatch:=0
var extra_frames:={}
var frames:=0
var at:=.0
var heading:=.0
var idx:=0
var mode:=0
var k:=.0
var max_contact:=.0
var prev:Transform3D
var first:=true
func _initialize():
 call_deferred("run")
func pose(dt:float=.0):
 rig.tick(dt,.0)
 var c=rig.courier
 var q=c.quiver
 var ramp=c.footing.ramp
 var m=q.body.transform
 var slope:=.0
 var end:=.0
 var low:=.0
 var high:=.0
 var border:=.0
 var base:float=c.footing.heel_plane
 var along:=.0
 var axis:=Vector3.ZERO
 if (ramp.active or ramp.upright) and not ramp.slab.is_empty():
  slope=ramp.slope
  end=ramp.slab.length
  low=ramp.low_h
  high=ramp.high_h
  border=ramp.floor_h
  base=ramp.base
  along=ramp.along
  axis=c.global_basis.transposed()*B.v3(ramp.slab.axis)
 var anchor:Transform3D=c.skeleton.get_bone_global_pose(c.joints.scabbard)
 var wrist:Transform3D=anchor.affine_inverse()*m
 var turn:=.0
 var travel:=.0
 if not first:
  turn=prev.basis.orthonormalized().get_rotation_quaternion().angle_to(wrist.basis.orthonormalized().get_rotation_quaternion())
  travel=prev.origin.distance_to(wrist.origin)
 prev=wrist
 first=false
 var packed:=PackedFloat32Array([idx,at,heading,mode,k,c.tick,q.contact,slope,end,low,high,border,
   base,along,axis.x,axis.y,axis.z,turn,travel,.0])
 for v in [m.basis.x,m.basis.y,m.basis.z,m.origin]:
  packed.append(v.x)
  packed.append(v.y)
  packed.append(v.z)
 file.store_buffer(packed.to_byte_array())
 # The binary armature capture is sparse. It includes the maximum stop,
 # the deepest slides and the most rapid changes of direction.
 if joints:
  var focus:=idx==0 and is_equal_approx(k,roundf(k)) and mode!=4
  var moment:=int(roundf(c.tick))
  var close:=idx==6 and at<.18 and mode<4 and moment in [0,1,2,9,10,11,12,18,20,24,26,29,33,36,38,41]
  close=close and absf(c.tick-moment)<.0001 and heading>1.2 and heading<5.54
  if idx==6 and at<.57 and mode in [1,2,3] and moment in [15,16,17,19,21,23,25,27,37] and absf(c.tick-moment)<.0001:close=true
  if focus or close or extra_frames.has(frames) or q.contact>.024 or turn>.171 or travel>.073:
   joints.store_32(frames)
   for j in c.skeleton.get_bone_count():
    var bone=c.skeleton.get_bone_global_pose(j)
    for v in [bone.basis.x,bone.basis.y,bone.basis.z,bone.origin]:joints.store_buffer(PackedFloat32Array([v.x,v.y,v.z]).to_byte_array())
 if retain and (q.contact>.0 or turn>.05):
  q.advance(c)
  repeated+=1
  if not m.is_equal_approx(q.body.transform):
   mismatch+=1
   if mismatch<4:print("Repeated mismatch ",frames," ",c.shot,c.tick," ",q.body.transform.origin.distance_to(m.origin))
 frames+=1
 max_contact=maxf(max_contact,q.contact)
func take(clip:String,step:float):
 p.cue(TAKES[clip],float(A.clips[clip].ticks)/30.)
 var zone:Vector2i=SAMPLE[clip]
 k=zone.x
 first=true
 while k<=zone.y+.0001:
  p.elapsed=k/30.
  pose()
  k+=step
func fast(start:float):
 p.cue("down",1.112)
 p.elapsed=start/30.
 first=true
 k=-1.
 pose()
 p.cue("rise",.253)
 for i in 16:
  k=i
  p.elapsed=p.duration*float(i)/15.
  pose(0. if not i else p.duration/15.)
func exercise(step:float,dense:bool):
 mode=0
 for clip in TAKES:
  take(clip,step if clip!="Death" else 1.)
  mode+=1
 for sample in ([11.,14.,16.,17.9,18.8] if dense else [16.,18.8]):
  fast(sample)
  mode+=1
func run():
 var args=OS.get_cmdline_user_args()
 if args.is_empty():
  printerr("Supply output binary path after --")
  quit(2)
  return
 file=FileAccess.open(args[0],FileAccess.WRITE)
 if not file:
  quit(3)
  return
 seams=args.has("--seams")
 var dense=args.has("--dense")
 p.setup(0,Vector3(.0,.0,22.),.0)
 p.weapon="bow"
 p.bag.arrow=24
 p.grounded=true
 p.force=2
 p.slots["护符"]="jade"
 p.slots["腕具"]="ward"
 p.slots["足具"]="cleats"
 root.add_child(rig)
 rig.build(Brush.new(),p,false,2)
 rig.floor_at=atlas
 retain=args.has("--retain")
 var watch:=args.find("--track")
 if watch>=0 and args.size()>watch+1:
  var numbers=JSON.parse_string(FileAccess.get_file_as_string(args[watch+1]))
  if not numbers is Array:
   quit(4)
   return
  for id in numbers:extra_frames[int(id)]=true
 if args.has("--skin"):
  joints=FileAccess.open(args[0]+".skin",FileAccess.WRITE)
  var names=FileAccess.open(args[0]+".bones",FileAccess.WRITE)
  var labels=[]
  for i in rig.courier.skeleton.get_bone_count():labels.append(rig.courier.skeleton.get_bone_name(i))
  names.store_string(JSON.stringify(labels))
  names.close()
 exercise(.25,true)
 for slab:Dictionary in atlas.spans:
  if is_equal_approx(slab.a.y,slab.b.y):continue
  idx+=1
  var places=[-.165,.0,.157,slab.length*.5,slab.length-.155,slab.length,slab.length+.162]
  if dense:places=[-.522,-.254,-.084,.0,.095,.253,.553,slab.length*.5,slab.length-.582,slab.length-.271,slab.length-.073,slab.length,slab.length+.079,slab.length+.265,slab.length+.552]
  if args.has("--pilot") and slab.id!="drain":continue
  for d:float in places:
   at=d
   var xy:Vector2=B.flat(slab.a)+slab.axis*at
   var pos:Vector3=atlas.position(xy.x,xy.y)
   var actual:float=lerpf(slab.a.y,slab.b.y,clampf(at/slab.length,.0,1.))
   if absf(pos.y-actual)>.07:continue
   p.pos=pos
   var headings:=12 if dense else 8
   for j in headings:
    if seams:
     if idx==6:
      if not (d<.56 and j in [3,4,5,6,7,9,10,11] or j in [0,7] and d>slab.length-.6):continue
     elif not (d in [-.522,-.254,.095,.253,.553] and j in [3,4,5,9,10,11]):continue
    heading=float(j)*TAU/headings
    p.yaw=B.bearing(slab.axis)+heading
    p.body_yaw=p.yaw
    exercise(.5 if dense else 1.,dense)
  print("Quiver terrain ",idx," ",slab.id," ",frames," frames")
 file.close()
 if joints:joints.close()
 if retain:print("Quiver paused samples ",repeated,", differences ",mismatch)
 rig.free()
 print("QUIVER_TERRAIN ",frames," samples, peak correction ",snappedf(max_contact*1.e3,.1)," mm")
 await process_frame
 quit(0 if mismatch==0 else 1)

