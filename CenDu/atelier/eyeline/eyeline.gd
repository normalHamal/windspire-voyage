## Close-up stage only. The traveller, split screens and distance LOD share no
## state with this observer. The dialogue photograph gets its own material.
extends RefCounted
const Chart=preload("res://eyeline/chart.gd")
const Pupil=preload("res://visage/pupil.gd")
const Umber=preload("res://eyeline/umber.gdshader")
# Habitual glance in character space, then how long it lasts. A hurried
# pilot checks the horizon. A mender looks to their hands. The guards scan
# their flanks. A keeper of books checks the line below a listener's eyes.
const HABIT={
 "ling":Vector3(-.033,-.014,.274), "mu":Vector3(-.008,.028,.538),
 "lu":Vector3(.016,-.002,.225), "yan":Vector3(.031,.017,.274),
 "su":Vector3(.012,.023,.389), "po":Vector3(-.028,-.004,.474),
 "chi":Vector3(-.014,.008,.35), "bai":Vector3(.034,-.013,.365),
 "ke":Vector3(.025,.019,.174), "jin":Vector3(-.026,.003,.297),
 "lou":Vector3(.021,-.006,.224), "nia":Vector3(.036,.012,.305),
 "yuan":Vector3(-.01,-.021,.493), "li":Vector3(-.012,.029,.405)
}
const ARC=["arc_top","move_top","bend_top","arc_low","move_low","bend_low"]
var pupil:=Pupil.new()
var crease:=preload("res://eyeline/fold.gd").new()
var local:Node3D
var rig:Skeleton3D
var head:Transform3D
var socket:Transform3D
var ids:=PackedInt32Array()
var bind:Array[Transform3D]=[]
var original:Array[Quaternion]=[]
var origin:Array[Vector3]=[]
var chart:Array=[]
var seal:Array=[]
var narrow:bool
var firmness:=.0
var cornea:Array[Vector3]=[Vector3.ZERO,Vector3.ZERO]
var attention:=0.
var installed:=false

func clear():
 restore()
 pupil.clear()
 crease.clear()
 ids.clear()
 bind.clear()
 local=null
 rig=null
 installed=false
 attention=0.

func install(actor:Node3D,light:int=0):
 clear()
 if not is_instance_valid(actor) or not Chart.FACE.has(actor.resident):return
 local=actor
 rig=actor.rig
 if not rig:return
 chart=Chart.FACE[actor.resident]
 for key in ["head","eye_l","eye_r","lid_upper_l","lid_upper_r","lid_lower_l","lid_lower_r"]:
  var j:=rig.find_bone(key)
  if j<0:
   clear()
   return
  ids.append(j)
  bind.append(rig.get_bone_global_rest(j))
 head=bind[0]
 var centre:Vector3=(bind[1].origin+bind[2].origin)*.5
 seal=Chart.SEAL[chart[0]]
 narrow=chart[0]<=1
 socket=Transform3D(Basis.IDENTITY,-centre)
 firmness=Chart.FIRMNESS[chart[0]]
 crease.install(actor.model,bind[1].origin,bind[2].origin,firmness)
 pupil.install(actor.model,light)
 for g in pupil.glasses:
  # The observer has already duplicated the material. Change this copy
  # without touching the resource kept by the iris or mesh caches.
  var material:ShaderMaterial=g[4]
  var paint=material.get_shader_parameter("iris")
  var dye=material.get_shader_parameter("pigment")
  material.shader=Umber
  material.set_shader_parameter("iris",paint)
  material.set_shader_parameter("pigment",dye)
  material.set_shader_parameter("response",pupil.value)
  material.set_shader_parameter("spacing",(bind[1].origin.x-centre.x)*1000.)
  for i in ARC.size():material.set_shader_parameter(ARC[i],chart[i+5])
 installed=true

func restore():
 if original.size()==6 and is_instance_valid(rig):
  for i in 6:
   rig.set_bone_pose_rotation(ids[i+1],original[i])
   rig.set_bone_pose_position(ids[i+1],origin[i])
 original.clear()
 origin.clear()

func axis(j:int,restored:Transform3D)->Basis:
 return (restored*rig.get_bone_global_pose(ids[j])*bind[j].affine_inverse()).basis.orthonormalized()

func twist(j:int,q:Basis):
 rig.set_bone_pose_rotation(ids[j],(head.basis.inverse()*q*bind[j].basis).orthonormalized().get_rotation_quaternion())

func shift(j:int,d:Vector3):
 rig.set_bone_pose_position(ids[j],origin[j-1]+head.basis.inverse()*d)

func glances(t:float,conversation:bool)->Vector2:
 # One small move between the near and far eye, an occasional glance
 # down at a speaker's mouth. Phase and emphasis belong to this resident.
 var hand:float=local.temperament[4]
 var tension:float=local.temperament[1]
 var ease:float=local.temperament[2]
 var period:=3.786+sin(local.offset)*.59
 var cycle:=fposmod(t,period)
 var scan:=smoothstep(.292,.365,cycle)-smoothstep(1.114,1.195,cycle)
 var scan2:=smoothstep(1.742,1.823,cycle)-smoothstep(2.312,2.424,cycle)
 var interest:=.82+.119*ease-.137*tension
 var lateral:=hand*(.0105*scan-.0153*scan2)+.0031*sin(t*2.18)
 var below:=(.019 if conversation else .011)*scan2+.0024*cos(t*1.487)-.002*scan
 var note:Vector3=HABIT[local.resident]
 var beat:=floorf(t/period)
 var shift:float=sin(beat*2.45+local.offset*.813)
 var start:float=2.558+.25*shift
 var span:float=note.z*(1.+shift*.22)
 var glance:float=smoothstep(start,start+.085,cycle)*(1.-smoothstep(start+span,start+span+.09,cycle))
 glance*=1.-smoothstep(period-.317,period-.126,cycle)
 glance*=.57+.39*sin(beat*1.13+local.offset*.68)
 return Vector2(lateral,below)*interest+Vector2(note.x,note.y)*glance

