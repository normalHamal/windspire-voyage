## Player-facing controls around a separate 3D buffer. No menu, grid or
## notification can be present in the pixels written to the album.
extends "res://ui/ink.gd"
const Chamber=preload("res://photo/chamber.gd")
var still:=Chamber.new()
var host
var factor:=1.
var origin:=Vector2.ZERO
var border:=Rect2()
var hot:=""
var hit:Dictionary={}
var clean:=false
var grid:=false
var pad:=false
var js:=-9
var axes:Dictionary={}
var grip:=0
var held:=Vector2.ZERO
var live:=false
var busy:=false
var notice:=""
var life:=.0
var album:=""
var latest:=""
var file_no:=0
var frozen_out:=Vector2i.ZERO
var output:=Vector2i.ZERO
var phase:=0.
func setup(shell):
 host=shell
 mouse_filter=MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 pad=host.ports.last>=0
 if host.testing:
  album=ProjectSettings.globalize_path(host.vault.home).path_join("captures")
 else:
  var folder=OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
  if not folder.is_empty():album=folder.path_join("风栖遗境")
 add_child(still)
 still.setup(host)
 live=true
 reshape()
func reshape():
 size=get_viewport().get_visible_rect().size
 factor=maxf(.1,minf(size.x/1600.,size.y/900.))
 origin=(size-Vector2(1600.,900.)*factor)*.5
 output=still.RATIOS[still.cut]
 var target=Vector2(output)
 var fit=minf(size.x/target.x,size.y/target.y)
 border=Rect2((size-target*fit)*.5,target*fit)
 if not busy:
  var max_edge=1440. if host.opts.quality>0 else 1120.
  if still.cut>0:max_edge=1232.
  still.size=Vector2i((target*minf(max_edge/float(maxi(output.x,output.y)),1.)).round())
  still.update_image()
 queue_redraw()
func cancel():
 axes.clear();js=-9;grip=0;hot=""
func depart():
 cancel()
 live=false
 still.finish()
 hide()
 host=null
 queue_free()
func toast(s:String,duration:=2.4):
 notice=s
 life=duration
 queue_redraw()
func capture():
 if busy or not live:return
 if DisplayServer.get_name()=="headless":
  toast("当前没有可用的显示设备")
  return
 busy=true
 grip=0
 life=.0
 frozen_out=output
 still.size=output
 still.update_image()
 queue_redraw()
 # Wait for an actual draw after resizing. Never read an old split-screen image.
 for attempt in 2:
  still.render_target_update_mode=SubViewport.UPDATE_ONCE
  await RenderingServer.frame_post_draw
  if not live or not is_instance_valid(host):return
 var image=still.get_texture().get_image()
 var report:=""
 if image==null or image.is_empty() or image.get_size()!=frozen_out:
  report="画面未就绪，请再拍一次"
 else:
  var stamp:=Time.get_datetime_string_from_system(false,true).replace(":","-").replace(" ","_")
  var role="岑渡_"+str(still.seat+1)
  var spot:String=Atlas.NAMES.get(still.subject().region,"七钟群岛")
  var name0=spot.replace(" · ","_")+"_"+role+"_"+stamp
  var destination=write_plate(album,name0,image)
  if destination.is_empty() and not host.testing:
   album=ProjectSettings.globalize_path("user://album")
   destination=write_plate(album,name0,image)
  if destination.is_empty():report="保存失败，请检查目录权限和可用空间"
  else:
   latest=destination
   file_no+=1
   report="已保存   "+str(frozen_out.x)+" × "+str(frozen_out.y)+"     /     "+album
   host.mix.ui("page")
 busy=false
 reshape()
 toast(report,3.63)
func write_plate(dir:String,label:String,source:Image)->String:
 return preload("res://photo/album.gd").write_plate(dir,label,source)
