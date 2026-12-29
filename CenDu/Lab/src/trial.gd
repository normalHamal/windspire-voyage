extends Node3D
const Court=preload("res://src/court.gd")
const HOME=Vector3(0.,0.,-2.99)
const WALK=["Idle","Walk","Run","Crouch_Idle","Crouch_Walk"]
const HANDOFF={"Sword_01":["Recover_01","Sword_02"],"Sword_02":["Recover_02","Sword_03"]}
const REACTIONS={KEY_K:"Hit_Light",KEY_L:"Hit_Medium",KEY_I:"Hit_Heavy"}
var game
var yard
var seen={}
var pitch=13.
var theta=166.
var distance=4.337
var total=0.
var elapsed=0.
var shake=0.
var queued=0
var crouch=false
var crouch_request=false
var jump_request=false
var movement=Vector3.ZERO
var velocity=Vector3.ZERO
var aim=Vector3.ZERO
var streak=0.
var running=false
var hold_attack=false
var access=0.
var saved:Dictionary
var ambience=AudioStreamPlayer.new()
var bounce=DirectionalLight3D.new()
var actor_layers={}
var previous_lod:=1.
var previous_environment:Environment
var studio_lights={}
const ACTOR_LIGHT_MASK=1<<13
func setup(app):
 game=app
 add_child(bounce)
 bounce.light_cull_mask=ACTOR_LIGHT_MASK
 bounce.light_color=Color("ffe5c6")
 bounce.light_specular=.635
 bounce.light_energy=.394
 bounce.name="Silk bounce"
 add_child(ambience)
 ambience.stream=app.sound.clips["wind"]
 ambience.volume_db=-27.
 ambience.finished.connect(func():
  if game.practice and not game.sound.muted:ambience.play())
 hide()
func toggle():
 var enabled=not game.practice
 game.practice=enabled
 game.drag="";game.notice_left=0.
 game.hud.hot="";game.hud.items.clear()
 var scene=game.studio
 scene.backdrop.visible=not enabled
 for obj in scene.get_children():
  if obj is MeshInstance3D and obj!=scene.shadow:obj.visible=not enabled
 visible=enabled
 if enabled:
  for sun in scene.find_children("*","DirectionalLight3D",false,false):
   studio_lights[sun]=sun.visible
   sun.hide()
  previous_lod=get_viewport().mesh_lod_threshold
  previous_environment=game.camera.environment
  get_viewport().mesh_lod_threshold=maxf(previous_lod,1.921)
  if not yard:
   yard=Court.new()
   add_child(yard);yard.setup()
  saved={}
  for k in ["clip","tick","paused","release","azimuth","elevation","height","center","pan","actor_zoom","lens","turn"]:
   saved[k]=game.get(k)
  # Keep a little warm bounce on the player when the camera faces the sun.
  for part in game.model.find_children("*","MeshInstance3D",true,false):
   actor_layers[part]=part.layers
   part.layers=part.layers|ACTOR_LIGHT_MASK
  game.camera.environment=yard.air.view
  game.camera.fov=46.8
  game.camera.far=174.
  reset_round()
 else:
  ambience.stop()
  for part in actor_layers:
   if is_instance_valid(part):part.layers=actor_layers[part]
  actor_layers.clear()
  game.camera.environment=previous_environment
  get_viewport().mesh_lod_threshold=previous_lod
  for sun in studio_lights:
   if is_instance_valid(sun):sun.visible=studio_lights[sun]
  studio_lights.clear()
  scene.set_mood(game.mood)
  game.camera.fov=22.;game.camera.far=120.
  game.model.position=Vector3.ZERO;game.model.rotation.y=0.
  scene.shadow.position=Vector3(.063,.0001,.037)
  game.play_clip(saved.clip,saved.tick)
  for k in saved:game.set(k,saved[k])
  game.frame_studio()
  game.ribbon.trace(game.metadata[game.clip],game.tick,game.trails)
  game.hud.queue_redraw()
func reset_round():
 game.model.position=HOME;game.model.rotation=Vector3.ZERO
 game.hits=0;game.combo=0
 queued=0;crouch=false;running=false;hold_attack=false
 crouch_request=false;jump_request=false
 movement=Vector3.ZERO;velocity=Vector3.ZERO
 total=0.;elapsed=0.;shake=.0;streak=0.
 distance=4.4;theta=-146.;pitch=2.26
 game.play_clip("Idle")
 aim=HOME+1.046*Vector3.UP
 yard.update(1.,.0,Vector3(0,2,-7),HOME)
 update_camera(0.)
func orbit(p):
 theta=wrapf(theta-p.x*.277,-180.,180.)
 pitch=clampf(pitch+p.y*.182,-5.4,66.)
func zoom(q):
 distance=clampf(distance*q,2.153,7.464)
func key(k):
 return Input.is_key_pressed(k) or Input.is_physical_key_pressed(k)
