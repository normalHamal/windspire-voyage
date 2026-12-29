## 带信 · A short, silent acting study for Cen Du. Rests are part of the score.
## Columns are cue time, jaw in degrees, upper roll lift, horizontal smile,
## lip protrusion and lower lip catch. All translations use millimetres.
extends RefCounted
const CYCLE:=7.8
const LINES=["把信给我吧。","风一来，咱们就出发。"]
const KEYS=[
 [0.,.0,-.06,.0,.0,.0],
 [.46,.74,.11,.02,.11,.04], # intake
 [.626,-.07,-.27,.26,.16,.15],
 [.718,-.04,-.19,.23,.27,.19], # b
 [.861,4.45,.7,.36,.14,.18], # 把
 [1.003,1.12,.53,1.04,.04,.0],
 [1.128,1.53,1.04,1.91,-.01,-.06], # 信
 [1.279,1.09,.36,1.37,.14,.01],
 [1.409,3.35,.67,.77,.04,-.03], # 给
 [1.525,1.94,.61,1.64,.18,.0],
 [1.644,1.32,-.24,-5.67,3.12,1.78], # w
 [1.81,3.13,.09,-3.24,2.44,1.31], # 我
 [1.949,-.086,-.339,-.11,.46,.31],
 [2.016,-.083,-.197,.08,.34,.28], # b
 [2.176,3.89,.68,.68,.0,.11], # 吧
 [2.328,2.14,.37,.95,.0,.09],
 [2.529,.17,.024,1.03,.0,.0],
 [2.847,.0,-.08,.81,.07,.05],
 [3.131,.87,.89,.51,.0,-1.37], # f
 [3.292,2.89,.54,.72,.1,-.16], # 风
 [3.432,1.1,.1,.87,.12,-.02],
 [3.572,1.62,1.04,2.28,.0,.0], # 一
 [3.722,1.28,.31,1.19,.0,.0],
 [3.847,4.36,.861,.64,.06,.18], # 来
 [4.024,1.73,.47,1.58,.02,.09],
 [4.192,.47,.056,.73,.01,.1],
 [4.405,1.19,.78,1.11,.08,-.15], # z
 [4.528,3.67,.64,.83,.04,.0], # 咱
 [4.682,-.045,-.284,.12,.43,.16],
 [4.76,-.084,-.196,-.12,.62,.22], # m
 [4.877,2.41,.28,.43,.37,.1], # 们
 [5.004,1.23,.66,1.34,.1,.0],
 [5.168,1.77,-.09,-5.36,2.91,1.73], # 就
 [5.304,1.38,.18,-2.91,2.0,1.3],
 [5.488,1.92,-.32,-6.12,3.08,2.0], # 出
 [5.648,.91,.96,.06,.02,-1.27], # f
 [5.83,4.88,.87,.75,.0,.02], # 发
 [5.986,3.72,.58,.66,.01,.06],
 [6.213,.93,.17,.88,.0,.0],
 [6.46,.0,-.073,1.22,.0,.0],
 [6.92,-.02,-.067,1.27,.0,.0],
 [7.68,.0,-.06,.0,.0,.0],
 [CYCLE,.0,-.06,.0,.0,.0]]
static func timing(t:float)->String:
 if t>.445 and t<2.864:return LINES[0]
 if t>2.978 and t<6.534:return LINES[1]
 return ""
static func sample(t:float)->PackedFloat32Array:
 var j:=1
 while j<KEYS.size()-1 and t>KEYS[j][0]:j+=1
 var a:Array=KEYS[j-1]
 var b:Array=KEYS[j]
 var f:float=clampf((t-a[0])/(b[0]-a[0]),.0,1.)
 var w:=f*(.27+.73*f*(3.-2.*f))
 var out=PackedFloat32Array()
 out.resize(10)
 for k in 5:out[k]=lerpf(a[k+1],b[k+1],w)
 out[5]=smoothstep(.76,1.55,t)-smoothstep(2.87,3.34,t)+1.42*(smoothstep(5.43,6.32,t)-smoothstep(6.98,7.77,t))
 out[6]=smoothstep(.25,.74,t)-smoothstep(1.47,2.1,t)+.72*(smoothstep(2.69,3.34,t)-smoothstep(4.33,4.73,t))
 out[7]=smoothstep(.14,.53,t)-smoothstep(.59,1.24,t)+.37*(smoothstep(4.23,4.66,t)-smoothstep(5.64,6.43,t))
 out[8]=smoothstep(2.37,2.94,t)-smoothstep(3.21,4.1,t)
 out[9]=smoothstep(4.68,5.68,t)-smoothstep(6.27,7.42,t)
 return out
static func perform(name:String,l:Vector3,r:Vector3,c:PackedFloat32Array)->Array:
 var side:=1. if name.ends_with("_l") else -1.
 if name=="face_jaw":
  r.x+=c[0]
  l.z+=c[4]
 elif name=="face_lip":
  l.y+=c[1]
  l.z+=c[3]
  r.x-=c[1]*.731
 elif name.begins_with("face_corner"):
  l+=Vector3(c[2]*side,-.192*c[0]+(.98+.17*side)*c[5]-.081*c[3],-.23*c[2]+.606*c[3])
 elif name.begins_with("face_cheek"):
  l+=Vector3(side*.225,.88,.31)*c[5]
 elif name.begins_with("face_brow_in"):
  l+=Vector3(side*.146,1.28+.241*side,-.116)*c[6]
 elif name.begins_with("face_brow_out"):
  l.y+=c[6]*(.81+.36*side)
 elif name.begins_with("lid_lower"):
  r.x-=c[5]*.714
 elif name.begins_with("lid_upper"):
  r.x+=.709*c[5]-.79*c[6]
 elif name=="head":
  r+=Vector3(2.63*c[7]-1.27*c[6]+1.62*c[9],-5.71*c[8]+.72*c[9],-1.55*c[5]+2.28*c[8])
 return [l,r]

