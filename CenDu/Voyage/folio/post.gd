## A single table, five moving exhibits, seven letters. No changes to quest flags.
extends RefCounted
const Story=preload("res://core/chronicle.gd")
const Props=preload("res://postbag/postbag.gd")
const Garment=preload("res://world/performer.gd")
const DESK="res://waystation/Waystation.glb"
const GLOW="res://prologue/lantern.gdshader"
const ORDER=["post_satchel","post_crane","mail_haven","mail_court","mail_fen","mail_kiln","mail_bell","mail_keep","mail_spire","post_table","post_dial","post_lamp"]
const OBJECTS={
 "post_satchel":["归汀邮袋","油布  /  旧铜","长风驿","邮袋送到初风台时还在滴水。乔翎解开铜扣，七封信上，都写着同一个人的名字。","先转铜扣，皮带才能从扣眼里退出来。七颗铜钉沿着小船的外圈排开。",""],
 "post_crane":["回信白鸟","第一封回信","长风驿","家里有人远行，留下的人就把第一封回信折成白鸟。鸟头向海，替尚未归来的人认路。","阿禾怕鸟喙太尖，扎破收信人的手，就把它按平了。顺着翅上的折痕，还能认出几个字。",""],
 "post_table":["分风案","归汀北码头","长风驿","驿舟靠岸，先分清来风，再分信。案上留着一块空地方，正好放得下刚送到的湿邮袋。","两只信格藏在案板下。纸卷放在提灯旁，砚台和笔架在另一头。",""],
 "post_dial":["认汀盘","七地刻印","长风驿","海上看不见岸时，领航人把认汀盘放平。针尖停住，才轮到下一位报出地名。","七个小印沿盘面排开。转针时多看一眼，它会先越过刻线，再轻轻退回来。",""],
 "post_lamp":["驿舟提灯","铜架  /  灯纸","长风驿","天黑后，归来的驿舟先认出岸上的灯。灯下有人在写信，纸上的鸟影便停在那人手边。","隔着灯纸看，鸟影落在细细的铜条之间。把灯转到一边，便能看清提环的接头。",""]}
const NOTES={
 "haven":["归汀北码头","北码头晒盐户的女儿阿禾寄来一封信。纸角夹着盐晶，水迹还没干。","青色封蜡上是一只折纸鸟。信角的水纹下，还留着一圈深色的水痕。"],
 "court":["归汀公堂","公堂只剩最后一盏灯。曾经亲手做过七根钟舌的人，请领航人替他出庭。","灯印旁边，三枚指纹压在信背上。最小的那一枚，来自站在灯后的孩子。"],
 "fen":["七一号药船","大雾里，船长让阿蒲每过一里就在绳上打一个结。第六十一个结下，水里还有灯。","苇舟印下有个浅浅的圆。把信翻过来，能分清压在纸里的船号。"],
 "kiln":["归汀下厂","交班前，掌火的老匠发现钟模里多了一行倒写的名字。天一亮，他就请人把炉火停了。","红印像一团火。纸背上还有一只手留下的黑印，指缝藏着一点没化完的雪。"],
 "bell":["归汀升降井","井下炊事班的六个人合写了这封信。十二声钟响过，他们又在铁门上敲了一下。","铜钟印下藏了十三道短线。信角后来添了一句小字，告诉哥哥馒头到了。"],
 "keep":["归汀旧营","发甲那天，李杏的弟弟钻进她的盔甲里，从胸甲里面大声报出了自己的名字。","蓝色的隼印，旧旗留下的一排针孔。两个孩子的身高，还记在拆开的布边。"],
 "spire":["归汀听潮台","听潮台寄来的信没有日期。守谱人把一段空白留给了船长，等他自己决定怎么唱。","紫色天轮留出一格空位。翻到背面，在纸上的水痕旁，还有一行很淡的字。"]}
static func entry(k:String)->Array:
 if OBJECTS.has(k):return OBJECTS[k]
 var id=k.trim_prefix("mail_")
 var note=NOTES[id]
 return [Story.LETTERS[id][0],note[0],Story.AREAS[id].title,note[1],note[2],""]

const TAB_X=[-.0701,.0549,-.0461,.0431,-.0239,.0217,-.0037]
const LENSES={
 "post_satchel":["邮袋","铜扣","袋口"],
 "post_crane":["白鸟","折痕","短喙"],
 "post_table":["全案","案面","信格"],
 "post_dial":["全盘","刻印","针尖"],
 "post_lamp":["提灯","鸟影","提环"]}
const SCALE={"post_satchel":4.17,"post_crane":7.5,"post_table":.964,"post_dial":7.93,"post_lamp":3.37}
const TIMES={"post_satchel":3.31,"post_crane":.982,"post_table":.963,"post_lamp":.422}
var code:String
var root:Node3D
var letter:MeshInstance3D
var mail:Dictionary={}
var packet:Props
var dove:Node3D
var wing:Node3D
var parts:Node3D
var index:int
var needle:Node3D
var dial_origin:=.0
var lamp:MeshInstance3D
var bulb:OmniLight3D
var off:StandardMaterial3D
var on:Material
var drawers:Array[Node3D]=[]
var amount:=.0
var end:=.0
var travel:=.0
var source:=.0
var region:=0
var powered:=false

