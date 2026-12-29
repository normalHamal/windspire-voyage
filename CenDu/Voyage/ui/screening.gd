## Timeline, accessibility controls and safe framing shared by both
## interactive screenings. A film supplies its own clock, set and camera.
extends "res://ui/ink.gd"
const BARS:=68.
var duration:=1.0
var markers:Array=[]
var roll
var zoom_limit:=Vector2(-.15,1.067)
const RUNWAY=Rect2(154.,836.,1292.,42.)
var handoff
var view:Dictionary
var anchor:=Vector2.ZERO
var ratio:=1.
var present:=0.
var paused:=false
var hidden_controls:=false
var dragging:=0
var previous_pause:=false
var using_pad:=false
var pad_id:=-1
var axes:={}
var buttons:={}
var hover:=""
var caption:=true
var alive:=false
var idle:=.0
var dirty:=true
var saved:={}
var target_width:=0
var area:Rect2
var finger:=-1
func cancel():
 axes.clear()
 dragging=0
 finger=-1
 paused=true
 idle=0.
 dirty=true
 queue_redraw()
func back():
 if not alive:return
 handoff.pop_menu()
func clock_label(v:float)->String:
 var frame:=clampi(roundi(v*30.),0,roundi(duration*30.))
 return "00:%02d.%02d"%[floori(frame/30.),roundi((frame%30)*100./30.)]
func seek(t:float):
 present=clampf(t,0.,duration)
 roll.move(present)
 dirty=false
 view.vp.render_target_update_mode=SubViewport.UPDATE_ONCE if paused else SubViewport.UPDATE_ALWAYS
 queue_redraw()
func reset_view():
 roll.drift=Vector2.ZERO
 roll.zoom=0.
func cut(dir:int):
 var n:int=roll.segment(present)
 if dir<0 and present>.65+markers[n][0]:dir=0
 var j:=clampi(n+dir,0,markers.size()-1)
 reset_view()
 seek(markers[j][0])
func toggle():
 if present>=duration:
  reset_view()
  seek(.0)
  paused=false
 else:
  paused=not paused
 if not paused:reset_view()
 dirty=true
func activate(key:String):
 if not alive or key.is_empty():return
 idle=0.
 match key:
  "leave":
   back()
   return
  "pause":toggle()
  "caption":caption=not caption
  "playback":
   paused=false
   reset_view()
   seek(.0)
  "previous":cut(-1)
  "next":cut(1)
  "reset":
   reset_view()
   dirty=true
  "zoom_in","zoom_out":
   paused=true
   roll.zoom=clampf(roll.zoom+(.089 if key=="zoom_in" else -.089),zoom_limit.x,zoom_limit.y)
   dirty=true
  "prevframe","nextframe":
   paused=true
   var d:=1 if key=="nextframe" else -1
   seek((roundi(present*30.)+d)/30.)
 queue_redraw()
func key_action(k:Key)->String:
 match k:
  KEY_ESCAPE,KEY_BACKSPACE,KEY_F2:return "leave"
  KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:return "pause"
  KEY_LEFT:return "previous"
  KEY_RIGHT:return "next"
  KEY_R,KEY_HOME:return "playback"
  KEY_COMMA:return "prevframe"
  KEY_PERIOD:return "nextframe"
  KEY_C:return "caption"
  KEY_0,KEY_KP_0:return "reset"
  KEY_EQUAL,KEY_PLUS,KEY_KP_ADD:return "zoom_in"
  KEY_MINUS,KEY_KP_SUBTRACT:return "zoom_out"
 return ""
func pad_action(idx:int)->String:
 match idx:
  JOY_BUTTON_A,JOY_BUTTON_START:return "pause"
  JOY_BUTTON_B:return "leave"
  JOY_BUTTON_Y:return "caption"
  JOY_BUTTON_X:return "playback"
  JOY_BUTTON_LEFT_SHOULDER:return "previous"
  JOY_BUTTON_RIGHT_SHOULDER:return "next"
  JOY_BUTTON_DPAD_LEFT:return "prevframe" if paused else "previous"
  JOY_BUTTON_DPAD_RIGHT:return "nextframe" if paused else "next"
  JOY_BUTTON_DPAD_UP:return "zoom_in"
  JOY_BUTTON_DPAD_DOWN:return "zoom_out"
  JOY_BUTTON_RIGHT_STICK:return "reset"
 return ""
