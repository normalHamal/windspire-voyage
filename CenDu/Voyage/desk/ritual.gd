## The animation uses one physical camera, a single stamp and the same sheet
## from opening to final print. Endpoints are derived from the models' anchors.
extends SubViewport
const Bench=preload("res://desk/table.gd")
const Box=preload("res://sealcase/case.gd")
const Marks=preload("res://signets/seals.gd")
const Story=preload("res://core/chronicle.gd")
const Sheets=preload("res://desk/stationery.gd")
const CARRY:=Vector3(-.018,.148,.098)
const TOP:=Vector3.UP*.071
const FIRST:=1.67
const RISE:=1.118
const PRESS:=2.42
const FINISH:=3.902
var lens:=Camera3D.new()
var iris:=ShaderMaterial.new()
var filter:=MeshInstance3D.new()
var high:=true
var bench:=Bench.new()
var paper:=Sheets.new()
var chest:=Box.new()
var entries:={}
var pads:={}
var eye:Array
var here:Array
var index:=-1
var last_ink:={}
var last_pos:=Vector3.ZERO
var last_gesture:=Quaternion.IDENTITY
var destination:=Vector3.ZERO
var pad:=Vector3.ZERO
var spin:=.0
var tilt:=.0
var zoom:=.0
var flip:=.0
var turn:=.0
var pressing:=false
var home_y:=-.021
var live:=false
func build(progress:Dictionary,choice:int,resolution:Vector2i,quality:int):
 size=resolution
 own_world_3d=true
 gui_disable_input=true
 render_target_update_mode=UPDATE_DISABLED
 msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][quality]
 positional_shadow_atlas_size=1024
 add_child(paper)
 paper.setup()
 add_child(bench)
 bench.lay(paper)
 bench.add_child(chest)
 chest.position=Bench.BOX
 chest.rotation.y=home_y
 chest.setup()
 for j in Story.ORDER.size():
  var slug:String=Story.ORDER[j]
  if not progress.has(slug):continue
  var anchor:=chest.slot(j)
  var asset:Node3D=Marks.create(slug)
  anchor.add_child(asset)
  entries[j]=asset
  pads[j]=anchor
  last_ink[j]=.0
 assert(entries.size()>0)
 var dye:=Box.ink()
 bench.add_child(dye)
 dye.position=Bench.POT
 var cover:=Box.cap()
 bench.add_child(cover)
 cover.position=Bench.COVER
 cover.rotation.y=.341
 add_child(lens)
 lens.near=.0035
 lens.far=3.42
 lens.current=true
 high=quality>0
 if high:
  var plane:=QuadMesh.new()
  plane.size=Vector2(2.,2.)
  filter.mesh=plane
  filter.position.z=-.231
  filter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  filter.extra_cull_margin=2.
  iris.shader=preload("res://photo/diaphragm.gdshader")
  iris.render_priority=-121
  filter.material_override=iris
  lens.add_child(filter)
 else:filter.free()
 pad=dye.to_global(Box.dip())
 destination=bench.spot.to_global(Sheets.contact())
 live=true
 choose(choice if entries.has(choice) else int(entries.keys()[0]))
 open(.0)

func update_image():
 if live:render_target_update_mode=UPDATE_ONCE
func choose(code:int):
 if not entries.has(code):return
 if index>=0:seat()
 index=code
 paper.prepare(index,Marks.print_texture(Story.ORDER[index]))
 turn=.0
 spin=.0
 tilt=.0
 zoom=.0
 flip=.0
 pressing=false
 update_image()
func home()->Vector3:
 return chest.to_global(Box.seat(index))
func seat():
 if index<0:return
 var mount:Node3D=pads[index]
 mount.transform=Transform3D(Basis.IDENTITY,Box.seat(index))
 bench.drop_shadow(home())
func place(pos:Vector3,rot:Quaternion):
 var node:Node3D=pads[index]
 node.global_transform=Transform3D(Basis(rot.normalized()),pos)
 bench.drop_shadow(pos)
func pigment(v:float):
 if absf(float(last_ink[index])-v)<.0001:return
 last_ink[index]=v
 Marks.inked(entries[index],v)
func house()->Quaternion:
 return chest.global_basis.get_rotation_quaternion()
func fold()->Quaternion:
 return bench.spot.global_basis.get_rotation_quaternion()
func blend(origin:Array,to:Array,x:float)->Array:
 var t:=clampf(x,.0,1.)
 return [origin[0].lerp(to[0],t),origin[1].lerp(to[1],t),lerpf(origin[2],to[2],t),origin[3].lerp(to[3],t).normalized()]
func frame(optics:Array):
 eye=optics
 lens.position=eye[0]
 lens.look_at(eye[1],eye[3])
 lens.fov=eye[2]
 if high:
  var m:=lens.position.distance_to(eye[1])
  filter.visible=m<.389
  var tightness:=1.-smoothstep(.141,.315,m)
  iris.set_shader_parameter("distance_m",m)
  iris.set_shader_parameter("sharp",lerpf(.071,.021,tightness))
  iris.set_shader_parameter("depth_rolloff",.088)
  iris.set_shader_parameter("far_exposure",lerpf(.89,.45,tightness))
  iris.set_shader_parameter("radius",lerpf(.006,.028,tightness))
 update_image()
