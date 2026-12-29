## Small, repeatable in-engine stills, using the runtime material and skin.
extends SceneTree
const Courier = preload("res://world/courier.gd")
const Fighter = preload("res://core/fighter.gd")
var stage:=SubViewport.new()
var camera:=Camera3D.new()
var actor:Courier
var p:Fighter
var out:=ProjectSettings.globalize_path("res://").path_join("../")
var roots:=Node3D.new()

func _initialize():
 call_deferred("run")

func setup():
 root.add_child(stage)
 stage.size=Vector2i(720,720)
 stage.own_world_3d=true
 stage.msaa_3d=Viewport.MSAA_4X
 stage.render_target_update_mode=SubViewport.UPDATE_DISABLED
 stage.add_child(roots)
 stage.add_child(camera)
 camera.current=true
 camera.near=.024
 var env:=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("152732")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("c5cedd")
 env.ambient_light_energy=.391
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 camera.environment=env
 for row in [[-29.,-32.,"ffe2bb",.647],[-17.,128.,"ffdfac",.693]]:
  var light:=DirectionalLight3D.new()
  stage.add_child(light)
  light.rotation_degrees=Vector3(row[0],row[1],0)
  light.light_color=Color(row[2])
  light.light_energy=row[3]
 var fill:=OmniLight3D.new()
 fill.position=Vector3(.619,1.951,.933)
 fill.light_color=Color("a3d9ff")
 fill.omni_range=2.827
 fill.omni_attenuation=1.191
 fill.light_energy=.728
 stage.add_child(fill)

func equip(charm:String,boots:String,arm:String="ward"):
 p.slots["护符"]=charm
 p.slots["足具"]=boots
 p.slots["腕具"]=arm
 actor.outfit.update_gear(p,actor.budget.current<2)

func pose(clip:String,tick:float,weapon:String="sword"):
 p.weapon=weapon
 for id in actor.saved:actor.skeleton.set_bone_pose_rotation(id,actor.saved[id])
 actor.saved.clear()
 actor.player.play(clip)
 actor.player.advance(.0)
 actor.player.seek(tick/30.,true)
 actor.shot=clip
 actor.tick=tick
 if OS.get_environment("CORRECT")!="old":
  if OS.get_environment("CORRECT")=="yes":
   var prev:String=p.slots["护符"]
   p.slots["护符"]="jade"
   actor.outfit.apply_clearance(p,clip,tick,actor.saved)
   p.slots["护符"]=prev
  else:actor.outfit.apply_clearance(p,clip,tick,actor.saved)
 actor.skeleton.force_update_all_bone_transforms()
 actor.budget.fittings.apply()
 actor.gear.update_gear(p,clip,tick)
 actor.budget.stream.upload()
 actor.brooch.update()

func point(name0:String)-> Vector3:
 var id:=actor.skeleton.find_bone(name0)
 return actor.skeleton.global_transform*actor.skeleton.get_bone_global_pose(id).origin

func frame(target:Vector3,angle:float,tilt:float,span:float):
 var axis:=Basis(Vector3.UP,deg_to_rad(angle))*Basis(Vector3.RIGHT,deg_to_rad(-tilt))
 camera.fov=23.8
 camera.position=target+axis.z*(.5*span/tan(deg_to_rad(camera.fov)*.5))
 camera.look_at(target)

