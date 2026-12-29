## A single, isolated live stage. Reuse the same character, gear and animation
## code as dialogue. Switching pages frees the old actor and its skeleton.
extends SubViewport
const Catalog=preload("res://folio/catalog.gd")
const Box=preload("res://folio/lightbox.gd")
const F=preload("res://core/fighter.gd")
const Puppet=preload("res://world/puppet.gd")
const Brush=preload("res://world/brush.gd")
const Garment=preload("res://world/performer.gd")
const Hills=preload("res://world/boroughs.gd")
const Wares=preload("res://artifacts/wares.gd")
const Pane=preload("res://artifacts/clerestory.gd")
const Falcon=preload("res://folio/falcon.gd")
var flight:Falcon
var delivery:Catalog.Post
const Interior=preload("res://folio/interior.gd")
const Sprig=preload("res://folio/sprig.gd")
var botany:Sprig
const BLADES=["tide","crescent","bellfall"]
const WEATHER=["天光","夕照","月下","阴天"]
var studio:=Box.new()
var lens:=Camera3D.new()
var pivot:=Node3D.new()
var ink:=Brush.new()
var fill:=OmniLight3D.new()
var table:Dictionary
var fighter:F
var actor:Puppet
var eyes:Skeleton3D
var object:Node3D
var code:=""
var district:Hills
var district_active:Node3D
var wearing:=false
var chapter:=0
var mode:=1
var light_id:=0
var gaze:=true
var frozen:=false
var orbit:=false
var clean:=false
var failed:=false
var clock:=0.
var district_dye:=0
var cloth_sample:ShaderMaterial
var beat:=-1.
var motion_step:=0
var _eye_reset:Dictionary={}
var _attention:=0.
var acting:=preload("res://visage/expression.gd").new()
var _height:=1.859
var _aim:=Vector3.ZERO
var _target:=Vector3.ZERO
var _span:=1.
var _default_span:=1.
var _zoom:=1.
var _pitch:=.021
var _angle:=-.41
var _pan:=Vector2.ZERO
var _screen:=0.
var _eye_position:=Vector3.ZERO
var visitor:=preload("res://eyeline/eyeline.gd").new()
var pupil:=preload("res://visage/pupil.gd").new()
func setup(dimensions:Vector2i):
 size=dimensions
 own_world_3d=true
 handle_input_locally=false
 render_target_update_mode=SubViewport.UPDATE_ALWAYS
 msaa_3d=Viewport.MSAA_4X
 add_child(lens)
 add_child(studio)
 add_child(pivot)
 add_child(fill)
 studio.setup(lens)
 studio.backdrop.position.z=-48.
 studio.backdrop.scale=Vector3(1.6,1.6,1.)
 fill.light_color=Color("ffd5b5")
 fill.light_energy=.0
 fill.position=Vector3(-.25,1.417,.713)
 fill.omni_range=1.594
 lens.current=true
 lens.near=.017
 lens.fov=21.
 table=JSON.parse_string(FileAccess.get_file_as_string("res://folio/objects/index.json")).items
 atmosphere(0)
func atmosphere(n:int):
 light_id=posmod(n,WEATHER.size())
 studio.set_mood(light_id)
 pupil.light(light_id,frozen or clean)
 visitor.pupil.light(light_id,frozen or clean)
 studio.env.tonemap_exposure=[.952,1.012,1.118,.953][light_id]
func wipe():
 visitor.clear()
 pupil.clear()
 restore_eyes()
 if is_instance_valid(district):district.hide()
 district_active=null
 cloth_sample=null
 _eye_reset.clear()
 eyes=null
 flight=null
 delivery=null
 botany=null
 if is_instance_valid(actor):actor.free()
 actor=null;fighter=null
 if is_instance_valid(object):object.free()
 object=null
 for c in pivot.get_children():c.free()
 pivot.transform=Transform3D.IDENTITY
 _attention=.0
