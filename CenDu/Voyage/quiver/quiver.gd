## One case and one instanced rack. The courier owns its pose, ammo and bow.
## All effects are sampled from the same animation clock as the bowstring.
extends Node3D
const Layout=preload("res://quiver/layout.gd")
const Stock=preload("res://quiver/Rack.glb")
const Ramps=preload("res://world/ramp_pose.gd")
const B=preload("res://core/book.gd")
const CAPACITY=24
const ROOT=Vector3(.055,1.103,-.254)
const LEAN=Vector3(.357,.051,.0)
const ROLL_ROOT=Vector3(.1244,1.1202,-.1652)
const ROLL_LEAN=Vector3(.4189,.0765,.2381)
const FALL_ROOT=Vector3(.1024,1.1048,-.2338)
const FALL_LEAN=Vector3(.4183,.1665,.0712)
const HIT_ROOT=Vector3(.0017,1.1139,-.2789)
const HIT_LEAN=Vector3(.2665,-.0331,.1583)
const CLEAR=Vector3(.106,1.1,-.267)
const TURN=Vector3(.433,.067,.0)
# Each station gives two radii and its height. The rim, crest and the
# feather band have a wider profile than the shaft or the leather shank.
const SHELL=[Vector3(.052,.0,.041),Vector3(.056,.09,.045),Vector3(.06,.17,.048),
 Vector3(.065,.267,.06),Vector3(.068,.399,.054),Vector3(.074,.53,.056)]
const ENDS=[Vector3(.072,.632,.055),Vector3(.08,.739,.061),Vector3(.079,.865,.055)]

static var _parts:Dictionary={}
var _mount:Transform3D
var _socket:int
var _level:=-1
var _active:Dictionary={}
var body:=MeshInstance3D.new()
var rack:=MultiMeshInstance3D.new()
var slots:=MultiMesh.new()
var carried:=0
var reserved:=false
var contact:=.0
var _last:=Transform3D.IDENTITY
var _previous_tick:=-1.
var _session:=-1
var _owner:=0
var _place:=Vector3.ZERO

static func _prepare():
 if not _parts.is_empty():return
 var source:Node3D=Stock.instantiate()
 var compat:=RenderingServer.get_current_rendering_method()=="gl_compatibility"
 var finish:StandardMaterial3D
 for ob:MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
  if not finish:
   finish=ob.mesh.surface_get_material(0).duplicate()
   finish.vertex_color_use_as_albedo=true
   finish.cull_mode=BaseMaterial3D.CULL_DISABLED
   finish.metallic=.744
   finish.normal_scale=.51
   finish.metallic_specular=.356
  var a:Array=ob.mesh.surface_get_arrays(0)
  if compat:
   var colors:PackedColorArray=a[Mesh.ARRAY_COLOR]
   for i in colors.size():colors[i]=colors[i].linear_to_srgb()
   a[Mesh.ARRAY_COLOR]=colors
  var piece:=ArrayMesh.new()
  piece.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
  piece.surface_set_material(0,finish)
  piece.resource_name=String(ob.name)
  _parts[String(ob.name)]=piece
 source.free()

func setup(sk:Skeleton3D,layer:int):
 name="White Feather"
 visible=false
 _socket=sk.find_bone("scabbard")
 _mount=sk.get_bone_global_rest(_socket).affine_inverse()
 body.name="Case"
 rack.name="Inventory"
 for child:GeometryInstance3D in [body,rack]:
  add_child(child)
  child.layers=layer
  child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 slots.transform_format=MultiMesh.TRANSFORM_3D
 slots.instance_count=CAPACITY
 slots.visible_instance_count=0
 rack.visible=false
 slots.custom_aabb=AABB(Vector3(-.103,.3,-.092),Vector3(.206,.663,.184))
 for i in CAPACITY:slots.set_instance_transform(i,Layout.FIT[i])
 rack.multimesh=slots

func detail(level:int):
 if not visible or _level==level:return
 _prepare()
 _level=level
 var name_end:="_low" if level>=2 else ""
 body.mesh=_parts["Case"+name_end]
 slots.mesh=_parts["Shaft"+name_end]