func act(code:String):
 if code=="" or not live or busy:return
 match code:
  "back":
   if clean:clean=false
   else:
    host.back()
    return
  "photo":capture();return
  "next","prev":
   if host.sim.limit<2:return
   still.select(still.seat+(1 if code=="next" else -1))
  "view":still.cycle(1)
  "rev":still.cycle(-1)
  "feel":still.perform(1)
  "previous":still.perform(-1)
  "eyes":
   still.track=not still.track
   still.update_image()
  "light":
   still.light=posmod(still.light+1,still.LIGHTS.size())
   still.update_image()
  "shape":
   still.cut=posmod(still.cut+1,still.RATIOS.size())
   reshape()
  "iris":
   still.depth=posmod(still.depth+1,still.FOCUS.size())
   still.update_image()
  "hide":clean=not clean;hot=""
  "grid":grid=not grid
  "reset":still.reset()
  "near":still.push(.888)
  "far":still.push(1.126)
  _:return
 if code not in ["near","far"]:host.mix.ui("tick")
 queue_redraw()
func key(which:Key):
 match which:
  KEY_ESCAPE,KEY_F3,KEY_BACKSPACE:return "back"
  KEY_SPACE,KEY_ENTER,KEY_KP_ENTER:return "photo"
  KEY_Q:return "prev"
  KEY_E:return "next"
  KEY_V:return "view"
  KEY_B:return "rev"
  KEY_C:return "feel"
  KEY_Y:return "previous"
  KEY_G:return "eyes"
  KEY_L:return "light"
  KEY_TAB:return "shape"
  KEY_X:return "iris"
  KEY_H:return "hide"
  KEY_Z:return "grid"
  KEY_R,KEY_HOME:return "reset"
  KEY_UP,KEY_EQUAL,KEY_KP_ADD:return "near"
  KEY_DOWN,KEY_MINUS,KEY_KP_SUBTRACT:return "far"
 return ""
func button(which:int)->String:
 match which:
  JOY_BUTTON_A:return "photo"
  JOY_BUTTON_B:return "back"
  JOY_BUTTON_X:return "view"
  JOY_BUTTON_Y:return "light"
  JOY_BUTTON_LEFT_SHOULDER:return "prev"
  JOY_BUTTON_RIGHT_SHOULDER:return "next"
  JOY_BUTTON_DPAD_LEFT:return "iris"
  JOY_BUTTON_DPAD_RIGHT:return "shape"
  JOY_BUTTON_DPAD_DOWN:return "previous"
  JOY_BUTTON_DPAD_UP:return "feel"
  JOY_BUTTON_LEFT_STICK:return "eyes"
  JOY_BUTTON_RIGHT_STICK:return "reset"
  JOY_BUTTON_START:return "grid"
  JOY_BUTTON_BACK:return "hide"
 return ""
func at(p:Vector2)->String:
 if not clean:
  for k in hit:
   if hit[k].has_point(p):return k
 return ""
func handle(e:InputEvent):
 if not live:return
 if e is InputEventJoypadMotion:
  var threshold=host.opts.get("deadzone",.182)
  if e.device!=js:
   if absf(e.axis_value)<=threshold:return
   axes.clear()
   js=e.device
  axes[e.axis]=signf(e.axis_value)*maxf(.0,(absf(e.axis_value)-threshold)/(1.-threshold))
  if absf(e.axis_value)>threshold:pad=true;hot=""
 elif e is InputEventJoypadButton and e.pressed:
  if js!=e.device:axes.clear()
  js=e.device;pad=true;hot=""
  act(button(e.button_index))
 elif e is InputEventKey and e.pressed:
  pad=false
  var name0=key(e.physical_keycode if e.physical_keycode!=KEY_NONE else e.keycode)
  if not e.echo or name0 in ["near","far"]:act(name0)
 elif e is InputEventMouseMotion:
  pad=false
  if busy:return
  var point=(e.position-origin)/factor
  var delta=point-held
  if grip==MOUSE_BUTTON_LEFT:still.turn(delta)
  elif grip!=0:still.move(delta)
  held=point
  hot=at(held)
 elif e is InputEventMouseButton:
  pad=false
  if not e.pressed:
   if grip==e.button_index:grip=0
   return
  if busy:return
  held=(e.position-origin)/factor
  match e.button_index:
   MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
    still.push(pow(1.137,clampf(e.factor,.25,4.)*(1. if e.button_index==MOUSE_BUTTON_WHEEL_DOWN else -1.)))
   MOUSE_BUTTON_LEFT:
    var command=at(held)
    if command!="":act(command)
    elif e.double_click:act("view")
    else:grip=e.button_index
   MOUSE_BUTTON_MIDDLE,MOUSE_BUTTON_RIGHT:grip=e.button_index
 elif not busy and e is InputEventMagnifyGesture:still.push(1./maxf(e.factor,.11))
 elif not busy and e is InputEventPanGesture:still.push(pow(1.081,clampf(e.delta.y,-4.,4.)))
 if live:queue_redraw()
