## Isolated performance driver. No animation data is read from the delivered files.
## Local.advance is the game function, including the optional falcon branch.
extends RefCounted
const Local = preload("res://world/locals.gd")
const Portrait = preload("res://world/portrait.gd")
const Chronicle = preload("res://core/chronicle.gd")
const FPS = 60
const COUNT = 8 * FPS + 1
const DT = 1.0 / FPS
const CUTS = {
 "Field_Rest": ["守候", "world", "实机待机，旅人停在远处。"],
 "Field_Welcome": ["来访", "world", "给定旅人穿行路线，按实机距离、转身和招手规则演算。"],
 "Portrait_Listen": ["聆听", "portrait", "风土志的近景视线与头部反向补偿。"],
 "Portrait_Dialogue": ["交谈", "portrait", "对话框的一次发言与停顿，不含语音。"],
 "Loop_Rest": ["风中", "adapted", "选取避开眨眼的区间，以闭合呼吸、注视和发束的循环。"],
 "Loop_Story": ["手记", "authored", "各人独立的小戏，附着在实机骨架上，起止姿态一致。"]
}
# id: title, description, cues. Role names and professions come from Chronicle.
const PARTS = {
 "ling": ["纸鸟试风", "托起纸鸟试风，顺着风向望向高处，再回眼向来客示意。", ["托起纸鸟", "试风", "循风抬头", "得意一笑"], [60, 110, 216, 326], 110],
 "mu": ["旧船扣", "老纽扣转到光里，想起一段旧航程，笑意比点头晚了半拍。", ["起手", "转扣", "沉吟", "旧识"], [57, 133, 215, 339], 142],
 "lu": ["验誓", "先查来路，再向来客示卷，等候答复后郑重点头。", ["巡查", "示卷", "等待答复", "确认"], [47, 117, 194, 302], 144],
 "yan": ["笔端旧案", "目光沿一行旧字滑动，笔尖在半空补了一笔，又忍不住插话。", ["循字", "补笔", "挑眉", "插话"], [63, 139, 206, 275], 245],
 "su": ["露面微澜", "将药盏端稳，低头查看水面，再抬眼看人，轻声宽慰。", ["平盏", "察水", "问诊", "宽慰"], [59, 131, 225, 312], 132],
 "po": ["末班灯", "扫视岸边，举灯看见迟到的旅客，招两次手才肯收灯。", ["望上游", "回身寻人", "第一次招手", "再招手"], [68, 162, 218, 289], 224],
 "chi": ["炉边慢拍", "锤头稳住，空着的手轻轻打拍，嘴形随摇篮曲般的节奏开合。", ["起拍", "轻摇", "沉声", "收拍"], [47, 139, 226, 344], 202],
 "bai": ["雪外有声", "听到细响，歌声忽止。先侧耳不动，确认方向后才放松肩颈。", ["起声", "停唱", "侧耳", "寻到声源"], [54, 106, 154, 269], 157],
 "ke": ["数到第三齿", "飞快转过掌中的齿轮，空手跟着数三拍，最后忍不住抬眉炫耀。", ["转轮", "一", "二", "三"], [79, 174, 215, 258], 246],
 "jin": ["家书未寄", "警觉地检查四周，再把目光压到封蜡上，半抬起手又按下。", ["回望", "垂眼", "看信", "欲言又止"], [45, 126, 190, 289], 189],
 "lou": ["点将", "逐队检视，挥手分派任务，最后把令牌轻轻收向自己。", ["检视左队", "检视右队", "分派", "自领险任"], [59, 133, 211, 316], 218],
 "nia": ["两个名字", "第一次唤隼、歪头再唤，循它看向远方。", ["看向信隼", "轻唤", "再唤", "循隼寻路"], [55, 89, 170, 297], 170],
 "yuan": ["星位复核", "在夜空追踪一颗暗星，低头对照仪环，复又抬眼核准。", ["觅星", "追踪", "校仪", "复核"], [71, 131, 223, 328], 225],
 "li": ["停在行末", "默读至行末，停顿片刻，终于抬头问出第一句。", ["默读", "换行", "长停顿", "开口"], [68, 139, 224, 337], 166]
}
const MARKS = {
 "bai": ["hand_r", Vector3(0.144138, 0.148555, 0.052157)],
 "chi": ["hand_l", Vector3(-0.094612, 0.121591, -0.139947)],
 "jin": ["hand_l", Vector3(-0.053767, 0.129919, 0.022842)],
 "ke": ["hand_r", Vector3(0.073412, 0.137072, 0.052003)],
 "li": ["hand_r", Vector3(0.059775, 0.142956, 0.027556)],
 "ling": ["hand_r", Vector3(0.055084, 0.177386, 0.040289)],
 "lou": ["hand_l", Vector3(-0.003675, 0.106998, 0.078351)],
 "lu": ["hand_l", Vector3(-0.069441, 0.049241, -0.061651)],
 "mu": ["hand_r", Vector3(0.047078, 0.136626, 0.045298)],
 "nia": ["bird_head", Vector3(0.0079, 0.036285, 0.001265)],
 "po": ["hand_r", Vector3(-0.157321, 0.216094, 0.167672)],
 "su": ["hand_l", Vector3(-0.072364, 0.11456, 0.025064)],
 "yan": ["hand_r", Vector3(0.119396, 0.17829, -0.080316)],
 "yuan": ["hand_l", Vector3(-0.091196, 0.133103, 0.044018)]
}

