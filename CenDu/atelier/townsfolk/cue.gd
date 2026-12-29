## Original chapter marks for the silent tableaux. Positions are in 1920×1080.
extends Control
const C=preload("coach.gd")
const W=1920.
const H=1080.
const GOLD=Color("dfbf82")
const PALE=Color("f8edd8")
const DIM=Color("bbc0bc")
const BASE=Color("080f13")
var body:FontFile
var strong:FontFile
var at:=0
var cards:Array
var info:Dictionary
var accent:Color
var notch:=0.
var clock:=.0
var gradient:=GradientTexture2D.new()
var shade:=ColorRect.new()

func setup(id:int,order:Array,folder:String)->bool:
 at=id
 cards=order
 body=FontFile.new()
 strong=FontFile.new()
 if body.load_dynamic_font(folder.path_join("Book.ttf"))!=OK:return false
 if strong.load_dynamic_font(folder.path_join("Bold.ttf"))!=OK:return false
 info=C.Chronicle.AREAS[C.Chronicle.ORDER[at]]
 accent=Color(info.tint).lerp(GOLD,.341)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 var grad=Gradient.new()
 grad.colors=PackedColorArray([Color(BASE,.0),Color(BASE,.11),Color(BASE,.54),Color(BASE,.802),Color(BASE,.977)])
 grad.offsets=PackedFloat32Array([0.,.21,.52,.82,1.])
 gradient.gradient=grad
 gradient.width=2
 gradient.height=380
 gradient.fill_from=Vector2(.0,.0)
 gradient.fill_to=Vector2(.0,1.)
 shade.size=Vector2(W,H)
 shade.color=Color(BASE,.0)
 add_child(shade)
 return true

func move(n:int):
 clock=n/239.
 var fade=1.
 if at==0:fade=smoothstep(.0,13.,n)
 if at==6:fade=1.-smoothstep(223.,239.,n)
 shade.color=Color(BASE,1.-fade)
 queue_redraw()

func stamp(word:String,pos:Vector2,sz:int,tint:Color,bold:=false,spacing:=.0):
 var face=strong if bold else body
 var width:=face.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x
 var here=pos-Vector2((width+spacing*(word.length()-1))*.5,0.)
 if spacing==.0:
  draw_string(face,here+Vector2(0,2.5),word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(BASE,.781))
  draw_string(face,here,word,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tint)
  return
 for u in word:
  draw_string(face,here+Vector2(0,2.5),u,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,Color(BASE,.781))
  draw_string(face,here,u,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,tint)
  here.x+=face.get_string_size(u,HORIZONTAL_ALIGNMENT_LEFT,-1,sz).x+spacing

func stroke(a:Vector2,b:Vector2,ink:Color=GOLD,width:=1.5):
 draw_line(a,b,ink,width,true)

func trace(p:Array,ink:Color=GOLD,width:=1.5):
 var s:=PackedVector2Array()
 for q in p:s.append(Vector2(q[0],q[1]))
 draw_polyline(s,ink,width,true)

func gem(c:Vector2,r:float,ink:Color):
 var p:=PackedVector2Array([c+Vector2.UP*r*1.38,c+Vector2.RIGHT*r,c+Vector2.DOWN*r*1.38,c+Vector2.LEFT*r])
 draw_colored_polygon(p,ink)
 draw_polyline(packed_loop(p),ink,1.,true)

func packed_loop(p:PackedVector2Array)->PackedVector2Array:
 var q=p.duplicate()
 q.append(q[0])
 return q

func ring(p:Vector2,r:float,ink:=GOLD,d:=1.5):
 draw_arc(p,r,.0,TAU,91,ink,d,true)

