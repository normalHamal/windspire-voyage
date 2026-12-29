## Deterministic repeated seeks, independent re-entry and resource isolation.
extends SceneTree
const Grantor=preload("res://invest_resident/grantor.gd")
var fails:=0
var tests:=0
var worst:=.0

func expect(ok:bool,label:String):
 tests+=1
 if ok:return
 fails+=1
 if fails<=8:push_error(label)

func _initialize():
 call_deferred("run")
func record(a:Grantor)->PackedByteArray:
 var p:=PackedVector3Array()
 for j in a.sk.get_bone_count():
  var m:Transform3D=a.sk.get_bone_global_pose(j)
  p.append(m.origin)
  p.append(m.basis.x)
  p.append(m.basis.y)
  p.append(m.basis.z)
 for q in a.eyes():p.append(q)
 p.append(a.eye())
 p.append(a.die().origin)
 return p.to_byte_array()
func run():
 var a:=Grantor.new()
 root.add_child(a)
 var rng:=RandomNumberGenerator.new()
 rng.seed=27072026
 var data:={}
 for label in Grantor.ORDER:
  expect(a.setup(label),"setup "+label)
  if not a.ready_to_pose:continue
  var b:=Grantor.new()
  root.add_child(b)
  expect(b.setup(label),"setup 2 "+label)
  expect(a._paint!=b._paint,"material alias")
  var sample:={}
  for phase in 251:
   var t:=rng.randf_range(.0,11.)
   a.seek(t)
   b.seek(11.-t)
   worst=maxf(worst,a.wrist_error)
   expect(a.wrist_error<.000002,label+" arm "+str(t))
   expect(a.eye().is_finite() and a.eye().y>1.33,label+" bent")
   expect(a.gaze.error.is_finite(),label+" eyes")
   if t>=2.1:expect(a.die().is_equal_approx(Transform3D(Basis(Vector3.UP,PI),Vector3(-.083,1.171,.0))),label+" shift")
   sample[t]=record(a)
  var sequence:=sample.keys()
  sequence.reverse()
  for t in sequence:
   b.seek(t)
   expect(record(b)==sample[t],label+" time drift")
  a.seek(-1.)
  data[label]=record(a)
  b.seek(.0)
  expect(record(b)==data[label],label+" negative clamp")
  b.seek(13.)
  a.seek(11.)
  expect(record(b)==record(a),label+" positive clamp")
  b.clear()
  b.free()
  print("actor ",label," ",tests," so far, ",fails," errors")
 expect(not a.setup(""),"bad key")
 for label in Grantor.ORDER:
  expect(a.setup(label) and record(a)==data[label],label+" reopen changed")
 a.clear()
 a.free()
 print("Witness tests ",tests," failures ",fails," peak wrist error ",worst*1000.," mm")
 quit(1 if fails else 0)
