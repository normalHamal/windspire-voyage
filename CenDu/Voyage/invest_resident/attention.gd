## Eye focus in the award ceremony. The listener is a physical target, distinct
## from the camera. Each iris converges from its own measured centre and axis.
extends "res://eyeline/eyeline.gd"

var actual:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var centres:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var error:=Vector2.ZERO
var closed:=.0
var focus_at:=Vector3.ZERO

func hinge()->Transform3D:
 return rig.get_bone_global_pose(ids[0])*head.affine_inverse()

func eye_midpoint()->Vector3:
 return hinge()*((bind[1].origin+bind[2].origin)*.5)

func focus(target:Vector3,blink:float,tension:float,aperture:float):
 if not installed:return
 var skull:=hinge()
 var sight:=skull.affine_inverse()*target
 var close:=smoothstep(.218,.983,blink)
 var lid:=Vector4.ZERO
 focus_at=target
 closed=blink
 for i in 2:
  var side:=1. if i==0 else -1.
  var h:=1+i
  var top:=3+i
  var bottom:=5+i
  var start:=bind[h].origin
  var fix:Vector2=chart[i+1]
  var optical:=Basis.from_euler(Vector3(fix.y,fix.x,0.)).z
  var yaw:=.0
  var pitch:=.0
  var retreat:=.0
  var v:=Vector3.BACK
  for step in 2:
   v=(sight-start+Vector3.BACK*retreat).normalized()
   pitch=clampf(-asin(clampf(v.y,-1.,1.))-fix.y,-.181,.222)
   yaw=clampf(atan2(v.x,v.z)-fix.x,-.369,.369)
   retreat=(clearance(pitch,yaw,side,close)+seal[8]*close)*.001
  var globe:=Basis.from_euler(Vector3(pitch,yaw,.0))
  var follow:=pitch*(1.-blink)
  var lift:float=.383*blink+seal[0]*close+.38*follow+.014*tension*(1.-blink)
  var lower:float=-.124*blink-seal[1]*close+.073*follow-.022*tension*(1.-blink)
  var upper:=Basis.from_euler(Vector3(lift,.0,-seal[2]*close*side))
  var low:=Basis.from_euler(Vector3(lower,.0,seal[3]*close*side))
  twist(h,globe)
  twist(top,upper)
  twist(bottom,low)
  rig.set_bone_pose_position(ids[h],rig.get_bone_rest(ids[h]).origin+head.basis.inverse()*Vector3(0,0,-retreat))
  var a:=Vector3(seal[6]*side,-seal[4],.0)*(.001*close)
  var b:=Vector3(seal[7]*side,seal[5],.0)*(.001*close)
  rig.set_bone_pose_position(ids[top],rig.get_bone_rest(ids[top]).origin+head.basis.inverse()*a)
  rig.set_bone_pose_position(ids[bottom],rig.get_bone_rest(ids[bottom]).origin+head.basis.inverse()*b)
  var dome:Vector3=chart[i+3]
  centres[i]=skull*(start-Vector3.BACK*retreat)
  cornea[i]=centres[i]+skull.basis*globe*(dome*.001)
  actual[i]=(skull.basis*globe*optical).normalized()
  error[i]=actual[i].angle_to(target-centres[i])
  lid[2*i]=lift/.42
  lid[2*i+1]=lower/-.144
 rig.force_update_all_bone_transforms()
 var light:=Vector3(1.012+.145*aperture,.855-.07*aperture,-.038)
 for g in pupil.glasses:
  g[4].set_shader_parameter("response",light)
  g[4].set_shader_parameter("to_socket",socket*skull.affine_inverse())
  g[4].set_shader_parameter("lid_flex",lid)
  g[4].set_shader_parameter("dome_l",cornea[0])
  g[4].set_shader_parameter("dome_r",cornea[1])

