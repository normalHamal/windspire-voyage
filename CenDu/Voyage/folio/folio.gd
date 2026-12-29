## Book of forms. One full-window 3D viewport, one set of drawing and mouse
## rectangles, and no dependency on save data or the current journey.
extends "res://ui/ink.gd"
const Stage=preload("res://folio/viewer.gd")
const Catalog=preload("res://folio/catalog.gd")
var exhibit=Stage.new()
var shelves=Catalog.racks()
var indices:=[0,0,0,0,0,0,0]
var section:=0
var handoff
var card:Array
var hot:=""
var hit:Dictionary={}
var holder:=Vector2.ZERO
var factor:=1.
var pointer:=Vector2(-30,-30)
var grip:=0
var using_pad:=false
var fitting:=false
const Wardrobe=preload("res://world/rig_budget.gd")
func portrait():
 if exhibit.code!="hero":return
 fitting=true
 exhibit.frame(2,true)
 exhibit._default_span=.494
 exhibit._aim.y+=.0142
 exhibit._target=exhibit._aim
 exhibit._angle=deg_to_rad(-17.5)
 exhibit._pitch=.018
 exhibit._span=exhibit._default_span
 exhibit.advance(.0)
 queue_redraw()
var active_id:=-1
var axes:Dictionary={}
var origin:=Vector2.ZERO
var birth:=.0
var _chapter_names:=[]
var mounted_at:=0
func setup(app):
 mounted_at=Engine.get_process_frames()
 handoff=app
 mouse_filter=MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 using_pad=app.ports.last>=0
 add_child(exhibit)
 reshape()
 exhibit.setup(dimensions())
 change(0,0,true)
func dimensions()->Vector2i:
 var px:=get_window().size
 if px.x<=0 or px.y<=0:px=Vector2i(size)
 var scale0=clampf(1728./maxi(1,px.x),1.,1.46)
 var w=clampi(roundi(px.x*scale0),960,2560)
 var h=clampi(roundi(w*size.y/maxf(size.x,1.)),448,1800)
 if handoff and handoff.opts.get("quality",1)==0:
  w=mini(1460,w)
  h=roundi(w*size.y/maxf(size.x,1.))
 return Vector2i(w,h)
func reshape():
 size=get_viewport().get_visible_rect().size
 factor=minf(size.x/1600.,size.y/900.)
 origin=(size-Vector2(1600.,900.)*factor)*.5
 if exhibit.is_inside_tree():exhibit.size=dimensions()
 queue_redraw()
func depart():
 if fitting and handoff:Wardrobe.style=handoff.opts.hair
 cancel()
 handoff=null
 hide()
 # A pair of key/button events can open and close the studio in one
 # input batch. Let GLES finish the first texture upload before freeing
 # the mesh. The viewport is already invisible to the player.
 if Engine.get_process_frames()<=mounted_at+1 and DisplayServer.get_name()!="headless":
  await get_tree().process_frame
  if not is_inside_tree():return
  await get_tree().process_frame
  if not is_inside_tree():return
 exhibit.wipe()
 queue_free()
func cancel():
 axes.clear()
 active_id=-1
 grip=0
func ui(key:="tick"):
 if handoff:handoff.mix.ui(key)
func rotate_page(amount:int):
 var n=posmod(section+amount,shelves.size())
 change(n,indices[n])
func change(which:int,idx:int,immediate:=false):
 section=posmod(which,shelves.size())
 var shelf=shelves[section]
 if shelf.is_empty():return
 indices[section]=posmod(idx,shelf.size())
 var id=shelf[indices[section]]
 card=Catalog.entry(id)
 exhibit.select(id,section)
 _chapter_names.clear()
 for n in shelf:_chapter_names.append(Catalog.entry(n)[0])
 birth=.0 if not immediate else .19
 grip=0
 hit.clear()
 if not immediate:ui("page")
 queue_redraw()