func _clear():
 for i in _active:slots.set_instance_transform(i,Layout.FIT[i])
 _active.clear()

func _arrow(i:int,lift:float,sway:float):
 if i<0:return
 var t:Transform3D=Layout.FIT[i]
 t.origin+=t.basis.y*lift
 t.basis=Basis(Vector3.BACK,sway)*t.basis
 slots.set_instance_transform(i,t)
 _active[i]=t

# The headless renderer does not preserve MultiMesh readback. Exporters
# read these same live nock matrices without any GPU synchronisation.
func placement(i:int)->Transform3D:
 return _active.get(i,Layout.FIT[i])

func _count(clip:String,t:float,num:int,fired:bool):
 if not _active.is_empty():_clear()
 # As the top nock leaves the rack, the hand prop takes over. At the
 # projectile's launch the game has already removed the real arrow.
 reserved=num>0 and (clip=="Bow_Aim" or (clip=="Bow_Draw" and t>5.) or (clip=="Bow_Loose" and not fired))
 var n:=maxi(0,mini(CAPACITY,num)-int(reserved))
 if carried!=n:
  carried=n
  slots.visible_instance_count=carried
  rack.visible=carried>0
 if n==0:return
 if clip=="Bow_Draw" and t<12.5:
  var w:=smoothstep(.52,5.23,t)
  if t<=5.:
   _arrow(n-1,.073*w,-.0038*w)
  var j:=n-1-int(not reserved)
  var flutter:=sin(1.089*(t-1.7))*smoothstep(1.7,4.3,t)*(1.-smoothstep(4.3,12.45,t))
  _arrow(j,.0014*flutter,.00353*flutter)
  _arrow(j-1,.0011*flutter,-.00281*flutter)
 elif clip=="Bow_Loose" and t>2. and t<8.:
  var settle:=sin(1.871*(t-2.))*smoothstep(2.,2.6,t)*(1.-smoothstep(2.6,8.,t))
  _arrow(n-1,.0018*settle,.0037*settle)
  _arrow(n-2,.0013*settle,-.0032*settle)

func _flex(o:Vector3,d:Vector3,w:float,width:=1.,thickness:=1.)->Transform3D:
 if w<=.00001:return Layout.MOUNT
 var lean:=LEAN.lerp(d,w)
 var up:=Vector3(lean.x,sqrt(1.-lean.x*lean.x-lean.y*lean.y),lean.y)
 var side:=up.cross(Vector3.BACK).normalized().rotated(up,lean.z)
 var fwd:=side.cross(up)
 return Transform3D(Basis(side*lerpf(1.,width,w),up,fwd*lerpf(1.,thickness,w)),ROOT.lerp(o,w))

func _carry(clip:String,t:float)->Transform3D:
 match clip:
  "Hit_Heavy":
   return _flex(HIT_ROOT,HIT_LEAN,smoothstep(1.,6.,t)*(1.-smoothstep(11.1,17.,t)))
  "Airborne":
   return _flex(Vector3(.0697,1.101,-.2717),Vector3(.3665,.0031,-.0354),smoothstep(2.,6.,t)*(1.-smoothstep(8.1,12.,t)))
  "Cast_Wind":
   return _flex(CLEAR,TURN,smoothstep(1.,5.,t)*(1.-smoothstep(12.,17.,t)))
  "Repelled":
   return _flex(CLEAR,TURN,.4*smoothstep(.0,3.,t)*(1.-smoothstep(5.,10.,t)))
  "Roll":
   return _flex(ROLL_ROOT,ROLL_LEAN,smoothstep(5.,10.25,t)*(1.-smoothstep(11.6,16.,t)))
  "Fall","Death","Rise":
   # The padded back and soft, oval sleeve compress against the ground.
   # Both arrows and case keep the full distance between mouth and foot.
   var f:=t*33./46. if clip=="Death" else t
   if clip!="Rise" and f<12.:
    return _flex(CLEAR,TURN,smoothstep(.1,3.65,f)*(1.-smoothstep(8.,12.,f)))
   var w:=1.-smoothstep(1.45,6.,t) if clip=="Rise" else smoothstep(12.,20.5,f)
   var back:=(1.-smoothstep(2.12,3.92,t))*smoothstep(.18,1.61,t) if clip=="Rise" else smoothstep(16.,19.,f)*(1.-smoothstep(20.,22.,f))
   var o:=FALL_ROOT+Vector3(-.014,.017,-.001)*back
   var d:=FALL_LEAN+Vector3(-.012,-.023,.0)*back
   if clip!="Rise":o.z+=.009*smoothstep(20.,22.3,f)*(1.-smoothstep(23.,25.5,f))
   return _flex(o,d,w,.94,.64)
 return Layout.MOUNT

