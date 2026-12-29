extends Control
const B=preload("res://core/book.gd")
const Atlas=preload("res://core/atlas.gd")
const F=preload("res://core/fighter.gd")
const Ports=preload("res://core/ports.gd")
const FONT=preload("res://art/WindSC.ttf")
const PAPER=Color("fff6df")
const WHITE=Color("fffefa")
const GOLD=Color("e9be71")
const LIGHT=Color("ffe397")
const MINT=Color("68f5ce")
const SKY=Color("76ddff")
const ROSE=Color("ff7965")
const INK=Color("0b2128")
const BG=Color("0c2027")
const MUTED=Color("afd0cb")
const DIM=Color("719395")
const SHADE=Color(.024,.076,.092,.52)
const BLACK=Color("071920")
const SAND=Color("cbac77")
const EPIC=Color("cf9aff")

func a(c:Color,alpha:float)->Color:return Color(c,clampf(alpha,0.,1.))
func rect(x:float,y:float,w:float,h:float,c:Color):
	draw_rect(Rect2(x,y,w,h),c)
func frame(x:float,y:float,w:float,h:float,c:Color,width:=1.):
	draw_rect(Rect2(x,y,w,h),c,false,width,true)
func line(x:float,y:float,x2:float,y2:float,c:Color,width:=1.4):
	draw_line(Vector2(x,y),Vector2(x2,y2),c,width,true)
func disk(x:float,y:float,r:float,c:Color):
	draw_circle(Vector2(x,y),r,c,true,-1.,true)
func circle(x:float,y:float,r:float,c:Color,width:=1.3):
	draw_arc(Vector2(x,y),r,0,TAU,72,c,width,true)
func arc(x:float,y:float,r:float,start:float,end:float,c:Color,width:=1.3):
	draw_arc(Vector2(x,y),r,start,end,48,c,width,true)
func diamond(x:float,y:float,r:float,c:Color,h_factor:=1.):
	draw_colored_polygon(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r*h_factor),Vector2(x+r,y),Vector2(x,y+r*h_factor)]),c)
func diamond_line(x:float,y:float,r:float,c:Color,width:=1.4,h_factor:=1.):
	draw_polyline(PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r*h_factor),Vector2(x+r,y),Vector2(x,y+r*h_factor),Vector2(x-r,y)]),c,width,true)
func poly(coords:Array,c:Color):
	var p:=PackedVector2Array()
	for i in range(0,coords.size(),2):p.append(Vector2(coords[i],coords[i+1]))
	draw_colored_polygon(p,c)
func path(coords:Array,c:Color,stroke:=1.4):
	var p:=PackedVector2Array()
	for i in range(0,coords.size(),2):p.append(Vector2(coords[i],coords[i+1]))
	draw_polyline(p,c,stroke,true)
func wash(x:float,y:float,w:float,h:float,left:Color,right:Color,vertical:=false):
	var pts:=PackedVector2Array([Vector2(x,y),Vector2(x+w,y),Vector2(x+w,y+h),Vector2(x,y+h)])
	draw_polygon(pts,PackedColorArray([left,left if vertical else right,right,right if vertical else left]))
func band(x:float,y:float,w:float,h:float,c:Color,tip:=12.):
	poly([x,y+h*.5,x+tip,y,x+w-tip,y,x+w,y+h*.5,x+w-tip,y+h,x+tip,y+h],c)
func boxcut(r:Rect2,c:Color,corner:=6.,edge:Color=Color.TRANSPARENT,line_width:=1.):
	var x:=r.position.x
	var y:=r.position.y
	var xx:=r.end.x
	var yy:=r.end.y
	var p:=PackedVector2Array([Vector2(x+corner,y),Vector2(xx-corner,y),Vector2(xx,y+corner),Vector2(xx,yy-corner),Vector2(xx-corner,yy),Vector2(x+corner,yy),Vector2(x,yy-corner),Vector2(x,y+corner)])
	draw_colored_polygon(p,c)
	if edge.a>0.:
		p.append(p[0])
		draw_polyline(p,edge,line_width,true)
func text_width(s:String,pt:int)->float:return FONT.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt).x
# Position denotes the typographic centre line. align -1 left, 0 middle, 1 right.
func txt(s:String,x:float,y:float,pt:int=22,c:Color=PAPER,align:float=-1.,shadow:=false,max_width:float=0.):
	if c.a<=.001 or s.is_empty():return
	var w:=text_width(s,pt)
	if max_width>0 and w>max_width:
		pt=maxi(10,floori(pt*max_width/w))
		w=text_width(s,pt)
	var p:=Vector2(roundf(x-w*(align+1.)*.5),roundf(y+(FONT.get_ascent(pt)-FONT.get_descent(pt))*.5))
	if shadow:
		draw_string_outline(FONT,p+Vector2(.4,1.6),s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,4,Color(.008,.036,.052,.66*c.a))
	draw_string(FONT,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,pt,c)