func render(which:String):
 match which:
  "portrait","clean":
   equip("" if which=="clean" else "jade","cleats","" if which=="clean" else "ward")
   actor.rest=1.
   actor.advance(.0,.0)
   actor.portrait=true
   frame(Vector3(.0,1.625,.0),18.5,1.42,.646)
  "profile","close","other","nape":
   equip("jade","reed")
   pose("Idle",20.)
   var angle:=75. if which=="profile" else -42. if which=="other" else 165. if which=="nape" else .0
   frame(point("head")+Vector3(0.,.017,.061),angle,2.,.292)
  "chest","rear":
   equip("cinder","cleats")
   pose("Idle",17.)
   frame(Vector3(-.017,1.461,.0),166. if which=="rear" else -12.,4.1,.686)
  "ward","side","guard","reverse":
   equip("jade","cleats")
   pose("Guard" if which=="guard" else "Idle",17.)
   frame(point("lowerarm_r").lerp(point("hand_r"),.526),-103. if which=="side" else -134. if which=="reverse" else -29.,15.,.471)
  "cleats","reed","cleatsrear","reedrear","cold","rush":
   equip("cinder","reed" if which.begins_with("reed") or which=="rush" else "cleats")
   pose("Idle",19.)
   var center:=point("foot_r").lerp(point("foot_l"),.5)
   var l:=which in ["cold","rush"]
   frame((point("foot_r") if l else center)+Vector3(0.,.123,.0),161. if which.ends_with("rear") else -71. if l else -23.,11.,.614 if l else .736)
  "full","back","frost","gold":
   equip("cinder" if which in ["back","gold"] else "jade","cleats" if which in ["back","frost"] else "reed")
   pose("Idle",18.)
   frame(Vector3(.0,.964,.0),161. if which=="back" else -24.,5.2,2.13)
  "eat","drink","bow","loose","archer":
   equip("jade","cleats")
   if which=="eat":pose("Eat",11.)
   elif which=="drink":pose("Drink",16.)
   elif which=="loose":pose("Bow_Loose",3.,"bow")
   else:pose("Bow_Aim",12.,"bow")
   frame(point("head")+Vector3(.0,-.026,.06),.0 if which=="archer" else -62.,2.,.527)
  "aiming","forward","release","wind","hit","lookback":
   equip("","")
   if which=="wind":pose("Cast_Wind",7.)
   elif which=="hit":
    p.slots["护盾"]="mirror"
    pose("Hit_Heavy",18.75,"spear")
   elif which=="release":pose("Bow_Loose",1.,"bow")
   else:pose("Bow_Aim",11.,"bow")
   var angle:float=15. if which=="aiming" else 63. if which=="forward" else -22. if which=="release" else 21. if which=="wind" else -42. if which=="hit" else 157.
   frame(point("head")+Vector3(0.,-.033,.041),angle,14.,.583)
  "bend","bend_side","recoil","recoil_side","unwind","unwind_side","nocking","nocking_side","crouchstep","crouchstep_side":
   var probe:=which.trim_suffix("_side")
   var side:=which.ends_with("_side")
   equip("jade","cleats")
   if probe=="bend":pose("Crouch_Idle",30.,"bow")
   if probe=="crouchstep":pose("Crouch_Down",12.,"bow")
   if probe=="recoil":pose("Hit_Heavy",17.75,"bow")
   if probe=="unwind":pose("Hit_Heavy",43.5,"bow")
   if probe=="nocking":pose("Bow_Draw",3.,"bow")
   var thigh:=point("thigh_l").lerp(point("calf_l"),.475)
   frame(thigh+Vector3(.0,.161,.0),48. if side else 149.,14. if side else 20.,1.62)
  "shieldrim","shieldrim_side","shieldlow","shieldlow_side","arclow","arclow_side","arcshock","arcland","kneel","kneel_side","towerlow","towerlow_side":
   var face:=which.trim_suffix("_side")
   var starts:=which.ends_with("_side")
   var right:=face=="kneel"
   equip("jade","reed" if face in ["shieldlow","shieldrim","towerlow"] else "cleats")
   p.slots["护盾"]="mirror" if face=="towerlow" else "buckler"
   if face=="shieldrim":pose("Crouch_Walk",0.,"stick")
   elif face=="shieldlow" or face=="towerlow":pose("Hit_Heavy",19.75,"spear")
   elif face=="arclow":pose("Crouch_Walk",34.,"bow")
   elif face=="arcland":pose("Landing",3.,"bow")
   elif face=="arcshock":pose("Hit_Heavy",39.75,"bow")
   else:pose("Rise",10.5,"sword")
   var leg:=point("calf_r" if right else "calf_l")
   var toe:=point("foot_r" if right else "foot_l")
   var subject:=leg.lerp(toe,.434)
   var angle:=(-61. if right else 57.) if starts else (202. if right else 156.)
   frame(subject + Vector3(0.,.144,.0),angle,19. if starts else 28.,1.16 if starts else 1.73)
  "tumble","fall","recover","vault","stagger":
   equip("jade","cleats")
   if which=="tumble":pose("Roll",8.)
   if which=="fall":pose("Fall",26.)
   if which=="recover":pose("Rise",14.)
   if which=="vault":pose("Airborne",7.)
   if which=="stagger":pose("Hit_Heavy",11.)
   frame(point("pelvis"),-48.,21.,1.971)
  _:
   printerr("Unknown case ",which)
   return
 stage.render_target_update_mode=SubViewport.UPDATE_ONCE
 await RenderingServer.frame_post_draw
 var path:=out+OS.get_environment("PREFIX")+which+".png"
 var e:=stage.get_texture().get_image().save_png(path)
 print("Look ",which," ",actor.outfit.worn," ",e," draws ",stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))

func run():
 setup()
 var quality:=OS.get_environment("LEVEL").to_int()
 var seat:=OS.get_environment("SEAT").to_int()
 p=Fighter.new()
 p.setup(seat,Vector3.ZERO,PI)
 actor=Courier.new()
 roots.add_child(actor)
 actor.setup(p,1,true,quality)
 actor.portrait=true
 var pixels:=OS.get_environment("PIXELS").to_int()
 if pixels>127:stage.size=Vector2i(pixels,pixels)
 var shots=OS.get_environment("LOOK")
 if shots.is_empty():shots="portrait,chest,ward,reed,cleats,back"
 for key in shots.split(","):
  await render(key)
 stage.queue_free()
 await process_frame
 quit()