# Support at the heel and the mouth is kept separate. At a ramp seam one
# end can be on a landing and the other on a different plane entirely.
func _support(t:Transform3D,pose:Ramps,axis:Vector3,flat:float)->Vector2:
 var need:=Vector2(-INF,-INF)
 var x:=t.basis.x
 var z:=t.basis.z
 var low:=x.y
 var deep:=z.y
 var ramp:=not pose.slab.is_empty() and pose.active
 if ramp:
  low-=axis.dot(x)*pose.slope
  deep-=axis.dot(z)*pose.slope
 for i in SHELL.size()+(ENDS.size() if carried>0 else 0):
  var sec:Vector3=SHELL[i] if i<SHELL.size() else ENDS[i-SHELL.size()]
  var v:=t.origin+t.basis.y*sec.y
  var radius:=sqrt((sec.x*x.y)**2+(sec.z*z.y)**2)
  var h:=flat
  if ramp:
   var u:=pose.along+v.dot(axis)
   h=pose.base+pose._deck(u)
   if u>-.105 and u<pose.slab.length+.105:
    var tilt:=sqrt((sec.x*low)**2+(sec.z*deep)**2)
    radius=maxf(tilt,radius) if u<.102 or u>pose.slab.length-.102 else tilt
  var depth:=h-v.y+radius+.0036
  if i<4:need.x=maxf(need.x,depth)
  else:need.y=maxf(need.y,depth)
 return need

# Travel and cant profiles of the two padded straps. Each pair is a
# displacement in the rest torso frame and a change of long-axis tangent
# plus twist. They never rotate the root, shoulder, eye or grip bones.
const ROLL_BACK=[Vector3(.0162,.0242,.0245),Vector3(.0009,.0098,.0105)]
const ROLL_IN=[Vector3(-.0198,-.0273,-.0105),Vector3(.1798,.1624,.0016)]
const ROLL_OUT=[Vector3(-.0049,.0436,-.0093),Vector3(.1391,.1912,-.0425)]
const HEEL=[Vector3(.0307,.0374,.07),Vector3(.031,-.1391,-.0097)]
const LANDING=[Vector3(.0059,.0129,-.0121),Vector3(.0833,.0304,.0558)]
const AHEAD=[Vector3(.0102,.0422,-.0354),Vector3(-.0056,.1057,-.2132)]
const SIDE_IN=[Vector3(.0712,.1035,.0151),Vector3(-.2812,.0446,-.3738)]
const SIDE_OUT=[Vector3(.0182,.0567,-.0149),Vector3(-.1563,.0792,-.114)]