func perform(command:String):
 if command=="":return
 if command=="back":
  if exhibit.clean:
   exhibit.clean=false;ui()
  else:handoff.back()
  return
 if command.begins_with("part"):
  var n=int(command.trim_prefix("part"))
  change(n,indices[n])
  return
 if command.begins_with("pick"):
  change(section,int(command.trim_prefix("pick")))
  return
 if command=="prev" or command=="next":
  change(section,indices[section]+(-1 if command=="prev" else 1))
  return
 if command in ["section_up","section_down"]:
  rotate_page(-1 if command=="section_up" else 1)
  return
 match command:
  "home":exhibit.orbit=false;exhibit.home()
  "view":exhibit.frame(exhibit.mode+1)
  "orbit":exhibit.orbit=not exhibit.orbit
  "light":exhibit.atmosphere(exhibit.light_id+1)
  "gaze":
   if section==2 and exhibit.can_try():exhibit.try_kit()
   elif exhibit.can_dye():exhibit.change_dye()
   elif exhibit.botany:exhibit.botany.blowing=not exhibit.botany.blowing
   elif exhibit.flight:exhibit.flight.slow=not exhibit.flight.slow
   elif section==0:exhibit.gaze=not exhibit.gaze
   else:return
  "hair":
   if exhibit.code!="hero" or not handoff or not handoff.has_method("adjust"):return
   if fitting:
    Wardrobe.style=1-Wardrobe.style
    ui("tick")
   else:handoff.adjust(handoff.menu.setting("hair"),1)
   exhibit.restyle()
   queue_redraw()
   return
  "pose":exhibit.trigger()
  "feeling":exhibit.express(1)
  "previous_face":exhibit.express(-1)
  "letter":
   if exhibit.code!="hero" or exhibit.beat>=.0:return
   if exhibit.mode==3:exhibit.frame(2)
   exhibit.express(exhibit.acting.options()-1-exhibit.acting.state)
  "pause":exhibit.frozen=not exhibit.frozen
  "clean":exhibit.clean=not exhibit.clean;hot=""
  "further":exhibit.magnify(1.138)
  "closer":exhibit.magnify(1./1.138)
  "glance":exhibit.frame(2 if section<2 else 1)
  "body":exhibit.frame(0)
  _:return
 if command not in ["closer","further"]:ui("page" if command=="pose" else "tick")
 queue_redraw()
func at(point:Vector2)->String:
 if exhibit.clean:return ""
 for name0 in hit:
  if hit[name0].has_point(point):return name0
 return ""
func keyboard(code:Key)->String:
 match code:
  KEY_ESCAPE,KEY_BACKSPACE:return "back"
  KEY_LEFT,KEY_A:return "prev"
  KEY_RIGHT,KEY_D:return "next"
  KEY_UP,KEY_W,KEY_EQUAL,KEY_KP_ADD:return "closer"
  KEY_DOWN,KEY_S,KEY_MINUS,KEY_KP_SUBTRACT:return "further"
  KEY_Q:return "section_up"
  KEY_E:return "section_down"
  KEY_TAB,KEY_V:return "view"
  KEY_F,KEY_ENTER:return "pose"
  KEY_Z:return "orbit"
  KEY_K:return "hair" if exhibit.code=="hero" else ""
  KEY_Y:return "letter" if exhibit.code=="hero" else ""
  KEY_G:return "gaze"
  KEY_C:return "feeling"
  KEY_SPACE:return "pause"
  KEY_R,KEY_HOME:return "home"
  KEY_L:return "light"
  KEY_H:return "clean"
  KEY_1:return "part0"
  KEY_2:return "part1"
  KEY_3:return "part2"
  KEY_4:return "part3"
  KEY_5:return "part4"
  KEY_6:return "part5"
  KEY_7:return "part6"
 return ""
