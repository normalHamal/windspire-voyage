## Reopen the ceremony in a private stage over either the conversation or
## the writing desk. All changes here, including the hair switch, are local.
extends "res://ui/screening.gd"
const Film=preload("res://invest/film.gd")
const Story=preload("res://core/chronicle.gd")
const Cards=preload("res://signets/seals.gd")
const WORDS={
 "haven":["阿禾问，海上还有风吗？","把鸟头对准海，松开手。","你瞧，它知道回家的路。"],
 "court":["最后一排，还有人没看清。","把灯转过去，让他看着我的手。","我叫芦霁。这句话，我作证。"],
 "fen":["零七一。外婆的药船。","你摸，这道细痕是渡绳磨的。","绳子一紧，我就知道有人回来了。"],
 "kiln":["凑近些。这个字铸反了。","你把它印在雪上，念给我听。","是我师父的名字。"],
 "bell":["等一等。井底还没回话。","……九，十。","听见没？他们说，收到了。"],
 "keep":["先卸下盔，再报名字。","末尾这一行，我一直给你留着。","岑渡。到。"],
 "spire":["这根金羽原在船头。","归汀最后一艘驿舟，用它认路。","往后你去哪儿，它便替你记着。"]
}
const SOUNDS=[
 [.419,"leather",-17.7,.928,.26],[1.913,"stonerest",-8.66,1.29,.033],
 [2.792,"leather",-14.2,1.293,-.212],[3.917,"stonepick",-6.3,1.045,-.03],
 [4.187,"gear",-19.02,1.221,-.19],[5.683,"tick",-20.7,.76,-.23],
 [7.362,"effort",-25.4,.88,-.14],[7.77,"leather",-13.5,.97,-.22],
 [9.166,"gear",-22.1,.993,.29],[9.752,"heal",-18.1,1.36,.09]
]
var key:=""
var film:Film
var territory:Dictionary
var actor:Dictionary
var die_name:=""
var silent:=false
var mute_input:=false
func setup(shell,slug:String):
 handoff=shell
 key=slug
 using_pad=handoff.ports.last>=0
 territory=Story.AREAS[key]
 actor=Story.CAST[territory.folk[0]]
 die_name=Cards.NAMES[Story.ORDER.find(key)]
 mouse_filter=MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 markers=Film.CameraRoll.MARKS
 duration=Film.CameraRoll.LENGTH
 zoom_limit=Vector2(-.177,1.022)
 film=Film.new()
 add_child(film)
 film.setup(key,int(handoff.opts.hair),dimensions(),int(handoff.opts.quality))
 roll=film.roll
 view={"vp":film}
 alive=true
 reshape()
 seek(.0)
func dimensions()->Vector2i:
 var canvas:=get_viewport().get_visible_rect().size
 var height:=minf(canvas.x*9./16.,canvas.y)
 var u:=clampi(roundi(height/9.),42,[68,106,144][int(handoff.opts.quality)])
 if target_width>0:u=clampi(roundi(target_width/16.),25,240)
 return Vector2i(16*u,9*u)
func reshape():
 if not alive:return
 size=get_viewport().get_visible_rect().size
 ratio=maxf(.001,minf(size.x/1600.,size.y/900.))
 anchor=(size-Vector2(1600.,900.)*ratio)*.5
 area=Rect2(anchor,Vector2(1600.,900.)*ratio)
 film.size=dimensions()
 dirty=true
 queue_redraw()
func depart():
 if not alive:return
 alive=false
 film.finish()
 view.clear()
 roll=null
 handoff=null
 hide()
 queue_free()
func back():
 if alive:handoff.close_ceremony()
func ended():
 paused=true
 dirty=true
 idle=.0
func fade_amount()->float:
 return .0 if paused else 1.-smoothstep(.0,.348,present)
func sound_between(t0:float,t1:float):
 if silent:return
 for data in SOUNDS:
  if t0<data[0] and t1>=data[0]:handoff.mix.play(data[1],data[2],data[3],data[4])
func image_layer():
 if not is_instance_valid(film):return
 var tex:Texture2D=film.get_texture()
 draw_texture_rect(tex,Rect2(.0,.0,1600.,900.),false)
func key_action(k:Key)->String:
 if k==KEY_K:return "hair"
 if k==KEY_H or k==KEY_TAB:return "empty"
 return super.key_action(k)
func pad_action(idx:int)->String:
 if idx==JOY_BUTTON_LEFT_STICK:return "hair"
 if idx==JOY_BUTTON_BACK:return "empty"
 return super.pad_action(idx)
func handle(e:InputEvent):
 if not mute_input:super.handle(e)
func tap(p:Vector2,down:bool):
 if down and hidden_controls and (p.y<BARS or p.y>900.-BARS or not paused):
  activate("empty")
  return
 super.tap(p,down)
func activate(id:String):
 if not alive:return
 if id=="empty":
  hidden_controls=not hidden_controls
  buttons.clear()
  idle=.0
  queue_redraw()
 elif id=="hair":
  film.hairstyle=1-film.hairstyle
  film.courier.hair_mode(film.hairstyle)
  seek(present)
  idle=.0
 else:
  super.activate(id)
func console_controls(alpha:float):
 if alpha<=.0:return
 super.console_controls(alpha)
 shortcut("hair","LS" if using_pad else "K","换束发" if film.hairstyle else "换归雁",1036.,alpha)
 shortcut("empty","View" if using_pad else "H","隐藏",1232.,alpha)
 if paused:
  var how:="十字键缩放、逐帧   右摇杆环视" if using_pad else "滚轮缩放   拖动环视   , . 逐帧"
  txt(how,1449.,885.,16,a(MUTED,alpha),1.,false,409.)
func pan_help()->String:
 return ""
func introduction():
 if hidden_controls:return
 var tint:=Color(territory.tint)
 var a0:=smoothstep(.062,.317,present)-smoothstep(1.192,1.47,present)
 if a0>.001:
  wash(.0,75.,721.,174.,a(BLACK,.36*a0),a(BLACK,.0))
  spaced(territory.title,74.,135.,29,4.,a(PAPER,a0),false,true)
  line(75.,180.,128.,180.,a(tint,a0),1.56)
  diamond(133.,180.,4.39,a(tint,a0))
  spaced(actor.name+"   /   授印",159.,180.,18,2.16,a(LIGHT,a0),false,true)
 var end:=smoothstep(9.59,10.16,present)
 if end>.001:
  wash(1078.,88.,538.,154.,a(BLACK,.0),a(BLACK,.34*end))
  txt(die_name+"   ·   "+territory.gift,1512.,154.,26,a(LIGHT,end),1.,true)
  line(1302.,193.,1505.,193.,a(tint,end*.588),1.5)
  diamond(1509.,193.,4.,a(tint,end))
func captions():
 var times:=[[.54,3.06],[3.33,6.47],[6.98,9.38]]
 for j in times.size():
  var begin:float=times[j][0]
  var end:float=times[j][1]
  if present<begin or present>=end:continue
  var w:=smoothstep(begin,begin+.19,present)-smoothstep(end-.24,end,present)
  txt(WORDS[key][j],800.,777.,26,a(PAPER,w),.0,true,1386.)
  break