func select(k:String,section:int,try_gear:=false):
 var was_model=wearing
 var prev=chapter
 lens.near=.017
 var airborne=(code=="windfalcon")
 var old_letters:Dictionary=delivery.mail if delivery and k.begins_with("mail_") else {}
 var reverse:=not old_letters.is_empty() and delivery.end>.5
 wipe()
 chapter=section
 code=k
 wearing=try_gear and can_try()
 failed=false
 _height=1.859
 _aim=Vector3.ZERO
 _eye_position=Vector3(.0,1.724,.126)
 _default_span=2.753
 if k=="atrium":mode=0
 if prev!=chapter or was_model!=wearing:mode=1 if chapter==0 else 0
 if was_model!=wearing:orbit=false
 if wearing:mode=1 if protective() or code in ["water","apple","arrow"] else 0
 beat=-1.;clock=0.;motion_step=0
 fill.light_energy=.462 if k=="po" else .0
 studio.shadow.visible=chapter<2 or wearing
 studio.floor_plate.visible=chapter!=4
 studio.shadow.scale=Vector3.ONE
 if k=="windfalcon":
  mode=0
  studio.shadow.hide()
  studio.floor_plate.hide()
  studio.key.directional_shadow_max_distance=14.
  flight=Falcon.new()
  failed=not flight.setup(pivot)
  if failed:
   push_error("Missing flight study")
   flight=null
   return
 elif chapter<2 or wearing:
  if airborne and chapter==0:mode=1
  cast_member()
 elif section==6:
  botany=Sprig.new()
  failed=not botany.install(pivot,k)
  if failed:
   push_error("Missing botanical study "+k)
   botany=null
   return
  studio.shadow.show()
  studio.shadow.scale=Vector3.ONE*.559
 elif section==5:
  if old_letters.is_empty():mode=0
  delivery=Catalog.Post.new()
  failed=not delivery.setup(pivot,k,old_letters)
  if failed:
   push_error("Missing postal exhibit "+k)
   delivery=null
   return
  if reverse:
   delivery.amount=1.
   delivery.end=1.
   delivery.tick(.0,.0)
  studio.floor_plate.visible=not delivery.letter
  studio.shadow.visible=not delivery.letter
  studio.shadow.scale=Vector3.ONE*float({"post_crane":.497,"post_lamp":.579,"post_table":1.147}.get(k,.941))
 elif section==2:equipment()
 elif section==4:settlement()
 else:workshop()
 home(true)
func cast_member():
 fighter=F.new()
 if code=="hero" or wearing:
  fighter.setup(0,Vector3.ZERO,PI)
  if wearing:outfit()
 elif chapter==0:
  fighter.setup_villager({"name":Catalog.Story.CAST[code].name,"id":code,"angle":PI,"pos":Vector3.ZERO,"height":1.859})
 else: fighter.setup_enemy({"id":code,"k":code,"pos":Vector3.ZERO,"angle":PI},1)
 actor=Puppet.new()
 pivot.add_child(actor)
 actor.build(ink,fighter,true,0)
 actor.shade.visible=false
 actor.mat.set_shader_parameter("lightness",1.097)
 if actor.courier:
  eyes=actor.courier.skeleton
  pupil.install(actor.courier.model,light_id)
  if code=="hero":
   actor.courier.performing=true
   acting.start(eyes)
  actor.courier.rest=.413
 elif actor.local_ready:
  eyes=actor.local_actor.rig
  var local=actor.local_actor
  visitor.install(local,light_id)
  clock=(4.*(3.786+sin(local.offset)*.59)-local.offset+.883)/sqrt(local.pace)
 elif chapter==0 or actor.enemy_kit==null:
  push_error("Missing studio actor "+code)
  failed=true
 else:
  _height=fighter.tall
  studio.shadow.scale=Vector3.ONE*(_height/1.859)
 studio.key.directional_shadow_max_distance=maxf(14.,_height*6.17)
 actor.tick(1./120.,clock)
 _eye_position*=(_height/1.859)
 if eyes:
  eyes.force_update_all_bone_transforms()
  var a=eyes.get_bone_global_pose(eyes.find_bone("eye_l")).origin
  var b=eyes.get_bone_global_pose(eyes.find_bone("eye_r")).origin
  _eye_position=eyes.to_global((a+b)*.5)
func vec(a:Array)->Vector3:
 return Vector3(a[0],a[1],a[2])
func can_try()->bool:return chapter==2 and code in Catalog.TRY_ON
func protective()->bool:return code in ["jade","ward","cinder","reed","cleats"]
func action_label()->String:
 return {"sword":"剑术三式","stick":"横扫三式","spear":"枪术三式","bow":"拉弓放箭","arrow":"拉弓放箭",
 "water":"喝水","apple":"吃山果","mirror":"弹反","buckler":"举盾格挡","jade":"风术","cinder":"日轮",
 "ward":"架盾卸力","reed":"步行奔跑","cleats":"步行奔跑"}.get(code,"出招")