func motif(origin:Vector2):
 draw_set_transform(origin)
 var core=Color(GOLD,.802)
 var fire=accent.lerp(PALE,.42)
 ring(Vector2.ZERO,51,Color(accent,.418),1.2)
 draw_arc(Vector2.ZERO,45,-1.07,1.07,37,core,1.6,true)
 draw_arc(Vector2.ZERO,45,PI-1.07,PI+1.07,37,core,1.6,true)
 for i in 7:
  var a=(i+clock)*TAU/7.-PI/2.
  var p=Vector2(cos(a),sin(a))*51.
  draw_circle(p,4.69,BASE,true,-1.,true)
  ring(p,3.19,core)
  if i==at:draw_circle(p,2.69,fire,true,-1.,true)
 match at:
  0:
   trace([[-29,-6],[-6,-2],[23,-20],[8,14],[1,9],[-11,23],[-9,9],[-29,-6]],fire,2.4)
   trace([[-29,-6],[6,4],[23,-20],[-9,9]],core)
   trace([[-20,15],[-27,21]],core)
  1:
   trace([[0,-31],[12,-12],[10,5],[0,12],[-10,5],[-12,-12],[0,-31]],fire,2.4)
   trace([[-22,-5],[-16,11],[0,17],[16,11],[22,-5]],core,2.1)
   trace([[0,16],[0,26]],core,2.1)
   gem(Vector2(0,-4),4.8,fire)
   stroke(Vector2(-10,26),Vector2(10,26),core,2.1)
  2:
   trace([[0,-28],[-9,-15],[-12,-7],[-10,2],[-4,8],[4,8],[10,2],[12,-7],[9,-15],[0,-28]],fire,2.4)
   for i in 2:
    var y=12.+i*8.
    trace([[-23,y],[-16,y+4],[-9,y],[0,y+4],[9,y],[16,y+4],[23,y]],core,1.9)
   draw_arc(Vector2(1,-6),8,.3,1.34,12,fire,2.2,true)
  3:
   for j in 6:
    draw_set_transform(origin,j*PI/3.)
    trace([[0,-8],[0,-28]],fire,2.2)
    trace([[-6,-20],[0,-14],[6,-20]],core,1.7)
   gem(Vector2.ZERO,4.7,accent)
  4:
   trace([[-24,14],[-17,6],[-14,-12],[-8,-20],[0,-22],[8,-20],[14,-12],[17,6],[24,14],[-24,14]],fire,2.3)
   trace([[-19,8],[19,8]],core,1.9)
   ring(Vector2(0,-25),4.6,core)
   draw_arc(Vector2(0,16),7,0,PI,16,fire,2.4,true)
   gem(Vector2(0,-5),4.7,accent)
  5:
   trace([[-24,-19],[0,-8],[24,-19],[20,-5],[0,18],[-20,-5],[-24,-19]],fire,2.3)
   trace([[-21,-10],[0,1],[21,-10]],core,1.7)
   trace([[-14,4],[-10,18],[0,27],[10,18],[14,4]],core)
   gem(Vector2(0,7),3.5,fire)
  6:
   ring(Vector2.ZERO,20,core)
   draw_arc(Vector2.ZERO,26,-2.5,-.52,31,fire,2.,true)
   draw_arc(Vector2.ZERO,26,.64,2.61,31,fire,2.,true)
   for j in 4:
    draw_set_transform(origin,j*PI/2.+.17)
    trace([[-5,-5],[0,-26],[5,-5]],fire,1.8)
   gem(Vector2.ZERO,4.3,accent)
 draw_set_transform(Vector2.ZERO)

func _draw():
 draw_texture_rect(gradient,Rect2(0,737,W,343),false)
 for i in 2:
  var actor=cards[i]
  var resident=C.Chronicle.CAST[actor]
  var x=480.+960.*i
  var y=942.
  var name_length=resident.name.length()*55.
  var job_length=resident.job.length()*27.
  var length=name_length+job_length+36.
  stamp(resident.name,Vector2(x-.5*(job_length+36),y),51,PALE,true,5.)
  stamp(resident.job,Vector2(x+.5*(name_length+36),y-4),26,DIM,false,1.9)
  stroke(Vector2(x+.5*(name_length-job_length),y-33),Vector2(x+.5*(name_length-job_length),y-4),Color(accent,.72),1.7)
  var story=C.PARTS[actor][0]
  var len2=story.length()*37.+41.
  for signum in [-1,1]:
   var begin:=Vector2(x+signum*len2*.5,993.)
   var end=begin+Vector2(signum*57.,0.)
   stroke(begin,end,Color(accent,.58),1.25)
   gem(end,2.46,accent)
  stamp(story,Vector2(x,1005),27,accent,false,9.)
 motif(Vector2(960,298))
 var column=info.title
 var y=532.-(column.length()-1)*31.
 for glyph in column:
  stamp(glyph,Vector2(960,y),44,PALE,true)
  y+=62.
 stamp(info.epithet,Vector2(960,737),24,accent,false,4.)
 stroke(Vector2(960,83),Vector2(960,158),Color(accent,.352),1.3)
 gem(Vector2(960,163),3.2,accent)
 stamp("%02d"%[at+1],Vector2(960,211),24,GOLD,false,5.)
 stroke(Vector2(960,781),Vector2(960,853),Color(accent,.49),1.37)
 gem(Vector2(960,777),3.2,accent)
 stamp("无 声 小 戏",Vector2(960,917),22,Color(PALE,.87),false,1.)
 stamp("七 地 居 民",Vector2(960,959),17,Color(GOLD,.92),false,1.7)
 for j in 7:
  var p:=Vector2(960+(j-3)*17.,999.)
  if j==at:gem(p,3.7,accent)
  else:draw_circle(p,1.86,Color(GOLD,.49),true,-1.,true)
