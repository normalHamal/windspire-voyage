## Headless export of the actual prologue track. The player, camera and mail
## use the game code. The surrounding map is unnecessary for transform checks.
extends SceneTree
const Relay=preload("res://prologue/waystation.gd")
const Coverage=preload("res://prologue/coverage.gd")
const Flight=preload("res://prologue/airmail.gd")
const Budget=preload("res://world/rig_budget.gd")
const RATE=120
const DURATION=11
class Clock:
 extends RefCounted
 func tick(_clock:float):pass

var stage=Relay.new()
var head=Camera3D.new()
var dolly=Coverage.new()

func _initialize():call_deferred("run")

func add_xform(v:PackedVector3Array,m:Transform3D):
 v.append(m.basis.x)
 v.append(m.basis.y)
 v.append(m.basis.z)
 v.append(m.origin)

func run():
 var args=OS.get_cmdline_user_args()
 assert(args.size()==1)
 var path=args[0]
 var skip=Clock.new()
 Budget.style=1
 stage.field={"sky":skip,"art":skip}
 root.add_child(stage)
 root.add_child(head)
 stage.brush=Relay.Art.new()
 stage.rig_quality=2
 stage.needle=Node3D.new()
 stage.halo=MeshInstance3D.new()
 for piece in [stage.needle,stage.halo,stage.glow,stage.fill,stage.iris,stage.key]:
  stage.add_child(piece)
 stage._mail()
 stage._reader()
 stage.installed=true
 dolly.setup(stage,head)
 var lead=stage.reader
 var rig=lead.rig as Skeleton3D
 var labels=[]
 assert(rig.get_bone_count()==91 and lead.c.budget.applied==1)
 for i in rig.get_bone_count():labels.append(rig.get_bone_name(i))
 var meta={"names":labels,"rate":RATE,"start":Flight.READ_AT,"seconds":DURATION,"cuts":[],"sources":{}}
 for part in ["prologue/waystation.gd","prologue/airmail.gd","prologue/coverage.gd","dispatch/dispatch.gd","dispatch/grip.gd","postbag/Main.glb","assets/CD.glb","hairpin/Guyan.res"]:
  meta.sources[part]=FileAccess.get_sha256("res://"+part)
 var out=FileAccess.open(path+".kit",FileAccess.WRITE)
 var lens=FileAccess.open(path+".lens",FileAccess.WRITE)
 var camera_last_tick=roundi((Flight.MARKS[9][0]-Flight.READ_AT)*30.)-1
 var previous=-1
 var max_error:=.0
 for i in DURATION*RATE+1:
  var t=Flight.READ_AT+float(i)/RATE
  # Retain the final medium shot for the brief extra tail at frames 327–331.
  if i<=camera_last_tick*(RATE/30):
   dolly.move(t)
  else:
   stage.step(t)
  if dolly.shot!=previous:
   meta.cuts.append([i,1+i/4,dolly.shot,Flight.MARKS[dolly.shot][1]])
   previous=dolly.shot
  var to_rig=rig.global_transform.affine_inverse()
  var row=PackedVector3Array()
  for j in rig.get_bone_count():add_xform(row,rig.get_bone_global_pose(j))
  add_xform(row,to_rig*stage.letter.global_transform)
  row.append(rig.to_local(lead.eye_focus))
  row.append(rig.to_local(lead.eyes()))
  row.append(rig.to_local(lead.address()))
  row.append(Vector3(lead.closure,lead.wrist_error,lead.twist))
  out.store_buffer(row.to_byte_array())
  var view=PackedVector3Array()
  add_xform(view,to_rig*head.global_transform)
  view.append(Vector3(head.fov,dolly.iris,head.near))
  view.append(rig.to_local(stage.to_global(dolly.focus)))
  view.append(Vector3(dolly.shot,dolly.stop,dolly.light))
  view.append(rig.to_local(stage.to_global(dolly.aim)))
  lens.store_buffer(view.to_byte_array())
  max_error=maxf(max_error,lead.wrist_error)
 out.close()
 lens.close()
 meta["max_contact_mm"]=1000.*max_error
 var index=FileAccess.open(path+".json",FileAccess.WRITE)
 index.store_string(JSON.stringify(meta," ",true,true))
 index.close()
 print("READ ",RATE*DURATION+1," shots ",meta.cuts," socket mm ",1000.*max_error)
 quit(0 if meta.cuts.size()==4 and max_error<.000001 else 1)

