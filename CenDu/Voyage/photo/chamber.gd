## A still camera in the expedition's World3D. No copies of the character and
## no advancement of any animation, physics, inventory or save clock.
extends SubViewport
const Third=preload("res://world/third_person.gd")
const Actor=preload("res://world/courier.gd")
const Face=preload("res://visage/expression.gd")
const Aperture=preload("res://photo/diaphragm.gdshader")
const PLANS=["远景","全身","半身","面容","眼神","束发"]
const LIGHTS=["天光","暖金","冷月","原光"]
const FOCUS=["全景深","浅景深","柔焦"]
const RATIOS=[Vector2i(2560,1440),Vector2i(1920,1920),Vector2i(1600,2000)]
const PRINTS=["横幅","方幅","竖幅"]
const ZOOM=[5.65,2.79,1.426,.563,.182,.619]
const ANGLES=[151.,25.,23.,14.,9.,-126.]
const TILTS=[11.,2.,2.1,1.8,.63,11.84]
const FOV=[51.,33.,27.,22.,19.,23.]
var host
var cam:=Camera3D.new()
var filter:=MeshInstance3D.new()
var iris:=ShaderMaterial.new()
var key:=DirectionalLight3D.new()
var edge:=DirectionalLight3D.new()
var brush:=Face.new()
var pupil:=preload("res://visage/pupil.gd").new()
var pose:Dictionary={}
var actor:Actor
var eyes:Skeleton3D
var base_level:=0
var frame_id:=3
var seat:=0
var light:=0
var depth:=1
var cut:=0
var expression:=-1
var track:=false
var angle:=.0
var tilt:=.0
var pan:=Vector2.ZERO
var zoom:=1.
var clipped:=false
var focus_distance:=1.
var middle:=Vector3.ZERO
var axes:=Basis.IDENTITY
var upper:=Basis.IDENTITY
var head_id:=-1
var orbit:=Basis.IDENTITY
var span:=1.
var _aim:=Vector3.ZERO
var _distance:=.0
var _source_power:=.0
var _source_energy:=.0
var _power:=.0
var _base_visibility:bool
var _glow:=false

func setup(app):
 host=app
 own_world_3d=false
 world_3d=app.get_viewport().world_3d
 handle_input_locally=false
 msaa_3d=Viewport.MSAA_4X
 mesh_lod_threshold=.809
 add_child(cam)
 cam.near=.021
 cam.far=304.
 cam.current=true
 cam.cull_mask=Third.ALL_TRAVELLERS
 cam.add_child(key)
 cam.add_child(edge)
 cam.add_child(filter)
 key.shadow_enabled=false;edge.shadow_enabled=false
 key.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 edge.sky_mode=DirectionalLight3D.SKY_MODE_LIGHT_ONLY
 var plane:=QuadMesh.new()
 plane.size=Vector2(2.,2.)
 filter.mesh=plane
 filter.position.z=-.422
 filter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 filter.extra_cull_margin=18.
 filter.layers=1<<19
 cam.cull_mask|=1<<19
 iris.shader=Aperture
 iris.render_priority=-121
 filter.material_override=iris
 select(app.seat)
func subject():
 return host.sim.players[seat]
func select(index:int):
 discharge()
 seat=posmod(index,host.sim.limit)
 var f=subject()
 actor=host.field.bodies[f.id].courier
 eyes=actor.skeleton
 var live=host.field.views[seat]
 cam.environment=live.cam.environment.duplicate()
 _source_power=cam.environment.tonemap_exposure
 _source_energy=cam.environment.ambient_light_energy
 base_level=actor.budget.current
 _glow=actor.glowing
 _power=actor.budget.stream.power
 key.light_cull_mask=actor.mask
 edge.light_cull_mask=actor.mask
 _base_visibility=actor.visible
 actor.show()
 if base_level!=0:
  actor.budget.install(0)
  actor.quiver.detail(0)
  # A new shader does not inherit the seat's overrides.
  for mesh in actor.meshes:
   mesh.material_overlay=actor.flash if _glow else null
 pupil.install(actor.model,light)
 head_id=eyes.find_bone("head")
 brush=Face.new()
 brush.start(eyes)
 pose.clear()
 for i in eyes.get_bone_count():
  var tag=String(eyes.get_bone_name(i))
  if tag=="head" or tag.begins_with("eye_") or tag.begins_with("lid_") or tag.begins_with("face_"):
   pose[i]=[eyes.get_bone_pose_position(i),eyes.get_bone_pose_rotation(i)]
 expression=-1
 track=false
 centre()
 reset()
