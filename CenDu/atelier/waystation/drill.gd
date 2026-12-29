## Headless validation of the real prop placement and hand-to-letter handoff.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Reel=preload("res://prologue/waystation.gd")
const Coverage=preload("res://prologue/coverage.gd")
const Flight=preload("res://prologue/airmail.gd")
const Budget=preload("res://world/rig_budget.gd")
var stage:Reel
var field:Field
var worst:=.0
var worst_pose:=.0
var holds:=0
var errors:=0
var checked:=0
func _initialize():
 start.call_deferred()
func check(ok:bool,msg:String):
 checked+=1
 if not ok:
  if errors<6:printerr("FAILED ",msg)
  errors+=1
func start():
 var args=OS.get_cmdline_user_args()
 var detail:=0 if "low" in args else 2
 Budget.style=0 if "tied" in args else 1
 field=Field.new()
 root.add_child(field)
 field.setup({"quality":detail},null,null)
 stage=Reel.new()
 field.add_child(stage)
 stage.setup(field,detail)
 if "camera" in args:await cameras()
 else:await audit()
 field._views_clear()
 stage.finish()
 field.queue_free()
 await process_frame
 await process_frame
 quit(int(errors>0))
func cameras():
 var frame:=field._view(0,false)
 frame.vp.size=Vector2i(1600,900)
 var cam:Camera3D=frame.cam
 var roll=Coverage.new()
 field.sky.concord("title")
 roll.setup(stage,cam)
 var measure:={}
 var last:Transform3D
 var last_i:=-1
 for j in range(roundi(Flight.END*30)):
  var t:=j/30.
  roll.move(t)
  var shot:int=roll.shot
  var name0:String=Flight.MARKS[shot][1]
  if not measure.has(name0):measure[name0]=[INF,0.,INF,0.,0.,0.]
  check(cam.transform.is_finite(),"camera")
  var sample=cam.unproject_position(stage.to_global(roll.focus))
  var m=measure[name0]
  for k in 2:
   m[k*2]=minf(m[k*2],sample[k])
   m[k*2+1]=maxf(m[k*2+1],sample[k])
  if last_i==shot:
   var spin:=cam.basis.get_rotation_quaternion().angle_to(last.basis.get_rotation_quaternion())*30.
   if spin>m[4]:m[4]=spin;m[5]=t
  last=cam.transform
  last_i=shot
  if t<31.5:check(Rect2(12.,62.,1576.,776.).has_point(sample),"focus at %.3f is %s"%[t,sample])
  if t>=3.9 and t<=28.366:check(roll.eye.y>.852,"low view")
  if t>=17.5 and t<28.36:
   for side in ["eye_l","eye_r"]:
    var gaze=stage.reader.joint(side)
    var px=cam.unproject_position(gaze)
    if shot in [5,7,8]:check(Rect2(15.,79.,1570.,742.).has_point(px),"lost eye "+str(t)+" "+str(px))
 for tag in measure:
  var m=measure[tag]
  print("FRAME ",tag," x %.1f–%.1f y %.1f–%.1f peak %.2f at %.3f"%m)
 print("COVERAGE ",checked," tests ",errors," failures")
func probe_bill():
 for ob in stage.choreo.bird.find_children("*","MeshInstance3D",true,false):
  var vertices:=PackedVector3Array()
  for j in ob.mesh.get_surface_count():
   var corners:PackedVector3Array=ob.mesh.surface_get_arrays(j)[Mesh.ARRAY_VERTEX]
   vertices.append_array(corners)
  shapes[ob]=vertices
  clearance[ob.name]=[INF,-1.,Vector3.ZERO]
func measure_wings(t:float):
 if t<3.16 or t>23.31:return
 var s:=stage.global_transform.affine_inverse()
 for ob in shapes:
  var view:Transform3D=s*ob.global_transform
  var v:PackedVector3Array=shapes[ob]
  var sample=clearance[ob.name]
  var min0:float=sample[0]
  for p in v:
   var x:Vector3=view*p
   if absf(x.x)>.812 or absf(x.z)>.317:continue
   var gap:=x.y-.86
   if gap<min0:
    min0=gap
    sample[0]=gap;sample[1]=t;sample[2]=x
