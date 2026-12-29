## The traveller keeps the seven dies received in this save. All flags are read
## once. The only optional output is an illustrated local picture on request.
extends "res://ui/ink.gd"
const Ritual=preload("res://desk/ritual.gd")
const Album=preload("res://photo/album.gd")
const Reply=preload("res://desk/replies.gd")
const Story=preload("res://core/chronicle.gd")
const BK=Color("08191d")
const TEA=Color("f2d3a0")
const DESCRIPTIONS=[
 "白鸟的嘴朝向海面。去时它认桅杆，回时它认晒盐人家门口的那盏灯。",
 "两面透光，照见背对背站着的证人。誓词念完，这盏灯才会转向旁听席。",
 "杯口系着一根细绳。对岸的人轻轻一扯，另一只杯里的水就会晃动。",
 "炉膛里的第一点炭火，两侧各有一层冰。值夜的人用它记住最冷的时候。",
 "这口小钟没有钟舌。等最后一声落下，井口的人会给井底留下十息。",
 "旧盔里盛满泉水。俯身望去，正好照见卸甲人脸上的最后一道伤。",
 "天轮上留出了一小段空隙。哪一天歌声停在这里，听见的人就能接着唱。"
]
const COOL=Color("acd1c5")
var host
var view:Ritual
var alive:=false
var ratio:=1.
var origin:=Vector2.ZERO
var pad:=false
var stick:={}
var pad_source:=-1
var hold:=false
var contact:=-1
var reserved:=-1
var pending:=""
var phase:="open"
var elapsed:=.0
var target_flip:=.0
var silent:=false
var clean:=false
var external_size:=Vector2i.ZERO
var buttons:={}
var hover:=""
var toast:=""
var notice_time:=.0
var album:=""
var latest:=""
var prints:=0
var high_quality:=1

func setup(shell,first:int):
 host=shell
 mouse_filter=MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 high_quality=clampi(int(shell.opts.quality),0,2)
 pad=host.ports.last>=0
 if host.testing:
  album=ProjectSettings.globalize_path(host.vault.home).path_join("captures")
 else:
  var folder=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
  if not folder.is_empty():album=folder.path_join("风栖遗境")
 view=Ritual.new()
 add_child(view)
 view.build(host.sim.story.seals,first,dimensions(),high_quality)
 alive=true
 reshape()
func dimensions()->Vector2i:
 if external_size.x>0:return external_size
 var canvas:=get_window().size
 var height:=minf(canvas.x*9./16.,canvas.y)
 var d:=clampi(roundi(height/9.),49,[64,83,109][high_quality])
 return Vector2i(d*16,d*9)
func reshape():
 if not alive:return
 size=get_viewport().get_visible_rect().size
 ratio=maxf(.01,minf(size.x/1600.,size.y/900.))
 origin=(size-Vector2(1600.,900.)*ratio)*.5
 var next:=dimensions()
 if view.size!=next:view.size=next
 view.update_image()
 queue_redraw()
func cancel():
 stick.clear()
 pad_source=-1
 contact=-1
 hold=false
 hover=""
func depart():
 if not alive:return
 alive=false
 cancel()
 view.finish()
 hide()
 host=null
 queue_free()
func cue(key:String,gain:float,rate:=1.,pan:=.0):
 if not silent and host:host.mix.play(key,gain,rate,pan)
func note(message:String,sec:=2.89):
 toast=message
 notice_time=sec
 queue_redraw()
func mode(next:String):
 elapsed=.0
 buttons.clear()
 hover=""
 hold=false
 contact=-1
 phase=next
 queue_redraw()
func see(i:int):
 if not view.entries.has(i):
  var place:Dictionary=Story.AREAS[Story.ORDER[i]]
  note("尚未取得「"+place.gift+"」印信。  "+place.task)
  return
 target_flip=.0
 view.choose(i)
 if phase=="tray":cue("stonepick",-12.,1.42)
 queue_redraw()