func pad_button(idx:int)->String:
 match idx:
  JOY_BUTTON_DPAD_LEFT:return "prev"
  JOY_BUTTON_DPAD_RIGHT:return "next"
  JOY_BUTTON_DPAD_UP:return "feeling" if exhibit.code=="hero" else "closer"
  JOY_BUTTON_DPAD_DOWN:return "previous_face" if exhibit.code=="hero" else "further"
  JOY_BUTTON_LEFT_SHOULDER:return "section_up"
  JOY_BUTTON_RIGHT_SHOULDER:return "section_down"
  JOY_BUTTON_A:return "pose"
  JOY_BUTTON_B:return "back"
  JOY_BUTTON_X:return "view"
  JOY_BUTTON_Y:return "light"
  JOY_BUTTON_START:return "pause"
  JOY_BUTTON_BACK:return "clean"
  JOY_BUTTON_LEFT_STICK:
   if exhibit.code=="hero" and exhibit.mode==4:return "hair"
   return "gaze" if section==0 or exhibit.botany or exhibit.can_try() or exhibit.can_dye() else "orbit"
  JOY_BUTTON_RIGHT_STICK:return "home"
 return ""
func handle(e:InputEvent):
 if not handoff:return
 if e is InputEventMouseMotion:
  using_pad=false
  var point=(e.position-origin)/factor
  if grip!=0:
   var d=point-holder
   if grip==MOUSE_BUTTON_LEFT:exhibit.turn(d)
   else:exhibit.slide(d)
  holder=point
  var tag=at(point)
  if tag!=hot:
   if tag!="":ui()
   hot=tag
  pointer=point
 elif e is InputEventMouseButton:
  using_pad=false
  if not e.pressed:
   if grip==e.button_index:grip=0
   return
  holder=(e.position-origin)/factor
  pointer=holder
  match e.button_index:
   MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
    var power=(1. if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.)*clampf(e.factor,.221,4.)
    exhibit.magnify(pow(1.129,power))
   MOUSE_BUTTON_LEFT:
    var tag=at(holder)
    if not tag.is_empty():perform(tag)
    elif e.double_click:perform("view")
    else:grip=MOUSE_BUTTON_LEFT
   MOUSE_BUTTON_RIGHT,MOUSE_BUTTON_MIDDLE:grip=e.button_index
 elif e is InputEventKey and e.pressed:
  using_pad=false
  var cmd=keyboard(e.keycode if e.keycode!=KEY_NONE else e.physical_keycode)
  if not e.echo or cmd in ["prev","next","closer","further"]:perform(cmd)
 elif e is InputEventJoypadButton and e.pressed:
  using_pad=true
  if e.device!=active_id:axes.clear()
  active_id=e.device
  hot=""
  perform(pad_button(e.button_index))
 elif e is InputEventJoypadMotion:
  var dead=handoff.opts.get("deadzone",.21)
  if e.device!=active_id and absf(e.axis_value)<=dead:return
  if e.device!=active_id:axes.clear()
  active_id=e.device
  axes[e.axis]=signf(e.axis_value)*maxf(.0,(absf(e.axis_value)-dead)/(1.-dead))
  if absf(e.axis_value)>dead:
   using_pad=true;hot=""
 elif e is InputEventPanGesture:
  exhibit.magnify(pow(1.081,clampf(e.delta.y,-4.,4.)))
 elif e is InputEventMagnifyGesture:
  exhibit.magnify(1./maxf(.11,e.factor))
func tick(dt:float):
 if active_id>=0 and not axes.is_empty():
  var rot=Vector2(axes.get(JOY_AXIS_RIGHT_X,0.),axes.get(JOY_AXIS_RIGHT_Y,0.))
  if rot.length_squared()>.0004:exhibit.turn(rot*dt*380.)
  var pan=Vector2(axes.get(JOY_AXIS_LEFT_X,0.),axes.get(JOY_AXIS_LEFT_Y,0.))
  if pan.length_squared()>.0004:exhibit.slide(pan*dt*551.)
  var zoom=axes.get(JOY_AXIS_TRIGGER_LEFT,.0)-axes.get(JOY_AXIS_TRIGGER_RIGHT,.0)
  if absf(zoom)>.004:exhibit.magnify(pow(4.,zoom*dt))
 exhibit.advance(dt)
 birth+=dt
 queue_redraw()