func step(dt):
 var pad=Input.get_connected_joypads()
 var v=Vector2(float(key(KEY_D))-float(key(KEY_A)),float(key(KEY_S))-float(key(KEY_W)))
 running=key(KEY_SHIFT)
 hold_attack=key(KEY_J)
 if not pad.is_empty():
  var id=pad[0]
  var stick=Vector2(Input.get_joy_axis(id,JOY_AXIS_LEFT_X),Input.get_joy_axis(id,JOY_AXIS_LEFT_Y))
  if stick.length()>.21:
   v+=stick;running=running or stick.length()>.829
  var look=Vector2(Input.get_joy_axis(id,JOY_AXIS_RIGHT_X),Input.get_joy_axis(id,JOY_AXIS_RIGHT_Y))
  if look.length()>.167:orbit(look*dt*497.)
  hold_attack=hold_attack or Input.is_joy_button_pressed(id,JOY_BUTTON_X)
 v=v.normalized()
 var a=deg_to_rad(theta)
 movement=Vector3(cos(a)*v.x+sin(a)*v.y,0,-sin(a)*v.x+cos(a)*v.y)
 simulate(dt)
func simulate(dt):
 total+=dt
 if game.sound.muted:
  if ambience.playing:ambience.stop()
 elif not ambience.playing:ambience.play()
 streak=maxf(0.,streak-dt)
 if streak<=0.:game.combo=0
 if game.clip in WALK:
  if jump_request:jump()
  elif crouch_request:duck()
  elif hold_attack:strike()
  else:choose_pace()
 var left=dt
 while left>1e-7:
  var name0=game.clip
  var data=game.metadata[name0]
  var before=game.tick
  var length=float(data.ticks)
  var d=minf(left,(length-before)/30.)
  var target=before+d*30.
  game.tick=target;elapsed+=d
  game.grip.restore()
  game.player.advance(d)
  game.grip.steel()
  game.report(before,target)
  travel(name0,d,data)
  if data.has("blade"):sweep(data,before,target)
  left-=d
  if target>=length-.00001:
   if data.loop:
    game.tick=.0;game.report(-1.,0.)
   else:finish_action(name0)
 var grounded=game.clip!="Jump" or game.tick<9. or game.tick>30.
 yard.update(dt,total,game.camera.position,game.model.position,grounded)
 update_camera(dt)
func begin(name0:String,blend=.119,phase=.0):
 if game.clip==name0:return
 game.clip=name0;game.tick=phase;elapsed=0.
 seen.clear()
 game.grip.restore()
 game.player.play(name0,blend)
 if phase>0.:game.player.seek(phase/30.,true)
 game.player.advance(0.)
 game.grip.steel()
 if phase<.001:game.report(-1.,0.)
func choose_pace():
 var active=movement.length_squared()>.047
 var k=("Crouch_Walk" if active else "Crouch_Idle") if crouch else (("Run" if running else "Walk") if active else "Idle")
 if game.clip==k:return
 var phase=0.
 if game.clip in ["Run","Walk"] and k in ["Run","Walk"]:
  phase=game.tick/game.metadata[game.clip].ticks*game.metadata[k].ticks
 begin(k,.136 if game.clip in WALK else .092,phase)
func finish_action(k):
 if HANDOFF.has(k):
  var link=queued>0 or hold_attack
  begin(HANDOFF[k][1 if link else 0],0.)
  if link:queued=maxi(queued-1,0)
  return
 if k=="Crouch_Down":crouch=true
 if k=="Crouch_Up":crouch=false
 if jump_request:jump()
 elif crouch_request:duck()
 elif hold_attack or queued>0:
  queued=0
  start_sword()
 else:choose_pace()
func input_key(k):
 if k==KEY_J:strike()
 elif k==KEY_C:
  if game.clip in WALK:duck()
  else:crouch_request=not crouch_request
 elif k==KEY_SPACE:
  if game.clip in WALK:jump()
  elif game.clip!="Jump" and game.metadata[game.clip].ticks-game.tick<6.:jump_request=true
 elif k in REACTIONS:
  if game.clip=="Jump" and game.tick>=9.5 and game.tick<30.5:return
  queued=0;game.combo=0;streak=0.
  crouch=false;crouch_request=false;jump_request=false
  if game.clip==REACTIONS[k] and game.tick<game.metadata[game.clip].ticks*.66:return
  shake={KEY_K:.024,KEY_L:.049,KEY_I:.077}[k]
  if game.clip==REACTIONS[k]:game.play_clip(REACTIONS[k]);game.report(-1.,.0)
  else:begin(REACTIONS[k],.068)
 elif k==KEY_R:
  reset_round()
  game.notify_user("试剑场已复位",1.)
func duck():
 crouch_request=false
 begin("Crouch_Up" if crouch else "Crouch_Down",.136)
func jump():
 jump_request=false;crouch=false
 velocity=movement*(4.284 if running else 2.331)
 begin("Jump",.159)
func strike():
 if game.clip in WALK:start_sword()
 elif game.clip in HANDOFF:
  queued=mini(queued+1,2 if game.clip=="Sword_01" else 1)
 elif game.metadata[game.clip].ticks-game.tick<7.:queued=1
