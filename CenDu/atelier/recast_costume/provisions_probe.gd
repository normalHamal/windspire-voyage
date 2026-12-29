## Run directly in an isolated Voyage project. Reads the real animation,
## Kit socket and bite morph without creating or touching a campaign save.
extends SceneTree

const Fighter=preload("res://core/fighter.gd")
const Courier=preload("res://world/courier.gd")
var human:Courier
var actor:Fighter
var sk:Skeleton3D
var out:FileAccess
var records:=[]
var clock:=0.
func _init():call_deferred("sample_all")

func matrix(t:Transform3D):
 var values:=PackedFloat32Array()
 for column in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
  values.append(column.x)
  values.append(column.y)
  values.append(column.z)
 out.store_buffer(values.to_byte_array())

func trial(tag:String,detail:String,ticks:int):
 var use:=("Flask" if tag=="Drink" else "Food")
 var other:=("Food" if tag=="Drink" else "Flask")
 var moving:=(detail=="moving")
 actor.weapon="sword"
 actor.crouched=false
 actor.velocity=Vector2(2.31,.72) if moving else Vector2.ZERO
 actor.slots.erase("护符")
 actor.slots.erase("腕具")
 if detail=="covered":
  actor.slots["护符"]="jade"
  actor.slots["腕具"]="ward"
 actor.cue(tag.to_lower(),ticks/30.)
 human.shot=""
 human.strafe=.0
 human.stride_offset=.0
 human.torso_offset=.0
 var frames:=ticks*4
 var dt:=1./120.
 for i in frames+1:
  var tick:=i*.25
  actor.elapsed=tick/30.
  actor.foot_phase=tick/30.
  human.advance(dt if moving else .0,clock)
  clock+=dt
  var prop:Node3D=human.gear.slots[use]
  if not prop.visible or human.gear.slots[other].visible or human.shot!=tag or absf(human.tick-tick)>.0001:
   printerr("PROVISIONS_SAMPLE_ERROR ",tag," ",detail," ",i)
   quit(3)
   return
  for j in sk.get_bone_count():
   matrix(sk.global_transform*sk.get_bone_global_pose(j))
  matrix(prop.global_transform)
  records.append([tag,detail,human.tick,human.gear.flex.Food.get_blend_shape_value(0)])

func sample_all():
 var args:=OS.get_cmdline_user_args()
 if args.size()!=1:
  printerr("expected output stem")
  quit(2)
  return
 var stem:String=args[0]
 DirAccess.make_dir_recursive_absolute(stem.get_base_dir())
 out=FileAccess.open(stem+".f32",FileAccess.WRITE)
 actor=Fighter.new()
 actor.setup(0,Vector3.ZERO,PI)
 human=Courier.new()
 root.add_child(human)
 human.setup(actor,1,false,0)
 sk=human.skeleton
 human.advance(.0,.0)
 var names:=[]
 for i in sk.get_bone_count():names.append(String(sk.get_bone_name(i)))
 for detail in ["default","covered","moving"]:
  trial("Drink",detail,28)
  trial("Eat",detail,24)
 out.close()
 var info=FileAccess.open(stem+".json",FileAccess.WRITE)
 info.store_string(JSON.stringify({"names":names,"records":records}))
 info.close()
 print("PROVISIONS_ENGINE_PASS ",names.size()," bones ",records.size()," poses")
 human.free()
 quit()