func spaced(s:String,x:float,y:float,pt:int,tracking:float,c:Color=PAPER,center:=true,shadow:=false):
	var xx:=x
	if center:
		for ch in s:xx-=(text_width(ch,pt)+tracking)*.5
		xx+=tracking*.5
	for ch in s:
		txt(ch,xx,y,pt,c,-1.,shadow)
		xx+=text_width(ch,pt)+tracking
func para(s:String,x:float,y:float,w:float,pt:int,c:Color,gap:float=1.51)->float:
	var cur:=""
	for ch in s:
		if ch=="\n" or (text_width(cur+ch,pt)>w and not "，。！？、）".contains(ch)):
			txt(cur,x,y,pt,c)
			y+=pt*gap
			cur=""
		if ch!="\n":cur+=ch
	txt(cur,x,y,pt,c)
	return y+pt*gap
func edge_line(x:float,y:float,w:float,c:Color,gem:=true):
	var m:=x+w*.5
	wash(x,y,w*.44,1.4,a(c,0.),c)
	wash(m+.06*w,y,w*.44,1.4,c,a(c,0.))
	if gem:
		diamond_line(m,y,6.,c,1.4)
		diamond(m,y,2.6,c)
		for t in [-1.,1.]:
			line(m+t*.06*w,y,m+t*11.,y,c)
			diamond(m+t*13.,y,2.5,c)
func crest(x:float,y:float,s:float,c:Color,core:Color):
	diamond(x,y,s*.216,c,3.16)
	diamond(x,y,s*.141,core,2.56)
	for t in [-1.,1.]:
		for i in 2:
			var pos:=y+i*.201*s
			var w:float=s*(.68-i*.149)*t
			poly([x+t*.116*s,pos-.136*s,x+w,pos-.352*s,x+w*.712,pos-.096*s,x+t*.151*s,pos+.036*s],c)
func keycap(k:String,x:float,y:float,pt:=17,c:Color=PAPER,pad:=false)->float:
	var h:=pt+10.
	var w:=maxf(h,text_width(k,pt)+14.)
	var fill:=Color(.019,.063,.079,c.a*.84)
	if pad and k in ["A","B","X","Y","↑","↓","←","→","LS","RS"]:
		w=h
		disk(x,y,h*.5,fill)
		circle(x,y,h*.5,c,1.7)
	else:
		boxcut(Rect2(x-w*.5,y-h*.5,w,h),fill,3.8,c,1.19)
	txt(k,x,y-.8,pt,c,0.)
	return w
func bind_label(k:String,msg:String,x:float,y:float,pt:=19,pad:=false,c:Color=PAPER)->float:
	var w:=maxf(pt+10,text_width(k,pt-2)+14)
	keycap(k,x+w*.5,y,pt-2,c,pad)
	txt(msg,x+w+10,y,pt,c,-1.,true)
	return w+text_width(msg,pt)+10.


static var icons:Dictionary={}
static func portrait_icon(k:String)->String:
	if k.begins_with("face_hero") and preload("res://world/rig_budget.gd").style==1:
		var alternate:=k+"_guyan"
		if ResourceLoader.exists("res://art/icons/"+alternate+".png"):return alternate
	return k
func icon(k:String,x:float,y:float,d:float,opacity:=1.,drop:=true):
	k=portrait_icon(k)
	if not icons.has(k):
		var file:="res://art/icons/"+k+".png"
		if not ResourceLoader.exists(file):return
		icons[k]=load(file)
	var r:=Rect2(x-d*.5,y-d*.5,d,d)
	if drop:draw_texture_rect(icons[k],Rect2(r.position+Vector2(2.,3.),r.size),false,Color(.013,.046,.072,.5*opacity))
	draw_texture_rect(icons[k],r,false,Color(1,1,1,opacity))