func button(command:String,area:Rect2):
 hit[command]=area
 return hot==command and not using_pad
func label_cap(k:String,def:String)->String:return def if using_pad else k
func _draw():
 if not handoff or card.is_empty():return
 hit.clear()
 var image0=exhibit.get_texture()
 draw_texture_rect(image0,Rect2(Vector2.ZERO,size),false)
 if exhibit.clean:return
 draw_set_transform(origin,.0,Vector2(factor,factor))
 var full=size/factor
 var start=-origin/factor
 var edge=start.x+full.x
 var close=exhibit.mode!=0 or exhibit._zoom<.86
 if close and (section>=2 or exhibit._zoom<.71 or exhibit.code=="hero" and exhibit.mode>=3 or exhibit.flight and exhibit.mode==2):
  wash(start.x,start.y,343.-start.x,full.y,a(BLACK,.963),a(BLACK,.749))
  wash(343.,start.y,239.,full.y,a(BLACK,.749),a(BLACK,.0))
  wash(edge-439.,start.y,439.,full.y,a(BLACK,.0),a(BLACK,.476))
 else: wash(start.x,start.y,483.-start.x,full.y,a(BLACK,.942),a(BLACK,.0))
 wash(edge-370.,start.y,370.,full.y,a(BLACK,.0),a(BLACK,.71))
 wash(start.x,start.y,full.x,171.-start.y,a(BLACK,.813),a(BLACK,.0),true)
 wash(start.x,670.,full.x,start.y+full.y-670.,a(BLACK,.0),a(BLACK,.958),true)
 if birth<.156:rect(start.x,start.y,full.x,full.y,a(BLACK,.51*(1.-smoothstep(.0,.156,birth))))
 draw_header()
 draw_leaf()
 draw_camera()
 draw_strip()
 draw_footer()
 if exhibit.code=="hero" and exhibit.beat<.0:
  var line:String=exhibit.acting.line()
  if not line.is_empty():
   var w:=text_width(line,23)+62.
   boxcut(Rect2(852.-w*.5,653.,w,50.),a(BLACK,.71),6.,a(GOLD,.36))
   diamond(852.-w*.5+14.,678.,2.9,GOLD)
   diamond(852.+w*.5-14.,678.,2.9,GOLD)
   txt(line,852.,678.,23,PAPER,.0,true)
func draw_header():
 var y=58.
 crest(89.,y,55.,GOLD,MINT)
 spaced("风物鉴赏",136.,y-8.,28,5.,PAPER,false)
 spaced("WINDSPIRE",137.,y+19.,12,5.3,GOLD,false)
 keycap(label_cap("Q","LB"),427.,y,15,LIGHT if button("section_up",Rect2(403,35,49,46)) else GOLD,using_pad)
 keycap(label_cap("E","RB"),1195.,y,15,LIGHT if button("section_down",Rect2(1171,35,49,46)) else GOLD,using_pad)
 for n in shelves.size():
  var x:=811.+(n-(shelves.size()-1)*.5)*96.
  var hover=button("part"+str(n),Rect2(x-48.,21.,96.,77.))
  var c=LIGHT if section==n else (PAPER if hover else MUTED)
  spaced(Catalog.SECTIONS[n],x,y,23,5.1,c,true,true)
  if section==n:
   wash(x-49.,91.,48.,1.38,a(GOLD,.0),GOLD)
   wash(x,91.,48.,1.38,GOLD,a(GOLD,.0))
   diamond(x,91.,4.,LIGHT)
 var col=LIGHT if button("back",Rect2(1372.,30.,173.,56.)) else PAPER
 bind_label(label_cap("Esc","B"),"回到标题",1383.,y,20,using_pad,col)
