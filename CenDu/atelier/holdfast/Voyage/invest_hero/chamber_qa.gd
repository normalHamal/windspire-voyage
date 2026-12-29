## Test F3 on actual actors without opening a field, making a save or
## depending on any input. The camera sees a flat, unobstructed horizon.
extends SceneTree
const Puppet=preload("res://world/puppet.gd")
const Brush=preload("res://world/brush.gd")
const Fighter=preload("res://core/fighter.gd")
const Photo=preload("res://photo/chamber.gd")
const Dispatch=preload("res://dispatch/dispatch.gd")
const Letter=preload("res://postbag/Main.glb")
const Budget=preload("res://world/rig_budget.gd")
class Floor:
 var townsfolk:=[]
 func camera_fraction(_a,_b):return 1.
class Host extends Node3D:
 var sim:Dictionary
 var seat:=0
 var field:Dictionary
var failures:=[]
var checks:=0
var shots:=0

func _init():call_deferred("run")
func check(test:bool,detail:String):
 checks+=1
 if not test:
  if failures.size()<14:failures.append(detail)

func state(c)->Array:
 var a=[]
 var s:Skeleton3D=c.skeleton
 for k in s.get_bone_count():
  var id=String(s.get_bone_name(k))
  if id.begins_with("sword") or id=="blade_tip" or id.get_slice("_",0) in ["hand","lowerarm","upperarm","index","thumb","middle","ring","pinky"]:
   a.append(s.get_bone_global_pose(k))
 for k in c.gear.slots:
  var item:Node3D=c.gear.slots[k]
  if not item.visible:continue
  a.append(item.transform)
  for node in item.find_children("*","MeshInstance3D",true,false):a.append(node.global_transform)
 for st in c.gear.strings:a.append(st.transform)
 if c.gear.blade.visible:a.append(c.gear.blade.global_transform)
 return a
func compare(first:Array,next:Array)->bool:
 if first.size()!=next.size():return false
 for i in first.size():
  if not first[i].is_equal_approx(next[i]):return false
 return true

func run():
 var dst:=OS.get_cmdline_user_args()[0]
 var file=FileAccess.open(dst,FileAccess.WRITE)
 for style in 2:
  Budget.style=style
  for level in 3:
   var h=Host.new()
   root.add_child(h)
   var p=Fighter.new()
   p.setup(0,Vector3.ZERO,PI)
   var rig=Puppet.new()
   h.add_child(rig)
   rig.build(Brush.new(),p,false,level)
   var c=rig.courier
   var lens=Camera3D.new()
   lens.environment=Environment.new()
   h.add_child(lens)
   h.sim={"players":[p],"land":Floor.new(),"limit":1}
   h.field={"views":[{"cam":lens}],"bodies":{p.id:rig}}
   for weapon in ["sword","spear","stick","bow"]:
    p.weapon=weapon
    p.slots["护盾"]="mirror"
    for pose in ["idle","attack","guard","hurt"]:
     if pose=="attack":
      if weapon=="bow":p.cue("draw");p.elapsed=1.17
      else:p.attack({"sword":"tide","spear":"jab","stick":"sweep"}[weapon]);p.elapsed=.229
     elif pose=="hurt":p.force=2;p.cue("hurt",1.12);p.elapsed=.423
     elif pose=="guard":p.guard();p.elapsed=.398
     else:p.cue("idle")
     c.advance(.0,.0)
     var shot=state(c)
     var raw=hash(p.snapshot())
     var frame=Photo.new()
     h.add_child(frame)
     frame.size=Vector2i(64,36)
     frame.setup(h)
     check(c.budget.current==0,"F3 LOD")
     for id in 6:
      frame.frame_id=id
      frame.track=(id%2)==0
      frame.reset()
      frame.turn(Vector2(8.,-13.))
      if id==3:frame.perform(1)
      check(compare(shot,state(c)),"pose drift "+str(weapon)+" "+str(pose))
      shots+=1
     frame.finish()
     frame.free()
     check(c.budget.current==level,"restore level")
     check(compare(shot,state(c)),"restore pose "+str(weapon)+" "+str(pose))
     check(hash(p.snapshot())==raw,"state")
   h.free()
  var p=Fighter.new()
  p.setup(0,Vector3.ZERO,PI)
  p.weapon="sword"
  var rig=Puppet.new()
  root.add_child(rig)
  rig.build(Brush.new(),p,true,0)
  var actor=rig.courier
  actor.advance(.0,.0)
  var disp=Dispatch.new()
  rig.add_child(disp)
  var env=Letter.instantiate()
  disp.setup(rig,env)
  for k in 331:
   disp.pose(k/30.)
   check(not actor.gear.blade.visible,"letter blade")
   file.store_var([env.global_transform,disp.eyes(),state(actor)])
  rig.free()
 file.close()
 print("CHAMBER_GRIP ",checks," checks, ",shots," stills, 662 reading poses, ",failures)
 quit(int(not failures.is_empty()))
