## Six cuts on one side of the table. The lifted seal crosses the middle
## of the frame just before we see the courier's eyes in close-up.
extends RefCounted
const MARKS=[
 [.0,"入堂"],[44./30.,"奉印"],[125./30.,"辨纹"],
 [181./30.,"抬眼"],[245./30.,"答礼"],[285./30.,"辞别"]]
const LENGTH:=11.
var drift:=Vector2.ZERO
var zoom:=.0
var shot:=0
var scene
var pos:=Vector3.ZERO
var aim:=Vector3.ZERO
var focal:=Vector3.ZERO
var angle:=30.
var lens_radius:=.011
var focal_span:=.08
var height:=.3
var shade:=.7
func _init(v):
 scene=v
func segment(s:float)->int:
 for index in range(MARKS.size()-1,-1,-1):
  if s>=float(MARKS[index][0])-.0000001:return index
 return 0
func move(s:float):
 shot=segment(s)
 scene.position_at(s)
 frame(s)
func frame(s:float):
 var l:float=MARKS[shot][0]
 var r:float=MARKS[shot+1][0] if shot+1<MARKS.size() else LENGTH
 var phase:=clampf((s-l)/(r-l),.0,1.)
 var u:=lerpf(phase,smoothstep(.0,1.,phase),.472)
 var bearer:Vector3=scene.courier.eye()
 var giver:Vector3=scene.resident.eye()
 var gem:Vector3=scene.seal.position
 match shot:
  0:
   pos=Vector3(2.385,1.667,.292).lerp(Vector3(2.166,1.596,.17),u)
   aim=Vector3(.0,1.414,.018)+Vector3.UP*((giver.y+bearer.y-3.4)*.134)
   focal=aim
   angle=29.72
   lens_radius=.0081
   focal_span=.374
   height=.62
   shade=.779
  1:
   pos=Vector3(.267,1.349,-.108).lerp(Vector3(.221,1.281,.064),u)
   aim=Vector3(-.083,1.179,.0).lerp(gem,.894)
   focal=gem
   angle=28.3-u*2.58
   lens_radius=.0192
   focal_span=.0421
   height=.166
   shade=.57
  2:
   pos=Vector3(.887,1.54,.269).lerp(Vector3(.589,1.575,.193),u)
   aim=bearer.lerp(gem,lerpf(.531,.408,u))+Vector3(.0,-.037,.0)
   focal=gem.lerp(bearer,smoothstep(4.74,5.36,s))
   angle=lerpf(34.7,29.75,u)
   lens_radius=.0165
   focal_span=.079
   height=.478
   shade=.571
  3:
   pos=Vector3(.259,1.631,.092).lerp(Vector3(.145,1.674,.107),u)
   aim=Vector3(-.004,1.66,-.459).lerp(bearer,.768)+Vector3(-.027,-.016,.0)
   focal=bearer
   angle=lerpf(25.2,22.6,u)
   lens_radius=.024
   focal_span=.041
   height=.137
   shade=.614
  4:
   pos=Vector3(.352,1.713,-.316).lerp(Vector3(.408,1.669,-.242),u)
   aim=giver+Vector3(.0,-.048,-.024)
   focal=giver
   angle=32.74
   lens_radius=.0178
   focal_span=.096
   height=.213
   shade=.613
  5:
   pos=Vector3(1.896,1.478,-.253).lerp(Vector3(2.213,1.535,-.306),u)
   aim=Vector3(.0,1.444,.0)
   focal=bearer.lerp(giver,.467)
   angle=30.85
   lens_radius=.0086
   focal_span=.38
   height=.7
   shade=.789
 if not drift.is_zero_approx():
  var orbit:Vector3=pos-aim
  orbit=orbit.rotated(Vector3.UP,drift.x*1.8)
  orbit=orbit.rotated(Vector3.UP.cross(orbit).normalized(),-drift.y*1.36)
  pos=aim+orbit
  pos.y=maxf(1.135,pos.y)
  if shot==1:pos.x=maxf(.055,pos.x)
 var lens:Camera3D=scene.lens
 lens.position=pos
 lens.look_at(aim)
 lens.fov=clampf(angle*exp(-zoom),6.,46.)
 if is_instance_valid(scene.filter):
  var d:float=(focal-pos).dot((aim-pos).normalized())
  scene.filter.visible=scene.high and scene.defocus
  var iris:ShaderMaterial=scene.iris
  iris.set_shader_parameter("distance_m",d)
  iris.set_shader_parameter("sharp",focal_span)
  iris.set_shader_parameter("depth_rolloff",height)
  iris.set_shader_parameter("radius",lens_radius)
  iris.set_shader_parameter("far_exposure",shade)