func try_kit():
 if can_try():select(code,2,not wearing)
func outfit():
 var category=Catalog.Rules.ITEMS[code][1]
 if category=="武器":fighter.weapon=code
 elif code=="arrow":fighter.weapon="bow"
 elif category in ["护符","足具","腕具","护盾"]:
  fighter.bag[code]=1
  fighter.slots[category]=code
 if code in ["buckler","mirror"]:fighter.weapon="stick"
 if code=="ward":fighter.weapon="sword"
 if code in ["bow","arrow"]:
  fighter.pitch=0.
  fighter.cue("draw")
  fighter.elapsed=1.266
  fighter.charge=1.
 if code in ["apple","water"]:
  fighter.cue("eat" if code=="apple" else "drink",F.B.TIMERS[code][1])
  fighter.elapsed=.102
func anchor(bone:String)->Vector3:
 var i:=eyes.find_bone(bone)
 return eyes.to_global(eyes.get_bone_global_pose(i).origin)
func try_frame():
 _height=1.859
 _aim=Vector3(.0,.963,.011)
 _default_span=2.974 if code not in ["spear","bow","arrow"] else 3.242
 if mode==1:
  match code:
   "jade":
    _aim=_eye_position-Vector3(.0,.016,.051);_default_span=.561
   "cinder":
    _aim=Vector3(-.085,1.393,.146);_default_span=.417
   "ward":
    _aim=anchor("lowerarm_r").lerp(anchor("hand_r"),.519);_default_span=.506
   "cleats","reed":
    _aim=Vector3(.0,.237,.059);_default_span=.914
   "water","apple":
    _aim=Vector3(-.121,1.417,.111);_default_span=1.316
   "mirror","buckler":
    _aim=Vector3(.187,1.101,.156);_default_span=1.769
   "bow","arrow":
    _aim=Vector3(.021,1.293,.123);_default_span=1.831
   _:
    _aim=Vector3(.0,1.017,.166);_default_span=1.691
func perform_kit():
 if not fighter:return
 match code:
  "sword","spear","stick":
   fighter.attack(F.A.CHAINS[code][0])
   if mode!=0:frame(0)
  "bow","arrow":
   fighter.cue("draw")
  "water","apple":
   fighter.cue("eat" if code=="apple" else "drink",F.B.TIMERS[code][1])
  "buckler","mirror","ward":
   if code=="ward" and mode==1:frame(0)
   fighter.guard()
  "cinder":
   fighter.cue("sun",1.)
   if mode!=0:frame(0)
  "jade":
   fighter.attack("wind")
   if mode!=0:frame(0)
  "reed","cleats":
   fighter.cue("idle");fighter.foot_phase=0.
func wear_time(dt:float):
 fighter.previous_time=fighter.elapsed
 fighter.elapsed+=dt
 if code in ["reed","cleats"]:
  var run:=smoothstep(.893,1.617,beat)*(1.-smoothstep(2.59,3.15,beat))
  var amount:=smoothstep(.0,.193,beat)*(1.-smoothstep(3.316,3.619,beat))
  fighter.velocity=fighter.front()*lerpf(1.781,4.662,run)*amount
  fighter.foot_phase+=dt*lerpf(1.,1.581,run)*amount
  if beat>=3.619:
   fighter.velocity=Vector2.ZERO
   fighter.cue("idle")
   beat=-1.
 elif fighter.action=="draw":
  if fighter.elapsed>1.471:fighter.attack("release")
 elif fighter.action=="guard":
  if beat>=.689:
   if code=="mirror":fighter.cue("parry",.588)
   else:
    fighter.force=0 if code=="ward" else 1
    fighter.cue("block",.592)
 elif fighter.elapsed>=fighter.duration:
  var over=fighter.elapsed-fighter.duration
  motion_step+=1
  if code in F.A.CHAINS and motion_step<3:
   fighter.attack(F.A.CHAINS[code][motion_step])
   fighter.elapsed=over
  else:
   fighter.cue("idle")
   beat=-1.
func restyle():
 if code!="hero" or not is_instance_valid(actor) or not actor.courier:return
 actor.courier.budget.install(0)
func hair_label()->String:
 const Budget=preload("res://world/rig_budget.gd")
 return "发式 · "+Budget.COIFFURES[Budget.style]