func interest()->Vector3:
 var mark=MARKS[role]
 var link:=sk.get_bone_global_pose(sk.find_bone(mark[0]))
 return link*mark[1]

var host:Node
var role:String
var act:String
var stage:Node
var actor:Local
var sk:Skeleton3D
var start:float
var angle:=0.
var horizon:=0.
var gesture:=0.
var root_joint:int
var shift_on_page:=Vector3.ZERO
var title:String
var details:String

func _init(parent:Node, who:String):
 host=parent
 role=who

func release():
 if is_instance_valid(stage):stage.free()
 stage=null
 actor=null
 sk=null

func begin(key:String):
 release()
 act=key
 title=PARTS[role][0] if act=="Loop_Story" else CUTS[act][0]
 details=PARTS[role][1] if act=="Loop_Story" else CUTS[act][2]
 if act.begins_with("Portrait_"):
  # Use the actual portrait driver; even the actor's root turn is recorded.
  var v=Portrait.new()
  host.add_child(v)
  stage=v
  v.setup(96)
  v.show_actor(role,true)
  v.render_target_update_mode=SubViewport.UPDATE_DISABLED
  actor=v.actor.local_actor
  start=v.time
 else:
  actor=Local.new()
  stage=actor
  host.add_child(actor)
  var ok=actor.setup(role,false)
  if not ok:push_error("Missing local "+role)
  start=.783
  if act.begins_with("Loop_"):start=_quiet_window()
  angle=0.
  horizon=-.048
  gesture=0.
 sk=actor.rig
 root_joint=sk.find_bone("Root")
 if root_joint<0:push_error("Root bone missing")

func _quiet_window()->float:
 # Pick a full second of open eyes on both sides of the overlap.
 var step:=sqrt(actor.pace)
 var cycle:=3.786+sin(actor.offset)*.59
 var best:=-1.0e9
 var found:=1.
 for i in 1536:
  var s:=1.+i/60.
  var quality:=0.
  var avoid:=false
  for h in [0.,8.]:
   var t:float=(s+h)*step+actor.offset
   var a:=fposmod(t,cycle)
   if a<.51+.84*step or a>cycle-.16:avoid=true
   if role=="nia":
    var phase:=fposmod(t*.831,6.331)
    for spot in [.86,1.35,1.87,2.49,3.81,4.67]:
     var d:=absf(wrapf(phase-.416*step-spot,-3.1655,3.1655))
     quality-=maxf(.0,.55-d)*1.11
  if avoid:continue
  var t0:=s*step+actor.offset
  var t1:=t0+step*8.
  quality-=.046*absf(sin(t0*1.744)-sin(t1*1.744))+.023*absf(sin(t0*.821)-sin(t1*.821))
  if role=="nia" and act=="Loop_Story":
   quality-=.61*absf(wrapf((t0+1.8*step)*.831-1.52,-3.1655,3.1655))
  if quality>best:
   found=s
   best=quality
 return found

func evaluate(index:int):
 shift_on_page=Vector3.ZERO
 var f:=index*DT
 if act.begins_with("Portrait_"):
  if index>0:stage.advance(DT,act=="Portrait_Dialogue" and f<4.267)
  var heading:float=stage.actor.rotation.y
  _turn_root(heading)
 elif act.begins_with("Loop_"):
  _ambient(f)
  if f>7.16:
   var a=snapshot()
   _ambient(f-8.)
   var mix:=smoothstep(7.16,8.,f)
   for i in sk.get_bone_count():
    var r:=Quaternion(a[4*i],a[4*i+1],a[4*i+2],a[4*i+3])
    sk.set_bone_pose_rotation(i,r.slerp(sk.get_bone_pose_rotation(i),mix).normalized())
 else:
  var now:=start+f
  var best:=14.999
  var q:=.0
  if act=="Field_Welcome":
   # A player approaches to 2.2 m, changes sides, then moves 3.87 m away.
   var near:=smoothstep(.22,2.14,f)-smoothstep(5.49,7.04,f)
   best=pow(3.87-1.67*near,2.)
   q=.317*smoothstep(.37,1.67,f)-.689*smoothstep(2.744,4.517,f)+.372*smoothstep(5.59,7.24,f)
  # See Voyage/world/playfield.gd. best is the squared planar distance.
  var turn:=1.-exp(-DT*5.)
  angle=lerp_angle(angle,q,turn)
  horizon=lerpf(horizon,-.048 if best>12. else -.115,turn)
  gesture=lerpf(gesture,.64+.28*sin(now*2.376) if best<10. else .0,turn)
  actor.advance(DT,now,clampf(angle_difference(q,angle),-.527,.527),horizon,gesture,.0)
  _turn_root(-angle)

