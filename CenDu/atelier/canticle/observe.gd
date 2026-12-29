## Repeatable, immutable field captures. Accept a list of camera keys after --.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Vault=preload("res://core/vault.gd")
const J=Field.J
const C=J.Chronicle
const CASES={
 "spire":[[.314,7.197,-57.112],[1.477,12.721,-78.269],54.],
 "court":[[0.,9.972,-57.601],[.0,16.691,-82.91],59.],
 "counter":[[0.,17.735,-68.79],[.0,22.34,-84.637],38.],
 "roof":[[1.,23.141,-72.662],[.0,22.351,-83.376],47.],
 "bird":[[-10.6,29.43,-74.661],[1.68,21.441,-83.22],52.],
 "corona":[[-1.882,23.428,-76.355],[.06,23.806,-82.867],49.83,[],"six"],
 "apex":[[-2.22,22.783,-75.365],[.128,23.941,-82.846],42.27,[],"six"],
 "truss":[[-.623,22.503,-75.136],[.0,23.939,-82.407],42.98,[],"six"],
 "brow":[[-1.733,23.427,-76.906],[.0,23.537,-82.741],48.],
 "arch":[[0.,18.476,-75.404],[.0,22.56,-83.651],48.],
 "clock":[[-9.721,22.31,-74.935],[-7.35,22.083,-85.9],42.],
 "other":[[9.721,22.31,-74.935],[7.35,22.083,-85.9],42.],
 "facing":[[.0,23.06,-72.12],[.0,22.55,-83.471],54.],
 "king":[[2.263,6.937,-64.881],[-.66,8.131,-72.543],51.],
 "titan":[[.123,6.81,-63.674],[.241,11.654,-74.671],61.,[.3,-67.54,.0]],
 "watch":[[1.22,7.624,-57.456],[.0,12.748,-80.992],58.,[.61,-61.197,.0]],
 "side":[[-7.233,14.626,-52.932],[1.392,11.776,-72.66],51.],
 "altar":[[.477,6.649,-47.966],[0.,12.712,-57.874],51.],
 "spires":[[6.53,13.637,-47.44],[0.,17.693,-77.843],46.],
 "lights":[[.496,1.376,25.946],[1.276,7.349,-.333],56.,[-.133,20.393,.0],"voices"],
 "choir":[[-2.063,6.977,-59.469],[.194,12.44,-78.179],61.,[.532,-65.33,.0],"voices"],
 "order":[[.314,7.197,-57.112],[1.477,12.721,-78.269],54.,[],"six"],
 "seals":[[0.,17.735,-68.79],[.0,22.34,-84.637],38.,[],"six"],
 "dusk":[[.314,7.197,-57.112],[1.477,12.721,-78.269],54.,[],"voices"],
 "glow":[[0.,17.735,-68.79],[.0,22.34,-84.637],38.,[],"voices"],
 "triumph":[[.314,7.197,-57.112],[1.477,12.721,-78.269],54.,[],"victory"],
 "hush":[[0.,17.735,-68.79],[.0,22.34,-84.637],38.,[],"moor"],
 "bound":[[.314,7.197,-57.112],[1.477,12.721,-78.269],54.,[],"moor"],
 "tower":[[-7.686,7.203,-72.55],[-6.815,20.499,-85.75],51.],
 "below":[[-4.738,7.391,-71.276],[-8.348,6.751,-76.288],43.],
 "angle":[[7.882,9.011,-64.571],[-.744,15.182,-78.261],49.],
 "near":[[0.,6.71,-74.18],[.0,21.52,-81.42],67.],
 "far":[[2.77,24.292,-23.91],[0.,20.285,-80.544],44.],
 "wide":[[21.717,12.56,-38.71],[.0,16.284,-72.93],44.],
 "read":[[-.323,22.033,-78.819],[.0,22.101,-82.11],40.],
 "rarity":[[1.75,22.152,-76.741],[.11,22.794,-82.643],37.,[],"voices"],
}
# Real third-person, interaction and telegraph examples. The yaw, pitch and
# player position are the only camera controls in these views.
const RIDES={
 "entry":[.0,-58.93,.0,.203],
 "ready":[.0,-61.79,.0,.178],
 "lock":[.24,-65.96,.0,-.116],
 "alarm":[-.734,-66.97,.031,-.174],
 "defend":[-1.124,-66.13,.044,-.051],
 "ward":[-1.741,-67.21,.011,-.132],
 "storm":[-1.217,-66.41,.017,-.033],
 "danger":[.36,-66.921,.0,-.293],
 "assault":[.0,-62.4,.0,.158],
 "vault":[.0,-53.15,.0,.03],
 "guard":[.0,-31.01,.0,.117],
 "mono":[.0,-16.501,.0,-.09],
 "cross":[15.12,25.25,PI*.5,.168],
 "foyer":[24.68,25.25,PI*.5,.01],
 "catwalk":[36.961,25.25,PI*.5,-.01],
 "pass":[43.45,25.25,PI*.5,.0],
 "furnace":[58.48,25.25,PI*.5,.069],
 "stairs":[64.26,15.154,.0,.167],
 "cage":[51.21,-8.69,-PI*.5,.132],
 "quay":[41.251,-8.,PI*.5,.047],
 "summit":[64.26,-5.587,.0,.217],
}
var host:=Node.new()
var game:=J.new()
var field:=Field.new()
var sound:=Field.Sound.new()
var frame:=0
var targets:=[]
var index:=0
var opts:=Vault.DEFAULTS.duplicate()
var width:=1152
var end:=""
var state:=""
var now:=2.536
var step:=0
var fast:=false
var size:=1
var marker:=false
var baseline:=false
var journal:=false
var paper:SubViewport
var steady:=true
func _initialize():
 for item in OS.get_cmdline_user_args():
  if item.begins_with("w"):if item.substr(1).is_valid_int():width=int(item.substr(1))
  if item.begins_with("n"):if item.substr(1).is_valid_int():size=int(item.substr(1))
  if item=="low":fast=true
  if item=="hud":marker=true
  if item=="baseline":baseline=true
  if item=="journal":journal=true
  if item=="step":steady=false
  if CASES.has(item) or RIDES.has(item):targets.append(item)
 if targets.is_empty():targets=["spire","counter","king","dusk"]
 game=J.new(size)
 if journal:
  paper=SubViewport.new()
  paper.name="Guide"
  paper.size=Vector2i(width,roundi(width*.5625))
  paper.size_2d_override=Vector2i(1600,900)
  paper.size_2d_override_stretch=true
  paper.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  paper.world_3d=root.world_3d
  paper.add_child(host)
  root.add_child.call_deferred(paper)
 else:root.add_child.call_deferred(host)
