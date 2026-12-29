## Export independent evaluations. Matrices are world-space columns, 12 floats.
extends SceneTree
const Grantor=preload("res://invest_resident/grantor.gd")
var problems:=0

func _initialize():
 call_deferred("capture")

func record(w:Grantor)->PackedVector3Array:
 var result:=PackedVector3Array()
 var sk:=w.sk
 for j in range(-1,sk.get_bone_count()):
  var m:Transform3D=w.die() if j<0 else sk.global_transform*sk.get_bone_global_pose(j)
  result.append(m.basis.x)
  result.append(m.basis.y)
  result.append(m.basis.z)
  result.append(m.origin)
 for v in w.eyes():result.append(v)
 result.append(Vector3(w.gaze.closed,w.twist.x,w.twist.y))
 result.append(Vector3(w.gaze.error.x,w.gaze.error.y,w.wrist_error))
 result.append(w.eye())
 return result

func capture():
 var args:=OS.get_cmdline_user_args()
 var key:=args[0]
 var folder:=args[1]
 var rate:=int(args[2]) if args.size()>2 else 30
 var first:=(float(args[3])-1.)/30. if args.size()>3 else .0
 var end:=(float(args[4])-1.)/30. if args.size()>4 else 11.
 var count:=1+roundi((end-first)*float(rate))
 var w:=Grantor.new()
 root.add_child(w)
 var since:=Time.get_ticks_usec()
 if not w.setup(key):
  push_error("Cannot initialize "+key)
  quit(18)
  return
 var build:=Time.get_ticks_usec()-since
 var sk:=w.sk
 var labels:=[]
 for j in sk.get_bone_count():labels.append(String(sk.get_bone_name(j)))
 var table:={"key":key,"role":w.role,"fold":w.gaze.firmness,"rate":rate,"first":first,"length":count,"names":labels,"removed":w.taken,
  "hair":is_instance_valid(w.gaze.crease.hair.mount),"eyes":w.gaze.pupil.glasses.size()}
 print("Active ",key," ",labels.size()," removed ",w.taken," hair ",table.hair," eye ",table.eyes," usec ",build)
 if not table.hair or table.eyes!=1:problems+=1
 DirAccess.make_dir_recursive_absolute(folder)
 var output:=FileAccess.open(folder.path_join(key+".bin"),FileAccess.WRITE)
 var samples:={}
 since=Time.get_ticks_usec()
 for j in count:
  var t:=first+float(j)/float(rate)
  w.seek(t)
  var row:=record(w)
  output.store_buffer(row.to_byte_array())
  if j%11==0:samples[j]=row
  if j==0 or j==count-1:print("Pos ",j," ",w.eye()," ",w.die().origin," ",w.twist," err ",w.wrist_error)
 output.close()
 var took:=Time.get_ticks_usec()-since
 var reverse:=samples.keys()
 reverse.reverse()
 for j in reverse:
  w.seek(first+float(j)/float(rate))
  if record(w).to_byte_array()!=samples[j].to_byte_array():
   problems+=1
   if problems<=3:push_error("Seek drift at "+str(j))
 w.clear()
 w.free()
 var meta:=FileAccess.open(folder.path_join(key+".json"),FileAccess.WRITE)
 meta.store_string(JSON.stringify(table,"  ")+"\n")
 meta.close()
 print("Measured ",key," fps ",rate," each ",float(took)/float(count)," us, ",reverse.size()," repeat, ",problems," failures")
 quit(19 if problems else 0)