func lift():
 if view.paper.stamped:
  view.pressing=false
  view.paper.impression(false)
  view.update_image()
 mode("lift")
func set_down(after:="",code:=-1):
 pending=after
 reserved=code
 view.start_motion()
 mode("return")
func step(sign0:int):
 if phase not in ["tray","study","letter","read"]:return
 var i:=view.index
 for j in 7:
  i=posmod(i+sign0,7)
  if view.entries.has(i):break
 if i==view.index:
  note("收下其他地区的印信后，可在这里切换。")
  return
 if phase=="tray":
  see(i)
 elif phase=="study":set_down("lift",i)
 else:set_down("tray",i)
func turn_over():
 target_flip=1.-target_flip
 cue("leather",-13.,1.264)
 queue_redraw()
func save_card():
 if phase not in ["read","letter"] or not view.paper.stamped:return
 if DisplayServer.get_name()=="headless":
  note("当前没有可用的显示设备")
  return
 var image:=view.paper.get_texture().get_image()
 if image==null or image.is_empty() or image.get_size()!=Ritual.Sheets.DIMS:
  note("信笺还未就绪，请稍后再试。")
  return
 var clock:=Time.get_datetime_string_from_system(false,true).replace(":","-").replace(" ","_")
 var title:String=Story.AREAS[Story.ORDER[view.index]].title
 var basename:="归汀回书_%02d_"%(view.index+1)+title+"_"+clock
 var path:=Album.write_plate(album,basename,image)
 if path=="" and not host.testing:
  album=ProjectSettings.globalize_path("user://album")
  path=Album.write_plate(album,basename,image)
 if path=="":
  note("保存失败，请检查相册权限及可用空间。")
  return
 latest=path
 prints+=1
 cue("stonepick",-9.,1.487)
 note("已保存  1800 × 2400      "+path,4.36)
func act(cmd:String):
 if not alive or cmd=="":return
 if cmd=="back":
  if clean:
   clean=false
   queue_redraw()
  elif phase=="read":mode("letter")
  elif phase=="study":set_down()
  elif phase=="letter":set_down()
  else:host.back()
  return
 if cmd=="memory":
  if phase in ["tray","study"]:host.open_ceremony(Story.ORDER[view.index])
  return
 if cmd=="bare":
  if phase!="read":clean=not clean
  buttons.clear()
  queue_redraw()
  return
 if cmd=="prev" or cmd=="next":
  step(-1 if cmd=="prev" else 1)
  return
 if cmd=="reset" and phase=="study":
  view.spin=.0
  view.tilt=.0
  view.zoom=.0
  target_flip=.0
  view.study()
  queue_redraw()
  return
 if cmd=="save":
  save_card()
  return
 if cmd.begins_with("slot/") and phase in ["tray","study"]:
  var i:=int(cmd.get_slice("/",1))
  if i==view.index:
   if phase=="tray":lift()
  elif phase=="tray" or not view.entries.has(i):see(i)
  else:set_down("lift",i)
  return
 if cmd=="flip":
  if phase=="study":turn_over()
  elif phase=="letter":mode("read")
  elif phase=="read":mode("letter")
  return
 if cmd!="go":return
 match phase:
  "open":
   view.open(view.FIRST)
   mode("tray")
  "tray":lift()
  "study":
   view.start_motion()
   mode("ink")
  "letter","read":set_down("lift",view.index)