func _articulate(c,anchor:Transform3D,mount:Transform3D,need:Vector2,axis:Vector3,deck:Ramps)->Transform3D:
 var load:=maxf(need.x,need.y)-.004
 var front:=smoothstep(-.014,.014,need.y-need.x)
 var up:=mount.basis.y.normalized()
 var side:=up.cross(Vector3.BACK).normalized()
 var turn:=side.signed_angle_to(mount.basis.x.normalized(),up)
 var origin:=mount.origin
 var lean:=Vector3(up.x,up.z,turn)
 var width:=mount.basis.x.length()
 var depth:=mount.basis.z.length()
 var advance:=Vector3.ZERO
 var swing:=Vector3.ZERO
 if c.shot=="Roll":
  var split:=smoothstep(9.84,10.93,c.tick)
  var heel:=(1.-front)*minf(1.17,load/.027)
  var tip_a:=front*(1.-split)*minf(1.32,load/.18)
  var tip_b:=front*split*minf(1.21,load/.16)
  advance=ROLL_BACK[0]*heel+ROLL_IN[0]*tip_a+ROLL_OUT[0]*tip_b
  swing=ROLL_BACK[1]*heel+ROLL_IN[1]*tip_a+ROLL_OUT[1]*tip_b
  advance-=side*.002*heel
  width*=1.-.069*heel
  depth*=1.-.141*heel
 else:
  var point:=anchor*(mount.origin+up*.791)
  var u:=deck.along+axis.dot(point)
  var slide:=smoothstep(-.09,.09,u)*(1.-smoothstep(deck.slab.length-.09,deck.slab.length+.09,u))
  var slope:=(Vector3.UP-axis*deck.slope*slide).dot(anchor.basis.x)
  var facing:=smoothstep(-.072,.081,-slope)
  var crosswise:=smoothstep(.088,.227,-slope)
  var rise:=smoothstep(-.63,.632,axis.x)
  var heel:=(1.-front)*minf(1.27,load/.049)
  var flat:=front*(1.-facing)*(1.-crosswise)*minf(1.17,load/.03)
  var fore:=front*facing*(1.-crosswise)*minf(1.17,load/.036)
  var inside:=front*crosswise*rise*minf(1.07,(load+.001)/.064)
  var outside:=front*crosswise*(1.-rise)*minf(1.07,(load+.001)/.067)
  advance=HEEL[0]*heel+LANDING[0]*flat+AHEAD[0]*fore+SIDE_IN[0]*inside+SIDE_OUT[0]*outside
  swing=HEEL[1]*heel+LANDING[1]*flat+AHEAD[1]*fore+SIDE_IN[1]*inside+SIDE_OUT[1]*outside
  # A cross-slope can press the upper sleeve directly against a landing.
  var squeeze:=minf(1.,inside+outside)
  advance-=side*.0035*inside
  width*=1.-.151*squeeze
  depth*=1.-.178*squeeze
 return _flex(origin+advance,lean+swing,1.,width,depth)

# A landing can catch a nock before the shoulder meets the ground.
# Each buckle describes a short arc between a loaded heel and a lifted
# throat. Compression acts across the bundle, leaving its long axis fixed.
func _seat(u:float)->Transform3D:
 var bend:=4.*u*(1.-u)
 var origin:=Vector3(.2413,1.1642,-.179).lerp(Vector3(.2231,1.3048,-.2221),u)+Vector3(-.005,.014,-.006)*bend
 var lean:=Vector3(-.0375,.0906,-.0498).lerp(Vector3(.0051,.3653,-.1234),u)+Vector3(-.004,-.004,.06)*bend
 return _flex(origin,lean,1.,lerpf(.7194,.6532,u)-.004*bend,lerpf(.4095,.4102,u)-.004*bend)

func _overlap(c,anchor:Transform3D,deck:Ramps,axis:Vector3,regular:Transform3D)->Transform3D:
 if c.shot=="Roll":return regular
 var src:float=c.tick*33./46. if c.shot=="Death" else c.tick
 var fold:=smoothstep(10.6,17.55,src)
 var descend:=1.-smoothstep(17.14,20.,src)
 if c.shot=="Rise":
  fold=1.-smoothstep(.85,6.68,src)
  descend=.0
  if not c.brace.is_empty():
   var elapsed:float=1.-pow(1.-c.p.ratio(),deck.release_power(c.p.rise_entry))
   fold=lerpf(smoothstep(10.6,17.55,c.p.rise_entry*30.),fold,elapsed)
   descend=(1.-elapsed)*(1.-smoothstep(17.14,20.,c.p.rise_entry*30.))
 fold*=smoothstep(-1.251,-.817,deck.along)*(1.-smoothstep(.817,1.251,deck.along-deck.slab.length))
 if fold<.00001:return regular
 # Balance the foot and the feather band. Each may lie on a different
 # landing, independently of the surface sampled by the pelvis.
 var a:=_support(anchor*_seat(.0),deck,axis,.0)
 var b:=_support(anchor*_seat(1.),deck,axis,.0)
 var pressure:=a.y-a.x
 var ratio:=clampf(pressure/maxf(.069,pressure+b.x-b.y),.0,1.)
 # The fall can turn the nocks onto the rising face in under two
 # frames. Take up the slack while the chest is still descending.
 if descend>.00001:
  var rising:=smoothstep(.06,.32,-axis.x*axis.z)
  var edge:=1.-smoothstep(.56,1.08,absf(deck.along))
  ratio=maxf(ratio,.81*rising*edge*descend)
 var target:=_seat(ratio)
 if fold>=.99999:return target
 var mixed:=regular.interpolate_with(target,fold)
 mixed.origin.z-=.022*fold*(1.-fold)*4.
 return mixed

