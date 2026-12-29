## Eye and neck beats are intentionally staggered. No spring state is retained.
extends RefCounted
const S=preload("res://invest_hero/score.gd")
const Presenter=preload("res://invest_hero/counterpart.gd")
const Scores=preload("res://visage/moods.gd")
const Lids=preload("res://visage/blink.gd")
# Relief, vigilance, grief and nod depth for the seven regional oaths.
const TEMPER={
 "haven":Vector4(.804,.422,.142,.87),
 "court":Vector4(.197,.795,.107,1.21),
 "fen":Vector4(.487,.444,.31,1.08),
 "kiln":Vector4(.202,.651,.472,.94),
 "bell":Vector4(.184,.363,.638,1.09),
 "keep":Vector4(.257,.832,.146,1.16),
 "spire":Vector4(.554,.691,.275,1.02)
}

static func blink(f:float)->float:
 var w:=.0
 for item in [[21.,1.81,.93,3.63],[75.2,1.53,.78,3.12],[142.4,1.88,.94,3.11],[213.3,2.05,1.07,4.03],[273.,1.94,1.95,4.36],[317.,1.6,.89,4.22]]:
  var a:float=item[0]
  var b:float=a+item[1]
  var c:float=b+item[2]
  w+=S.swell(f,a,b,c,c+item[3])*(.782 if a==75.2 else 1.)
 return clampf(w,.0,1.)

static func giver(f:float,key:String)->Vector3:
 return Presenter.eye(f,key)

static func gem(f:float)->Vector3:
 if f<64.:return S.placing(f)+Vector3(.0,.008,-.012)
 var mark:=S.lift(f)
 var focus:=Vector3(.006,.005,-.009)
 focus=focus.lerp(Vector3(.014,-.015,-.015),S.ramp(83.,89.,f))
 focus=focus.lerp(Vector3(.0,.016,-.007),S.ramp(124.,136.,f))
 focus=focus.lerp(Vector3(.0,-.019,-.018),S.ramp(162.,166.,f))
 focus=focus.lerp(Vector3(-.009,.014,-.005),S.ramp(185.,190.,f))
 return mark*focus

static func subject(f:float,key:String)->Vector3:
 var weight:=S.swell(f,15.1,36.03,209.4,224.6)
 return giver(f,key).lerp(gem(f),weight)-S.BASE

static func face(a,f:float,lookdown:float,tone:Vector4):
 var interest:=S.swell(f,4.,44.,89.,138.)
 var doubt:=S.swell(f,59.,83.,102.,121.)+.671*S.swell(f,147.,165.,174.,192.)
 var read:=S.swell(f,116.,152.,186.,218.)
 var agreement:=S.swell(f,212.,237.,261.,308.)
 var smile:=S.ramp(261.,302.,f)*(1.-.28*S.ramp(309.,331.,f))
 var exhale:=S.swell(f,102.,118.,129.,149.)+.82*S.swell(f,192.,211.,224.,249.)
 var mood:=[.68,.13*read+tone.x*smile,tone.y*(.47*interest+.483*read+.57*agreement),
     .431*S.swell(f,79.,103.,111.,141.)+.64*agreement,.53*doubt,tone.z*read]
 var breath:=S.breath(f)
 var rig:Skeleton3D=a.rig
 var j:Dictionary=a.j
 var rest:Dictionary=a.rest
 for key in Scores.MAP[0].bones:
  if key=="head" or not j.has(key):continue
  var id:int=j[key]
  var parent:=rig.get_bone_global_rest(rig.get_bone_parent(id)).basis.orthonormalized()
  var loc:=Vector3.ZERO
  var v:=Vector3.ZERO
  for n in mood.size():
   var d=Scores.MAP[n].bones[key]
   loc+=Vector3(d[0],d[1],d[2])*float(mood[n])
   v+=Vector3(d[3],d[4],d[5])*float(mood[n])
  if key=="face_jaw":v.x+=.23+.237*breath+.679*exhale
  if key=="face_lip":loc.y+=.066*breath+.139*exhale
  if key.begins_with("face_ala"):loc.x+=(.087*breath+.148*exhale)*(-1. if key.ends_with("_r") else 1.)
  v*=PI/180.
  var top:bool=key.begins_with("lid_upper")
  if top or key.begins_with("lid_lower"):
   var base:Basis=parent*rig.get_bone_pose(id).basis*rest[key].inverse()
   var x:=base.orthonormalized().get_euler().x
   var stop:=.386 if top else -.126
   v.x=lerpf(clampf(lookdown,-.197,.226)*(.221 if top else .099)+v.x,stop,a.closure)-x
   loc*=1.-a.closure
  var q:=parent.inverse()*Basis.from_euler(v)*parent*rig.get_bone_pose(id).basis
  rig.set_bone_pose_rotation(id,q.orthonormalized().get_rotation_quaternion())
  rig.set_bone_pose_position(id,rig.get_bone_pose_position(id)+parent.inverse()*loc*.001)
 Lids.seal(rig,a.saved)