func looks()->Array:
 if letter:return ["信背","封蜡","旧痕"] if end>.5 else ["信封","手书","信角"]
 return LENSES[code]

func caption()->String:
 if letter:return "翻回正面" if end>.5 else "翻看信背"
 match code:
  "post_satchel":return "收信合袋" if end>.5 else "开袋取信"
  "post_crane":return "展开纸翼" if end>.5 else "收起纸翼"
  "post_table":return "关上信格" if end>.5 else "打开信格"
  "post_dial":return "转动指针"
 return "点灯" if end>.5 else "熄灯"

func setup(parent:Node3D,id:String,archive:Dictionary)->bool:
 code=id
 root=parent
 root.scale=Vector3.ONE*float(SCALE.get(code,8.12))
 if id.begins_with("mail_"):
  root.position.y=1.011
  mail=archive
  if mail.is_empty():
   # Hold only the seven meshes while leafing through the letters. No duplicated
   # textures, skinning or side effects on the bag used by the actual prologue.
   var bag:Node3D=load("res://postbag/Postbag.glb").instantiate()
   for district in Props.IDS:
    var title="Main" if district=="haven" else district.capitalize()
    var paper:=bag.find_child(title,true,false) as MeshInstance3D
    if not paper:
     bag.free()
     return false
    mail[district]=paper.mesh
   bag.free()
  var key:=id.trim_prefix("mail_")
  index=Props.IDS.find(key)
  letter=MeshInstance3D.new()
  root.add_child(letter)
  letter.mesh=mail[key]
  letter.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  prepare_paper(letter)
  return true
 if code in ["post_table","post_lamp","post_dial"]:
  if not mount():return false
 if code in ["post_table","post_satchel","post_crane"]:
  packet=Props.new()
  root.add_child(packet)
  if code!="post_crane":packet.setup(false)
  if code!="post_satchel":
   dove=packet.add_bird()
   wing=dove.find_child("Wing_Right",true,false)
   dove.position.y=.0001
  if code=="post_table":
   packet.satchel.position=Vector3(-.072,.86,.011)
   packet.satchel.rotation.y=-.137
   dove.position=Vector3(.246,.8601,-.021)
   dove.rotation.y=-1.037
  for m in packet.find_children("*","MeshInstance3D",true,false):prepare_paper(m)
 tick(.0,.0)
 return true

func prepare_paper(m:MeshInstance3D):
 # Do not mutate a material shared with cinematics or with another viewport.
 var original:=m.mesh.surface_get_material(0) as StandardMaterial3D
 if not original:return
 var surface:=original.duplicate(false) as StandardMaterial3D
 surface.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
 surface.normal_scale=.566
 if m.name in ["Main","Court","Fen","Kiln","Bell","Keep","Spire"] or m==letter:
  surface.albedo_color=Color(.825,.825,.825)
 elif m.name not in ["Oilskin","Mantle","Catch"]:
  surface.albedo_color=Color(.704,.704,.704)
 m.material_override=surface

func mount()->bool:
 if not ResourceLoader.exists(DESK):return false
 parts=load(DESK).instantiate()
 root.add_child(parts)
 var base:=parts.find_child("Soundings*",true,false) as Node3D
 var frame:=parts.find_child("Lightkeeper*",true,false) as Node3D
 if not base or not frame:return false
 var origin:=base.position if code=="post_dial" else frame.position
 for child in parts.get_children():
  if not child is MeshInstance3D:continue
  var prefix:=String(child.name).get_slice(" • ",0)
  if code=="post_dial" and prefix not in ["Soundings","Intaglio","Northwind"]:
   child.free()
   continue
  if code=="post_lamp" and prefix not in ["Lightkeeper","Window paper","Sparrows","Lamplight"]:
   child.free()
   continue
  if code!="post_table":child.position-=origin
  match prefix:
   "Northwind":
    needle=child
    dial_origin=needle.rotation.y
   "Lamplight":lamp=child
   "LeftPost","RightPost":drawers.append(child)
 Garment.prepare(parts)
 if code=="post_table" and drawers.size()!=2:return false
 if code!="post_lamp" and not needle:return false
 if code=="post_dial":return true
 if not lamp:return false
 off=StandardMaterial3D.new()
 off.albedo_color=Color("9d7955")
 off.roughness=.861
 off.cull_mode=BaseMaterial3D.CULL_DISABLED
 if ResourceLoader.exists(GLOW):
  var paper:=ShaderMaterial.new()
  paper.shader=load(GLOW)
  on=paper
 else:
  var ember:=off.duplicate() as StandardMaterial3D
  ember.emission_enabled=true
  ember.emission=Color("ff983e")
  on=ember
 bulb=OmniLight3D.new()
 parts.add_child(bulb)
 bulb.position=lamp.position+Vector3.UP*.141
 bulb.omni_range=.561*root.scale.x
 bulb.light_color=Color("ffae62")
 return true