# As the dome rotates downward or toward the outside corner, the front
# of the lens comes closest to the lower tarsal plate. These two smooth
# clearance envelopes are measured on the wider and narrower sockets.
func clearance(pitch:float,yaw:float,side:float,amount:float)->float:
 var outwards:=smoothstep(.054,.389,side*yaw)
 var inwards:=smoothstep(.102,.381,-side*yaw)
 if narrow:
  return .163+(4.18*maxf(.0,pitch)+.348*outwards+.171*inwards)*(1.-.38*amount)
 return .091+(.328+.39*(1.-smoothstep(-.166,.068,pitch)))*outwards+.042*inwards

func process(lens:Camera3D,clock:float,dt:float,tracking:bool,conversation:bool=false,frozen:bool=false):
 if not installed or not is_instance_valid(rig):return
 restore()
 if not frozen:pupil.evolve(dt)
 for i in 6:
  original.append(rig.get_bone_pose_rotation(ids[i+1]))
  origin.append(rig.get_bone_pose_position(ids[i+1]))
 var restored:=head*rig.get_bone_global_pose(ids[0]).affine_inverse()
 var camera:=lens.global_position+lens.global_basis.x*lens.h_offset+lens.global_basis.y*lens.v_offset
 var target:=restored*rig.to_local(camera)
 var centre:Vector3=(bind[1].origin+bind[2].origin)*.5
 var line:Vector3=(target-centre).normalized()
 var weight:=smoothstep(.627,.884,line.z) if tracking else .0
 attention=lerpf(attention,weight,1.-exp(-16.*dt)) if dt>.0 else weight
 var aim:=centre+line*maxf(.945,centre.distance_to(target))
 var t:float=clock*sqrt(local.pace)+local.offset
 var micro:=glances(t,conversation)
 var flex:=Vector4.ZERO
 for seat in 2:
  var h:=1+seat
  var u:=3+seat
  var l:=5+seat
  var signum:=1. if seat==0 else -1.
  var source_eye:=axis(h,restored)
  var up:=axis(u,restored)
  var down:=axis(l,restored)
  var upper:=atan2(-up.z.y,up.z.z)
  var blink:=clampf((upper-.031)/.352,.0,1.)
  var close:=smoothstep(.218,.983,blink)
  var correction:Vector2=chart[seat+1]
  var v:Vector3=(aim-bind[h].origin).normalized()
  var yaw:=atan2(v.x,v.z)-correction.x+micro.x+.0102*signum
  var pitch:float=-asin(clampf(v.y,-1.,1.))-correction.y+micro.y+.003
  var wanted:=Basis.from_euler(Vector3(clampf(pitch,-.173,.203),clampf(yaw,-.387,.387),.0))
  var eye:=source_eye.slerp(wanted,attention)
  var follow:=(-eye.z.y+source_eye.z.y)*(1.-blink)
  # Let the gaze relax after the margin has reached the centre.
  var relax:=1.-.855*smoothstep(.63,.998,blink)
  var turn_x:float=-asin(clampf(eye.z.y,-1.,1.))*relax
  var turn_y:=atan2(eye.z.x,eye.z.z)*relax
  eye=Basis.from_euler(Vector3(turn_x,turn_y,.0))
  twist(h,eye)
  var lift:float=seal[0]*close+.246*follow
  var lower:float=-seal[1]*close+.088*follow
  up=Basis.from_euler(Vector3(lift,.0,-seal[2]*close*signum))*up
  down=Basis.from_euler(Vector3(lower,.0,seal[3]*close*signum))*down
  twist(u,up)
  twist(l,down)
  shift(u,Vector3(seal[6]*signum,-seal[4],.0)*(.001*close))
  shift(l,Vector3(seal[7]*signum,seal[5],.0)*(.001*close))
  var back:float=clearance(turn_x,turn_y,signum,close)+seal[8]*close
  shift(h,Vector3(.0,.0,-.001*back))
  flex[seat*2]=atan2(-up.z.y,up.z.z)/.42
  flex[seat*2+1]=atan2(-down.z.y,down.z.z)/-.144
  var centre_offset:Vector3=chart[seat+3]
  cornea[seat]=restored.affine_inverse()*(bind[h].origin+eye*(centre_offset*.001)-Vector3(.0,.0,.001*back))
 rig.force_update_all_bone_transforms()
 for g in pupil.glasses:
  g[4].set_shader_parameter("to_socket",socket*restored)
  g[4].set_shader_parameter("lid_flex",flex)
  g[4].set_shader_parameter("dome_l",cornea[0])
  g[4].set_shader_parameter("dome_r",cornea[1])