func _turn_root(heading:float):
 var r0:=sk.get_bone_rest(root_joint).basis.get_rotation_quaternion()
 sk.set_bone_pose_rotation(root_joint,(Quaternion(Vector3.UP,heading)*r0).normalized())

func _ambient(f:float):
 actor.advance(.0,start+f,.0,-.048,.0,.0)
 _turn_root(0.)
 if act=="Loop_Story" and f>.16 and f<7.16:_act(f)

func snapshot()->PackedFloat32Array:
 var packed:=PackedFloat32Array()
 packed.resize(sk.get_bone_count()*4)
 for i in sk.get_bone_count():
  var q:=sk.get_bone_pose_rotation(i).normalized()
  packed[4*i]=q.x
  packed[4*i+1]=q.y
  packed[4*i+2]=q.z
  packed[4*i+3]=q.w
 return packed

# Offline direction. Each extra rotation is applied in character space after the
# original, different bind frames and finger contacts have been determined.
func bend(key:String,x:float,y:=.0,z:=.0):
 var i:int=actor._idx[key]
 var basis:Quaternion=actor._parent[key]
 var relative:=basis*Quaternion.from_euler(Vector3(x,y,z))*basis.inverse()
 sk.set_bone_pose_rotation(i,(relative*sk.get_bone_pose_rotation(i)).normalized())

func pulse(t:float,a:float,b:float,c:float,d:float)->float:
 return smoothstep(a,b,t)-smoothstep(c,d,t)