func pick(p:Vector2)->String:
 if RUNWAY.has_point(p):return "seek"
 for k in buttons:
  if buttons[k].has_point(p):return k
 return ""
func drag_time(p:Vector2):
 var t0:=duration*clampf((p.x-RUNWAY.position.x)/RUNWAY.size.x,.0,1.)
 seek(roundf(t0*30.)/30.)
func pan(v:Vector2):
 roll.drift=(roll.drift+v*exp(-roll.zoom)).clamp(Vector2(-.561,-.4),Vector2(.561,.4))
 dirty=true
func tap(p:Vector2,down:bool):
 if down:
  var key:=pick(p)
  if key=="seek":
   dragging=1
   previous_pause=paused
   paused=true
   reset_view()
   drag_time(p)
  elif key!="":activate(key)
  elif paused and p.y>BARS and p.y<900.-BARS:dragging=2
  else:activate("pause")
 else:
  if dragging==1:
   drag_time(p)
   paused=previous_pause
   dirty=true
  dragging=0
func handle(e:InputEvent):
 if not alive:return
 if e is InputEventJoypadMotion:
  if e.axis in [JOY_AXIS_RIGHT_X,JOY_AXIS_RIGHT_Y] and paused:
   if absf(e.axis_value)>.187:
    if pad_id!=e.device:axes.clear()
    pad_id=e.device
    using_pad=true
    axes[e.axis]=e.axis_value
   elif e.device==pad_id:axes[e.axis]=0.
  return
 if e is InputEventKey and e.pressed:
  using_pad=false
  var c:Key=e.keycode if e.physical_keycode==KEY_NONE else e.physical_keycode
  if not e.echo or c in [KEY_COMMA,KEY_PERIOD,KEY_MINUS,KEY_EQUAL]:activate(key_action(c))
 elif e is InputEventJoypadButton and e.pressed:
  using_pad=true
  activate(pad_action(e.button_index))
 elif e is InputEventMouseButton:
  using_pad=false
  idle=0.
  var p:Vector2=(e.position-anchor)/ratio
  match e.button_index:
   MOUSE_BUTTON_LEFT:tap(p,e.pressed)
   MOUSE_BUTTON_RIGHT:
    if e.pressed:activate("leave")
   MOUSE_BUTTON_MIDDLE:
    if e.pressed:activate("reset")
   MOUSE_BUTTON_WHEEL_UP:
    if e.pressed:activate("zoom_in")
   MOUSE_BUTTON_WHEEL_DOWN:
    if e.pressed:activate("zoom_out")
 elif e is InputEventMouseMotion:
  if e.relative.length_squared()<.1:return
  using_pad=false
  idle=0.
  var p:Vector2=(e.position-anchor)/ratio
  hover=pick(p)
  if dragging==1:drag_time(p)
  if dragging==2:pan(Vector2(-e.relative.x,e.relative.y)/(ratio*900.))
 elif e is InputEventScreenTouch:
  if finger<0 and e.pressed:finger=e.index
  if finger==e.index:
   idle=0.
   tap((e.position-anchor)/ratio,e.pressed)
   if not e.pressed:finger=-1
 elif e is InputEventScreenDrag and e.index==finger:
  idle=0.
  if dragging==1:drag_time((e.position-anchor)/ratio)
  if dragging==2:pan(Vector2(-e.relative.x,e.relative.y)/(ratio*900.))
