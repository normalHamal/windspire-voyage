## High-detail flight study. Keep the shot on Head through bank and wingbeat.
## The winged travellers in the world use cheaper versions of this armature.
extends RefCounted
const Bird=preload("res://raptor/specimen.gd")
const CLIPS=["Soar","Wingbeat","BankLeft","BankRight","Passage"]
const ACTIONS=["滑翔","振翅","左倾","右倾","穿云"]
const FOCUS=Vector3(.0,.031,.215)
const HEIGHT=1.204
var rig:Skeleton3D
var mixer:AnimationPlayer
var model:Node3D
var slow:=false
var shot:=0
var head:=-1
var bind:Transform3D
func setup(parent:Node3D)->bool:
 model=Bird.create(CLIPS[0])
 if not model:return false
 parent.add_child(model)
 model.position.y=HEIGHT
 rig=model.find_children("*","Skeleton3D",true,false)[0]
 mixer=model.find_children("*","AnimationPlayer",true,false)[0]
 if not rig or not mixer:return false
 head=rig.find_bone("Head")
 if head<0:return false
 bind=rig.get_bone_global_rest(head).affine_inverse()
 for anim in CLIPS:
  if not mixer.has_animation(anim):return false
 rig.force_update_all_bone_transforms()
 return true
func play():
 shot=posmod(shot+1,CLIPS.size())
 mixer.play(CLIPS[shot],.274)
 mixer.advance(.0)
func tick(dt:float):
 if dt>.0:mixer.advance(dt*(.25 if slow else 1.))
 rig.force_update_all_bone_transforms()
func subject()->Vector3:
 return rig.to_global(rig.get_bone_global_pose(head)*bind*FOCUS)
func still_axes()->Vector3:
 return model.to_global(Bird.CENTER)
func look(n:int)->Array:
 match n:
  1:return [still_axes(),1.836,18.,72.]
  2:return [subject(),.253,-50.,6.]
 return [model.to_global(Vector3(.0,.0,.032)),1.74,-26.,18.]