func crossed(old:float,at:float)->bool:return old<at and elapsed>=at
func tick(dt:float):
 if not alive:return
 if notice_time>.0:
  notice_time-=dt
  if notice_time<=.0:queue_redraw()
 var t:=elapsed
 elapsed+=dt
 match phase:
  "open":
   if crossed(t,.217):cue("latch",-5.,.963,-.18)
   if crossed(t,.325):cue("hinge",-5.,1.,-.138)
   view.open(elapsed)
   if elapsed>=view.FIRST:mode("tray")
  "tray","letter","read":return
  "lift":
   if crossed(t,.066):cue("stonepick",-5.,1.093,-.13)
   view.carry(elapsed)
   if elapsed>=view.RISE:mode("study")
  "study":
   var axis:=Vector2(float(stick.get(JOY_AXIS_RIGHT_X,0.)),float(stick.get(JOY_AXIS_RIGHT_Y,.0))).limit_length()
   var z:=float(stick.get(JOY_AXIS_TRIGGER_RIGHT,.0))-float(stick.get(JOY_AXIS_TRIGGER_LEFT,.0))
   var moved:=axis.length()>.186 and target_flip<.5
   var magnify:=absf(z)>.115
   if moved:
    view.spin+=dt*axis.x*2.81
    view.tilt=clampf(view.tilt+dt*axis.y*1.966,-1.286,.868)
   if magnify:view.zoom=clampf(view.zoom+dt*1.57*z,-.728,1.)
   var prev:=view.flip
   view.turn=move_toward(view.turn,target_flip,1.719*dt)
   view.flip=smoothstep(.0,1.,view.turn)
   if not moved and not magnify and prev==view.flip:return
   view.study()
  "return":
   view.put(elapsed)
   if crossed(t,1.035) and last_held():cue("stonerest",-6.3,.955,-.18)
   if elapsed>=view.RISE:
    if reserved>=0:view.choose(reserved)
    target_flip=.0
    mode("lift" if pending=="lift" else "tray")
    reserved=-1
    pending=""
  "ink":
   if crossed(t,.385):cue("leather",-12.,1.067)
   if crossed(t,.962):cue("vermilion",-6.,1.128,.021)
   if crossed(t,1.212):cue("stonepick",-14.,.827)
   if crossed(t,view.PRESS):
    cue("signet",-3.,.964,.056)
    host.ports.rumble(host.seat,.061,.181,.087)
   if crossed(t,2.685):cue("vermilion",-13.,1.53)
   if crossed(t,3.837):cue("stonerest",-11.,1.,-.328)
   view.seal(elapsed)
   if elapsed>=view.FINISH:mode("letter")
 queue_redraw()
func last_held()->bool:return view.last_pos.distance_to(view.home())>.015

func pointer(v:Vector2)->Vector2:return (v-origin)/ratio
func pick(v:Vector2)->String:
 if not clean:
  for id in buttons:
   if buttons[id].has_point(v):return id
 if phase=="tray":
  var radius:=68.
  var slot:=-1
  for i in 7:
   var d:=view.slot_at(i).distance_to(v)
   if d<radius:
    radius=d
    slot=i
  if slot>=0:return "slot/"+str(slot)
 if phase=="letter" and Rect2(475.,68.,650.,764.).has_point(v):return "flip"
 return ""
func pan(v:Vector2):
 if phase!="study" or target_flip>.5:return
 view.spin+=v.x*.0077
 view.tilt=clampf(view.tilt+v.y*.0056,-1.261,.874)
 view.study()
 queue_redraw()
func point(v:Vector2):
 var p:=pick(v)
 if p!="":act(p)
 elif phase=="study":hold=true
 elif phase=="open":act("go")
 elif phase=="read":act("flip")
func pad_on(v:bool):
 if pad!=v:
  pad=v
  if v:hover=""
  queue_redraw()
func joystick(e:InputEventJoypadMotion):
 if pad_source!=e.device and absf(e.axis_value)<.205:return
 if pad_source!=e.device:
  stick.clear()
  pad_source=e.device
 var x:=e.axis_value
 if absf(x)>.21:pad_on(true)
 if e.axis in [JOY_AXIS_LEFT_X,JOY_AXIS_LEFT_Y]:
  var old:float=stick.get(e.axis,.0)
  if absf(x)>.642 and absf(old)<.5:
   step(-1 if x<.0 else 1)
   stick[e.axis]=x
  elif absf(x)<.29:stick[e.axis]=.0
 else:stick[e.axis]=x