func start_sword():
 crouch=false;crouch_request=false;jump_request=false
 var hero=game.model
 var face=movement if not movement.is_zero_approx() else hero.basis.z
 var best=null
 var minimum=2.37
 for g in yard.gongs:
  var gap=g.root.position-hero.position
  if gap.length()<minimum and gap.normalized().dot(face)>.359:
   best=gap.normalized()
   minimum=gap.length()
 if best!=null:face=best
 hero.rotation.y=atan2(face.x,face.z)
 begin("Sword_01",.11)

func travel(key0,d,data):
 var hero=game.model
 if key0 in WALK:
  if not movement.is_zero_approx():
   hero.rotation.y=lerp_angle(hero.rotation.y,atan2(movement.x,movement.z),1.-exp(-21.*d))
  velocity=velocity.move_toward(movement*float(data.speed),32.*d)
 elif key0=="Jump":
  if game.tick>9. and game.tick<30.:
   if movement.length_squared()>.1:velocity=velocity.move_toward(movement*(4.284 if running else 2.331),d*3.14)
  elif game.tick>=30.:velocity=velocity.move_toward(Vector3.ZERO,31.*d)
  elif game.tick<9.:return
 else:velocity=Vector3.ZERO
 var pos=hero.position+velocity*d
 for g in yard.gongs:
  var delta=pos-g.root.position
  if delta.length_squared()<.739*.739:
   if delta.is_zero_approx():delta=hero.position-g.root.position
   if delta.is_zero_approx():delta=Vector3.FORWARD
   pos=g.root.position+delta.normalized()*.739
 hero.position=pos.limit_length(9.37)
func sweep(data,old,tick):
 for w in data.damage_windows:
  if tick<float(w.on) or old>=float(w.off):continue
  var first=maxf(old,w.on)
  var last=minf(tick,w.off-.0001)
  var steps=maxi(1,ceili((last-first)*6.))
  for s in steps+1:
   var u=lerpf(first,last,float(s)/steps)
   var a=game.model.to_global(game.ribbon.sample(data.blade,u,0))
   var b=game.model.to_global(game.ribbon.sample(data.blade,u,1))
   for g in yard.gongs:
    var id=g.root.get_instance_id()
    if id in seen:continue
    var target=g.root.position+Vector3.UP*1.165
    # Closest points to a circular vital area. Test the sharp blade, excluding the grip and ricasso.
    var contact=Geometry3D.get_closest_point_to_segment(target,a.lerp(b,.156),b)
    if target.distance_squared_to(contact)>.51*.51:continue
    seen[id]=true
    var strength=[0.,.811,.953,1.348][int(w.strike)]
    yard.contact(g,contact,strength)
    game.sound.play("clank",-7.,1.243-.26*strength)
    game.sound.play("woodhit",-16.,1.237-.24*strength)
    shake=.026*strength
    game.hits+=1;game.combo+=1;streak=1.212
func update_camera(dt):
 var actor=game.model
 var air=game.skeleton.get_bone_global_pose(game.skeleton.find_bone("pelvis")).origin.y
 var y=1.039+clampf(air-.907,-.39,.87)*.5
 var h=lerpf(aim.y,y,1.-exp(-9.1*dt))
 var p=actor.position
 game.studio.shadow.position=p+Vector3(0,.008,0)
 var material=game.studio.shadow.material_override
 material.albedo_color=Color(1.,1.,1.,clampf(1.-maxf(0.,air-.967)*1.1,.17,.846))
 aim=p+Vector3.UP*h
 var a=deg_to_rad(theta);var e=deg_to_rad(pitch)
 var eye=Vector3(sin(a)*cos(e),sin(e),cos(a)*cos(e))
 var right=Vector3(cos(a),0,-sin(a))
 var look=aim+.443*right
 var jitter=shake*Vector3(sin(130.*total),cos(158.*total),sin(83.*total))
 # Keep the camera on its view ray when a wall is close. Lift the boom
 # across the rail so the top of a post can never cover the character.
 var q=Vector2(look.x,look.z)
 var d=Vector2(eye.x,eye.z)
 var along=q.dot(d)
 var span=d.length_squared()
 var reach=(sqrt(maxf(.0,along*along+span*(11.578*11.578-q.length_squared())))-along)/maxf(.001,span)
 var pos=look+minf(reach,distance)*eye+jitter
 var radius=Vector2(pos.x,pos.z).length()
 var lift=smoothstep(8.316,11.359,radius)
 pos.y=maxf(pos.y,lerpf(.266,2.783,lift))
 game.camera.position=pos
 game.camera.look_at(look-jitter*.37,Vector3.UP)
 var axis=(game.camera.basis*Vector3(.421,.374,1.)).normalized()
 if absf(axis.y)<.998:bounce.look_at(bounce.global_position-axis,Vector3.UP)
 bounce.light_energy=.233+.244*maxf(.0,-axis.dot(yard.air.SOLAR.normalized()))
 shake*=exp(-18.*dt)

