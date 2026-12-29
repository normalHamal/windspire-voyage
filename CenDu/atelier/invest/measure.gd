## Export the actual in-game trajectories. Row data uses metres; each transform
## has four XYZ columns, in order basis X, basis Y, basis Z and translation.
## --headless --script …/measure.gd -- /absolute/output [region] [hair_slot]
extends SceneTree
const Film=preload("res://invest/film.gd")
const Seals=preload("res://signets/seals.gd")
const Record=preload("res://invest/angles.gd")
var folder:=""
var levels:=[]
var style:=0
func _initialize():call_deferred("main")
func flatten(items:Array)->Array:
 var values:=[]
 for v in items:values.append_array([v.x,v.y,v.z])
 return values
func values(t:Transform3D)->Array:
 return flatten([t.basis.x,t.basis.y,t.basis.z,t.origin])
func chart(key:String):
 var film:=Film.new()
 root.add_child(film)
 film.setup(key,style,Vector2i(1600,900),1)
 film.render_target_update_mode=SubViewport.UPDATE_DISABLED
 var track:=[]
 var error:=.0
 var detach:=.0
 var shift:=.0
 var last:=Transform3D()
 var returned:=.0
 var speed:=.0
 var stare:=[.0,.0]
 var cross:=[.0,.0]
 var photo:=[9999.,9999.]
 for f in range(331):
  var t:=f/30.
  film.seek(t)
  var matrix:Transform3D=film.seal.transform
  if f>=63 and f<115:
   var diff:=matrix.origin.distance_to(Film.REST)
   error=maxf(error,diff)
   if f>=98 and f<111:
    detach=maxf(detach,film.courier.die().origin.distance_to(film.resident.die().origin))
    shift=maxf(shift,film.courier.die().basis.get_rotation_quaternion().angle_to(film.resident.die().basis.get_rotation_quaternion()))
  if f>0:speed=maxf(speed,matrix.origin.distance_to(last.origin)*30.)
  last=matrix
  var groups=[film.courier.eyes(),film.resident.eyes()]
  for k in 2:
   var x:Array=groups[k]
   for m in 2:
    var target:Vector3=x[4]-x[m]
    var gl:Vector3=x[2+m]
    stare[k]=maxf(stare[k],gl.angle_to(target))
    if (f<9 or t>8.51):
     var centre:Vector3=film.resident.eye() if k==0 else film.courier.eye()
     cross[k]=maxf(cross[k],gl.angle_to(centre-x[m]))
  var mark=film.roll.shot
  if mark==3 or mark==4:
   var eye:Vector3=film.courier.eye() if mark==3 else film.resident.eye()
   var xy:=film.lens.unproject_position(eye)
   photo[mark-3]=minf(photo[mark-3],minf(minf(xy.y-68,832-xy.y),minf(xy.x,1600-xy.x)))
  track.append({"matrix":values(matrix),"camera":values(film.lens.transform),"fov":film.lens.fov,
   "aim":flatten([film.roll.aim]),"focus":flatten([film.roll.focal]),"courier":flatten(groups[0]),"witness":flatten(groups[1]),"cut":mark,
   "lid":[film.courier.closure,film.resident.score.blink]})
 for f in range(330,-1,-3):
  film.seek(f/30.)
  var matrix:=values(film.seal.transform)
  for j in 12:returned=maxf(returned,absf(matrix[j]-track[f].matrix[j]))
  var frame:=values(film.lens.transform)
  for j in 12:returned=maxf(returned,absf(frame[j]-track[f].camera[j]))
 var detail={
   "offset_mm":error*1000.,"handoff_error_mm":detach*1000.,"hinge_deg":rad_to_deg(shift),
   "peak_m_s":speed,"replay":returned,"goal_deg":[rad_to_deg(stare[0]),rad_to_deg(stare[1])],
   "partner_deg":[rad_to_deg(cross[0]),rad_to_deg(cross[1])],"eye_margin_px":photo}
 levels.append([key,detail])
 var file:=FileAccess.open(folder.path_join(key+".json"),FileAccess.WRITE)
 file.store_string(JSON.stringify({"key":key,"style":style,"fps":30,"marks":Record.MARKS,"rows":track,"data":detail}))
 file.close()
 print(key,"   ",detail)
 film.finish()
 film.queue_free()
 await process_frame
func main():
 var args:=OS.get_cmdline_user_args()
 folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 var names:Array=Seals.ORDER if args.size()<2 or args[1]=="all" else [String(args[1])]
 if args.size()>2:style=int(args[2])
 for k in names:await chart(k)
 var report:=FileAccess.open(folder.path_join("index.json"),FileAccess.WRITE)
 report.store_string(JSON.stringify(levels," ",false,true))
 report.close()
 print("FILM   ",levels.size()*331," frames")
 await process_frame
 quit()