func draw_leaf():
 var i=indices[section]
 var page=Catalog.TITLES[section]
 var x=79.-16.*(1.-smoothstep(.0,.213,birth))
 var y=211.
 var c=GOLD
 diamond_line(x+2.,y,7.,c,1.27)
 diamond(x+2.,y,2.7,c)
 spaced("%02d   /   %02d"%[i+1,shelves[section].size()],x+26.,y,16,1.1,PAPER,false)
 line(x+142.,y,x+173.,y,a(GOLD,.61),1.13)
 spaced(page,x+188.,y,14,2.31,GOLD,false)
 var pt=57 if card[0].length()<6 else 43
 if card[0].length()<=5:spaced(card[0],x-3.,y+74.,pt,6.,PAPER,false,true)
 else:txt(card[0],x-3.,y+75.,pt,PAPER,-1.,true,391.)
 var group=card[2]
 txt(group,x,y+144.,21,MINT,-1.,true)
 var split=x+text_width(group,21)+22.
 diamond(split,y+144.,3.4,a(PAPER,.54))
 txt(card[1],split+19.,y+144.,20,PAPER,-1.,true,232.)
 wash(x,y+183.,361.,1.12,a(GOLD,.93),a(GOLD,.0))
 diamond(x,y+183.,3.14,GOLD)
 var by=para(card[3],x,y+228.,336.,21,PAPER,1.61)
 if not card[4].is_empty():
  by+=31.
  var heading=["翼羽手记" if exhibit.flight else "衣饰手记","交锋","效用","工艺","匠作","驿物手记","草木手记"][section]
  line(x,by-8.,x,by+9.,GOLD,2.41)
  spaced(heading,x+14.,by,17,3.2,GOLD,false)
  var note:String=card[4]
  if exhibit.code=="hero" and Wardrobe.style==1:note="归雁簪挑起发环，发尾在颈后分成两束。长风驿的信使常这样束发。"
  para(note,x,by+42.,331.,19,MUTED,1.68)
 if section==1 or exhibit.flight:txt(card[5],x,695.,16,GOLD,-1.,true)
func command_bar(tag:String,caption:String,k:String,pad0:String,y:float,on:=false):
 var lit=button(tag,Rect2(1310.,y-22.,228.,44.))
 var c=LIGHT if lit else (MINT if on else PAPER)
 if lit:wash(1302.,y-18.,230.,36.,a(GOLD,.0),a(GOLD,.124))
 txt(caption,1462.,y,19,c,1.,true)
 keycap(label_cap(k,pad0),1508.,y,15,c,using_pad)