func tick(dt:float):
 if not alive:return
 idle+=dt
 if paused:
  if using_pad:
   var v=Vector2(float(axes.get(JOY_AXIS_RIGHT_X,0.)),-float(axes.get(JOY_AXIS_RIGHT_Y,0.)))
   if v.length()>.182:pan(v*dt*.564)
  if dirty:seek(present)
 else:
  axes.clear()
  var t0:=present
  seek(t0+dt)
  sound_between(t0,present)
  if present>=duration:
   ended()
   return
 queue_redraw()

func shortcut(key:String,code:String,note:String,x:float,alpha:float):
 var c:=a(LIGHT if hover==key else PAPER,alpha)
 var reach=bind_label(code,note,x,34.,19,using_pad,c)
 buttons[key]=Rect2(x-10.,6.,reach+20.,55.)
func sound_between(_t0:float,_t1:float):
 pass
func ended():
 back()
func image_layer():
 pass
func captions():
 pass
func introduction():
 pass
func fade_amount()->float:
 return 0.
func pan_help()->String:
 return "十字键缩放、逐帧   右摇杆平移" if using_pad else "滚轮缩放   拖动平移   , . 逐帧"
func console_controls(alpha:float):
 if alpha<=.0:return
 var pad:=using_pad
 shortcut("pause","A" if pad else "空格","继续" if paused else "暂停",43.,alpha)
 shortcut("previous","LB" if pad else "←","上一镜",213.,alpha)
 shortcut("next","RB" if pad else "→","下一镜",385.,alpha)
 shortcut("playback","X" if pad else "R","重播",553.,alpha)
 shortcut("caption","Y" if pad else "C","关字幕" if caption else "开字幕",704.,alpha)
 if paused:
  shortcut("reset","RS" if pad else "0","复位",869.,alpha)
  txt(pan_help(),1023.,34.,17,a(MUTED,alpha),-1.,false,343.)
 shortcut("leave","B" if pad else "Esc","返回",1427.,alpha)
 var x=RUNWAY.position.x
 var y=RUNWAY.get_center().y
 var w=RUNWAY.size.x
 var cursor:float=x+w*present/duration
 txt(clock_label(present),45.,y,17,a(PAPER,alpha),-1.,false,90.)
 txt(clock_label(duration),1555.,y,17,a(MUTED,alpha),1.,false,90.)
 line(x,y,x+w,y,a(Color("607777"),alpha),2.)
 line(x,y,cursor,y,a(LIGHT,alpha),2.46)
 for u in markers:
  var loc:float=x+w*u[0]/duration
  diamond(loc,y,4.94,a(LIGHT if loc<=cursor else MUTED,alpha))
 disk(cursor,y,6.883,a(PAPER,alpha))
 if hover=="seek" or dragging==1:circle(cursor,y,11.,a(LIGHT,alpha))
 if paused:
  var title:String=markers[roll.shot][1]
  txt("%02d   /   %02d     %s"%[roll.shot+1,markers.size(),title],800.,886.,17,a(GOLD,alpha),0.)
func _draw():
 if not alive:return
 draw_set_transform(anchor,0.,Vector2.ONE*ratio)
 image_layer()
 var margin:=(size/ratio-Vector2(1600.,900.))*.5
 var matte:=Color("061115")
 rect(-margin.x-1.,-margin.y-1.,1602.+2.*margin.x,margin.y+BARS+1.,matte)
 rect(-margin.x-1.,900.-BARS,1602.+2.*margin.x,margin.y+BARS+1.,matte)
 rect(-margin.x-1.,0.,margin.x+1.,900.,matte)
 rect(1600.,0.,margin.x+1.,900.,matte)
 if caption:
  wash(0.,675.,1600.,900.-BARS-675.,a(BLACK,.0),a(BLACK,.339),true)
  captions()
 introduction()
 var dim:=fade_amount()
 if dim>0.:rect(.0,BARS,1600.,900.-BARS*2.,a(matte,dim))
 buttons.clear()
 if not hidden_controls:
  var strength:=1. if paused or dragging!=0 else 1.-smoothstep(2.89,3.248,idle)
  console_controls(strength)