func tick(dt:float):
 if not live:return
 phase+=dt
 if life>.0:
  life=maxf(life-dt,.0)
  if life<=.35:queue_redraw()
 if not busy and js>=0 and not axes.is_empty():
  var rotate0=Vector2(axes.get(JOY_AXIS_RIGHT_X,.0),axes.get(JOY_AXIS_RIGHT_Y,.0))
  var pan0=Vector2(axes.get(JOY_AXIS_LEFT_X,.0),axes.get(JOY_AXIS_LEFT_Y,.0))
  var trigger=axes.get(JOY_AXIS_TRIGGER_LEFT,.0)-axes.get(JOY_AXIS_TRIGGER_RIGHT,.0)
  if rotate0.length_squared()>.001:still.turn(rotate0*dt*354.)
  if pan0.length_squared()>.001:still.move(-pan0*dt*748.)
  if absf(trigger)>.011:still.push(exp(trigger*dt*1.235))
  if rotate0.length_squared()+pan0.length_squared()+trigger*trigger>.001:queue_redraw()
 if busy:queue_redraw()


func badge(code:String,k:String,msg:String,x:float,y:float,width:float,paint:Color=PAPER):
 hit[code]=Rect2(x-10.,y-23.,width,46.)
 if hot==code:
  boxcut(hit[code],a(MINT,.124),6.,a(MINT,.618))
  paint=MINT
 bind_label(k,msg,x,y,20,pad,paint)
func option(i:int,code:String,k:String,label:String,choice:String,active:=false):
 var x=57.+i*205.
 var here=hot==code
 var tint=MINT if here or active else PAPER
 hit[code]=Rect2(x-12.,752.,191.,85.)
 if i!=0:line(x-19.,766.,x-19.,819.,a(GOLD,.355))
 if here:boxcut(hit[code],a(MINT,.116),6.,a(MINT,.69))
 keycap(k,x+23.,795.,17,tint,pad)
 spaced(label,x+55.,773.,16,2.7,MUTED,false,true)
 txt(choice,x+55.,805.,26,tint,-1.,true,115.)
func expose():
 var x=1397.
 hit.photo=Rect2(1284.,753.,254.,83.)
 var tint=MINT if hot=="photo" else GOLD
 boxcut(hit.photo,a(tint,.142),8.,a(tint,.9),1.58)
 var y=794.
 var bx=x-73.
 circle(bx,y,22.,tint,2.16)
 circle(bx,y,17.,a(tint,.8),1.08)
 for i in 6:
  var t=i*PI/3.+(.9*phase if busy else -.13)
  draw_line(Vector2(bx, y)+Vector2.from_angle(t)*17.,Vector2(bx,y)+Vector2.from_angle(t+1.245)*8.,tint,1.92,true)
 keycap("A" if pad else "Space",x-4.,y,17,tint,pad)
 spaced("留影",x+84.,y,27,4.,tint,true,true)