func heart(x:float,y:float,d:float,amt:float,base:Color=Color("fb514a")):
	var sizes:=[Vector2(-.97,-.098),Vector2(-.92,-.524),Vector2(-.61,-.825),Vector2(-.281,-.786),Vector2(0.,-.51),
		Vector2(.281,-.786),Vector2(.61,-.825),Vector2(.92,-.524),Vector2(.97,-.098),Vector2(.726,.328),Vector2(.0,.962),Vector2(-.726,.328)]
	var pts:=PackedVector2Array()
	var small:=PackedVector2Array()
	var center:=Vector2(x,y)
	for v in sizes:
		pts.append(center+v*(d*.564)+Vector2(0,1.))
		small.append(center+v*(d*.471))
	draw_colored_polygon(pts,Color(.058,.074,.109,.81))
	draw_colored_polygon(small,Color("4b383d"))
	if amt<=0.:return
	var outline:=PackedVector2Array()
	var xx:=x+(amt-.5)*d
	for i in small.size():
		var p:=small[i]
		var q:=small[(i+1)%small.size()]
		if p.x<=xx:outline.append(p)
		if (p.x<xx and q.x>xx) or (p.x>xx and q.x<xx):
			outline.append(p.lerp(q,(xx-p.x)/(q.x-p.x)))
	if outline.size()>2:
		var colors:=PackedColorArray()
		for p in outline:
			var h:=clampf((p.y-y)/d+.44,0.,1.)
			colors.append(base.lightened(.094).lerp(base.darkened(.33),h*h))
		draw_polygon(outline,colors)
	if amt>.34:
		var q:=d*.47
		poly([x-.74*q,y-.36*q,x-.531*q,y-.626*q,x-.298*q,y-.58*q,x-.61*q,y-.24*q],Color("ffceac"))
	if amt>.97:
		var q:=d*.47
		poly([x+.33*q,y+.16*q,x+.866*q,y-.168*q,x+.653*q,y+.28*q,x,y+.944*q],base.darkened(.24))