func settlement():
 if not district:
  district=Hills.new()
  add_child(district)
  district.build(ink,false)
  for hamlet in district.hamlets:
   hamlet.hide()
   var scale0:=.073
   hamlet.transform=Transform3D(Basis.from_scale(Vector3.ONE*scale0),Vector3(0.,2.207,0.))
   for node in hamlet.get_children():
    if node is GeometryInstance3D:node.visibility_range_end=.0
 district.show()
 for hamlet in district.hamlets:
  hamlet.visible=String(hamlet.name)==code
  if hamlet.visible:district_active=hamlet
 if not district_active:
  failed=true
  return
 district.tick(clock,"")
 studio.shadow.visible=false
 studio.key.directional_shadow_max_distance=16.914
func district_view():
 var top:float=Catalog.HORIZON[code][5]
 var idx:int=Catalog.HORIZON.keys().find(code)
 var depth:float=Hills.HILLS[idx][3]*2.592
 var centre:=district_active.position
 var metres:=district_active.scale.y
 if mode==0:
  _aim=centre+Vector3.UP*(top*.371)*metres
  _default_span=maxf(2.052,(top+.579)*.135)
 elif mode==1:
  _aim=centre+Vector3.UP*(top-depth)*.5*metres
  _default_span=(top+depth)*metres*1.473
 elif mode==2:
  _aim=centre+Vector3(.0,(3.519 if code in ["stilts","piers","choir","library"] else 2.887),2.741)*metres
  _default_span=.884 if code in ["post","mills","kilns","copper","stilts","piers"] else 1.074
func equipment():
 var path="res://Kit/"+Catalog.KIT[code]+".glb" if code in Catalog.KIT else "res://folio/objects/"+code+".glb"
 if not ResourceLoader.exists(path):
  failed=true
  push_error("Missing study "+path)
  return
 object=load(path).instantiate() as Node3D
 pivot.add_child(object)
 Garment.prepare(object)
 var entry=table[code]
 var axes:Array=entry.basis
 var basis=Basis(vec(axes[0]),vec(axes[1]),vec(axes[2])).orthonormalized()
 var scale0=.806/maxf(.001,entry.radius)
 pivot.position=Vector3(.0,1.077,.0)
 pivot.basis=basis.scaled(Vector3.ONE*scale0)
 pivot.position-=pivot.basis*vec(entry.center)
 _aim=Vector3(.0,1.077,.0)
 _default_span=2.371
 if code=="bow":
  var thread:=MeshInstance3D.new()
  var cylinder:=CylinderMesh.new()
  cylinder.top_radius=.002
  cylinder.bottom_radius=.002
  cylinder.height=1.33
  cylinder.radial_segments=7
  thread.mesh=cylinder
  var mat:=StandardMaterial3D.new()
  mat.albedo_color=Color("eed5af")
  thread.material_override=mat
  pivot.add_child(thread)
  thread.position=Vector3(.0,.0,-.178)
func can_dye()->bool:
 return code=="atrium" or chapter==3 and code in Wares.STREET and cloth_sample!=null
func change_dye():
 if can_dye():
  district_dye=posmod(district_dye+1,Catalog.Story.ORDER.size())
  if object is Interior:object.theme(district_dye)
  else:cloth_sample.set_shader_parameter("district",district_dye)
func dye_label()->String:
 return Catalog.Story.AREAS[Catalog.Story.ORDER[district_dye]].title