func _act(t:float):
 # Pitch looks down when positive. An eye leads the head and settles back
 # independently, rather than swinging the face and both pupils together.
 var yaw:=.0
 var pitch:=.0
 var tilt:=.0
 var eyes:=Vector2.ZERO
 var lift:=.0
 var salute:=.0
 var brow:=.0
 var smile:=.0
 var say:=.0
 var flutter:=.0
 var angle_of_prop:=.0
 var focus:=.0
 var narrow:=.0
 var scan_offset:=Vector3.ZERO
 var s:float=actor.temperament[4]
 match role:
  "ling":
   var seek:=pulse(t,.48,1.08,2.49,3.18)
   var toss:=pulse(t,1.37,2.17,3.11,3.67)
   var follow:=pulse(t,2.66,3.49,4.38,5.1)
   var wink:=pulse(t,4.66,5.21,5.95,6.9)
   var dip:=pulse(t,5.03,5.27,5.33,5.66)
   focus=pulse(t,.71,1.21,2.31,2.67)
   yaw=-.196*seek+.412*follow-.056*wink
   pitch=.313*seek-.184*follow+.112*dip
   tilt=.107*toss-.083*follow+.052*wink
   eyes=Vector2(-.074*pulse(t,.34,.47,2.49,2.7)+.129*pulse(t,2.46,2.62,3.24,4.91),.157*pulse(t,.36,.53,2.35,2.73)-.076*pulse(t,2.52,2.66,3.14,4.83))
   lift=.69*pulse(t,.74,1.61,3.67,4.78)+.294*toss
   angle_of_prop=.152*pulse(t,1.53,1.81,2.04,2.44)-.072*pulse(t,2.06,2.55,2.78,3.14)
   salute=.88*pulse(t,3.85,4.77,5.48,6.57)
   brow=.71*toss+.47*wink
   smile=.34*follow+.85*wink
   say=.52*pulse(t,4.97,5.17,5.59,5.8)
   flutter=.44*follow+.18*wink
  "mu":
   var weigh:=pulse(t,.55,1.72,3.29,4.35)
   var thought:=pulse(t,2.04,2.79,4.84,6.71)
   var yes:=pulse(t,4.73,5.32,5.41,6.14)
   var turn:=pulse(t,1.51,2.23,2.58,3.32)
   yaw=-.209*weigh+.142*thought
   pitch=.292*weigh+.112*yes-.024*thought
   tilt=-.092*turn+.082*thought
   eyes=Vector2(-.079*pulse(t,.47,.82,3.19,3.63)+.142*pulse(t,3.62,3.8,4.86,5.11),.136*weigh)
   focus=pulse(t,1.21,1.78,2.96,3.49)
   lift=.98*pulse(t,.45,1.39,3.23,5.54)
   angle_of_prop=.301*turn-.082*pulse(t,2.68,3.21,3.46,4.02)
   narrow=.554*thought
   brow=-.24*weigh+.164*yes
   smile=.87*pulse(t,4.18,5.74,6.01,6.98)
   bend("hand_r",.075*turn,-.176*turn)
   bend("index_01_r",-.037*turn)
  "lu":
   var watch:=pulse(t,.31,.79,1.21,1.98)
   var oath:=pulse(t,1.29,1.93,3.96,4.54)
   var order:=pulse(t,2.83,3.47,3.86,4.49)
   var bow:=pulse(t,4.38,4.97,5.21,5.99)
   yaw=-.478*watch+.089*oath
   pitch=-.047*watch+.051*oath+.186*bow
   tilt=-.026*order
   eyes=Vector2(-.16*pulse(t,.23,.34,.86,1.03)+.114*pulse(t,1.14,1.24,1.77,2.33),.029*oath+.067*bow)
   lift=1.044*oath
   angle_of_prop=-.091*oath
   brow=-.28*watch+.328*order
   say=.75*pulse(t,1.72,1.94,2.72,2.98)
   narrow=.415*watch+.197*order
   salute=.805*order
   flutter=.32*watch
   bend("upperarm_r",-.132*order,.13*order,.125*order)
   bend("lowerarm_r",-.209*order)
   bend("hand_r",.142*order,.062*order)
   bend("index_01_r",-.164*order)
   bend("hand_l",-.077*oath,.181*oath)
  "yan":
   var trace:=pulse(t,.57,1.09,2.76,3.34)
   var sweep:=pulse(t,1.54,2.19,2.28,2.61)
   var prattle:=pulse(t,2.97,3.61,5.39,6.33)
   var aside:=pulse(t,3.84,4.22,4.58,5.11)
   var sting:=pulse(t,4.54,4.96,4.99,5.26)
   yaw=.123*trace-.371*prattle+.135*sweep+.171*aside
   pitch=.268*trace-.038*prattle+.09*sting
   tilt=.084*trace-.114*prattle
   eyes=Vector2(-.113*pulse(t,.39,.59,1.01,1.55)+.132*pulse(t,1.12,1.72,2.44,2.79)-.158*pulse(t,2.82,2.99,3.62,4.17),.163*trace-.032*aside)
   lift=.462*trace+.21*sweep
   angle_of_prop=-.328*sweep+.136*trace
   brow=.95*prattle-.163*trace
   smile=.84*aside+.231*prattle
   say=.934*pulse(t,3.43,3.57,4.58,4.76)+.74*pulse(t,4.83,4.96,5.45,5.71)
   salute=.843*prattle
   flutter=.25*prattle
   var clear_brush:=pulse(t,1.54,1.941,2.43,2.812)
   bend("hand_r",-.099*trace+.144*clear_brush,.298*sweep-.086*clear_brush,.119*clear_brush)
   bend("lowerarm_r",.088*sin(8.24*t)*sweep,.116*sweep)
   bend("face_brow_out_l",-.075*aside)
   bend("index_01_l",-.136*prattle,.0,.071*prattle)
   bend("hand_l",-.114*aside,-.213*prattle)
  "su":
   var check:=pulse(t,.66,1.75,2.52,3.61)
   var patient:=pulse(t,2.96,3.78,5.82,6.86)
   var comfort:=pulse(t,4.33,5.26,5.49,6.41)
   var inspect:=pulse(t,1.69,2.19,2.43,2.98)
   yaw=.133*check-.114*patient
   pitch=.363*check+.118*comfort
   tilt=.061*check-.083*patient
   eyes=Vector2(.033*check-.046*patient,.161*check+.073*comfort)
   lift=1.082*pulse(t,.45,1.31,3.64,5.98)
   focus=pulse(t,1.18,1.81,2.48,3.16)
   angle_of_prop=-.087*check-.028*inspect
   narrow=.21*inspect+.276*comfort
   brow=.39*patient
   smile=.57*comfort
   salute=.55*patient
   say=.39*pulse(t,4.24,4.49,5.03,5.27)
   # Cancel the extra elbow tilt in the hand holding the bowl.
   bend("hand_l",.218*lift-.059*check,.011*inspect)
   bend("hand_r",-.186*comfort,.114*patient)
   bend("lowerarm_r",-.133*patient,.16*patient)
  "po":
   var bank:=pulse(t,.51,1.11,1.52,2.44)
   var follow:=pulse(t,1.63,2.74,5.46,6.78)
   var shine:=pulse(t,1.69,2.58,5.56,6.98)
   var first:=pulse(t,2.84,3.51,3.62,4.02)
   var again:=pulse(t,4.17,4.67,4.84,5.31)
   var wave:=first+.816*again
   var pendulum:=sin(4.28*(t-1.72))*exp(-.69*maxf(.0,t-2.26))*shine
   yaw=-.34*bank+.469*follow
   pitch=-.054*bank-.095*follow+.049*wave
   tilt=.057*bank-.054*follow
   eyes=Vector2(-.139*pulse(t,.35,.48,1.31,1.68)+.154*pulse(t,1.51,1.74,2.68,3.58),-.079*follow)
   lift=1.335*shine
   angle_of_prop=.137*pendulum
   brow=.91*follow
   smile=.432*follow+.344*wave
   say=.934*first+.81*again
   salute=.739*pulse(t,2.44,3.04,5.15,6.42)+.24*wave
   flutter=.19*follow
   bend("upperarm_r",-.217*shine,-.095*shine,-.083*shine)
   bend("hand_r",.407*shine+.107*pendulum,-.12*shine,.11*shine)
   bend("upperarm_l",-.438*salute,.12*wave,.182*salute)
   bend("lowerarm_l",-.535*salute-.243*wave,.084*wave,-.139*wave)
   bend("hand_l",.243*wave,-.147*salute,.26*wave)
  "chi":
   var song:=pulse(t,.36,1.24,5.16,6.77)
   var low:=pulse(t,1.58,2.34,4.54,5.93)
   var beat:=sin((t-.83)*3.03)
   var after:=sin((t-.946)*3.03)
   var close:=pulse(t,5.38,5.91,6.1,6.69)
   yaw=(.158+.064*after)*song
   pitch=(.095+.056*beat)*song+.107*low+.082*close
   tilt=(.064*after-.074)*song
   eyes=Vector2(.086*low,.106*song)
   lift=.238*song
   angle_of_prop=.016*song*after
   narrow=.876*low+.364*close
   brow=.627*song+.191*low
   smile=.762*song
   say=(.637+.236*after)*song
   salute=.43*song
   bend("lowerarm_r",-.22*song-.125*beat*song,.093*song)
   bend("hand_r",(.114*after+.076)*song,.119*song)
   bend("index_01_r",.071*after*song)
   bend("hand_l",.05*song)
  "bai":
   var music:=pulse(t,.34,.84,1.54,1.792)
   var catch:=pulse(t,1.58,2.17,3.45,4.04)
   var other:=pulse(t,3.56,4.53,5.47,6.68)
   var hush:=pulse(t,1.676,2.12,5.34,6.4)
   var settle:=pulse(t,5.03,5.76,5.83,6.59)
   yaw=.061*music-.266*catch+.456*other
   pitch=-.131*music+.042*catch-.058*other+.059*settle
   tilt=-.031*music+.199*catch-.154*other
   eyes=Vector2(-.173*pulse(t,1.49,1.597,2.67,3.47)+.172*pulse(t,3.36,3.54,4.52,5.58),-.065*music+.056*catch)
   lift=.763*music+.527*hush
   angle_of_prop=-.13*catch+.072*other
   brow=.344*music+.71*catch
   narrow=.54*other
   smile=.19*music+.316*settle
   say=.873*music
   salute=.37*music+.586*hush
   flutter=.306*catch+.34*other
   bend("hand_r",.138*hush,-.21*catch+.161*other)
   bend("lowerarm_l",-.259*hush)
   bend("hand_l",-.149*hush,-.224*hush,-.091*hush)
   bend("face_brow_in_r",-.093*catch)
  "ke":
   var turn:=pulse(t,.48,1.27,1.89,2.41)
   var count:=pulse(t,1.91,2.59,4.49,5.03)
   var toss:=pulse(t,4.37,4.95,5.63,6.64)
   var one:=pulse(t,2.43,2.84,2.91,3.18)
   var two:=pulse(t,3.12,3.52,3.64,3.89)
   var three:=pulse(t,3.87,4.21,4.37,4.71)
   var beat:=one+.836*two+1.14*three
   yaw=-.232*turn+.172*count-.156*toss
   pitch=.246*turn+.077*beat-.149*toss
   tilt=-.084*turn+.066*count-.082*toss
   eyes=Vector2(-.042*turn+.131*count-.106*toss,.134*turn+.066*beat)
   focus=pulse(t,.81,1.22,1.62,2.13)
   lift=.668*turn+.462*count+.878*toss
   angle_of_prop=.63*turn-.311*toss
   brow=.477*count+.71*toss
   smile=.402*count+.957*toss
   salute=.723*count+.193*beat
   say=.896*beat+.48*toss
   flutter=.203*turn+.39*toss
   bend("hand_r",.094*turn,.18*toss)
   bend("upperarm_l",-.254*count)
   bend("lowerarm_l",-.361*count-.201*beat)
   bend("hand_l",-.23*count,.061*beat)
   bend("index_01_l",-.231*count,.0,.114*one)
   bend("middle_01_l",-.183*pulse(t,3.14,3.52,4.44,4.84),.0,.072*two)
   bend("ring_01_l",-.155*three,.0,-.081*three)
  "jin":
   var check:=pulse(t,.39,.81,1.35,2.08)
   var read:=pulse(t,1.62,2.64,4.04,5.87)
   var start:=pulse(t,3.89,4.64,4.91,5.82)
   var release:=pulse(t,5.09,5.94,6.11,6.88)
   yaw=.42*check+.158*read-.108*release
   pitch=-.022*check+.396*read-.11*start+.116*release
   tilt=-.031*check-.118*read
   eyes=Vector2(.167*pulse(t,.24,.38,1.26,1.71)-.085*start,.111*read-.062*start)
   focus=pulse(t,2.13,2.71,3.83,4.43)
   lift=1.147*pulse(t,1.48,2.36,4.18,6.11)
   angle_of_prop=-.091*read
   salute=.511*start
   narrow=.61*check+.296*read+.211*release
   brow=-.43*check+.626*read
   smile=-.544*read+.141*release
   say=.316*pulse(t,4.51,4.71,4.82,4.989)
   bend("upperarm_l",-.196*read,.161*read)
   bend("hand_l",.159*read,-.262*read)
   bend("lowerarm_r",-.286*start,-.146*start)
   bend("face_brow_in_l",-.067*start)
   bend("face_brow_in_r",-.067*start)
  "lou":
   var a:=pulse(t,.48,.99,1.34,2.11)
   var b:=pulse(t,1.47,2.19,2.49,3.52)
   var command:=pulse(t,2.71,3.44,3.89,4.38)
   var mine:=pulse(t,4.04,5.14,5.71,6.85)
   var nod:=pulse(t,4.86,5.44,5.56,6.12)
   yaw=.346*a-.465*b-.115*command+.082*mine
   pitch=-.074*(a+b)-.031*command+.122*nod
   tilt=-.026*command-.047*mine
   eyes=Vector2(.137*pulse(t,.32,.45,1.14,1.46)-.177*pulse(t,1.37,1.49,2.24,2.73),-.045*b+.088*nod)
   lift=.446*command+1.193*mine
   angle_of_prop=.087*command-.054*mine
   salute=.972*command
   narrow=.424*b+.22*command
   brow=-.27*b+.28*command+.327*mine
   smile=.27*mine
   say=.81*pulse(t,2.88,3.09,3.72,3.92)+.524*pulse(t,4.82,4.99,5.4,5.91)
   flutter=.24*b
   bend("upperarm_r",-.623*command,-.329*command,-.163*command)
   bend("lowerarm_r",.219*command,-.143*command)
   bend("hand_r",.47*command,.227*command)
   bend("upperarm_l",-.187*mine,-.127*mine,-.105*mine)
   bend("lowerarm_l",-.342*mine,-.179*mine)
   bend("hand_l",.412*mine,.018*mine)
  "yuan":
   var seek:=pulse(t,.56,1.14,2.44,3.11)
   var cross:=pulse(t,1.39,2.57,2.82,3.61)
   var compare:=pulse(t,2.74,3.52,4.13,4.876)
   var confirm:=pulse(t,4.27,5.32,6.01,7.03)
   var small:=pulse(t,5.27,5.53,5.66,5.98)
   yaw=-.237*seek+.384*cross+.073*compare+.156*confirm
   pitch=-.281*seek-.059*cross+.408*compare-.32*confirm
   tilt=.031*seek+.062*compare-.116*confirm
   eyes=Vector2(-.12*pulse(t,.36,.56,1.09,1.78)+.14*cross+.064*confirm,-.115*seek+.146*compare-.093*confirm)
   focus=pulse(t,3.13,3.56,3.97,4.43)
   lift=.39*seek+.79*compare+.62*confirm
   angle_of_prop=-.115*seek+.353*compare-.21*confirm
   narrow=.56*seek+.466*small
   brow=.47*compare+.591*confirm
   smile=.226*small
   salute=.37*seek+.667*confirm
   flutter=.32*cross+.29*compare
   bend("hand_l",.296*compare,-.216*confirm)
   bend("upperarm_l",-.234*compare,.108*compare)
   bend("upperarm_r",-.533*confirm)
   bend("lowerarm_r",-.632*confirm)
   bend("hand_r",-.144*confirm,.218*confirm)
   bend("index_01_r",-.142*confirm,.013*small,-.192*confirm)
  "li":
   var read:=pulse(t,.69,1.25,2.97,4.06)
   var line:=pulse(t,.98,1.75,1.84,2.03)+pulse(t,2.096,2.94,2.99,3.51)
   var wait:=pulse(t,2.36,3.36,4.81,5.44)
   var ask:=pulse(t,4.42,5.48,5.99,6.97)
   yaw=-.127*read+.086*line+.095*ask
   pitch=.463*read+.108*wait-.071*ask
   tilt=.041*read-.083*wait+.056*ask
   eyes=Vector2(-.143*read+.278*line-.131*wait,.197*read+.11*wait-.056*ask)
   scan_offset=Vector3((line-.5)*.148,.0,.0)
   focus=pulse(t,.88,1.29,3.06,3.67)
   lift=1.053*pulse(t,.49,1.08,3.29,5.17)
   angle_of_prop=.043*line-.064*read
   salute=.446*ask
   narrow=.51*wait
   brow=-.174*read+.513*wait+.381*ask
   smile=-.324*wait+.569*ask
   say=.279*pulse(t,4.2,4.33,4.52,4.6)+.624*pulse(t,5.19,5.36,5.991,6.436)
   bend("upperarm_r",-.161*read)
   bend("hand_r",.194*read,.046*line)
   bend("lowerarm_l",-.172*wait-.142*ask,-.119*wait)
   bend("face_brow_in_r",-.049*ask)
   bend("face_corner_r",.029*wait)
  "nia":
   var call:=pulse(t,.54,1.29,2.08,2.87)
   var retry:=pulse(t,2.31,2.94,3.46,4.13)
   var gaze:=pulse(t,3.67,4.28,5.76,6.86)
   yaw=-.506*call-.467*retry+.408*gaze
   pitch=.222*call+.251*retry-.104*gaze
   focus=pulse(t,.77,1.29,3.38,3.83)
   tilt=.087*call-.145*retry+.041*gaze
   eyes=Vector2(-.153*pulse(t,.37,.48,3.52,3.86)+.099*pulse(t,3.59,3.72,4.21,6.67),.029*call-.049*gaze)
   lift=.392*pulse(t,.61,1.14,2.24,2.93)+.524*pulse(t,2.34,2.97,3.95,4.91)
   angle_of_prop=.039*call-.039*retry
   salute=.58*pulse(t,3.91,4.82,5.26,6.39)
   brow=.48*call+.96*retry
   smile=.54*retry+.334*gaze
   say=.74*pulse(t,.83,1.09,1.49,1.67)+.83*pulse(t,2.49,2.69,3.09,3.29)
   flutter=.233*call+.424*gaze
   # The bird stabilises on the moving wrist. Its turns, tail and saccades
   # still come from the live branch, rather than a rigid accessory.
   bend("bird_chest",.257*lift,.037*retry,-angle_of_prop)
   bend("bird_head",-.061*call+.039*retry,.186*call-.237*retry,-.134*retry)
 _phrase(t,s,yaw,pitch,tilt,eyes,lift,angle_of_prop,salute,brow,smile,say,flutter)
 if focus>.0:
  shift_on_page=scan_offset
  _fixate(focus,scan_offset)
 if narrow>.0:
  for suffix in ["l","r"]:
   var id=sk.find_bone("lid_upper_"+suffix)
   var aperture=sk.get_bone_rest(id).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(id))
   var room:=1.-smoothstep(.105,.344,aperture)
   bend("lid_upper_"+suffix,.118*narrow*room)
   bend("lid_lower_"+suffix,-.039*narrow*room)