func glyph(k:String,x:float,y:float,r:float,c:Color=PAPER,stroke:=2.):
	var p:=Vector2(x,y)
	match k:
		"camera":
			path([x-r,y-r*.58,x-r*.5,y-r*.58,x-r*.28,y-r*.89,x+r*.28,y-r*.89,x+r*.51,y-r*.58,x+r,y-r*.58,x+r,y+r*.73,x-r,y+r*.73,x-r,y-r*.58],c,stroke)
			circle(x,y+.04*r,.407*r,c,stroke*.94)
			disk(x+r*.71,y-r*.32,.079*r,c)
		"new","compass","play","continue":
			if k=="continue":
				poly([x-r*.53,y-r*.78,x+r*.69,y,x-r*.53,y+r*.78],c)
			else:
				circle(x,y,r*.76,c,stroke*.77)
				poly([x-r*.316,y-.064*r,x+r*.594,y-r,x+r*.31,y+r*.179,x-r*.616,y+r*.979],c)
				diamond(x,y,r*.167,INK)
			if k=="new":diamond(x-r*.71,y-r*.71,r*.136,c)
		"group","lobby":
			for t in [-1.,1.]:
				circle(x+t*r*.443,y-r*.327,r*.264,c,stroke)
				arc(x+t*r*.443,y+r*.573,r*.452,PI,TAU,c,stroke)
				line(x+t*r*.89,y+r*.585,x+t*r*.041,y+r*.585,c,stroke)
		"slot","load","save","saves","book","guide":
			path([x-r*.811,y-r*.72,x-r*.811,y+r*.665,x+r*.713,y+r*.665,x+r*.713,y-r*.72,x-r*.811,y-r*.72],c,stroke)
			line(x-r*.43,y-r*.69,x-r*.43,y+r*.66,c,stroke*.75)
			poly([x-r*.13,y-r*.67,x+r*.419,y-r*.67,x+r*.419,y+.09*r,x+r*.148,y-.13*r,x-r*.13,y+.09*r],c)
			line(x-r*.811,y+r*.377,x+r*.697,y+r*.377,c,stroke*.777)
		"build","builder","blueprints","hammer":
			path([x-r*.847,y+r*.683,x+r*.222,y-r*.423,x+r*.417,y-r*.214,x-r*.64,y+r*.89,x-r*.847,y+r*.683],c,stroke)
			poly([x-r*.342,y-r*.586,x+r*.077,y-r,x+r*.956,y-r*.152,x+r*.516,y+r*.31],c)
			diamond(x-r*.61,y-r*.392,r*.16,c)
		"settings","gear":
			for j in 3:
				var yy:=y+(j-1)*r*.561
				var mid:=x+(-.29 if j!=1 else .391)*r
				line(x-r*.862,yy,mid-.173*r,yy,c,stroke)
				line(mid+.173*r,yy,x+r*.862,yy,c,stroke)
				diamond(mid,yy,r*.232,c)
		"inventory","bag":
			boxcut(Rect2(x-.702*r,y-.53*r,r*1.404,r*1.27),Color.TRANSPARENT,r*.23,c,stroke)
			arc(x,y-.51*r,.354*r,PI,TAU,c,stroke)
			path([x-r*.667,y-r*.254,x,y+.132*r,x+r*.667,y-r*.254],c,stroke*.81)
			diamond(x,y+.175*r,r*.212,c)
		"map":
			for t in [-1.,1.]:
				var xx:float=x+t*r*.33
				line(xx,y+t*r*.184-r*.659,xx,y+t*r*.184+r*.659,c,stroke)
			path([x-r*.96,y-r*.43,x-r*.335,y-r*.84,x+r*.335,y-r*.482,x+r*.96,y-r*.804,x+r*.96,y+r*.518,x+r*.335,y+r*.828,x-r*.335,y+r*.485,x-r*.96,y+r*.9,x-r*.96,y-r*.43],c,stroke)
		"home","menu":
			path([x-r,y,x,y-r*.83,x+r,y],c,stroke)
			path([x-r*.672,y-.147*r,x-r*.672,y+.74*r,x+r*.672,y+.74*r,x+r*.672,y-.147*r],c,stroke)
			rect(x-.195*r,y+.112*r,.38*r,.645*r,c)
		"quit","exit":
			arc(x,y,r*.742,-1.09,PI+1.09,c,stroke)
			line(x,y-r*.932,x,y+.02*r,c,stroke)
		"retry","respawn","undo","redo":
			var t:=1. if k!="redo" else -1.
			arc(x,y,r*.718,-1.889 if t>0 else -4.34,2.139 if t>0 else -1.1,c,stroke)
			poly([x-t*r*.83,y-r*.614,x-t*r*.116,y-r*1.073,x-t*r*.086,y-r*.267],c)
		"skill","wind":
			for j in 3:
				var yy:=y+(j-1)*r*.47
				var dx:float=[.32,.69,.126][j]*r
				line(x-r*(.72 if j!=1 else .961),yy,x+dx,yy,c,stroke)
				arc(x+dx,yy-r*.182,r*.182,-PI*.84,PI*.5,c,stroke)
		"drop","water","poison":
			poly([x,y-r*.94,x+r*.55,y-.075*r,x+r*.526,y+.45*r,x,y+r*.815,x-r*.526,y+.45*r,x-r*.55,y-.075*r],c)
			line(x-r*.272,y-.021*r,x-r*.126,y+r*.361,WHITE,stroke*.77)
		"spirit","heal":
			for j in 5:
				var u:=Vector2.from_angle(1.25663*j-PI*.5)
				var v:=u.orthogonal()
				draw_colored_polygon(PackedVector2Array([p+u*r,p+v*r*.219+u*r*.422,p+u*.101*r,p-v*r*.219+u*r*.422]),c)
			disk(x,y,.19*r,c)
		"chest":
			boxcut(Rect2(x-.83*r,y-.55*r,r*1.66,r*1.149),c,.193*r)
			rect(x-.842*r,y-.134*r,1.686*r,.162*r,INK)
			rect(x-.146*r,y-.156*r,.292*r,.342*r,INK)
		"camp":crest(x,y,r*1.41,c,INK)
		"lock":
			arc(x,y-.136*r,.472*r,PI,TAU,c,stroke)
			boxcut(Rect2(x-r*.638,y-.17*r,r*1.276,.91*r),c,.096*r)
			diamond(x,y+.198*r,.17*r,INK)
		"target":
			diamond_line(x,y,r,c,stroke)
			diamond(x,y,r*.471,c)
		"arrow","next":
			path([x-.294*r,y-.59*r,x+.347*r,y,x-.294*r,y+.59*r],c,stroke)
		"check":
			path([x-.74*r,y-.096*r,x-.227*r,y+.445*r,x+.78*r,y-.621*r],c,stroke)
		"plus":
			line(x-r*.66,y,x+r*.66,y,c,stroke)
			line(x,y-.66*r,x,y+.66*r,c,stroke)
		"back","close":
			line(x-r*.55,y-r*.55,x+r*.55,y+r*.55,c,stroke)
			line(x-r*.55,y+r*.55,x+r*.55,y-r*.55,c,stroke)
		_:
			diamond_line(x,y,r,c,stroke)
			diamond(x,y,r*.37,c)


func _meter(x:float,y:float,width:float,height:float,f:float,start:Color,end:Color,trail:float):
	var h2:=height*.5
	var tip:=h2*.78
	band(x-3.,y-h2-2.6,width+6.,height+5.2,Color(.022,.057,.079,.89),tip+1.9)
	if trail>f and trail>.02:band(x,y-h2,width*clampf(trail,.0,1.),height,GOLD,tip)
	if f<=.012:return
	var amt:=clampf(f*width,tip*2.01,width)
	var pts:=PackedVector2Array([Vector2(x,y),Vector2(x+tip,y-h2),Vector2(x+amt-tip,y-h2),Vector2(x+amt,y),Vector2(x+amt-tip,y+h2),Vector2(x+tip,y+h2)])
	draw_polygon(pts,PackedColorArray([start,start,end,end,end.darkened(.22),start.darkened(.23)]))
	if amt>tip*2.3:line(x+tip,y-h2+1.,x+amt-tip,y-h2+1.,a(WHITE,.54),1.29)