func workshop():
 if code=="atrium":
  object=Interior.new()
  pivot.add_child(object)
  object.fit(district_dye)
  studio.shadow.scale=Vector3.ONE*1.312
  return
 if code in Wares.TYPES:object=Wares.craft(code)
 elif code in Pane.GLASS or code.ends_with("_crown"):
  object=Node3D.new()
  if code.ends_with("_crown"):
   var body=code.trim_suffix("_crown")
   ink.model(object,body)
  var repeats=1 if code in Pane.GLASS else (4 if code=="belfry_crown" else 2)
  for i in repeats:
   var piece:=MeshInstance3D.new()
   piece.mesh=Pane._asset(code)
   piece.material_override=Pane._material(maxi(0,Pane.GLASS.find(code)))
   piece.rotation.y=TAU*i/repeats
   object.add_child(piece)
 else:
  var asset="res://artifacts/"+code+".glb"
  if ResourceLoader.exists(asset):object=load(asset).instantiate() as Node3D
 if not object:
  failed=true
  return
 pivot.add_child(object)
 var meshes=object.find_children("*","MeshInstance3D",true,false)
 if object is MeshInstance3D:meshes.append(object)
 var got=false
 var box:=AABB()
 for o in meshes:
  if not o.visible or o.name=="spark":continue
  # This world has its own clock. Changing a station colour or pausing
  # the studio should never recolour the level on the other side of Esc.
  if code in Wares.STREET or code in ["scrivener","apothecary"]:
   if not cloth_sample:
    cloth_sample=o.material_override.duplicate(false)
    if code in Wares.STREET:cloth_sample.set_shader_parameter("district",district_dye)
   o.material_override=cloth_sample
  var bounds:AABB=o.global_transform*o.get_aabb()
  box=box.merge(bounds) if got else bounds
  got=true
 if not got:
  failed=true
  return
 var r=1.51/maxf(.012,box.get_longest_axis_size())
 _aim=Vector3(0.,(.0 if not code in ["axe","hammer"] else .193)+r*box.size.y*.5,0.)
 studio.shadow.visible=code not in ["axe","hammer"]
 studio.shadow.scale=Vector3.ONE*clampf(maxf(box.size.x,box.size.z)*r*.78,.533,1.287)
 pivot.scale=Vector3.ONE*r
 pivot.position=_aim-box.get_center()*r
 _default_span=2.419
func home(snap:=false):
 _pan=Vector2.ZERO
 _zoom=1.
 _angle=deg_to_rad(13. if code=="hero" else (-21. if chapter==0 else (-14. if chapter==1 else .0)))
 _pitch=.039
 if chapter==2:_pitch=0.
 if chapter==4:
  _pitch=.317
  _angle=deg_to_rad(-22. if code in ["post","piers","copper","bazaar","choir"] else 24.)
 if wearing:
  _angle=deg_to_rad(float({"jade":13,"ward":-101,"cinder":-13,"reed":28,"cleats":-23,"water":-34,"apple":-38,"spear":-59,"bow":47,"arrow":-62,"mirror":47,"buckler":41}.get(code,19)))
  _pitch=.236 if code=="ward" else (.149 if code in ["reed","cleats","cinder"] else .034)
 if chapter==3:
  _angle=deg_to_rad(-21. if not code.begins_with("glass") else 8.)
  _pitch=.169 if not code.begins_with("glass") else .047
  if code=="crate":_angle=deg_to_rad(31.112);_pitch=.273
  if code=="flag":_pitch=.059;_angle=deg_to_rad(-16.)
  if code=="pillar":_pitch=.121;_angle=deg_to_rad(24.)
  if code=="broken":_pitch=.447;_angle=deg_to_rad(31.)
  if code in ["ferry","airmail"]:
   _angle=deg_to_rad(-34. if code=="airmail" else -63.)
   _pitch=.229
 frame(mode,snap)
func frame(n:int,snap:=false):
 var old=mode
 mode=posmod(n,5 if code=="hero" else (3 if chapter<2 or chapter==4 or delivery or botany else 2))
 _pan=Vector2.ZERO
 _zoom=1.
 if object is Interior:
  mode=posmod(n,Interior.FRAMES.size())
  var plan=object.look(mode)
  _aim=plan[0];_default_span=plan[1]
  _angle=deg_to_rad(plan[2]);_pitch=deg_to_rad(plan[3])
  lens.near=[.017,.017,.0022,.00066][mode]
  studio.floor_plate.visible=mode<2
  studio.shadow.visible=mode<2
  fill.light_energy=[.0,.0,.26,.32][mode]
  snap=true
 elif botany:
  var plan=botany.look(mode,float(size.x)/size.y)
  _aim=plan[0];_default_span=plan[1]
  _angle=plan[2];_pitch=plan[3]
 elif flight or delivery:
  var view=delivery.look(mode) if delivery else flight.look(mode)
  _aim=view[0];_default_span=view[1]
  _angle=deg_to_rad(view[2]);_pitch=deg_to_rad(view[3])
 elif chapter<2:
  var r:=_height/1.859
  _default_span=[3.011,1.218,.597,.192,.493][mode]*r
  _aim=[Vector3(0.,.984,.052)*r,_eye_position+Vector3(.0,-.241,-.078)*r,_eye_position+Vector3(.0,-.016,-.047)*r,_eye_position+Vector3(.0,-.005,-.019),Vector3(.0,1.751,-.036)][mode]
  if chapter==1:
   _default_span*=(1.134 if mode!=2 else 1.28)
   _aim.y+=.066*r
  if code=="po" and mode==1:_aim.y+=.033
  if code=="hero":
   if mode==2:_aim.y-=.009
   if mode==3:
    _angle=deg_to_rad(11.);_pitch=.017
   elif mode==4:
    _angle=deg_to_rad(-123.);_pitch=.217
   elif old>=3:
    _angle=deg_to_rad(13.);_pitch=.039
 elif wearing:try_frame()
 elif chapter==4 and district_active:district_view()
 else:
  _default_span=2.446 if mode==0 else 1.251
  if code=="ferry":_default_span*=.714
  if code=="airmail":_default_span*=.956
  if code=="crate":_default_span=1.46 if mode==1 else 2.782
  if can_dye():
   _aim=pivot.to_global(Vector3(.4,2.29,.0) if code=="flag" else (Vector3(.0,2.73,.0) if code=="pillar" else Vector3(.0,.92,.0)))
   if mode==1:
    if code=="flag":_aim=pivot.to_global(Vector3(.57,2.72,.15));_default_span=.958
    elif code=="pillar":_aim=pivot.to_global(Vector3(.0,2.69,.651));_default_span=.674
    else:_aim=pivot.to_global(Vector3(.0,1.55,.0));_default_span=1.43
   else:_default_span=2.31
 if snap:
  _target=_aim;_span=_default_span
  _screen=0. if clean else .052
  advance(.0)