func handle(e:InputEvent):
 if not alive:return
 if e is InputEventMouseMotion:
  if e.relative.length()>.15:pad_on(false)
  if hold:pan(e.relative/ratio)
  else:
   var where:=pick(pointer(e.position))
   if hover!=where:
    hover=where
    queue_redraw()
  return
 if e is InputEventScreenTouch:
  pad_on(false)
  if e.pressed and contact<0:
   point(pointer(e.position))
   if hold:contact=e.index
  elif e.index==contact:
   hold=false
   contact=-1
  return
 if e is InputEventScreenDrag:
  if hold and e.index==contact:pan(e.relative/ratio)
  return
 if e is InputEventMouseButton:
  pad_on(false)
  if not e.pressed:
   if e.button_index==MOUSE_BUTTON_LEFT:hold=false
   return
  if e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
   var d:=1 if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1
   if phase=="study":
    view.zoom=clampf(view.zoom+.137*d,-.728,1.)
    view.study()
    queue_redraw()
   elif phase=="tray":step(-d)
  elif e.button_index==MOUSE_BUTTON_RIGHT:act("back")
  elif e.button_index==MOUSE_BUTTON_LEFT:point(pointer(e.position))
  elif e.button_index==MOUSE_BUTTON_MIDDLE:act("reset")
  return
 if e is InputEventJoypadMotion:
  joystick(e)
  return
 if e is InputEventJoypadButton and e.pressed:
  pad_on(true)
  match e.button_index:
   JOY_BUTTON_A,JOY_BUTTON_START:act("go")
   JOY_BUTTON_B:act("back")
   JOY_BUTTON_X:act("flip")
   JOY_BUTTON_Y:act("memory" if phase in ["tray","study"] else "save")
   JOY_BUTTON_BACK:act("bare")
   JOY_BUTTON_RIGHT_STICK:act("reset")
   JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_DPAD_LEFT,JOY_BUTTON_DPAD_UP:act("prev")
   JOY_BUTTON_RIGHT_SHOULDER,JOY_BUTTON_DPAD_RIGHT,JOY_BUTTON_DPAD_DOWN:act("next")
  return
 if e is InputEventKey and e.pressed and not e.echo:
  pad_on(false)
  var k:Key=e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode
  match k:
   KEY_Q,KEY_A,KEY_UP,KEY_LEFT:act("prev")
   KEY_E,KEY_D,KEY_DOWN,KEY_RIGHT:act("next")
   KEY_ENTER,KEY_KP_ENTER,KEY_SPACE:act("go")
   KEY_F,KEY_X:act("flip")
   KEY_V:act("memory")
   KEY_Y,KEY_P:act("save")
   KEY_R:act("reset")
   KEY_F2:host.back()
   KEY_H,KEY_TAB:act("bare")
   KEY_ESCAPE,KEY_BACKSPACE:act("back")
   _:
    if k>=KEY_1 and k<=KEY_7:act("slot/"+str(k-KEY_1))
func key(k:String,j:String)->String:return j if pad else k
func hint(id:String,k:String,s:String,x:float,y:float,c:Color=PAPER,pt:=18):
 var w:=bind_label(k,s,x,y,pt,pad,LIGHT if id==hover and not id.is_empty() else c)
 if id!="":buttons[id]=Rect2(x-12.,y-24.,w+24.,48.)
func _crest(x:float,y:float,i:int):
 var row:Dictionary=Story.AREAS[Story.ORDER[i]]
 var c:=Color(row.tint)
 disk(x,y,28.,a(BK,.922))
 circle(x,y,28.,a(c,.82),1.8)
 icon(row.icon,x,y,41.)
func title_area(record:Dictionary,i:int):
 var c:=Color(record.tint)
 boxcut(Rect2(989.,53.,531.,230.),a(BK,.937),7.,a(TEA,.339))
 rect(1010.,75.,2.,78.,c)
 txt("七地印匣",1037.,94.,22,TEA)
 txt("已收  %d / 7"%view.entries.size(),1476.,94.,17,COOL,1.)
 _crest(1062.,153.,i)
 spaced(record.title,1110.,150.,31,3.,WHITE,false)
 txt(record.gift,1476.,150.,24,c,1.)
 line(1036.,197.,1474.,197.,a(GOLD,.316))
 txt(Ritual.Marks.NAMES[i],1038.,237.,22,PAPER)
 hint("go",key("回车","A"),"捧起印信",1324.,237.,LIGHT,19)
