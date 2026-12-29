## Portable in-engine proof shots at identical action times.
extends SceneTree
const Fighter=preload("res://core/fighter.gd")
const Arsenal=preload("res://core/arsenal.gd")
const Courier=preload("res://world/courier.gd")
const Gear=preload("res://Kit/kit.gd")
var target:=Courier.new()
var actor:=Fighter.new()
var camera:=Camera3D.new()
var hall:=Node3D.new()
var keylamp:DirectionalLight3D
var fill:DirectionalLight3D
var ambient:DirectionalLight3D

func _init():call_deferred("shoot")
func stage():
 root.add_child(hall)
 actor.setup(0,Vector3.ZERO,PI)
 hall.add_child(target)
 target.setup(actor,1,true,0)
 actor.pitch=.0
 var box:=preload("res://folio/lightbox.gd").new()
 hall.add_child(box)
 hall.add_child(camera)
 camera.near=.005
 camera.far=25.
 camera.current=true
 box.setup(camera)
 box.set_mood(0)
 var lamps:=box.find_children("*","DirectionalLight3D",false,false)
 keylamp=box.key
 keylamp.directional_shadow_max_distance=3.8
 keylamp.shadow_bias=.018
 keylamp.shadow_normal_bias=.315
 keylamp.shadow_opacity=.56
 fill=lamps[1]
 ambient=lamps[2]
 root.msaa_3d=Viewport.MSAA_4X
func set_pose(weapon:String,action:String,tick:float,pitch:=0.):
 actor.weapon=weapon
 actor.pitch=pitch
 actor.stance=.0
 actor.crouched=false
 actor.velocity=Vector2.ZERO
 actor.slots.erase("护盾")
 if action=="mirror":actor.slots["护盾"]="mirror";action="guard"
 if action in Arsenal.CLIP:actor.attack(action)
 elif action=="guard":actor.guard()
 elif action=="light":
  actor.force=0
  actor.cue("hurt",16./30.)
 elif action=="medium":
  actor.force=1
  actor.cue("hurt",29./30.)
 elif action=="repel":
  actor.cue("stagger",40./30.)
 elif action=="impact":
  actor.force=2
  actor.cue("hurt",52./30.)
 elif action=="draw":actor.cue("draw")
 elif action in ["walk","run","crouch"]:
  actor.cue("idle")
  actor.crouched=action=="crouch"
  actor.stance=1. if actor.crouched else .0
  actor.velocity=Vector2(.0,5. if action=="run" else 1.)
  actor.foot_phase=tick
 else:actor.cue("idle")
 actor.elapsed=tick/30.
 target.shot=""
 target.rest=actor.elapsed
 target.torso_offset=-pitch if action in ["draw","release"] else .0
 target.advance(.0,.0)
func focus(centre:Vector3,offset:Vector3,up:Vector3,fov:float,side:=1.):
 var eye:=offset.normalized()
 var edge:=up.cross(eye).normalized()
 var lift:=eye.cross(edge)
 camera.fov=fov
 camera.look_at_from_position(centre+offset,centre,lift)
 keylamp.look_at_from_position(eye*.86+lift*.87+edge*.77*side,Vector3.ZERO)
 fill.look_at_from_position(-edge*.85*side+eye*.97+lift*.066,Vector3.ZERO)
 ambient.look_at_from_position(lift*.48-eye*.87-edge*.46*side,Vector3.ZERO)