func _draw():
 if not live or not is_instance_valid(host):return
 hit.clear()
 draw_rect(Rect2(Vector2.ZERO,size),Color("08171c"))
 draw_texture_rect(still.get_texture(),border,false)
 draw_set_transform(origin,0.,Vector2.ONE*factor)
 var inside=Rect2((border.position-origin)/factor,border.size/factor)
 if not clean:
  if grid:
   for j in [1./3.,2./3.]:
    var mid=inside.position+inside.size*j
    line(mid.x,inside.position.y,mid.x,inside.end.y,a(WHITE,.359),1.1)
    line(inside.position.x,mid.y,inside.end.x,mid.y,a(WHITE,.359),1.1)
   for dir in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
    draw_line(Vector2(800.,450.)+dir*3.,Vector2(800.,450.)+dir*16.,a(PAPER,.63),1.67,true)
  if still.cut!=0:draw_rect(inside,a(GOLD,.408),false,1.06,true)
  var side=-origin.x/factor
  var full=1600.-side*2.
  wash(side,.0,full,167.,a(BLACK,.9),a(BLACK,.0),true)
  wash(side,670.,full,189.,a(BLACK,.0),a(BLACK,.931),true)
  rect(side,859.,full,41.,a(BLACK,.932))
  crest(79.,58.,48.,GOLD,MINT)
  spaced("旅途留影",135.,57.,33,6.,PAPER,false,true)
  line(321.,39.,321.,78.,a(GOLD,.56))
  var locale:String=Atlas.NAMES.get(still.subject().region,"七钟群岛")
  txt(locale,349.,43.,20,GOLD,-1.,true,285.)
  txt("%d × %d    /    PNG   ·   %d°"%[output.x,output.y,int(roundf(still.cam.fov))],349.,74.,17,PAPER,-1.,true)
  if host.sim.limit>1:
   hit.prev=Rect2(667.,31.,70.,48.)
   hit.next=Rect2(864.,31.,70.,48.)
   keycap("LB" if pad else "Q",697.,57.,17,MINT if hot=="prev" else PAPER,pad)
   keycap("RB" if pad else "E",901.,57.,17,MINT if hot=="next" else PAPER,pad)
   txt("旅人  %d / %d"%[still.seat+1,host.sim.limit],800.,57.,21,GOLD,0.,true)
  if still.clipped:txt("镜头避让",1193.,56.,19,LIGHT,1.,true)
  badge("reset","RS" if pad else "R","复位",1283.,56.,113.)
  badge("back","B" if pad else "Esc","返回",1424.,56.,134.)
  option(0,"view","X" if pad else "V","镜头",still.PLANS[still.frame_id])
  option(1,"feel","↑" if pad else "C","神情",still.describe())
  option(2,"eyes","LS" if pad else "G","目光","看镜头" if still.track else "自然",still.track)
  option(3,"light","Y" if pad else "L","光照",still.LIGHTS[still.light])
  option(4,"iris","←" if pad else "X","焦点",still.FOCUS[still.depth])
  option(5,"shape","→" if pad else "Tab","画幅",still.PRINTS[still.cut])
  expose()
  var hint="右摇杆  旋转     /     左摇杆  平移     /     LT   RT  缩放     /     ↓  上一神情" if pad else "左键  旋转     /     右键  平移     /     滚轮  缩放     /     B  上一镜头     /     Y  上一神情"
  txt(hint,63.,868.,18,MUTED,-1.,true,1027.)
  badge("grid","Menu" if pad else "Z","网格",1243.,867.,149.,MINT if grid else MUTED)
  badge("hide","View" if pad else "H","隐藏",1405.,867.,146.,MUTED)
 if busy or life>.0:
  var msg="正在冲印" if busy else notice
  var opacity=1. if busy else minf(1.,life*3.7)
  var width=clampf(text_width(msg,21)+94.,184.,1394.)
  var y=824. if clean else 688.
  boxcut(Rect2(800.-width*.5,y-27.,width,54.),a(BLACK,opacity*.92),7.,a(GOLD,opacity*.549))
  txt(msg,800.,y,21,a(PAPER,opacity),0.,false,width-44.)