func magnify(ratio:float):
 if object is Interior:
  _zoom=clampf(_zoom*ratio,[.338,.34,.258,.24][mode],[2.2,2.2,1.25,3.8][mode])
  return
 _zoom=clampf(_zoom*ratio,maxf(.114,(.118 if (code=="hero" and mode in [2,3]) or (flight and mode==2) or botany else (.203 if chapter<2 else .243))/_default_span),3.44)
func turn(delta:Vector2):
 orbit=false
 _angle-=delta.x*.0057
 _pitch=clampf(_pitch+delta.y*.005,-1.229,1.314)
 if object is Interior:_pitch=clampf(_pitch,[.019,.054,-.258,-.04][mode],[1.412,1.47,.381,1.437][mode])
func slide(delta:Vector2):
 _pan+=Vector2(-delta.x,delta.y)*_span/900.
 _pan=_pan.limit_length(maxf(_height,1.731))
func trigger():
 if frozen:frozen=false
 if flight:
  flight.play()
  return
 if delivery:
  delivery.play()
  return
 if chapter>=2 and not wearing:
  orbit=not orbit
  return
 if beat>=0.:return
 beat=.0;motion_step=0
 if wearing:perform_kit()
 elif code=="hero":
  fighter.attack(BLADES[0])
  if mode!=0:frame(0)
 elif chapter==1:
  fighter.attack(Catalog.SENTRIES[code][3])
  if mode!=0:frame(0)
func express(by:int):
 if code!="hero" or beat>=.0:return
 if mode<2 or mode==4:frame(2)
 acting.next(by,frozen)
 if frozen:advance(.0)
func restore_eyes():
 visitor.restore()
 if eyes:
  for i in _eye_reset:eyes.set_bone_pose_rotation(i,_eye_reset[i])
 _eye_reset.clear()
 if eyes and code=="hero":acting.restore(eyes)