static func head(f:float,mood:Vector4)->Vector3:
 var nod:=S.assent(f)*mood.w
 var study:=S.swell(f,16.,39.,207.,230.)
 var low:=S.swell(f,19.,50.,119.,159.)
 var lift:=S.observe(f)
 var test:=S.swell(f,145.,171.,182.,211.)
 var read:=S.swell(f,171.,189.,196.,214.)
 var angle:=Vector3(.019,-.012,-.008)
 angle+=Vector3(.317,-.115,.024)*study
 angle+=Vector3(.36,-.027,.0)*low
 angle+=Vector3(-.073,-.052,-.049)*lift
 angle+=Vector3(.026,.056,-.072)*test
 angle+=Vector3(-.031,.012,.084)*read
 angle+=Vector3(.112,-.008,.048)*nod
 angle+=Vector3(.0089*S.breath(f),.0064*sin(f*.079+.94),.013*sin(f*.053))
 return angle

static func hair(a,f:float,pose:Vector3,tone:Vector4):
 var delta:Basis
 for k in 4:
  var t:=f-1.82*(k+1)
  var prev:=head(t,tone)
  var drift:=.017*sin(t*.13-.18*k)+.011*sin(t*.221+.39)
  var delayed:Vector3=prev-pose
  var air:=Vector3(.072,-.051,.0)*S.swell(t,26.,56.,117.,160.)
  var lean:=Vector3(-.118*pose.x,-.05*pose.y,.041*pose.z)
  var v:=Vector3(delayed.x*.196,delayed.y*.217,delayed.z*.39)
  delta=Basis.from_euler(air+lean+v+Vector3(drift*.3,drift,drift*.79))
  a.tilt(a.j["hair_0"+str(k+1)],delta.get_euler())
 for k in 4:
  var t:=f-2.62*k
  var drift:=.009*sin(t*.187)+.011*cos(t*.083)
  var air:=S.swell(t,74.,109.,117.,149.)-.31*S.swell(t,218.,233.,241.,269.)
  a.tilt(a.j["wind_0"+str(k+2)],Vector3(.013*air,-.015*air+drift,.011*air+.62*drift))

static func watch(a,f:float):
 var tone:Vector4=TEMPER[a.district]
 var pose:=head(f,tone)
 var aim:=subject(f,a.district)
 # Limit the amount carried by a single neck link at the bottom of the arc.
 var top:=Basis.from_euler(pose)
 var neck:=Vector3(-.143*pose.x,.37*pose.y,.442*pose.z)
 a.orient(a.j.neck_01,Basis.from_euler(neck)*a.rest.neck_01)
 var slide:=Vector3(.0,.0159,-.0046)*smoothstep(.027,.277,pose.x)
 var parent:Basis=a.pose(a.j.neck_01).basis
 a.rig.set_bone_pose_position(a.j.head,a.rig.get_bone_pose_position(a.j.head)+parent.inverse()*slide)
 a.orient(a.j.head,top*a.rest.head)
 var origin:Vector3=a.rig.to_local(a.eye())
 a.aiming=a.rig.to_global(aim)
 a.closure=blink(f)
 var local:Vector3=top.inverse()*origin.direction_to(aim)
 face(a,f,-asin(clampf(local.y,-1.,1.)),tone)
 for key in ["eye_l","eye_r"]:
  var i:int=a.j[key]
  var dir:Vector3=top.inverse()*(aim-a.pose(i).origin).normalized()
  var yaw:=clampf(atan2(dir.x,dir.z),-.326,.326)+.00118*sin(f*.396)
  var pitch:=clampf(-asin(clampf(dir.y,-1.,1.)),-.202,.241)+.00102*sin(f*.287)
  a.orient(i,top*Basis.from_euler(Vector3(pitch,yaw,.0))*a.rest[key])
 hair(a,f,pose,tone)