func tray(i:int,r:Dictionary):
 var c:=Color(r.tint)
 for j in 7:
  var p:=view.slot_at(j)
  var current:=i==j
  var item:="slot/"+str(j)
  if current or hover==item:
   var radius:=62. if j<4 else 68.
   var accent:=LIGHT if current else PAPER
   for offset in [PI*.32,PI*.738,PI*1.32,PI*1.72]:
    arc(p.x,p.y,radius,offset-.233,offset+.233,a(BK,.81),5.2)
    arc(p.x,p.y,radius,offset-.233,offset+.233,accent,2.5)
   if current:
    diamond(p.x,p.y-radius-1.,8.64,BK)
    diamond(p.x,p.y-radius-1.,5.5,c)
  if not view.entries.has(j):
   disk(p.x,p.y+18.,14.,a(BK,.782))
   txt(str(j+1),p.x,p.y+18.,16,MUTED,.0)
 title_area(r,i)
func _pickers(i:int):
 for j in 7:
  var id:="slot/"+str(j)
  var xy:=Vector2(1091.+64.*j,651.)
  var found:=view.entries.has(j)
  var accent:=Color(Story.AREAS[Story.ORDER[j]].tint)
  if i==j:
   diamond_line(xy.x,xy.y,25.,LIGHT,1.8)
   diamond(xy.x,xy.y,19.,a(accent,.32))
  else:diamond_line(xy.x,xy.y,20.,a(accent,.67) if found else DIM,1.3)
  txt(str(j+1),xy.x,xy.y,17,LIGHT if i==j or hover==id else (PAPER if found else DIM),.0)
  buttons[id]=Rect2(xy-Vector2.ONE*25.,Vector2.ONE*50.)
func study_area(i:int,r:Dictionary):
 var c:=Color(r.tint)
 wash(844.,.0,562.,900.,a(BK,.0),a(BK,.947))
 rect(1406.,.0,194.,900.,a(BK,.947))
 _crest(1097.,185.,i)
 txt("第"+Reply.NUMBER.substr(i,1)+"印    /    "+r.title,1144.,186.,20,TEA)
 spaced(Ritual.Marks.NAMES[i],1069.,274.,43,3.,WHITE,false)
 txt("「"+r.gift+"」",1061.,341.,26,c)
 line(1207.,341.,1474.,341.,a(TEA,.42))
 diamond(1476.,341.,4.,TEA)
 para(DESCRIPTIONS[i],1074.,403.,421.,21,PAPER,1.619)
 _pickers(i)
 var state:="印面反刻，落纸正读" if target_flip>.5 else ("右摇杆转动   LT / RT 缩放" if pad else "拖动转印   滚轮缩放")
 txt(state,1074.,571.,18,COOL)
 hint("reset",key("R","RS"),"复位",1077.,722.,MUTED)
 hint("go",key("回车","A"),"蘸朱落印",1315.,720.,LIGHT,21)

func _reader(i:int,r:Dictionary):
 var reply:Array=Reply.LETTERS[i]
 rect(.0,.0,1600.,900.,a(Color("031114"),.942))
 var target:=Rect2(127.,29.,613.5,818.)
 rect(target.position.x-7.,target.position.y-7.,target.size.x+14.,target.size.y+14.,a(BLACK,.699))
 frame(target.position.x-6.,target.position.y-6.,target.size.x+12.,target.size.y+12.,a(GOLD,.346))
 draw_texture_rect(view.paper.get_texture(),target,false)
 var x:=844.
 _crest(x+27.,117.,i)
 txt("归汀回书     /     "+r.title,x+81.,118.,22,TEA)
 spaced(reply[1],x,214.,45,4.,PAPER,false)
 line(x,270.,1480.,270.,a(TEA,.498))
 diamond(1478.,270.,5.,TEA)
 txt(reply[0]+"亲启",x,342.,29,COOL)
 for j in 4:txt(reply[2+j],x,416.+j*55.,30,PAPER,-1.,false,656.)
 txt("云海历四一二年      岑渡",1466.,669.,23,TEA,1.)
 hint("back",key("Esc","B"),"回到案前",x,788.)
 hint("save",key("P","Y"),"保存信笺",1281.,788.,LIGHT,22)