func restore():
 if not eyes:return
 brush.restore(eyes)
 for i in pose:
  eyes.set_bone_pose_position(i,pose[i][0])
  eyes.set_bone_pose_rotation(i,pose[i][1])
 eyes.force_update_all_bone_transforms()
 actor.budget.fittings.apply()
 actor.brooch.update()
func discharge():
 pupil.clear()
 if not is_instance_valid(actor):return
 restore()
 actor.visible=_base_visibility
 if actor.budget.current!=base_level:
  actor.budget.install(base_level)
  actor.quiver.detail(base_level)
  actor.budget.fittings.apply()
  actor.budget.stream.upload()
  for mesh in actor.meshes:
   mesh.material_overlay=actor.flash if _glow and not actor.budget.stream.sources.has(mesh) else null
  if _glow:actor.budget.stream.feedback(_power)
 actor=null;eyes=null;pose.clear()
func finish():
 if host!=null and host.sim!=null and host.sim.land.townsfolk.size()>14:
  for id in host.field.people:host.field.guest_layers(id,host.field.people[id].layer&Third.CROWD_LAYERS)
 discharge()
 key.visible=false;edge.visible=false
 render_target_update_mode=SubViewport.UPDATE_DISABLED
 host=null
func centre():
 var skull=eyes.global_transform*eyes.get_bone_global_pose(head_id)*eyes.get_bone_global_rest(head_id).affine_inverse()
 upper=skull.basis.orthonormalized()
 middle=skull*Vector3(.0,1.758,.122)
 var flat=Vector3(upper.z.x,.0,upper.z.z)
 if flat.length_squared()<.034:flat=Vector3.BACK
 axes=Basis.looking_at(-flat.normalized(),Vector3.UP)
 var hip=eyes.to_global(eyes.get_bone_global_pose(eyes.find_bone("pelvis")).origin)
 _aim=middle.lerp(hip,.432)
func reset():
 angle=deg_to_rad(ANGLES[frame_id])
 tilt=deg_to_rad(TILTS[frame_id])
 zoom=1.
 pan=Vector2.ZERO
 update_image()
func cycle(step:int):
 frame_id=posmod(frame_id+step,PLANS.size())
 reset()
func perform(step:int):
 expression=posmod(expression+1+step,Face.POSES.size()+1)-1
 if expression>=0:brush.next(expression-brush.state,true)
 if frame_id<2 or frame_id==5:
  frame_id=3
  reset()
 else:update_image()
func describe()->String:
 return "原动作" if expression<0 else Face.POSES[expression].title
func turn(delta:Vector2):
 angle=wrapf(angle-delta.x*.0052,-PI,PI)
 tilt=clampf(tilt+delta.y*.0046,-1.475,1.475)
 update_image()
func move(delta:Vector2):
 pan+=Vector2(-delta.x,delta.y)*span/900.
 pan=pan.limit_length(2.28 if frame_id>1 else 6.)
 update_image()
func push(factor:float):
 zoom=clampf(factor*zoom,maxf(.11,.151/ZOOM[frame_id]),minf(4.76,12./ZOOM[frame_id]))
 update_image()
func lights():
 pupil.light(light,true)
 key.visible=light!=3
 edge.visible=light!=3
 var camera_side:=Vector3(-.69,.723,.91) if light!=1 else Vector3(.79,.593,.71)
 key.basis=Basis.looking_at(-camera_side,Vector3.UP)
 edge.basis=Basis.looking_at(Vector3(-.87,-.339,1.26),Vector3.UP)
 key.light_energy=[.468,.628,.578,.0][light]
 edge.light_energy=[.617,.81,.91,.0][light]
 key.light_color=[Color("ffe4cf"),Color("ffc48a"),Color("b0d7ff"),Color.WHITE][light]
 edge.light_color=[Color("9dd1ff"),Color("ffe2a1"),Color("758fff"),Color.WHITE][light]
 cam.environment.tonemap_exposure=_source_power*[1.12,1.077,.974,1.][light]
 cam.environment.ambient_light_energy=_source_energy*[1.119,.973,.97,1.][light]