var shapes:={}
var clearance:={}
func audit():
 var fps:=120 if "full" in OS.get_cmdline_user_args() else 30
 var before:Transform3D
 var jump:=.0
 var jump_t:=.0
 var low:=INF
 var high:=-INF
 var last_phase:=.0
 var spin_t:=.0
 var spin:=.0
 probe_bill()
 var records:={}
 var end=roundi(fps*Flight.END)
 for j in range(end+1):
  var t=float(j)/fps
  stage.step(t)
  measure_wings(t)
  var c:=stage.choreo
  var bird:=stage.to_local(c.bird.global_position)
  var b=stage.global_transform.affine_inverse()*c.bird.global_transform
  check(b.is_finite() and absf(b.basis.determinant()-1.)<.00001,"paper bird at "+str(t))
  if j>0:
   var dist=bird.distance_to(before.origin)*fps
   if dist>jump:jump=dist;jump_t=t
   var rotation=b.basis.get_rotation_quaternion().angle_to(before.basis.get_rotation_quaternion())*fps
   if rotation>spin:spin_t=t;spin=rotation
  before=b
  check(c.crank>=last_phase-.00001,"lid went backwards at "+str(t))
  last_phase=c.crank
  if c.held:
   holds+=1
   if c.bill_gap>worst:
    worst=c.bill_gap
    worst_pose=t
   check(c.bill_gap<.00031,"missed closure at %.4f by %.6f"%[t,c.bill_gap])
  if t>=3.9 and t<22.79:
   low=minf(bird.y,low)
   high=maxf(bird.y,high)
  check(c.letter.visible!=stage.actor_anchor.visible,"letter exchange")
  if j%int(fps*.5)==0 or j%11==0 and t>7.55 and t<10.65:
   var eye=stage.to_local(stage.reader.eyes())
   var ink=stage.to_local(stage.reader.address())
   var bill=stage.to_local(stage.mail.beak_tip())
   var stud=stage.to_local(stage.mail.catch_tip())
   var strap=stage.to_local(stage.mail.strap_tip())
   if t>=17.5:
    check(eye.y>1.46 and eye.y<1.91,"head position")
    check(ink.distance_to(eye)>.163,"letter in face")
   if absf(t-8.5)<.23 or (t>9.2 and t<10.681) or t in [3.5,4.5,12.,14.,17.5,19.,21.,25.,27.]:
    print("SAMPLE ",snappedf(t,.001)," ",("ink %s eye %s"%( [ink,eye])) if t>=17.5 else ("bill %s stud %s strap %s bird %s"%[bill,stud,strap,bird]))
   records[j]=[b,eye,ink,stage.needle.rotation.y]
 for j in range(end,-1,-1):
  if not records.has(j):continue
  var old=records[j]
  stage.step(float(j)/fps)
  var bird=stage.global_transform.affine_inverse()*stage.choreo.bird.global_transform
  check(bird.is_equal_approx(old[0]),"unstable pose "+str(j))
  if float(j)/fps>=17.5:
   check(stage.to_local(stage.reader.eyes()).distance_to(old[1])<.00001,"gaze drift")
   check(stage.to_local(stage.reader.address()).distance_to(old[2])<.00001,"page drift")
  check(absf(old[3]-stage.needle.rotation.y)<.00001,"dial drift")
 for key in clearance:
  var v=clearance[key]
  print("BIRD ",key," %.4f mm at %.3f "%[v[0]*1000.,v[1]],v[2])
  check(v[0]>-.00015,"clipped "+key)
 check(holds>fps,"missing contacts")
 print("PEAK bird ",jump," m/s at ",jump_t," speed ",spin," rad/s at ",spin_t," low/high ",low," ",high)
 print("PROLOGUE ",checked," checks ",holds," contacts max ",worst*1000.," mm at ",worst_pose," failures ",errors)

