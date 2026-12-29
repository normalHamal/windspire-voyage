## Verify both presentation grooms on the very same actor. Compare the
## original skeleton, gaze and prop-space transforms without an intervening seek.
extends SceneTree
const Bearer=preload("res://invest_hero/bearer.gd")
var rig:Skeleton3D
var hero:Bearer
func _init():call_deferred("measure")

func current()->Array:
 var data:=[hero.eye(),hero.eyes(),hero.die(),hero.current]
 for i in rig.get_bone_count():data.append(rig.get_bone_global_pose(i))
 return data

func resources(n:Bearer)->Array:
 var items:=[]
 for c in n.model.find_children("*","MeshInstance3D",true,false):
  if not c.is_visible_in_tree():continue
  for i in c.mesh.get_surface_count():
   var m=c.get_active_material(i)
   assert(m!=null)
   items.append(m)
 return items

func measure():
 hero=Bearer.new()
 root.add_child(hero)
 hero.setup("haven",0)
 rig=hero.rig
 var model:=hero.model
 var clasp:=hero.clasp
 var second:=Bearer.new()
 root.add_child(second)
 second.setup("keep",1)
 var total:=0
 var begin:=Time.get_ticks_usec()
 for style in [1,0]:
  hero.hair_mode(style)
  second.hair_mode(style)
  var compare:=resources(second)
  var materials:=resources(hero)
  var names:Array=[]
  for m in materials:
   assert(not m in compare)
   names.append(m.resource_name)
  print("CROWN ",style," ",names.slice(7,19))
  assert("Guyan | Fine silk" in names if style==1 else "CenDu | Vellus" in names)
  var active:=OS.get_environment("CHECK_BABY_HAIR")
  if active!="":assert(names.count("CenDu | Temple silk")==int(active))
 print("PREPARED_MSEC ",(Time.get_ticks_usec()-begin)/1000.)
 var change:=0
 var test:=Time.get_ticks_usec()
 for i in 663:
  var t:=fposmod(i*1.376429,11.)
  hero.seek(t)
  var pose:=current()
  for j in [1,0,0,1]:
   var tick:=Time.get_ticks_usec()
   hero.hair_mode(j)
   change+=Time.get_ticks_usec()-tick
   assert(hero.rig==rig and model==hero.model and clasp==hero.clasp and pose==current())
   assert(hero.style_mesh.mesh==hero.style_sets[j][0] and hero.fixed.jewellery.mesh==hero.style_sets[j][1])
   total+=1
 print("CROWN_CHANGES ",total," warm_us=",(change/float(total))," with_poses_ms=",(Time.get_ticks_usec()-test)/1000.)
 second.free()
 hero.free()
 quit()