func letter_area(i:int,r:Dictionary):
 var reply:Array=Reply.LETTERS[i]
 boxcut(Rect2(69.,89.,396.,262.),a(BK,.923),9.,a(GOLD,.56))
 txt(r.title+"     /     "+r.gift,109.,140.,21,TEA)
 spaced(reply[1],108.,205.,34,2.,WHITE,false)
 txt("已落印    ·    致"+reply[0],109.,277.,22,COOL)
 boxcut(Rect2(1157.,560.,364.,168.),a(BK,.933),8.,a(GOLD,.52))
 hint("flip",key("F","X"),"展读回书",1205.,603.,PAPER,21)
 hint("save",key("P","Y"),"保存信笺",1205.,674.,LIGHT,21)
func _draw():
 if not alive:return
 buttons.clear()
 draw_rect(Rect2(Vector2.ZERO,size),Color("070b0b"))
 draw_set_transform(origin,.0,Vector2.ONE*ratio)
 draw_texture_rect(view.get_texture(),Rect2(.0,.0,1600.,900.),false)
 if clean:return
 var i:int=view.index
 var r:Dictionary=Story.AREAS[Story.ORDER[i]]
 if phase=="read":_reader(i,r)
 else:
  var choosing:=phase in ["tray","study"]
  var moving:=phase not in ["study","tray","letter"]
  if phase=="study":study_area(i,r)
  if not moving:
   wash(.0,721.,1600.,153.,a(BLACK,.0),a(BLACK,.962),true)
   rect(.0,874.,1600.,26.,a(BLACK,.962))
   line(59.,809.,1543.,809.,a(TEA,.396))
   hint("back",key("Esc","B"),"风土志" if phase=="tray" else ("回到印匣" if phase=="letter" else "收印"),72.,851.)
   if choosing:
    hint("prev",key("Q","LB"),"上一枚",346.,851.)
    hint("next",key("E","RB"),"下一枚",567.,851.)
    if phase=="study":hint("flip",key("F","X"),"看印底" if target_flip<.5 else "看印纽",772.,851.,LIGHT)
    elif not pad:txt("按 1 至 7 选印",802.,850.,18,COOL)
    hint("memory",key("V","Y"),"回看授印",1081.,851.,TEA)
   else:
    hint("go",key("回车","A"),"重印",352.,851.)
    hint("prev",key("Q","LB"),"上一枚",655.,851.)
    hint("next",key("E","RB"),"下一枚",877.,851.)
   hint("bare",key("H","View"),"隐藏界面",1333.,851.,MUTED)
  match phase:
   "tray":tray(i,r)
   "letter":letter_area(i,r)
   "open":
    wash(.0,744.,1600.,156.,a(BLACK,.0),a(BLACK,.821),true)
    hint("go",key("回车","A"),"跳过开匣",1321.,853.)
   "ink":
    var label:="蘸朱" if elapsed<1.51 else ("落印" if elapsed<2.99 else "回书")
    boxcut(Rect2(78.,71.,153.,59.),a(BK,.874),8.,a(GOLD,.62))
    spaced(label,155.,100.,23,9.,TEA)
 if notice_time>.0:
  var w:=clampf(text_width(toast,19)+88.,372.,1492.)
  var y:=721. if phase!="read" else 703.
  boxcut(Rect2(800.-w*.5,y,w,61.),a(BK,.975),8.,a(GOLD,.83))
  txt(toast,800.,y+30.,19,PAPER,.0,false,w-46.)