func play():
 source=amount
 if code=="post_dial":
  region=(region+1)%7
  end+=TAU/7.
  travel=.0
 else:end=1.-end

func tick(dt:float,t:float):
 if code=="post_dial":
  travel=minf(1.,travel+dt/.77)
  amount=lerpf(source,end,smoothstep(.0,.746,travel)*1.082-.082*smoothstep(.714,1.,travel))
 else:amount=move_toward(amount,end,dt/float(TIMES.get(code,.677)))
 var w:=smoothstep(.0,1.,amount)
 if letter:
  letter.rotation.y=PI*w
  letter.position=Vector3(.0,.006*sin(PI*w),.017*sin(PI*w))
  return
 if needle:needle.rotation.y=dial_origin+amount
 if lamp:
  var strength:=1.-w if code=="post_lamp" else 1.
  var enable:=strength>.347
  if enable!=powered:
   powered=enable
   lamp.material_override=on if powered else off
  if on is ShaderMaterial:on.set_shader_parameter("clock",t)
  else:on.emission_energy_multiplier=.843+.181*sin(3.59*t)+.055*cos(11.61*t)
  bulb.light_energy=.055*root.scale.x*root.scale.x*strength*(.881+.067*sin(13.3*t)+.047*cos(4.9*t))
 match code:
  "post_satchel":
   packet.pose(clampf(amount*1.83889,.0,1.),clampf((amount-.62437)*2.92,.0,1.))
  "post_crane":packet.fly(1.-w,t*TAU/1.82)
  "post_table":
   packet.fly(.145+.047*sin(t*2.17),t*2.82)
   drawers[0].position.z=.321+.219*smoothstep(.0,.774,amount)
   drawers[1].position.z=.321+.156*smoothstep(.271,1.,amount)

# Local targets in metres. Each preset has its own azimuth and inclination.
func local_lens(which:int)->Array:
 var w:=smoothstep(.0,1.,amount)
 if letter:
  if which==1:
   var c:=Vector3(-.011,.005,.001).lerp(Vector3(.0,-.0069,-.0037),w)
   return [letter.transform*c,lerpf(.174,.083,w)+.132*sin(PI*w),-6.,5.]
  if which==2:
   var corner=Vector3(TAB_X[index],.045,.001)
   var backs=[Vector3(-.043,-.032,-.001),Vector3(-.008,.006,-.001),Vector3(.038,-.018,-.001),Vector3(.017,.002,-.001),Vector3(-.013,-.027,-.001),Vector3(.059,.002,-.001),Vector3(.034,-.039,-.001)]
   return [letter.transform*corner.lerp(backs[index],w),lerpf(.060,.133,w)+.097*sin(PI*w),11.,8.]
  return [Vector3.ZERO,.242,-5.,5.]
 match code:
  "post_satchel":
   var lift:=smoothstep(.199,.451,amount)
   var rise:=smoothstep(.623,1.,amount)
   if which==1:return [Vector3(.0,.075,.069),.161,-14.,9.]
   if which==2:return [Vector3(.0,.138,.013).lerp(Vector3(-.007,.212,.036),rise),lerpf(.369,.242,rise),8.,43.]
   return [Vector3(.0,.082+.096*lift,.0),.426+.219*lift,-18.,19.]
  "post_crane":
   if which==1:
    var track:=root.to_local(wing.to_global(Vector3(.034,.013,-.028)))
    return [track,.122,31.,69.]
   if which==2:return [Vector3(.0,.067,.058),.081,67.,18.]
   return [Vector3(.0,.044+.012*w,-.01),lerpf(.283,.216,w),-29.,37.]
  "post_table":
   if which==1:return [Vector3(-.027,.917,.019),1.806,-19.,47.]
   if which==2:return [Vector3(-.107,.749,.301+.16*w),1.211,14.,19.]
   return [Vector3(.0,.577,.043),2.507,-16.,18.]
  "post_dial":
   if which==1:return [Vector3(.0,.018,.0),.244,-16.,77.]
   if which==2:return [needle.transform*Vector3(.0,.0,-.041),.118,12.,48.]
   return [Vector3(.0,.013,-.015),.361,13.,61.]
  "post_lamp":
   if which==1:return [Vector3(.0,.159,.0),.231,-8.,3.]
   if which==2:return [Vector3(.0,.295,.0),.236,39.,19.]
 return [Vector3(.0,.172,.0),.613,19.,9.]

func look(which:int)->Array:
 var f:=local_lens(which)
 f[0]=root.to_global(f[0])
 f[1]*=root.scale.x
 return f

