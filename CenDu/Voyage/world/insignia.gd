## The chased feathers are finer than a millimetre on the bronze breast clasp.
## Author the relief once at full scale and bind it to spine_03 like the enamel disc.
extends MeshInstance3D
const A=preload("res://world/brush.gd")
const C=Vector3(.162,1.49,.186)
static var piece:ArrayMesh
static var coat:StandardMaterial3D
var offset:Transform3D
var joint:int
var host_rig:Skeleton3D
static func point(x:float,y:float,z:float)->Vector3:
 var u:=Vector3(.806,-.008,-.598).normalized()
 var v:=Vector3(-.13,1.,-.185).normalized()
 var normal:=u.cross(v).normalized()
 v=normal.cross(u).normalized()
 return C+u*(x*.026334)+v*(y*.026334)+normal*(.006+z*.026334)
static func fan(b:A.Batch,shape:Array,middle:Vector3,edge:float):
 var center=point(middle.x,middle.y,middle.z)
 var n=(point(.0,.0,1.)-point(.0,.0,.0)).normalized()
 for i in shape.size():
  var q=shape[i]
  var t=shape[(i+1)%shape.size()]
  var u=point(q.x,q.y,edge)
  var v=point(t.x,t.y,edge)
  var c=Color("ffdb8a") if i%2 else Color("e8a544")
  var offset=(v-u).cross(center-u).normalized()
  if n.dot(offset)<0.:offset=-offset
  b.face(u,v,center,c,offset,null,Color("fff3cc"))
  b.prism(u,v,.00046,.00046,Color("e4b966"),5,false)
static func craft():
 if piece:return
 var b=A.Batch.new()
 for side in [-1.,1.]:
  for j in 3:
   var x:float=1.067-.142*j
   var y:float=.616-.302*j
   fan(b,[Vector2(side*.072,.068-j*.242),Vector2(side*x,y),Vector2(side*(x-.193),y-.297),Vector2(side*.131,-.193-.237*j)],Vector3(side*(.418-.044*j),.056-.24*j,.185),.073)
 for s in [-1.,1.]:
  fan(b,[Vector2(-.092,.206*s),Vector2(.0,.944*s),Vector2(.092,.206*s),Vector2(.0,.131*s)],Vector3(0.,.371*s,.174),.086)
 for i in 20:
  var theta=i*TAU/20.
  var after=(i+1)*TAU/20.
  var p=point(.174*cos(theta),.054+.268*sin(theta),.227)
  var q=point(.174*cos(after),.054+.268*sin(after),.227)
  b.prism(p,q,.00083,.00083,Color("ffe2a1"),5,false)
  var old=point(1.239*cos(theta),1.239*sin(theta),.05)
  var next=point(1.239*cos(after),1.239*sin(after),.05)
  b.prism(old,next,.00052,.00052,Color("dda14b"),5,false)
 piece=b.form()
 coat=StandardMaterial3D.new()
 coat.vertex_color_use_as_albedo=true
 coat.metallic=.391
 coat.roughness=.314
 coat.metallic_specular=.48
 coat.emission_enabled=true
 coat.emission=Color("4b3012")
 coat.emission_energy_multiplier=.358
 coat.cull_mode=BaseMaterial3D.CULL_DISABLED
func setup(rig:Skeleton3D):
 host_rig=rig
 joint=rig.find_bone("spine_03")
 offset=rig.get_bone_global_rest(joint).affine_inverse()
 craft()
 mesh=piece
 material_override=coat
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func update():
 global_transform=host_rig.global_transform*host_rig.get_bone_global_pose(joint)*offset