func place():
 var aim=middle
 match frame_id:
  0:aim=_aim-Vector3.UP*.312
  1:aim=_aim-Vector3.UP*.361
  2:aim=middle-upper.y*.289-upper.z*.096
  3:aim=middle-upper.y*.049-upper.z*.073
  4:aim=middle-upper.y*.004-upper.z*.026
  5:aim=middle-upper.y*.041-upper.z*.186
 orbit=upper if frame_id>=3 else axes
 var axis=orbit*Vector3(sin(angle)*cos(tilt),sin(tilt),cos(angle)*cos(tilt))
 var right=orbit*Vector3(cos(angle),.0,-sin(angle))
 var top=axis.cross(right).normalized()
 cam.fov=FOV[frame_id]
 span=zoom*ZOOM[frame_id]
 if cut==2:span*=1.099
 if span<.426:
  var backward=smoothstep(.0,.972,-cos(angle))
  if frame_id==5:aim+=upper.z*.173*(1.-backward)
  else:aim-=upper.z*.148*backward
 var desired=span*.5/tan(deg_to_rad(cam.fov)*.5)
 var centre0=aim+right*pan.x+top*pan.y
 var want=centre0+axis*desired
 var barrier=host.sim.land.camera_fraction(centre0,want)
 var d=maxf(minf(desired,.257),desired*barrier)
 clipped=barrier<.991
 if clipped:cam.fov=clampf(rad_to_deg(atan(span*.5/d))*2.,9.,81.)
 cam.position=centre0+axis*d
 cam.look_at(centre0,top)
 screen_actors(aim)
 focus_distance=d
 _distance=desired
 lights()
 filter.visible=depth!=0
 iris.set_shader_parameter("distance_m",d)
 iris.set_shader_parameter("sharp",clampf(span*.232,.111,1.206))
 iris.set_shader_parameter("radius",[.0,.0095,.020][depth])
func crosses(p:Vector3,h:float,aim:Vector3,r:float)->bool:
 var ray:=aim-cam.position
 if ray.length_squared()<.01:return false
 var centre=p+Vector3.UP*h*.64
 var t:float=clampf((centre-cam.position).dot(ray)/ray.length_squared(),0.,1.)
 var at:=cam.position+ray*t
 if t>.92 or at.y<p.y-.133 or at.y>p.y+h+.115:return false
 return Vector2(at.x-p.x,at.z-p.z).length_squared()<r*r
func screen_actors(aim:Vector3):
 # Cull only intervening bodies and only in this still camera. Preserve the
 # active player's layer all the way to the close-up of their eyes.
 var mask:=Third.ALL_TRAVELLERS|(1<<19)
 var large:bool=host.sim.land.townsfolk.size()>14
 if large:mask&=~Third.CROWD_LAYERS
 for j in host.sim.land.townsfolk.size():
  var f=host.sim.land.townsfolk[j]
  var blocked:=crosses(f.pos,f.height,aim,.493)
  if large:
   var live:int=host.field.people[f.id].layer&Third.CROWD_LAYERS
   host.field.guest_layers(f.id,live if blocked else live|Third.PHOTO_GUESTS)
  elif blocked:mask&=~Third.visitor_layer(j)
 for ally in host.sim.players:
  if ally.index!=seat and crosses(ally.pos,ally.tall-.327*ally.stance,aim,.475):mask&=~(1<<(5+ally.index))
 cam.cull_mask=mask
func repose():
 if expression<0 and not track:return
 var bind=eyes.get_bone_global_rest(head_id).basis.orthonormalized()
 var inverse=bind*eyes.get_bone_global_pose(head_id).basis.orthonormalized().inverse()
 var local=eyes.to_local(cam.global_position)
 var head=eyes.get_bone_global_pose(head_id).origin
 var to=inverse*(local-head).normalized()
 brush.settle(eyes,.0,to,track,expression>=0,true)
 if track:
  inverse=bind*eyes.get_bone_global_pose(head_id).basis.orthonormalized().inverse()
  var reach=inverse*(local-head).normalized()
  var gain=smoothstep(.496,.89,reach.z)
  var target=pupil.fixation(eyes,local)
  for sign0 in [-1.,1.]:
   var i=eyes.find_bone("eye_l" if sign0<0. else "eye_r")
   var to_eye=inverse*(target-eyes.get_bone_global_pose(i).origin).normalized()
   var angles0:=pupil.steer(to_eye,brush.offset,sign0<0.)
   var phi:=angles0.x
   var theta:=angles0.y
   var twist=Basis.from_euler(Vector3(clampf(theta,-.148,.174),clampf(phi,-.325,.325),.0))
   var lock=(bind.inverse()*twist*eyes.get_bone_global_rest(i).basis.orthonormalized()).get_rotation_quaternion()
   eyes.set_bone_pose_rotation(i,eyes.get_bone_pose_rotation(i).slerp(lock,.993*gain))
 eyes.force_update_all_bone_transforms()
 actor.budget.fittings.apply()
 actor.brooch.update()
func update_image():
 if not actor:return
 restore()
 place()
 repose()
 pupil.contour()
 render_target_update_mode=SubViewport.UPDATE_ONCE

