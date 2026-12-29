## Optional cutscene and inspection timeline. It borrows exactly one title
## viewport, restores it on exit and never opens a character or journey slot.
extends "res://ui/screening.gd"
const Scene=preload("res://prologue/waystation.gd")
const Flight=preload("res://prologue/airmail.gd")
const Coverage=preload("res://prologue/coverage.gd")
const Foley=preload("res://prologue/foley.gd")
const SUBTITLES:=[
 [4.567,7.469,"认汀盘上的针，四百年没动过了。"],
 [8.146,11.152,"今天，风从一个没有名字的方向吹来。"],
 [11.753,14.489,"湿透的邮袋里，装着七封信。"],
 [14.751,17.358,"寄出的日子，是四百年前。"],
 [20.069,22.995,"七封信，收信人都是我。"],
 [24.893,28.284,"寄信的那座城，早已从所有地图上消失。"],
 [29.159,31.482,"可我认得那个印。"]]
var stage:=Scene.new()
func setup(app):
 duration=Flight.END
 markers=Flight.MARKS
 roll=Coverage.new()
 handoff=app
 using_pad=app.ports.last>=0
 mouse_filter=MOUSE_FILTER_IGNORE
 texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
 var field=app.field
 field.visa.hide()
 view=field.views[0]
 saved={"pose":view.cam.transform,"fov":view.cam.fov,"near":view.cam.near,"far":view.cam.far,
        "layers":view.cam.cull_mask,"grade":view.lens.get_shader_parameter("grade"),
        "threshold":view.vp.mesh_lod_threshold}
 view.lens.set_shader_parameter("soft",0.)
 view.lens.set_shader_parameter("dusk",0.)
 view.vp.mesh_lod_threshold=1.11
 field.add_child(stage)
 stage.setup(field,int(app.opts.quality))
 roll.setup(stage,view.cam)
 reshape()
 idle=0.
 alive=true
 seek(.0)
func reshape():
 if not handoff:return
 size=get_viewport().get_visible_rect().size
 ratio=minf(size.x/1600.,size.y/900.)
 anchor=(size-Vector2(1600.,900.)*ratio)*.5
 area=Rect2(anchor,Vector2(1600.,900.)*ratio)
 view.tex.position=area.position
 view.tex.size=area.size
 var window:=get_window().size
 var fit=minf(window.x/1600.,window.y/900.)
 var goal=clampi(roundi(fit*900.),450,[648,972,1440][int(handoff.opts.quality)])
 if target_width>0:goal=roundi(target_width*9./16.)
 view.vp.size=Vector2i(roundi(goal*16./9.),goal)
 view.vp.mesh_lod_threshold=1.11
 view.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 dirty=true
 queue_redraw()
func depart():
 if not alive:return
 alive=false
 dragging=0
 stage.finish()
 var field=handoff.field
 view.cam.transform=saved.pose
 view.cam.fov=saved.fov
 view.cam.near=saved.near
 view.cam.far=saved.far
 view.cam.cull_mask=saved.layers
 view.lens.set_shader_parameter("grade",saved.grade)
 view.vp.mesh_lod_threshold=saved.threshold
 field.visa.show()
 field.resize()
 field.draw_frame(.0,.0)
 view.vp.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 view={}
 handoff=null
 hide()
 queue_free()
func sound_between(t0:float,t1:float):
 Foley.cross(handoff.mix,t0-.000001 if t0==.0 else t0,t1)
func fade_amount()->float:
 return 1.-Flight.arc(present,.0,.513,33.566,Flight.END)
func captions():
 if not caption:return
 for q in SUBTITLES:
  var value:=Flight.arc(present,q[0],q[0]+.231,q[1]-.241,q[1])
  if value>.0:
   txt(q[2],800.,778.,27,a(PAPER,value),.0,true,1220.)
   break
func introduction():
 var o:=Flight.arc(present,.426,1.119,3.13,4.084)
 if o>0.:
  var x:=92.
  wash(.0,509.,1600.,900.-BARS-509.,a(BLACK,.0),a(BLACK,.279*o),true)
  spaced("长风驿",x,692.,47,9.,a(PAPER,o),false,true)
  line(x+4.,736.,x+73.,736.,a(LIGHT,o),1.57)
  diamond(x+76.,736.,3.69,a(LIGHT,o))
  spaced("云海历四一二年",x+96.,736.,21,2.,a(PAPER,o),false,true)
 var g:=Flight.arc(present,31.276,32.098,33.889,34.362)
 if g>.0:
  rect(.0,BARS,1600.,900.-2.*BARS,a(BLACK,.425*g))
  for d in [-1.,1.]:
   line(800.+d*61.,382.,800.+d*149.,382.,a(GOLD,.8*g),1.33)
   diamond(800.+d*57.,382.,3.66,a(GOLD,.93*g))
  spaced("序章",800.,382.,24,8.,a(LIGHT,g),true,true)
  spaced("风从归汀来",800.,465.,61,15.,a(PAPER,g),true,true)
  crest(800.,554.,42.,a(GOLD,g),a(PAPER,g))