func _phrase(t:float,s:float,yaw:float,pitch:float,tilt:float,eyes:Vector2,lift:float,angle_of_prop:float,salute:float,brow:float,smile:float,say:float,flutter:float):
 var rhythm:=sin(t*5.791+actor.offset)
 bend("spine_01",pitch*.053,yaw*.064,tilt*.06)
 bend("spine_02",pitch*.055,yaw*.052,tilt*.05)
 bend("spine_03",pitch*.07,yaw*.121,tilt*.137)
 bend("neck_01",pitch*.31,yaw*.306,tilt*.361)
 bend("head",pitch*.69,yaw*.694,tilt*.639)
 var free:="l" if s>0 else "r"
 var busy:="r" if s>0 else "l"
 bend("clavicle_"+busy,-.042*lift,.037*s*lift,-s*.036*lift)
 bend("upperarm_"+busy,-.105*lift,-.037*s*lift,-s*.027*lift)
 bend("lowerarm_"+busy,-.196*lift)
 bend("hand_"+busy,.129*lift,.143*s*lift,angle_of_prop)
 # Only the free hand opens. All finger chains holding objects retain their rest grip.
 bend("clavicle_"+free,-.058*salute,.054*s*salute,.015*s*salute)
 bend("upperarm_"+free,-.214*salute,.066*s*salute,s*.211*salute)
 bend("lowerarm_"+free,-(.69+.075*rhythm)*salute,-.052*s*salute,-s*.077*salute)
 bend("hand_"+free,.076*rhythm*salute,-s*.246*salute,.127*rhythm*salute)
 var j:=0
 for finger in ["index","middle","ring","pinky"]:
  bend(finger+"_01_"+free,-(.063-.017*j)*salute,.0,s*(.084-.037*j)*salute)
  j+=1
 var vowel:=say*clampf(.556+.343*sin(t*23.54)+.171*sin(t*13.377),0.,1.)
 bend("face_jaw",.084*vowel+.012*smile)
 bend("face_lip",-.044*vowel)
 var lid:=sk.find_bone("lid_upper_l")
 var blink:=clampf((sk.get_bone_rest(lid).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(lid))-.035)/.339,0.,1.)
 for k in ["l","r"]:
  var signum:=1. if k=="l" else -1.
  var suffix:=String(k)
  bend("eye_"+suffix,eyes.y,eyes.x)
  bend("lid_upper_"+suffix,(.288*eyes.y+.026*smile-.017*brow)*(1.-blink))
  bend("lid_lower_"+suffix,-.027*smile*(1.-blink))
  bend("face_brow_in_"+suffix,-.087*brow-.016*vowel,-.014*signum*smile)
  bend("face_brow_out_"+suffix,-.092*brow*(1.+.284*s*signum))
  bend("face_cheek_"+suffix,-.043*smile)
  bend("face_corner_"+suffix,-.081*smile-.028*vowel,signum*(.037*smile-.035*vowel))
  bend("face_ala_"+suffix,-.017*vowel-.007*smile)
 for i in 4:
  bend("hair_0"+str(i+1),.041*flutter*sin(t*7.7-.724*i),-.013*yaw,.053*flutter*sin(t*4.18-.611*i))