func draw_camera():
 var x:=1518.
 var y:=245.
 var lenses=["全身","半身","面容"] if section<2 else ["全貌","细节"]
 spaced("镜头",x-61.,y-67.,17,4.1,GOLD)
 if exhibit.code=="atrium":lenses=exhibit.Interior.FRAMES
 elif exhibit.botany:lenses=["全株","近观","俯视"]
 elif exhibit.delivery:lenses=exhibit.delivery.looks()
 elif exhibit.flight:lenses=["展翼","俯视","头部"]
 elif section==4:lenses=["聚落","全岛","街景"]
 elif exhibit.wearing:lenses=["全身","近看"]
 if exhibit.code=="hero":lenses.append_array(["眼神","发髻"])
 var n=lenses.size()
 for i in n:
  var xx=x-13.-(n-1-i)*(31. if n>3 else 54.)
  diamond_line(xx,y-38.,4.3,GOLD if exhibit.mode==i else DIM,1.14)
  if exhibit.mode==i:diamond(xx,y-38.,2.7,GOLD)
 command_bar("view",lenses[exhibit.mode],"V","X",y)
 command_bar("light",Stage.WEATHER[exhibit.light_id],"L","Y",y+49.)
 if exhibit.botany:
  command_bar("gaze","迎风" if exhibit.botany.blowing else "无风","G","LS",y+98.,exhibit.botany.blowing)
 elif exhibit.flight:
  command_bar("gaze","四分之一速" if exhibit.flight.slow else "原速飞行","G","LS",y+98.,exhibit.flight.slow)
 elif exhibit.code=="hero" and using_pad and exhibit.mode==4:
  command_bar("hair",exhibit.hair_label(),"K","LS",y+98.,true)
 elif section==0:
  command_bar("gaze","跟随镜头" if exhibit.gaze else "自由视线","G","LS",y+98.,exhibit.gaze)
 elif section==1 or exhibit.delivery:command_bar("orbit","自动环绕" if not exhibit.orbit else "停止环绕","Z","LS",y+98.,exhibit.orbit)
 elif exhibit.can_dye():
  command_bar("gaze",("换地 · " if exhibit.code=="atrium" else "换色 · ")+exhibit.dye_label(),"G","LS",y+98.,exhibit.district_dye!=0)
 elif exhibit.can_try():
  var label="收起试用" if exhibit.wearing else ("让岑渡试穿" if exhibit.protective() else "让岑渡试用")
  command_bar("gaze",label,"G","LS",y+98.,exhibit.wearing)
 var shift:=.0
 if exhibit.code=="hero":
  command_bar("feeling","神情 · "+exhibit.acting.caption(),"C","↑",y+147.,exhibit.acting.state!=0)
  shift=49.
  if not using_pad:
   command_bar("hair",exhibit.hair_label(),"K","LS",y+196.)
   command_bar("letter","口型 · 带信","Y","↓",y+245.,exhibit.acting.speaking())
   shift=147.
 command_bar("home","复位","R","RS",y+shift+(147. if section<2 or exhibit.can_try() or exhibit.can_dye() or exhibit.delivery or exhibit.botany else 98.))
 var pose=("剑术三式" if exhibit.code=="hero" else "交谈") if section==0 else ("出招" if section==1 else ("停止环绕" if exhibit.orbit else "自动环绕"))
 if exhibit.delivery:pose=exhibit.delivery.caption()
 if exhibit.wearing:pose=exhibit.action_label()
 if exhibit.flight:pose="换姿 · "+exhibit.flight.ACTIONS[exhibit.flight.shot]
 var lit=button("pose",Rect2(1330.,460.+shift,209.,55.))
 var tint=LIGHT if lit else GOLD
 boxcut(Rect2(1340.,465.+shift,192.,45.),a(tint,.16 if lit else .063),5.,a(tint,.69),1.2)
 keycap(label_cap("F","A"),1373.,487.+shift,16,tint,using_pad)
 spaced(pose,1459.,487.+shift,19,2.3,tint,true)
 if exhibit.frozen:
  spaced("动作暂停",1447.,554.+shift,17,3.,MINT)
func avatar(key:String,at_point:Vector2,radius:float,opacity:float):
 var sprig=key.begins_with("herb_")
 var k=key if sprig else portrait_icon("face_"+key)
 if not icons.has(k):
  var folder="res://folio/botany/" if sprig else "res://art/icons/"
  icons[k]=load(folder+k+".png")
 var xy:=PackedVector2Array()
 var uv:=PackedVector2Array()
 for j in 48:
  var unit=Vector2.from_angle(j*TAU/48.)
  xy.append(at_point+unit*radius)
  uv.append(unit*.49+Vector2(.5,.484))
 draw_colored_polygon(xy,Color(1.,1.,1.,opacity),uv,icons[k])