# Limit the unloading rate of the leather keepers when the actor rebounds.
# Keep only one sample, scoped to this traveller and this movement. Never
# reuse the last slope after a restart, weapon change or backwards seek.
func _unload(c,anchor:Transform3D,target:Transform3D,deck:Ramps,axis:Vector3)->Transform3D:
 var owner:int=c.p.get_instance_id()
 var step:float=c.tick-_previous_tick
 var current:=target
 if _session==c.shot_serial and _owner==owner and step>=0. and step<2.2 and c.p.pos.distance_squared_to(_place)<.32:
  if step==.0 and c.p.pos==_place:return _last
  var distance:=target.origin.distance_to(_last.origin)
  var delta:Quaternion=target.basis.orthonormalized().get_rotation_quaternion()
  var turn:=delta.angle_to(_last.basis.orthonormalized().get_rotation_quaternion())
  var ratio:=maxf(distance/.079,turn/.209) if c.shot=="Roll" else maxf(distance/.045,turn/.162)
  if ratio>maxf(step,.0005):
   current=_last.interpolate_with(target,step/ratio)
   var load:=_support(anchor*current,deck,axis,c.footing.heel_plane)
   var high:=maxf(load.x,load.y)
   if step>0. and high>.012:current=current.interpolate_with(target,clampf(1.-.012/high,.0,1.))
 _last=current
 _previous_tick=c.tick
 _session=c.shot_serial
 _owner=owner
 _place=c.p.pos
 return current

func advance(c):
 if c.p.weapon!="bow":
  if visible:
   hide()
   _session=-1
   _clear()
   carried=0
   reserved=false
   slots.visible_instance_count=0
   rack.visible=false
   contact=.0
  return
 if not visible:show()
 detail(c.budget.current)
 _count(c.shot,c.tick,c.p.count("arrow"),c.p.connected)
 var origin:Transform3D=global_transform.affine_inverse()*c.skeleton.global_transform
 var anchor:Transform3D=origin*c.skeleton.get_bone_global_pose(_socket)*_mount
 var mount:=_carry(c.shot,c.tick)
 if c.shot=="Rise" and not c.brace.is_empty():
  var power:float=c.footing.ramp.release_power(c.p.rise_entry) if c.footing.active else 2.627
  var w:float=1.-pow(1.-c.p.ratio(),power)
  mount=_carry("Fall",c.p.rise_entry*30.).interpolate_with(mount,w)
 var t:=anchor*mount
 contact=.0
 if c.shot in ["Roll","Fall","Death","Rise"]:
  var ramp:Ramps=c.footing.ramp
  var axis:=Vector3.ZERO
  if ramp.active and not ramp.slab.is_empty():axis=global_basis.transposed()*B.v3(ramp.slab.axis)
  var need:=_support(t,ramp,axis,c.footing.heel_plane)
  if ramp.active and not ramp.slab.is_empty():
   if maxf(need.x,need.y)>.004:mount=_articulate(c,anchor,mount,need,axis,ramp)
   mount=_overlap(c,anchor,ramp,axis,mount)
   t=anchor*_unload(c,anchor,mount,ramp,axis)
   need=_support(t,ramp,axis,c.footing.heel_plane)
  else:_session=-1
  contact=maxf(.0,maxf(need.x,need.y))
  t.origin.y+=contact
 else:_session=-1
 body.transform=t
 rack.transform=t

