## Record the same attachment solution as the 30 Hz game timeline.
extends SceneTree
const Carrier=preload("res://Kit/kit.gd")
const Hero=preload("res://assets/CD.glb")
const Lids=preload("res://visage/blink.gd")
var sealed:Dictionary={}
class Preset:
 var weapon="sword"
 var mirror=false
 func has(item:String)->bool:return item=="mirror" and mirror
var character
var rig:Skeleton3D
var kit=Carrier.new()
var player:AnimationPlayer
var p=Preset.new()
var poses=PackedByteArray()
var arms=PackedByteArray()
var angles=PackedFloat32Array()
var gear=PackedFloat32Array()
var items=[]
var names=[]
var clips=[]
var count=0
func _initialize():call_deferred("gather")
func put(a:PackedFloat32Array,off:int,m:Transform3D):
 var rot=m.basis.orthonormalized().get_rotation_quaternion()
 a[off]=m.origin.x;a[off+1]=m.origin.y;a[off+2]=m.origin.z
 a[off+3]=rot.x;a[off+4]=rot.y;a[off+5]=rot.z;a[off+6]=rot.w
func collect(key:String,tick:int):
 Lids.reset(rig,sealed)
 player.seek(tick/30.,true)
 # Preserve the game’s local eye offset on blinks. Never accumulate the
 # offset when stepping backward or changing to a clip with no eye keys.
 Lids.seal(rig,sealed)
 rig.force_update_all_bone_transforms()
 kit.update_gear(p,key,tick)
 rig.force_update_all_bone_transforms()
 for i in rig.get_bone_count():put(angles,i*7,rig.get_bone_pose(i))
 for j in items.size():
  var k=items[j]
  var obj=kit.slots[k] if kit.slots.has(k) else kit.strings[j-8]
  var t:Transform3D=obj.transform if obj.visible else Transform3D.IDENTITY
  var ix=j*12
  put(gear,ix,t)
  var scale0=t.basis.get_scale()
  gear[ix+7]=scale0.x;gear[ix+8]=scale0.y;gear[ix+9]=scale0.z
  gear[ix+10]=float(obj.visible)
  gear[ix+11]=kit.flex[k].get_blend_shape_value(0) if obj.visible and k in kit.flex else .0
 gear[items.size()*12]=float(kit.blade.visible)
 gear[items.size()*12+1]=float(kit.sheath.visible)
 poses.append_array(angles.to_byte_array())
 arms.append_array(gear.to_byte_array())
 count+=1
func write(path:String,bytes:PackedByteArray):
 var f=FileAccess.open(path,FileAccess.WRITE)
 f.store_buffer(bytes)
 f.close()
func gather():
 var dir=OS.get_cmdline_user_args()[0]
 DirAccess.make_dir_recursive_absolute(dir)
 var spec=JSON.parse_string(FileAccess.get_file_as_string("res://assets/actions.json")).clips
 character=Hero.instantiate()
 root.add_child(character)
 rig=character.find_children("*","Skeleton3D",true,false)[0]
 player=character.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 root.add_child(kit);kit.setup(rig)
 assert(kit.slots.size()==8 and kit.strings.size()==2 and rig.get_bone_count()==91)
 assert(kit.blade and kit.sheath)
 items=Carrier.CATALOGUE.duplicate()
 items.append_array(["StringUpper","StringLower"])
 angles.resize(rig.get_bone_count()*7)
 gear.resize(items.size()*12+2)
 for j in rig.get_bone_count():names.append(String(rig.get_bone_name(j)))
 for k in spec:
  var d=spec[k].duplicate(true)
  var ticks=int(d.ticks)
  d["key"]=k
  d["first"]=count
  p.weapon="bow" if k.begins_with("Bow") else ("spear" if k.begins_with("Spear") else ("stick" if k.begins_with("Club") else "sword"))
  p.mirror=k in ["Parry","Block_Heavy","Spear_Charge","Spear_Lunge"]
  d["weapon"]=p.weapon
  d["mirror"]=p.mirror
  player.play(k)
  player.advance(.0)
  for i in ticks+1:collect(k,i)
  clips.append(d)
 write(dir.path_join("joints.dat"),poses)
 write(dir.path_join("equipment.dat"),arms)
 write(dir.path_join("marks.json"),JSON.stringify({"fps":30,"clips":clips,"items":items,"bones":names}," ").to_utf8_buffer())
 print("Stage performance ",count," samples ",items.size()+2," parts ",names.size()," joints ",clips.size()," clips")
 kit.free()
 character.free()
 quit(0 if count==1469 and clips.size()==47 else 1)

