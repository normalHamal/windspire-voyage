## A completed choice unlocks only its own view of Guiting. The world, squad
## and character cameras are kept in place while this isolated scene is open.
extends "res://ui/screening.gd"
const Story=preload("res://core/chronicle.gd")
const Ending=preload("res://coda/ending.gd")

class Lens:
 var drift:=Vector2.ZERO
 var zoom:=.0
 var shot:=0
 var vp
 func _init(target):
  vp=target
 func segment(seconds:float)->int:
  var cut:=0
  for i in vp.marks.size():
   if float(vp.marks[i][0])<=seconds:cut=i
  return cut
 func move(seconds:float):
  shot=segment(seconds)
  vp.seek(seconds)

var kind:=""
var reply:Dictionary={}
var lines:Array=[]
var concert
var rect_lens:=Rect2(.0,.0,1600.,900.)
var side:=""
var spot:AudioStreamPlayer
var from_time:=-1.
func sound_layer():
 if DisplayServer.get_name()=="headless":return
 spot=handoff.mix.player("Master")
 spot.stream=handoff.mix.stream("dock_"+kind)
func tick(dt:float):
 var before:=present
 super.tick(dt)
 if not is_instance_valid(spot):return
 if paused:
  spot.stream_paused=true
  return
 spot.volume_db=linear_to_db(maxf(.0001,handoff.mix.sfx))
 var jump:bool=absf(before-from_time)>.055 or present<before
 if jump or not spot.playing and not spot.stream_paused:
  spot.stream_paused=false
  spot.play(before if present>=before else present)
 else:
  spot.stream_paused=false
  if absf(spot.get_playback_position()-before)>.204:spot.seek(before)
 from_time=present

func dimensions()->Vector2i:
 var canvas:=get_window().size
 var height:=minf(canvas.x*9./16.,canvas.y)
 var goal:=clampi(roundi(height/9.),48,[72,108,144][int(handoff.opts.quality)])
 if target_width>0:goal=maxi(32,roundi(target_width/16.))
 return Vector2i(16*goal,9*goal)

func setup(app):
 handoff=app
 using_pad=app.ports.last>=0
 mouse_filter=MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
 kind=app.sim.story.ending
 sound_layer()
 reply=Story.EPILOGUES[kind]
 var phrases:=String(reply.text).split("。",false)
 for s in phrases:lines.append(s+"。")
 lines.append(reply.answer)
 side="第一百天清晨" if kind=="moor" else "回信当夜"
 concert=Ending.new()
 add_child(concert)
 concert.setup(kind,dimensions(),int(app.opts.quality))
 markers=concert.marks
 duration=float(concert.duration)
 view={"vp":concert}
 roll=Lens.new(concert)
 zoom_limit=Vector2(.0,1.108)
 alive=true
 reshape()
 seek(.0)
func reshape():
 if not handoff:return
 size=get_viewport().get_visible_rect().size
 ratio=minf(size.x/1600.,size.y/900.)
 anchor=(size-Vector2(1600.,900.))*.5
 area=Rect2(anchor,Vector2(1600.,900.)*ratio)
 var goal:=dimensions()
 if concert and concert.size!=goal:concert.resize(goal)
 dirty=true
 queue_redraw()
func depart():
 if not alive:return
 alive=false
 if is_instance_valid(spot):
  spot.stop()
  spot.stream=null
  spot.queue_free()
  spot=null
 dragging=0
 if is_instance_valid(concert):
  concert.render_target_update_mode=SubViewport.UPDATE_DISABLED
  if concert.has_method("finish"):concert.finish()
 roll=null
 view.clear()
 handoff=null
 hide()
 queue_free()
func ended():
 # Loop in the current ending without advancing the saved expedition.
 reset_view()
 seek(fposmod(present,duration))
func fade_amount()->float:
 if paused:return .0
 return 1.-smoothstep(.0,.365,present)+smoothstep(duration-.41,duration,present)
func image_layer():
 if not is_instance_valid(concert):return
 var tex:Texture2D=concert.get_texture()
 var magnification:=exp(float(roll.zoom))
 var dims:=Vector2(concert.size)
 var crop:=dims/magnification
 var margin:=(dims-crop)*.5
 var offset:Vector2=(roll.drift*Vector2(.5625,1.)*dims).clamp(-margin,margin)
 draw_texture_rect_region(tex,rect_lens,Rect2(margin+offset,crop))
func introduction():
 var level:=smoothstep(.32,.91,present)-smoothstep(2.82,3.45,present)
 if level<.001:return
 wash(.0,90.,802.,265.,a(BLACK,.284*level),a(BLACK,.0))
 spaced(reply.title,109.,160.,43,8.,a(PAPER,level),false,true)
 line(110.,206.,181.,206.,a(LIGHT,level),1.39)
 diamond(184.,206.,3.6,a(LIGHT,level))
 spaced("归汀   /   "+side,210.,205.,20,2.12,a(LIGHT,level),false,true)
func captions():
 if not caption or lines.is_empty():return
 var t:=.72
 var limit:=duration-.43
 var total:=.0
 for phrase in lines:total+=float(phrase.length())+8.
 for i in lines.size():
  var phrase:String=lines[i]
  var end:=t+(limit-.72)*(phrase.length()+8.)/total
  if present>=t and present<end:
   var alpha:=smoothstep(t,t+.167,present)-smoothstep(end-.222,end,present)
   txt(phrase,800.,779.,27,a(LIGHT if i==lines.size()-1 else PAPER,alpha),.0,true,1356.)
   break
  t=end