func vec(t:Array)->Vector3:return Vector3(t[0],t[1],t[2])
func _prepare():
 seed(10983)
 opts.hints=false
 opts.quality=0 if fast else 2
 host.add_child(sound)
 sound.setup(opts)
 var pad=Field.Ports.new()
 var devices=[-1]
 for i in range(1,size):devices.append(-1-i)
 pad.setup(devices,opts)
 host.add_child(field)
 field.setup(opts,pad,sound)
 field.start(game)
 field.set_screen("play")
 if baseline and field.stage.get("canticle")!=null:
  field.stage.canticle.hide()
  for bell in field.stage.fortress.bells:bell.show()
 for d in field.views:
  d.hud.visible=marker
  d.vp.size=Vector2i(width,roundi(width*.5625))
func _process(_dt):
 if frame==0:_prepare()
 if index>=targets.size():return false
 var key:String=targets[index]
 var ride:bool=RIDES.has(key)
 var q:Array=CASES.get(key,[[],[],.0,RIDES.get(key,[])])
 var p:J.Fighter=game.players[0]
 var view:Dictionary=field.views[0]
 var show_hero:bool=q.size()>3 and not q[3].is_empty()
 if step==0:
  state=q[4] if q.size()>4 else ""
  end=state if state in ["voices","moor"] else ""
  game.story.ending=end
  game.victory=state!="" and state!="six"
  game.story.seals={}
  if end!="" or state in ["six","victory"]:
   for place in C.ORDER:
    if place!="spire" or end!="":game.story.seals[place]=true
  field.sky.concord(end)
  now=20.311 if end!="" else 2.536
  game.local_time=now
  game.gears.time=2.213
  game.gears.rolling=2.346
  p.pos=game.land.position(q[3][0],q[3][1]) if show_hero else vec(q[1])
  p.body_yaw=q[3][2] if show_hero else PI
  p.yaw=p.body_yaw
  p.pitch=0.
  p.weapon="sword"
  p.cue("idle")
  p.lock=""
  if ride:
   game.land.unlocked=2
   game.land.elite_done=true
   game.all.titan.cue("idle")
   p.pitch=q[3][3]
   if key in ["lock","danger"]:p.lock="titan"
   if key in ["assault","danger"]:
    game.all.titan.attack("quake")
    game.all.titan.elapsed=1.067
   if key=="quay":
    game.land.lift.h=J.Clockwork.DOWN
    game.gears.lift_goal=J.Clockwork.DOWN
   if journal:
    game.opened={"start":true,"west":true,"east":true}
    game.fallen={"knight":true,"marshal":true}
    game.help=false
    game.combat=3
    game.elapsed=915.
    game.refresh_targets()
    for j in range(6):game.story.seals[C.ORDER[j]]=true
    p.region="spire"
    p.hp=74.
    p.mp=76.
    p.damage_trail=p.hp
    var king:J.Fighter=game.all.titan
    king.attack("quake")
    king.aggro=1.838
    king.hp=ceilf(.67*king.max_hp)
    king.damage_trail=king.hp
    king.elapsed=1.115
    if key=="alarm":p.lock="titan"
    if key in ["ward","defend","alarm"]:
     p.body_yaw=atan2(king.pos.x-p.pos.x,p.pos.z-king.pos.z)
     king.yaw=p.body_yaw+PI
    if key in ["ward","defend"]:
     p.guard(false)
     p.guard_pose=1.
     p.elapsed=.693
   for j in range(1,size):
    var other=game.players[j]
    var spot:Array=RIDES[["","catwalk","stairs","ready"][j]]
    other.pos=game.land.position(spot[0],spot[1])
    other.body_yaw=spot[2]
    other.yaw=other.body_yaw
    other.pitch=spot[3]
    field.views[j].rig.reset()
  for npc in field.people.values():npc.actor.yaw=game.land.landmarks[npc.actor.id].angle
  view.rig.reset()
  # Capture a fully restored Journey's first frame in each chapter, rather
  # than carrying over half a frame of the previous chapter's transition.
  if steady and field.stage.get("canticle")!=null:
   var bell:=field.stage.canticle
   bell.last=-1.
   bell.rotor=.0
   bell.onset.fill(-66.)
   bell.tick(now,game)
 field.draw_frame(.018,.018)
 var cam:Camera3D=view.cam
 if not ride:
  cam.h_offset=.0
  cam.v_offset=.0
  cam.cull_mask=Field.Rig.ALL_TRAVELLERS if show_hero else Field.Rig.ALL_TRAVELLERS&~32
  cam.fov=q[2]
  cam.position=vec(q[0])
  cam.look_at(vec(q[1]))
 cam.force_update_transform()
 cam.reset_physics_interpolation()
 for f in game.foes:
  if game.victory:field.bodies[f.id].hide()
 if step==5:
  RenderingServer.force_draw(false)
  var im=view.vp.get_texture().get_image()
  var path:=OS.get_environment("CANTICLE_PLATE")+"/"+key+".png"
  im.save_png(path)
  if marker or size>1:
   var target:Viewport=paper if journal else root
   target.get_texture().get_image().save_png(OS.get_environment("CANTICLE_PLATE")+"/"+key+"_hud.png")
   for other in field.views:
    print("VIEW ",key," ",other.vp.size," ",other.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))
  if ride:
   print("RIG ",key," ",cam.position," aim ",cam.rotation)
  print("FIELD ",key," ",im.get_size()," draws ",view.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
        " triangles ",view.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME))
  index+=1
  if index==targets.size():
   sound.finish()
   create_timer(.19).timeout.connect(quit)
 frame+=1
 step=(step+1)%6
 return false