func draw_strip():
 var list=shelves[section]
 var index=indices[section]
 var count:int=mini(9,list.size())
 var step:=103.
 var first:int=clampi(index-count/2,0,list.size()-count)
 var left=852.-(count-1)*step*.5
 var y=769.
 for direction in [-1,1]:
  var x=852.+direction*(count*.5*step+28.)
  var hovered=button("prev" if direction<0 else "next",Rect2(x-36.,y-47.,72.,94.))
  var c=LIGHT if hovered else GOLD
  path([x-direction*6.,y-13.,x+direction*5.,y,x-direction*6.,y+13.],c,2.25)
  if hovered:diamond(x+direction*17.,y,3.,GOLD)
 for tile in count:
  var i=first+tile
  var key=list[i]
  var xx=left+tile*step
  var active=i==index
  var hovered=button("pick"+str(i),Rect2(xx-46.,y-51.,92.,102.))
  var r:float=42. if active else (39. if hovered else 35.)
  var c=LIGHT if active or hovered else DIM
  var cy=y-(5. if active or hovered else .0)
  var paper=Color("305158") if active else Color("142d35")
  disk(xx,cy,r,a(paper,.959))
  if active:
   arc(xx,cy,r+6.,PI*.14,PI*.86,GOLD,1.4)
   arc(xx,cy,r+6.,PI*1.14,PI*1.86,GOLD,1.4)
   diamond(xx,cy+r+6.,4.24,GOLD)
   diamond(xx,cy-r-6.,4.24,GOLD)
  circle(xx,cy,r,c,1.66 if active else 1.07)
  if section==0 or section==6:
   avatar(key,Vector2(xx,cy),r-1.1,1. if active or hovered else .844)
  elif section==2:
   icon(key,xx,cy,r*1.617,1. if active or hovered else .756)
  else:
   if section==5 and key.begins_with("mail_"):
    var tint=Color(Catalog.Story.AREAS[key.trim_prefix("mail_")].tint)
    arc(xx,cy,r-3.,PI*.323,PI*.677,a(tint,.95),2.7)
   var title0:String=_chapter_names[i]
   var middle=ceili(title0.length()*.5)
   var fs=16 if title0.length()>4 else 17
   if title0.length()<4:txt(title0,xx,cy,fs,c,0.,false,r*1.67)
   else:
    txt(title0.left(middle),xx,cy-11.,fs,c,0.)
    txt(title0.substr(middle),xx,cy+11.,fs,c,0.)
  if hovered:
   var w=32.+text_width(_chapter_names[i],18)
   boxcut(Rect2(xx-w*.5,cy-103.,w,37.),a(BLACK,.977),4.,a(GOLD,.51))
   txt(_chapter_names[i],xx,cy-85.,18,PAPER,0.)
func draw_footer():
 var y=859.
 wash(72.,828.,728.,1.,a(GOLD,.0),a(GOLD,.331))
 wash(800.,828.,729.,1.,a(GOLD,.331),a(GOLD,.0))
 var keys=[["左右","切换"],["右摇杆","旋转"],["左摇杆","平移"],["LT   RT","缩放"]] if using_pad else [["A   D","切换"],["左键","旋转"],["右键","平移"],["滚轮","缩放"]]
 var x=80.
 for k in keys:
  x+=bind_label(k[0],k[1],x,y,17,false,MUTED)+35.
 if (section<2 or exhibit.wearing) and not using_pad:
  var active=button("orbit",Rect2(x-10.,y-23.,173.,46.))
  bind_label("Z","停止环绕" if exhibit.orbit else "自动环绕",x,y,17,false,LIGHT if active else MUTED)
 var pause_hot=button("pause",Rect2(1063.,y-23.,193.,46.))
 bind_label(label_cap("Space","Menu"),"继续动作" if exhibit.frozen else "暂停动作",1074.,y,17,false,LIGHT if pause_hot else MUTED)
 var clean_hot=button("clean",Rect2(1300.,y-23.,234.,46.))
 bind_label(label_cap("H","View"),"隐藏界面",1351.,y,17,false,LIGHT if clean_hot else MUTED)

