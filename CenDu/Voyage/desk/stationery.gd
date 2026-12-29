## Original replies drawn into a 3:4 viewport. Its colour buffer is the paper
## on the desk and also the photograph, with no screen controls composited in.
extends SubViewport
const Story=preload("res://core/chronicle.gd")
const Face=preload("res://desk/replies.gd")
const Wen=preload("res://desk/Guiting.ttf")
const Washed=preload("res://desk/paper.gdshader")
const Estuary=preload("res://desk/estuary.gd")
const CANVAS:=Vector2(1500.,2000.)
const DIMS:=Vector2i(1800,2400)
const METRES:=Vector2(.156,.208)
const SQUARE:=.048
const CENTRE:=Vector2(343.,1115.)
const COAL=Color("171e1f")
const AMBER=Color("986736")
const RUBY=Color("9d3727")
const LINEN=Color("f1e7ce")
var tone:Color
var hand:=Node2D.new()
var stamp:=Sprite2D.new()
var fill:=ColorRect.new()
var index:=-1
var stamped:=false
var active:=false

static func contact()->Vector3:
 var sheet:=(CENTRE/CANVAS-Vector2(.5,.5))*METRES
 return Vector3(sheet.x,.026,sheet.y)
func setup():
 if active:return
 active=true
 name="JadePaper"
 size=DIMS
 world_2d=World2D.new()
 disable_3d=true
 gui_disable_input=true
 transparent_bg=false
 render_target_update_mode=UPDATE_DISABLED
 canvas_item_default_texture_filter=Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_LINEAR
 var mat:=ShaderMaterial.new()
 mat.shader=Washed
 mat.set_shader_parameter("tone",Color("f4ead3"))
 fill.size=Vector2(DIMS)
 fill.material=mat
 add_child(fill)
 hand.scale=Vector2(DIMS)/CANVAS
 hand.draw.connect(_letter)
 add_child(hand)
 hand.add_child(stamp)
 stamp.visible=false
 stamp.position=CENTRE
 stamp.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
func prepare(i:int,die:Texture2D):
 assert(i>=0 and i<7)
 if not active:setup()
 index=i
 tone=Color(Face.PIGMENT[index])
 stamp.texture=die
 if die:stamp.scale=Vector2.ONE*(SQUARE/METRES.x*CANVAS.x)/float(die.get_width())
 # Actual bottom and its positive footprint share the same X and Z axes.
 stamp.rotation=0.
 impression(false)
 hand.queue_redraw()
func impression(v:bool):
 stamped=v
 stamp.visible=v
 render_target_update_mode=UPDATE_ONCE
func _type(row:String,x:float,y:float,pt:int,gap:float,col:Color):
 for j in row.length():
  var ch:=row[j]
  var q:=Vector2(x,y+gap*j)
  if ch in "，。、？！；":
   if ch in "，。、":q+=Vector2(pt*.546,-pt*.544)
  var width:=Wen.get_string_size(ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
  q+=Vector2(-width*.5,Wen.get_ascent(pt)-Wen.get_height(pt)*.5)
  hand.draw_string(Wen,q.round(),ch,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,col)
func _frame():
 for margin in [38.,48.,52.]:
  hand.draw_rect(Rect2(Vector2.ONE*margin,CANVAS-Vector2.ONE*margin*2.),Color(tone,.57 if margin==48. else .455),false,3.65 if margin==48. else 1.4,true)
 for sx in [1.,-1.]:
  for sy in [1.,-1.]:
   var o:=Vector2(52. if sx>0 else 1448.,52. if sy>0 else 1948.)
   var pts:=PackedVector2Array()
   for v in [Vector2(0.,91.),Vector2(17.,91.),Vector2(17.,42.),Vector2(33.,42.),Vector2(33.,33.),Vector2(42.,33.),Vector2(42.,17.),Vector2(91.,17.),Vector2(91.,0.)]:pts.append(o+v*Vector2(sx,sy))
   hand.draw_polyline(pts,Color(AMBER,.92),3.,true)
   hand.draw_rect(Rect2(o+Vector2(18.*sx,18.*sy)-Vector2(4.,4.),Vector2(8.,8.)),AMBER)
func _letter():
 if index<0:return
 var code:String=Story.ORDER[index]
 var region:Dictionary=Story.AREAS[code]
 var message:Array=Face.LETTERS[index]
 Estuary.new().picture(hand,index)
 _frame()
 # A top-left registry slip and the narrow outer title occupy different folds.
 hand.draw_rect(Rect2(132.,86.,89.,98.),RUBY)
 _type(Face.NUMBER[index],177.,136.,52,48.,LINEN)
 _type(region.title,177.,236.,40,59.,tone)
 hand.draw_line(Vector2(233.,88.),Vector2(233.,468.),Color(AMBER,.404),1.8,true)
 hand.draw_line(Vector2(1138.,150.),Vector2(1138.,1147.),Color(tone,.36),1.65,true)
 _type(message[1],1281.,218.,104,132.,COAL)
 var start:=208.+132.*String(message[1]).length()
 var who:String=message[0]+"亲启"
 var rect0:=Rect2(1244.,start,75.,54.*who.length()+15.)
 hand.draw_rect(rect0,RUBY,false,2.,true)
 hand.draw_rect(rect0.grow(-5.),Color(RUBY,.64),false,1.16,true)
 _type(who,1281.,start+35.,41,54.,RUBY)
 for j in 4:
  var col:float=1023.-j*138.
  var text:String=message[j+2]
  var y:=j*21.+252.
  _type(text,col,y,61,minf(78.,(1293.-y)/float(text.length())),COAL)
 _type("云海历四一二年",428.,325.,42,58.,tone)
 _type("岑渡",307.,681.,75,91.,COAL)
func close():
 active=false
 render_target_update_mode=UPDATE_DISABLED
 if hand.draw.is_connected(_letter):hand.draw.disconnect(_letter)
 stamp.texture=null