func focus(dt:float):
 if not eyes:return
 if visitor.installed:
  visitor.process(lens,clock,dt,gaze,false,frozen)
  _attention=visitor.attention
  return
 var head:=eyes.find_bone("head")
 var bind:=eyes.get_bone_global_rest(head).basis.orthonormalized()
 var posed:=eyes.get_bone_global_pose(head).basis.orthonormalized()
 var inv:=bind*posed.inverse()
 var local:=eyes.to_local(lens.global_position+lens.global_basis.x*lens.h_offset+lens.global_basis.y*lens.v_offset)
 var forward:=inv*(local-eyes.get_bone_global_pose(head).origin).normalized()
 var scan:=Vector2.ZERO
 if code=="hero":
  acting.settle(eyes,dt,forward,gaze,beat<.0,frozen)
  actor.courier.budget.fittings.apply()
  posed=eyes.get_bone_global_pose(head).basis.orthonormalized()
  inv=bind*posed.inverse()
  forward=inv*(local-eyes.get_bone_global_pose(head).origin).normalized()
  scan=acting.offset
 # Suppress counter-rotation on the backswing. At small radii, slightly
 # recede the look target to avoid uncomfortable convergence between the eyes.
 var lock:=smoothstep(.538,.863,forward.z) if gaze and fighter.action!="draw" and (beat<.0 or chapter==0 and code!="hero") else .0
 _attention=lerpf(_attention,lock,1.-exp(-13.*dt)) if dt>0. else lock
 if _attention<.001:return
 var goal=pupil.fixation(eyes,local)
 for key in ["eye_l","eye_r"]:
  var i:=eyes.find_bone(key)
  _eye_reset[i]=eyes.get_bone_pose_rotation(i)
  var direction:Vector3=inv*(goal-eyes.get_bone_global_pose(i).origin).normalized()
  var shift0:=pupil.steer(direction,scan,key=="eye_l")
  var yaw:=shift0.x
  var pitch:=shift0.y
  var twist=Basis.from_euler(Vector3(clampf(pitch,-.137,.168),clampf(yaw,-.316,.316),0.))
  var goal_pose=(bind.inverse()*twist*eyes.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion()
  eyes.set_bone_pose_rotation(i,_eye_reset[i].slerp(goal_pose,_attention*.993))
 eyes.force_update_all_bone_transforms()
func act(dt:float):
 if not actor or failed:return
 if beat>=.0:
  beat+=dt
  if wearing:wear_time(dt)
  elif fighter.action=="attack":
   fighter.previous_time=fighter.elapsed
   fighter.elapsed+=dt
   if fighter.elapsed>=fighter.duration:
    var remainder=fighter.elapsed-fighter.duration
    motion_step+=1
    if code=="hero" and motion_step<3:
     fighter.attack(BLADES[motion_step])
     fighter.elapsed=remainder
    else:
     fighter.cue("idle");beat=-1.
  elif beat>3.5:beat=-1.
 actor.gesture=smoothstep(.0,.316,beat)*(1.-smoothstep(2.167,3.381,beat))
 actor.reading=smoothstep(.0,.234,beat)*(1.-smoothstep(2.674,3.471,beat))
 var turn_in=sin(_angle)*smoothstep(.0,.85,cos(_angle))
 actor.face_yaw=.218*turn_in-.044+.029*sin(clock*1.52)
 actor.face_tilt=-.029+.017*cos(clock*1.973)
 actor.tick(dt,clock)
 actor.shade.hide()
func advance(dt:float):
 if not frozen:pupil.evolve(dt)
 restore_eyes()
 if not frozen:clock+=dt
 if botany:
  if not frozen:botany.animate(dt)
  if mode==1:_aim=botany.center()
 if delivery:
  if not frozen:delivery.tick(dt,clock)
  var view=delivery.look(mode)
  _aim=view[0]
  _default_span=view[1]
 if flight:
  if not frozen:flight.tick(dt)
  if mode==2:_aim=flight.subject()
 var speed=1. if dt==0. else 1.-exp(-13.88*dt)
 _target=_target.lerp(_aim,speed)
 _span=lerpf(_span,_default_span*_zoom,speed)
 _screen=lerpf(_screen,.0 if clean else .052,speed)
 if orbit:_angle+=dt*.428
 var axis=Vector3(sin(_angle)*cos(_pitch),sin(_pitch),cos(_angle)*cos(_pitch))
 var radius=_span*.5/tan(deg_to_rad(lens.fov)*.5)
 var eye_track=_target
 if code=="hero" and mode in [2,3] and _span<.351:
  eye_track.z-=smoothstep(.0,.94,-cos(_angle))*.185*(1.-smoothstep(.208,.351,_span))
 lens.position=eye_track+axis*radius
 lens.look_at(eye_track,Vector3.UP)
 lens.h_offset=-_screen*_span*size.x/size.y+_pan.x
 lens.v_offset=-_screen*_span*.715+_pan.y
 if not frozen or dt==0.:
  act(dt)
  if chapter==4 and district_active:district.tick(clock,"")
  if chapter==3 and is_instance_valid(object):
   if object is Interior:object.seek(clock)
   if cloth_sample:cloth_sample.set_shader_parameter("clock",clock)
   var lid=object.get_node_or_null("lid")
   if lid:lid.rotation.x=-1.13*(.5-.5*cos(clock*1.39))
   var ring=object.get_node_or_null("sky")
   if ring:ring.rotation.y=clock*.593
 focus(dt)
 pupil.contour()