func wide()->Array:
 return [Vector3(-.044,.463,.332),Vector3(-.011,.067,-.043),39.9,Vector3.UP]
func detail()->Array:
 var shift:=Vector3(.0158,-.0031,.0)
 var aim:=CARRY+shift
 return [aim+Vector3(-.011,.044,.122)*(1.-zoom*.237),aim,35.9,Vector3.UP]
func bowl()->Array:
 return [pad+Vector3(.019,.104,.109),pad+Vector3(.014,.001,.0),34.6,Vector3.UP]
func press_cam()->Array:
 return [destination+Vector3(.018,.127,.106),destination+Vector3(.008,-.008,.0),34.,Vector3.UP]
func letter()->Array:
 var spot:=bench.spot
 var centre:=spot.position+spot.basis*Vector3(.002,.0,.0)
 return [centre+Vector3.UP*.332,centre,41.65,spot.basis*Vector3.FORWARD]
func open(t:float):
 var start=[Vector3(-.117,.286,.275),Bench.BOX+Vector3(.021,.056,.0),36.7,Vector3.UP]
 chest.pose(smoothstep(.026,1.453,t))
 frame(blend(start,wide(),smoothstep(.118,1.61,t)))
func observe()->Quaternion:
 # X points left on the negative-Y face and the top edge still points to -Z.
 # The plate appears reversed before printing. Never mirror the paper texture.
 var upright:Quaternion=Quaternion.from_euler(Vector3(tilt,spin,.0))
 var underside:Quaternion=(lens.global_basis*Basis(Vector3.LEFT,Vector3.FORWARD,Vector3.DOWN)).get_rotation_quaternion()
 return upright.slerp(underside,flip)
func study():
 frame(detail())
 place(CARRY,observe())
func carry(t:float):
 var h:=home()
 var ctr:=h.lerp(CARRY,smoothstep(.24,RISE,t))
 var y:=lerpf(h.y,CARRY.y+.012,smoothstep(.0,.683,t))-.012*smoothstep(.718,RISE,t)
 var root:=house()
 frame(blend(wide(),detail(),smoothstep(.134,RISE,t)))
 place(Vector3(ctr.x,y,ctr.z),root.slerp(observe(),smoothstep(.463,RISE,t)))
func start_motion():
 var obj:Node3D=pads[index]
 here=eye
 last_pos=obj.global_position
 last_gesture=obj.global_basis.get_rotation_quaternion()
func put(t:float):
 if last_pos.distance_to(home())<.015:
  seat()
  frame(blend(here,wide(),smoothstep(.0,RISE,t)))
  return
 var v:=smoothstep(.0,.742,t)
 var h:=home()
 var ctr:=last_pos.lerp(h,v)
 ctr.y=lerpf(lerpf(last_pos.y,.138,smoothstep(.0,.45,t)),h.y,smoothstep(.691,RISE,t))
 place(ctr,last_gesture.slerp(house(),v))
 frame(blend(here,wide(),smoothstep(.0,RISE,t)))
 if t>=RISE:seat()
func seal(t:float):
 var base:=fold()
 var point:=last_pos
 var pose:=base
 var shot:=blend(here,bowl(),smoothstep(.012,.931,t))
 if t<1.2:
  point=last_pos.lerp(pad+TOP,smoothstep(.0,.698,t))
  point.y=lerpf(point.y,pad.y,smoothstep(.669,.966,t))
  pose=last_gesture.slerp(base,smoothstep(.0,.671,t))
  if t>.962:pigment(lerpf(float(last_ink[index]),1.,smoothstep(.962,1.082,t)))
 else:
  pigment(1. if t<2.57 else .452)
  point=pad.lerp(destination,smoothstep(1.441,2.204,t))
  point.y=lerpf(lerpf(pad.y,.118,smoothstep(1.207,1.645,t)),destination.y,smoothstep(2.035,PRESS,t))
  shot=blend(bowl(),press_cam(),smoothstep(1.319,2.196,t))
 if t>=PRESS and not pressing:
  paper.impression(true)
  pressing=true
 if t>2.646:
  var rise:=smoothstep(2.646,3.014,t)
  var away:=smoothstep(2.847,3.737,t)
  point=destination.lerp(home(),away)
  point.y=lerpf(lerpf(destination.y,.1276,rise),home().y,smoothstep(3.693,FINISH,t))
  pose=base.slerp(house(),away)
  var end:=[destination+Vector3(.0,.164,.061),destination+Vector3(.0,-.026,.0),31.,Vector3.UP]
  shot=blend(press_cam(),end,smoothstep(2.681,3.206,t))
  shot=blend(shot,letter(),smoothstep(3.116,FINISH,t))
 frame(shot)
 place(point,pose)
 if t>=FINISH:seat()
func slot_at(i:int)->Vector2:
 return lens.unproject_position(chest.to_global(Box.seat(i)+Vector3.UP*.013))/Vector2(size)*Vector2(1600.,900.)
func finish():
 if not live:return
 live=false
 render_target_update_mode=UPDATE_DISABLED
 bench.release()
 paper.close()
 entries.clear()
 pads.clear()