func frame(tag:String):
 var parts:=tag.split(":")
 var action:=parts[1]
 var tick:=float(parts[2])
 var view:=parts[3]
 var pitch:=float(parts[4]) if parts.size()>4 else .0
 set_pose(parts[0],action,tick,pitch)
 var gear:=target.gear
 var rig:=target.skeleton
 var left:=rig.global_transform*rig.get_bone_global_pose(gear.left_index)*gear.left_anchor
 var right:=rig.global_transform*rig.get_bone_global_pose(gear.right_index)*gear.right_anchor
 var base:=right
 if view.begins_with("off"):base=left
 if view.begins_with("guard"):
  base=gear.slots.Mirror.global_transform if action=="mirror"else gear.slots.Shield.global_transform
 if view.begins_with("limb"):base=gear.slots.Bow.global_transform
 var x:=base.basis.x
 var y:=base.basis.y
 var z:=base.basis.z
 var at:=base.origin
 match view:
  "pad":focus(at+x*.003,-z*.246+x*.068-y*.077,y,40.)
  "inside":focus(at+x*.003,-z*.231-x*.044-y*.067,y,35.)
  "over":focus(at+x*.006,-z*.196+x*.076+y*.132,y,43.)
  "pad_left":focus(at+x*.007,x*.23+z*.034-y*.017,y,39.)
  "silk":focus(at+x*.023,-z*.245+x*.157+y*.039,y,35.)
  "shaft":focus(at+x*.048,-z*.216+x*.158-y*.017,y,34.)
  "fist":focus(at+x*.042,-z*.293+x*.12-y*.051,y,35.)
  "arrow":focus(at+x*.036,-z*.185+x*.124-y*.031,y,34.)
  "marks":focus(at+Vector3(.0,.041,.0),Vector3(-.421,.008,.173),Vector3.UP,31.)
  "outer":focus(at+Vector3(.0,.051,.0),Vector3(-.527,.053,.371),Vector3.UP,31.)
  "grip":focus(at+Vector3(.015,.043,-.024),Vector3(-.168,.157,.452),Vector3.UP,38.,-1.)
  "limb_tip":focus(at+y*.018,z*.212+x*.174-y*.107,y,33.)
  "limb_side":focus(at+y*.018,z*.172-x*.182-y*.071,y,35.)
  "limb_top":focus(at+y*.019,z*.191+x*.079+y*.122,y,37.)
  "guard_behind":focus(at,y*.011-x*.174-z*.191,y,48.)
  "guard_spoke":focus(at,y*.069-x*.159-z*.246,y,55.)
  "guard_top":focus(at,y*.177-x*.113-z*.211,y,51.)
  "guard_hand":focus(at,y*.016-x*.084-z*.215,y,48.)
  "guard_whole":focus(at,y*.043-x*.156-z*.371,y,51.)
  "kinetic":focus(Vector3(.04,1.19,.112),Vector3(-.845,.178,1.881),Vector3.UP,44.)
  "drift":focus(Vector3(.048,.98,.112),Vector3(.634,.214,2.436),Vector3.UP,49.)
  "kneel":focus(Vector3(.19,1.06,.174),Vector3(1.38,.119,.591),Vector3.UP,49.)
  "knuckles":focus(at+x*.008,y*.035+x*.197+z*.186,y,34.)
  "front":focus(at+x*.002,y*.018+x*.231-z*.112,y,34.)
  "hook":focus(at-x*.003,y*.063+x*.11-z*.196,y,42.)
  "cap":focus(at,y*.139+x*.109+z*.144,y,39.)
  "steel":focus(at+y*.051,x*.21-z*.177+y*.021,y,45.)
  "limb":focus(at+y*.006,z*.227+x*.061+y*.023,y,41.)
  "limb_l":focus(at+y*.012,z*.173-x*.168+y*.058,y,43.)
  "limb_r":focus(at+y*.012,z*.227+x*.174-y*.047,y,42.)
  "off":focus(at,z*.213+x*.125,y,41.)
  "off_top":focus(at,y*.118+z*.148+x*.123,y,42.)
  "guard":focus(at,y*.092-x*.036-z*.186,y,44.)
  "guard_low":focus(at,-y*.098+x*.091-z*.173,y,47.)
  "guard_side":focus(at,y*.028+x*.156-z*.174,y,45.)
  "bow":focus(at+x*.039,z*.315+x*.09+y*.031,y,42.)
  "wire":focus(at+x*.038,-z*.202+x*.099+y*.03,y,40.)
  "wire_high":focus(at+x*.032,-z*.187-x*.067+y*.102,y,41.)
  "release":focus(at+x*.029,-z*.313-x*.172+y*.061,y,38.)
  "gaze":focus(at+Vector3(.046,.066,.027),Vector3(-.52,.055,.446),Vector3.UP,39.)
  "face":focus(at+Vector3(.036,.078,.047),Vector3(-.229,.074,.452),Vector3.UP,42.,-1.)
  "aim":focus(Vector3(.0,1.476,.339),Vector3(-1.31,.17,.69),Vector3.UP,35.)
  "stroll":focus(Vector3(.0,1.017,.042),Vector3(1.83,.138,2.47),Vector3.UP,42.)
  "front_body":focus(Vector3(.07,1.03,.026),Vector3(-.397,.093,2.78),Vector3.UP,46.)
  "profile":focus(Vector3(.063,1.062,.03),Vector3(2.54,.425,.431),Vector3.UP,47.)
  "back":focus(Vector3(.0,1.01,.071),Vector3(1.16,.245,-2.89),Vector3.UP,41.)
  "knee":focus(Vector3(.118,.665,.177),Vector3(1.54,.164,.882),Vector3.UP,42.)
  "hit":focus(Vector3(.036,.817,.125),Vector3(.84,.16,2.371),Vector3.UP,43.)
  _:focus(Vector3(.0,.989,.09),Vector3(.42,.15,2.707),Vector3.UP,46.)
 if DisplayServer.get_name()=="headless":return
 await process_frame
 await RenderingServer.frame_post_draw
func shoot():
 var args:=OS.get_cmdline_user_args()
 if args.size()<2:quit(2);return
 var folder:=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 stage()
 await process_frame
 await process_frame
 for name in args[1].split(","):
  await frame(name)
  if DisplayServer.get_name()!="headless":
   var image:=root.get_texture().get_image()
   var path:=folder.path_join(name.replace(":","_")+".png")
   assert(image.save_png(path)==OK)
  print("GRIP_SHOT ",name," ",target.shot," ",target.tick)
 hall.free()
 quit()