# Target a measured prop centre or the midpoint between the two eyes of
# the falcon. Allow the neck to follow while preserving lead-in eye saccades.
func _fixate(fade:float,shift:Vector3):
 sk.force_update_all_bone_transforms()
 var target:=interest()+shift
 var left:=sk.find_bone("eye_l")
 var right:=sk.find_bone("eye_r")
 var a:=sk.get_bone_global_pose(left)
 var b:=sk.get_bone_global_pose(right)
 var toward:=(target-(a.origin+b.origin)*.5).normalized()
 var correction:=Quaternion((a.basis.y+b.basis.y).normalized(),toward)
 var degrees:=maxf(.001,correction.get_angle())
 var nudge:=minf(.398/degrees,.712)*fade
 for pair in [["neck_01",.387],["head",.613]]:
  var idx:=sk.find_bone(pair[0])
  var par:=sk.get_bone_global_pose(sk.get_bone_parent(idx)).basis.orthonormalized()
  var r:=Quaternion.IDENTITY.slerp(correction,pair[1]*nudge)
  var local:=par.transposed()*Basis(r)*par
  sk.set_bone_pose_rotation(idx,(local.get_rotation_quaternion()*sk.get_bone_pose_rotation(idx)).normalized())
  sk.force_update_all_bone_transforms()
 var lid:=sk.find_bone("lid_upper_l")
 var cover:=clampf((sk.get_bone_rest(lid).basis.get_rotation_quaternion().angle_to(sk.get_bone_pose_rotation(lid))-.064)/.256,.0,1.)
 for side in ["l","r"]:
  var eye:="eye_"+String(side)
  var i:=sk.find_bone(eye)
  var frame:=sk.get_bone_global_pose(i)
  var ref:=sk.get_bone_rest(i).basis.get_rotation_quaternion()
  var parent:=sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
  var gaze:=Quaternion(frame.basis.y.normalized(),frame.origin.direction_to(target))
  var initial:=sk.get_bone_pose_rotation(i)
  var goal:=(parent.transposed()*Basis(gaze)*parent).get_rotation_quaternion()*initial
  var limit:=minf(1.,.298/maxf(.001,ref.angle_to(goal.normalized())))
  var aimed:=initial.slerp(ref.slerp(goal.normalized(),limit),.983*fade)
  sk.set_bone_pose_rotation(i,aimed.normalized())
  var rest_parent:Quaternion=actor._parent[eye]
  var pitch:=(rest_parent.inverse()*aimed*initial.inverse()*rest_parent).get_euler().x
  bend("lid_upper_"+String(side),.416*pitch*(1.-cover))

