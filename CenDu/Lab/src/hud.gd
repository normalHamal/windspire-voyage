extends Control
const Cat=preload("res://src/catalog.gd")
const FONT=preload("res://assets/Book.ttf")
const BOLD=preload("res://assets/Heavy.ttf")
const GOLD=Color("eac07f")
const ORANGE=Color("ec996c")
const PALE=Color("fff1d5")
const TEXT=Color("e4efeb")
const DIM=Color("a6b9bf")
const SEA=Color("79dccb")
const INK=Color("09191f")
const CARD=Color("0a1d25d4")
const EDGE=Color("e3ce9f4c")
var game
var hot=""
var items=[]
var slider:=Rect2()
var pointer:=Vector2(-1,-1)
var origin=Vector2.ZERO
var scale_ui=1.
var stamp=0.
func setup(app):
 game=app
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func font(text,x,y,s,c=TEXT,align=0,bold=false):
 var face=BOLD if bold else FONT
 var w=face.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,s).x
 draw_string(face,Vector2(round(x-w*align),y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,s,c)
 return w
func rect(x,y,w,h,c,outline=false):
 if outline:draw_rect(Rect2(x,y,w,h),c,false,1.,true)
 else:draw_rect(Rect2(x,y,w,h),c)
func line(x,y,xx,yy,c=EDGE,w=1.):
 draw_line(Vector2(x,y),Vector2(xx,yy),c,w,true)
func diamond(x,y,s,c,open=false):
 var pts=PackedVector2Array([Vector2(x,y-s),Vector2(x+s,y),Vector2(x,y+s),Vector2(x-s,y),Vector2(x,y-s)])
 if open:draw_polyline(pts,c,1.54,true)
 else:draw_colored_polygon(pts,c)
func crest(x,y,r):
 var o=Vector2(x,y)
 draw_arc(o,r*.96,0.,TAU,60,EDGE,1.34,true)
 for side in [-1,1]:
  for i in 3:
   var v=(.28-.241*i)*r
   var w=(.95-.12*i)*side*r
   draw_colored_polygon(PackedVector2Array([o+Vector2(r*.069*side,-v+.142*r),o+Vector2(w,-v-.322*r),o+Vector2(w*.721,-v-.012*r),o+Vector2(.116*side*r,-v+.311*r)]),GOLD)
 draw_colored_polygon(PackedVector2Array([o+Vector2(0,-.86*r),o+Vector2(.084*r,0),o+Vector2(0,.812*r),o+Vector2(-.084*r,0)]),GOLD)
 diamond(x,y,r*.16,SEA)
func badge(key,x,y,w,h,label,selected=false,plain=false,s=17):
 items.append([Rect2(x,y,w,h),key])
 var hover=key==hot
 if plain:
  if selected:line(x+1,y+h,x+w-1,y+h,GOLD,2.)
  if hover:rect(x,y,w,h,Color("caffe211"))
 else:
  rect(x,y,w,h,GOLD if selected else (Color("24424d") if hover else CARD))
  rect(x,y,w,h,GOLD if selected or hover else EDGE,true)
 font(label,x+w*.5,y+h*.5+s*.385,s,(GOLD if selected or hover else DIM) if plain else (INK if selected else PALE if hover else TEXT),.5,selected)
func locate(p):
 var q=(p-origin)/scale_ui
 for j in range(items.size()-1,-1,-1):
  if items[j][0].has_point(q):return items[j][1]
 return ""
func point(p):
 pointer=p;hot=locate(p)
func seek_ratio(p):
 return clampf(((p.x-origin.x)/scale_ui-slider.position.x)/slider.size.x,0.,1.)
func title():
 crest(77,58,29.)
 font("风 栖 遗 境",122,55,20,PALE,0,true)
 font("W I N D S P I R E",123,77,12,GOLD)
 line(50,104,372,104)
 diamond(50,104,3,GOLD)
 font("岑 渡",49,183,66,PALE,0,true)
 rect(252,134,35,59,Color("9f2926"))
 rect(255,137,29,53,Color("e1b382"),true)
 font("归",269.5,158,16,PALE,.5,true);font("汀",269.5,181,16,PALE,.5,true)
 font("C E N   D U    /    归汀巡剑",53,222,17,GOLD)
 font("七钟邮路的巡剑人  ·  佩剑「霰」",53,262,17,DIM)
func shelf():
 var group=Cat.group_for(game.clip)
 for i in 3:badge("group"+str(i),51+i*107,291,101,47,Cat.SHELVES[i],group==i,true,20)
 var row=0
 var entries=Cat.GROUPS[group]
 for k in entries:
  var x=51;var y=360+row*48
  var selected=game.clip==k
  var id="item"+str(row)
  var hover=hot==id
  items.append([Rect2(x,y,317,45),id])
  if selected or hover:
   rect(x,y,317,44,Color("285158c2") if selected else Color("233d4896"))
   rect(x,y,3,44,SEA if selected else GOLD)
  font("%02d"%(1+row),x+17,y+28,14,SEA if selected else DIM)
  font(Cat.TITLE[k],x+61,y+29,19,PALE if selected else TEXT,0,selected)
  font("%.2f s"%game.metadata[k].duration,x+300,y+28,15,SEA if selected else DIM,1)
  row+=1
 if group==1:
  line(52,685,368,685)
  font("三式可分别接入，或按整套播放。",53,720,16,DIM)
 elif group==2:
  line(52,545,368,545)
  font("受击后的恢复",53,588,18,GOLD,0,true)
  font("轻击偏肩，中击退步，重击单膝触地。",53,628,16,DIM)
  font("每一段都能回到待机。",53,662,16,DIM)
func inspector():
 badge("practice",1304,34,243,51,"进入试剑场     TAB",true,false,18)
 font("镜 头",1305,149,17,GOLD,0,true)
 font("C A M E R A",1547,149,13,DIM,1)
 for j in 4:badge("lens"+str(j),1305+125*(j%2),167+47*floori(j/2.),117,39,["全身","半身","面部","背面"][j],j==game.lens,false)
 badge("perform",1305,262,117,38,(game.acting.caption() if game.expression_enabled else "面部表演")+"   T",game.expression_enabled,false,16)
 badge("hair",1430,262,117,38,game.COIFFURES[game.coiffure]+"    K",game.coiffure==1,false,16)
 font("配 色",1305,327,17,GOLD,0,true)
 font("点击复制色值",1546,327,14,DIM,1)
 for j in 6:
  var entry=Cat.SWATCHES[j]
  var yy=344+j*36
  var hit_key="copy"+str(j)
  items.append([Rect2(1304,yy-3,243,36),hit_key])
  rect(1306,yy,33,26,Color(entry[1]))
  rect(1306,yy,33,26,GOLD if hot==hit_key else EDGE,true)
  font(entry[0],1353,yy+20,16,TEXT)
  font("#"+entry[1],1546,yy+19,15,GOLD if hot==hit_key else DIM,1)
 line(1305,571,1547,571)
 for j in 4:
  var yy=584+j*35;var id=["gaze","turn","bones","trail"][j]
  var active=[game.lens_gaze,game.turn,game.bones,game.trails][j]
  items.append([Rect2(1305,yy-2,241,34),id])
  diamond(1315,yy+15,7,SEA if active else DIM,not active)
  font(["注视镜头","自动环视","显示骨骼","显示剑轨"][j],1340,yy+21,17,SEA if active else GOLD if hot==id else DIM)
  font(["G","R","B","V"][j],1547,yy+21,16,GOLD if hot==id else DIM,1)

 badge("light",1305,730,241,34,"灯光   ·   "+game.studio.SETUPS[game.mood][0]+"     L",false,false,16)
 badge("help",52,735,203,29,"按键手册     F1",false,false,15)
func console():
 var data=game.metadata[game.clip]
 var n=data.ticks
 var t=clampf(game.tick/n,0.,1.)
 var pct=t*100
 var y=823
 rect(34,777,1532,95,Color("091920da"))
 line(34,777,1566,777)
 badge("play",53,802,86,44,"播放" if game.paused else "暂停",false,false,18)
 badge("loop",151,802,82,44,"循环",game.looping)
 var x=265.;var r=1210.
 font(game.clip,x,809,17,PALE,0,true)
 font(Cat.phase(game.clip,game.tick),x+194,809,16,SEA)
 font("%03d  /  %03d   帧    ·    %.2f s"%[roundi(game.tick),int(n),game.tick/30.],r,809,15,DIM,1)
 slider=Rect2(x,y-1,r-x,36)
 items.append([slider,"seek"])
 y=838
 rect(x,y-2,r-x,4,Color("40505b"));rect(x,y-2,(r-x)*t,4,GOLD)
 for j in range(1,int(n),5):
  var xx=x+(r-x)*j/n
  line(xx,y+9,xx,y+13,EDGE)
 for region in data.damage_windows:
  rect(x+(r-x)*region.on/n,y-9,(r-x)*(region.off-region.on)/n,3,ORANGE)
 for q in data.events.values():diamond(x+(r-x)*q/n,y,3,SEA)
 diamond(lerpf(x,r,t),y,8,PALE)
 for j in 4:badge("rate"+str(j),1236+78*j,802,73,44,["0.25×","0.5×","1×","1.5×"][j],j==game.rate,false,16)
func skeleton_marks():
 var skeleton=game.skeleton;var camera=game.camera
 for i in skeleton.get_bone_count():
  var j=skeleton.get_bone_parent(i)
  if j<1:continue
  var name=skeleton.get_bone_name(i)
  var a=skeleton.to_global(skeleton.get_bone_global_pose(i).origin)
  var b=skeleton.to_global(skeleton.get_bone_global_pose(j).origin)
  if camera.is_position_behind(a) or camera.is_position_behind(b):continue
  var p=(camera.unproject_position(a)-origin)/scale_ui
  var q=(camera.unproject_position(b)-origin)/scale_ui
  var c=GOLD if "hair" in name or "wind" in name or "skirt" in name or "tabard" in name else SEA
  if p.distance_to(q)<4.:continue
  draw_line(p,q,Color("06151dbb"),4.5,true)
  draw_line(p,q,c,1.75,true)
  draw_circle(p,3.,PALE)
func hud_practice():
 rect(43,37,402,79,CARD)
 crest(86,76,26.)
 font("归汀试剑场",128,71,23,PALE,0,true)
 font("命中  %02d      %s"%[game.hits,Cat.phase(game.clip,game.tick)],129,100,17,SEA)
 badge("help",1135,41,174,48,"手册   F1",false,false,17)
 badge("practice",1329,41,219,48,"返回观赏    TAB",false,false,18)
 if game.combo>0:
  rect(711,77,178,58,CARD)
  line(726,135,874,135,GOLD,2.)
  font("%d"%game.combo+"  连斩",800,117,30,GOLD,.5,true)
 rect(190,811,1220,57,CARD)
 font("WASD 移动     Shift 奔跑     C 下蹲     空格 跳跃     J 连按挥剑     K/L/I 受击     右键转向     R 复位",800,847,18,TEXT,.5)
func backing():
 var fog=Color("061116")
 for j in 28:
  var t=j/28.
  fog.a=.78*(1.-t)*(1.-t)
  rect(0,0,468.*(1.-t)+1,900,Color(fog,.014))
  rect(1600.-313.*(1.-t),0,313.*(1.-t),900,Color(fog,.012))
 var side=Color("06151bde")
 var clear=Color("06151b00")
 for strip in [[0,303,427],[1600,1292,1179]]:
  var a=strip[0];var b=strip[1];var c=strip[2]
  draw_polygon(PackedVector2Array([Vector2(a,0),Vector2(b,0),Vector2(c,0),Vector2(c,900),Vector2(b,900),Vector2(a,900)]),PackedColorArray([side,Color(side,.706),clear,clear,Color(side,.706),side]))
 draw_polygon(PackedVector2Array([Vector2(282,718),Vector2(1328,718),Vector2(1328,769),Vector2(282,769)]),PackedColorArray([clear,clear,Color(side,.697),Color(side,.697)]))
func _draw():
 if not is_instance_valid(game):return
 scale_ui=minf(size.x/1600.,size.y/900.)
 origin=(size-Vector2(1600,900)*scale_ui)*.5
 draw_set_transform(origin,0.,Vector2.ONE*scale_ui)
 items.clear()
 if game.booklet:
  manual();return
 if game.bones:skeleton_marks()
 if game.minimal:
  if game.notice_left>0.:rect(573,35,454,47,CARD);font(game.notice,800,66,18,PALE,.5,true)
  return
 if game.practice:
  hud_practice()
 else:
  backing();title();shelf();inspector();console()
  if game.expression_enabled and game.acting.speaking():
   var verse:String=game.acting.line()
   if not verse.is_empty():
    var w:=FONT.get_string_size(verse,HORIZONTAL_ALIGNMENT_LEFT,-1,23).x+60.
    rect(820.-w*.5,660.,w,50.,CARD)
    rect(820.-w*.5,660.,w,50.,EDGE,true)
    font(verse,820.,693.,23,PALE,.5)
  font("拖动环视    右键平移    滚轮缩放    P 截图    H 隐藏界面    F 全屏    M "+("开声音" if game.sound.muted else "静音"),798,754,15,DIM,.5)
 if game.notice_left>0.:
  rect(573,35,454,47,CARD)
  font(game.notice,800,66,18,PALE,.5,true)

func manual():
 rect(0,0,1600,900,Color("03090eca"))
 rect(201,81,1198,736,Color("0b1e26fa"))
 rect(201,81,1198,736,EDGE,true)
 crest(271,149,33.)
 font("演武场手册",332,154,34,PALE,0,true)
 font("C E N   D U     /     C O N T R O L S",333,181,14,GOLD)
 badge("help",1180,123,166,56,"关闭    F1",true,false,18)
 line(254,216,1346,216)
 var mode=game.practice
 var gallery=[
  ["按住左键拖动","环视人物，双击还原镜头"],
  ["右键拖动   /   滚轮","平移镜头或缩放"],
  ["C   /   L   /   G","切换取景、灯光或镜头注视"],
  ["空格   /   回车","播放与暂停，或从头播放"],
  ["←   /   →","逐帧查看，拖动下方时间轴定位"],
  ["[   /   ]","切换上一段或下一段动作"],
  ["数字键 1  至  8","选择左侧列表中的动作"],
  ["J   /   R","三式连斩，或开关自动环视"],
  ["手柄","右摇杆环视，左摇杆缩放"],
  ["方向键左右   /   A","切动作，或播放与暂停"]]
 var field=[
  ["W A S D   /   Shift","移动，按住加速奔跑"],
  ["右键拖动   /   滚轮","转动视角或调节跟随距离"],
  ["C   /   空格","下蹲或起身，跳跃"],
  ["左键   /   J","连按接下一剑，按住 J 连续出招"],
  ["K   /   L   /   I","体验轻击、中击或重击受身"],
  ["R","回到铜靶前，重置命中计数"],
  ["手柄","左摇杆移动，推到底奔跑"],
  ["右摇杆   /   A","转向或跳跃"],
  ["X   /   Y","挥剑或下蹲"],
  ["方向键 左 上 右 下","三档受击，或重置试剑场"]]
 var common=[
  ["Tab   /   手柄 Start","在观赏与试剑之间切换"],
  ["H   /   F","隐藏界面或切换全屏"],
  ["B   /   V","显示骨骼或剑轨"],
  ["P   /   O","保存无界面截图或打开相册"],
  ["M","开启或关闭声音"],
  ["Esc","关闭手册、退出试剑或还原视角"],
  ["手柄 LB   /   RB","显示骨骼或剑轨"],
  ["手柄 View","打开或关闭手册"]]
 for i in 2:
  var rows=(field if mode else gallery) if i==0 else common
  var x=255+558*i
  font(("试剑场" if mode else "角色观赏") if i==0 else "通用操作",x,267,20,GOLD,0,true)
  for j in rows.size():
   var e=rows[j]
   var y=317+j*44
   font(e[0],x,y,17,SEA)
   font(e[1],x+200,y,17,TEXT)
 if not mode:font("T / Y 或十字键上下换神情。首次按 Y 看带信，按 K 换发。",783,727,16,DIM)
 else:font("剑刃扫到铜靶才计一次命中。按住 J 即可演练全套。",812,727,16,DIM)

