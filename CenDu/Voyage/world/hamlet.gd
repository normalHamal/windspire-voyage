## Timber frames and ironwork for the outer settlements.
## Everything is drawn as a solid skyline, a short-range detail mesh and lit panes.
## The detail mesh can disappear without leaving holes in a wall or a rooftop.
extends RefCounted
const A=preload("res://world/brush.gd")
const B=preload("res://core/book.gd")
const Y=Vector3.UP
const Z=Vector3.BACK
const X=Vector3.RIGHT
const umber=Color("402c24")
const oak=Color("674331")
const dry=Color("88624a")
const bone=Color("d3bc94")
const amber=Color("efb957")
const blue=Color("284a51")
const russet=Color("9f492e")
const red=Color("9a3928")
const black=Color("26272c")
const slate=Color("39424a")
const gold=Color("c78c41")
const iron=Color("414244")
var rim:A.Batch
var small:A.Batch
var glass:A.Batch
var area:String
var dice:=RandomNumberGenerator.new()
var cheap:bool
func _init(main:A.Batch,micro:A.Batch,panes:A.Batch,region:String,balanced:bool):
	rim=main
	small=micro
	glass=panes
	area=region
	cheap=balanced
	dice.seed=20631+region.hash()
func r(a:float,b:float)->float:return dice.randf_range(a,b)
static func roof(c:Color)->Color:return Color(c,.147)
static func lime(c:Color)->Color:return Color(c,.251)
static func stone(c:Color)->Color:return Color(c,.336)
static func ridge(c:Color)->Color:return Color(c,.42)
static func metal(c:Color)->Color:return Color(c,.508)
static func board(c:Color)->Color:return Color(c,.641)
static func soil(c:Color)->Color:return Color(c,.711)
static func leaf(c:Color)->Color:return Color(c,.862)
func bar(g:A.Batch,p:Vector3,q:Vector3,side:Vector3,w:float,h:float,c:Color):
	var dir:=(q-p).normalized()
	var z:=side.cross(dir).normalized()
	g.block((p+q)*.5,Vector3(w,(p-q).length(),h),c,Basis(dir.cross(z),dir,z))
func flat(g:A.Batch,p:Vector3,n:Vector3,u:Vector3,v:Vector3,c:Color):
	g.face(p-u-v,p+u-v,p+u+v,c,n,p-u+v)
# Annular frames are hollow even in backlight. The depth faces hide the gap
# between each projecting flange and the inset glass.
func hoop(g:A.Batch,p:Vector3,n:Vector3,u:Vector3,radius:float,thick:float,d:float,c:Color,count:=12):
	var v:=n.cross(u)
	var dark:=c.darkened(.332)
	for j in count:
		var a:Vector3=u*cos(j*TAU/count)+v*sin(j*TAU/count)
		var b:Vector3=u*cos((j+1)*TAU/count)+v*sin((j+1)*TAU/count)
		var q:=p+n*d
		g.face(p+a*radius,p+b*radius,q+b*radius,dark,a+b,q+a*radius,c)
		g.face(q+a*radius,q+b*radius,q+b*(radius-thick),c,n,q+a*(radius-thick))
func rose(p:Vector3,n:Vector3,u:Vector3,diameter:float,lit:bool):
	var a:=diameter*.5
	var t:=board(umber)
	rim.prism(p-n*.051,p+n*.027,a,a,t,12,true)
	var front:=p+n*.037
	var v:=n.cross(u)
	if lit:glass.prism(front-n*.004,front+n*.02,a*.823,a*.821,Color("e9b471"),12)
	hoop(rim,front,n,u,a,.047,.052,board(oak))
	hoop(small,front+n*.037,n,u,a*.864,.014,.027,metal(gold))
	for j in 4:
		var vec:=(u*cos(PI*j/4.)+v*sin(PI*j/4.))*a*.881
		var c:=front+n*.048
		if lit:small.prism(c-vec,c+vec,.017,.017,metal(iron),4,false)
		else:flat(small,c+v*a*(j-1.5)*.32,n,u*(.83*sqrt(1.-pow((j-1.5)*.37,2.))*a),v*.022,board(dry))
	small.prism(front+n*.046,front+n*.076,.049,.037,metal(gold),7,true)
func window(p:Vector3,x:Vector3,n:Vector3,w:float,h:float,tint:Color,shutters:bool,flowers:=false):
	var bi:=Basis(x,Y,n)
	var a:=w*.5
	var b:=h*.5
	var base:=p-n*.043
	rim.block(base,Vector3(w+.166,h+.193,.163),board(umber),bi)
	var pane:=p+n*.048
	var body:=tint.lerp(Color("758084"),r(.057,.233))
	var colour:=tint.lerp(Color("8c6845"),r(.233,.673))
	if body.b>body.r:colour=body.lerp(Color("29424d"),.331)
	glass.face(pane-x*a-Y*b,pane+x*a-Y*b,pane+x*a+Y*b,colour,n,pane-x*a+Y*b,body)
	for j in [-1.,1.]:
		var edge:Vector3=p+x*j*(a+.05)
		small.block(edge+n*.04,Vector3(.055,h+.114,.071),board(oak),bi)
		if shutters:
			var centre:Vector3=edge+x*j*(a*.441+.077)
			small.block(centre,Vector3(a*.875,h+.042,.052),board(blue.lightened(.071)),bi)
			for k in 5:
				var strip:Vector3=centre+n*.032+Y*b*(k-2)*.387
				small.face(strip-x*a*.395-Y*b*.129,strip+x*a*.395-Y*b*.129,strip+x*a*.395+Y*b*.121,board(blue.lightened(.063)),n,strip-x*a*.395+Y*b*.121,board(blue.darkened(.241)))
			for k in [-1.,1.]:flat(small,centre+n*.038+Y*b*.756*k,n,x*a*.432,Y*.022,metal(iron))
	rim.block(p+n*.079,Vector3(.041,h+.024,.045),board(umber),bi)
	rim.block(p+n*.081+Y*b*.242,Vector3(w,.043,.047),board(umber),bi)
	var sill:=p+n*.026-Y*(b+.08)
	rim.block(sill,Vector3(w+.279,.125,.346),stone(Color("aa9579")),bi)
	small.block(p+Y*(b+.113)+n*.027,Vector3(w+.216,.109,.225),board(dry),bi)
	var centre:=p+n*.089-Y*b*.379
	for side in [-1.,1.]:
		var at:Vector3=centre+x*side*a*.513
		for sg in [-1.,1.]:
			var end:Vector3=x*a*.464+Y*b*.584*sg
			flat(small,at,n,end,x*.0067,metal(iron))
	if flowers:
		var centrebox:=sill+n*.194+Y*.109
		small.block(centrebox,Vector3(w+.177,.19,.178),board(oak),bi)
		small.block(centrebox+Y*.078,Vector3(w+.208,.048,.228),board(dry),bi)
		if not cheap:
			for j in 9:
				var basepos:=centrebox+x*((j-4)*w*.11)+n*r(-.05,.051)+Y*.066
				var tip:=basepos+Y*r(.11,.257)+n*r(.031,.133)
				var green:=leaf(Color("657236").darkened(r(.0,.41)))
				flat(small,(basepos+tip)*.5,n+Y*.23,x*.039,(tip-basepos)*.5,green)
				flat(small,tip-n*.011,n+Y*.66,x*.062,n*.076,green)
				if j%3!=0:small.prism(tip,tip+Y*.062,.073,.043,leaf(Color("c4382b") if j%2 else Color("e89838")),4,true)
func rafters(ridge0:Vector3,eave:Vector3,z:Vector3,over:float,normal:Vector3,dye:Color):
	var pitch:=ridge0-eave
	var length:=pitch.length()
	var u:=pitch.normalized()
	var off:=z*over
	var tiles:=roof(dye)
	var dir:=normal.normalized()
	var dark:=board(umber)
	var planks:=board(oak)
	var count:=maxi(5,roundi(length/.37))
	var prev:=eave
	var lip:=dir*.049
	var base:=eave-dir*.071
	rim.prism(base-off,base+off,.102,.102,dark,7,true)
	small.prism(eave-off-dir*.042,eave+off-dir*.042,.059,.059,metal(iron),6,false)
	var drop:=minf(.162,.032*length)
	for j in count:
		var t:=float(j+1)/count
		var top:=eave+pitch*t-Y*(sin(t*PI)*drop)
		var bottom:=prev-lip*.316-u*.067
		var light:=tiles.darkened(.117*float(j%2))
		rim.face(bottom-off,bottom+off,top+off,light,dir,top-off,tiles.darkened(.067))
		rim.face(bottom-off,bottom+off,bottom+off-dir*.053,tiles.darkened(.362),-u,bottom-off-dir*.053)
		for side in [-1.,1.]:
			var edge:Vector3=off*side
			rim.prism(prev+edge-dir*.084,top+edge-dir*.084,.087,.087,planks,5,false)
			small.prism(prev+edge+z*side*.045,top+edge+z*side*.045,.061,.061,tiles.lightened(.091),6,false)
		prev=top
	# Real overlapping half-round tiles along the lower edge and ridge.
	var rows:=maxi(7,roundi(over*2./.208))
	for j in rows:
		var a:=eave-off+off*(float(j)+.5)*2./rows
		var front:=a-u*r(.052,.131)-dir*.013
		var width:=over/rows
		var c:=tiles.lightened(r(.0,.149))
		small.prism(front,a+u*.26-dir*.038,width*.685,width*.537,c,6,true)
		if j%3==1:
			small.prism(a-dir*.126+u*.36,a-dir*.124-u*.09,.073,.092,dark,5,true)
			small.prism(a-dir*.149-u*.096,a-dir*.124-u*.12,.037,.043,metal(gold),5,true)
	for side in [-1.,1.]:
		var p:Vector3=eave+off*side
		small.prism(p-dir*.071,p+z*side*.162-dir*.056,.118,.086,board(dry),6,true)
func hearth(base:Vector3,b:Basis,height:float):
	var top:=base+Y*height
	var rubble:=stone(Color("a16c54"))
	rim.block(base+Y*height*.45,Vector3(.473,height*1.1,.561),rubble,b)
	rim.block(top-Y*.044,Vector3(.584,.157,.681),stone(Color("917764")),b)
	small.block(top-Y*.196,Vector3(.525,.072,.61),board(umber),b)
	for k in [-1.,1.]:
		var pot:Vector3=top+b.z*k*.148+Y*.013
		rim.prism(pot,pot+Y*.348,.138,.109,stone(russet),8,true)
		small.prism(pot+Y*.269,pot+Y*.353,.142,.132,stone(russet.lightened(.113)),8,true)
		small.prism(pot+Y*.354,pot+Y*.355,.109,.109,board(black),8,true)
func door(centre:Vector3,b:Basis,pigment:Color,awning:Color):
	var z:=b.z
	var x:=b.x
	var front:=centre+Y*1.032
	rim.block(front,Vector3(1.135,2.051,.233),board(umber),b)
	rim.block(front+z*.124-Y*.088,Vector3(.861,1.776,.118),board(pigment),b)
	var face:=front+z*.19-Y*.087
	for j in 5:
		var q:=face+x*(j-2)*.167
		flat(small,q,z,x*.077,Y*.881,board(pigment.lightened(r(.0,.066))))
	for s in [-1.,1.]:
		var p:Vector3=face+x*s*.511
		small.block(p,Vector3(.121,1.937,.124),board(oak),b)
		small.block(p-Y*.764,Vector3(.204,.371,.209),stone(Color("a89576")),b)
		var fillet:Vector3=face+Y*s*.603+z*.016
		small.block(fillet,Vector3(.844,.092,.038),metal(iron),b)
		for j in 3:
			var a:=fillet+x*(j-1)*.331
			small.prism(a,a+z*.026,.031,.017,metal(gold),5)
	var key:=face+x*.248+Y*.043+z*.031
	small.prism(key,key+z*.048,.079,.057,metal(gold),9)
	hoop(small,key+z*.049-Y*.076,z,x,.078,.017,.014,metal(gold),10)
	small.block(front+Y*.946+z*.124,Vector3(1.328,.167,.191),board(dry),b)
	rose(front+Y*.594+z*.216,z,x,.383,true)
	for i in 2:
		rim.block(centre+Y*(.161-i*.079)+z*(.117+i*.31),Vector3(1.298+.226*i,.181,.614),stone(Color("94816e")),b)
	var canopy:=centre+Y*2.209+z*.277
	rim.block(canopy,Vector3(1.611,.132,.973),roof(awning),b*Basis(X,.278))
	for side in [-1.,1.]:
		var u:Vector3=canopy+x*side*.66-Y*.284
		small.prism(u-Y*.17-z*.133,u+Y*.104+z*.346,.063,.063,board(oak),5,true)
		small.prism(u+Y*.312-z*.461,u+Y*.062+z*.521,.064,.062,board(umber),5,true)
func chalet(at:Vector3,bearing:float,h:float,w:float,c:Color,plaster:Color):
	var b:=Basis(Y,bearing)
	var x:=b.x
	var z:=b.z
	var d:=w*.86
	var peak:=w*.463
	var forge:=area in ["kilns","copper"]
	var tint:=Color("934b39") if forge else plaster.lerp(Color("c5ad96"),r(.16,.41))
	var body:=stone(tint) if forge else lime(tint)
	var beams:=metal(iron) if forge else board(oak)
	var trim:=board(umber)
	var cover:=c
	if c.r>.54:cover=c.lerp(russet,.431).darkened(r(.03,.16))
	elif c.g>.36:cover=c.lerp(blue,.583)
	rim.block(at+Y*h*.5,Vector3(w,h,d),body,b)
	rim.block(at+Y*.329,Vector3(w+.117,.658,d+.111),stone(Color("927e68")),b)
	for ht in [.67,h-.127]:rim.block(at+Y*ht,Vector3(w+.148,.141,d+.134),beams,b)
	var high:=at+Y*h
	var ridge0:=high+Y*peak
	for sign0 in [-1.,1.]:
		var face:Vector3=at+z*(d*.5+.023)*sign0
		var n:Vector3=z*sign0
		var eave:Vector3=high+x*w*.593*sign0-Y*.116
		var lift:Vector3=(x*(peak+.116)*sign0+Y*w*.593).normalized()
		rafters(ridge0,eave,z,d*.606,lift,cover)
		rim.face(face-x*w*.5+Y*h,face+x*w*.5+Y*h,face+Y*(h+peak),body,n)
		for side in [-1.,1.]:
			var edge:Vector3=face+x*side*(w*.5-.023)
			rim.block(edge+Y*h*.5,Vector3(.177,h,.169),beams,b)
			var mullion:Vector3=face+x*side*w*.174
			rim.block(mullion+Y*h*.5,Vector3(.137,h,.134),beams,b)
			var strut:Vector3=face+x*side*w*.49
			bar(rim,strut+Y*(h-.161),face+x*side*w*.126+Y*(h+peak*.634),n,.134,.121,beams)
			if h>3.26:bar(rim,edge+Y*.721,mullion+Y*h*.414,n,.112,.108,beams)
			if not (forge and sign0>0.):
				var frame:Vector3=face+x*side*w*.333+Y*h*.638+n*.08
				window(frame,x,n,w*.152,minf(.947,h*.264),Color("ffdfa1") if sign0>0. else Color("97adb5"),sign0>0.,sign0>0. and side>0. and h>3.021)
			var q:Vector3=edge+Y*h+n*.067
			small.prism(q-Y*.367,q+Y*.017+n*.247,.079,.063,trim,5,true)
			small.prism(q-Y*.126-n*.067,q-Y*.083+n*.289,.082,.104,board(dry),5,true)
			var brace:Vector3=face+Y*(h+peak*.24)+n*.023+x*w*side*.246
			small.block(brace,Vector3(.088,peak*.427,.129),beams,b)
		rim.block(face+Y*(h+peak*.493),Vector3(.167,peak,.147),beams,b)
		rim.block(face+Y*(h+peak*.363),Vector3(w*.624,.119,.127),beams,b)
		rose(face+Y*(h+peak*.382)+n*.109,n,x,clampf(w*.201,.564,.956),sign0>0.)
		var wall:Vector3=at+x*sign0*(w*.5+.096)+Y*h*.61
		for j in [-1.,1.]:window(wall+z*d*.231*j,-z,x*sign0,w*.146,.751,Color("89b4be"),false)
		for j in [-.46,.0,.46]:rim.block(at+x*sign0*w*.501+Y*h*.538+z*j*d,Vector3(.119,h*.929,.154),beams,b)
		for j in 4:
			var q:Vector3=high+x*w*.512*sign0+z*(float(j)/3.-.5)*d*.892
			small.prism(q-Y*.459,q+x*sign0*w*.081+Y*.039,.094,.071,trim,5,true)
	var door0:=at+z*(d*.5+.087)
	door(door0,b,blue if c.r>.411 else red,cover.darkened(.113))
	var offset:=z*d*.64
	rim.prism(ridge0-offset,ridge0+offset,.156,.156,roof(cover.lightened(.086)),8,true)
	for j in range(-4,5):
		var q:=ridge0+offset*(j*.235)
		small.prism(q-z*.036,q+z*.036,.176,.169,roof(cover.lightened(.141)),8,true)
	for sign0 in [-1.,1.]:
		var q:Vector3=ridge0+offset*sign0
		rim.prism(q,q+Y*.326,.119,.013,metal(gold),6,true)
		small.prism(q,q+z*sign0*.181,.177,.071,board(oak),8,true)
	if not forge:
		var basep:=high+x*w*.281-z*d*.197
		hearth(basep-Y*.112,b,peak*.64+.629)
	if h>4.61:rim.block(at+Y*h*.418,Vector3(w+.194,.162,d+.148),trim,b)

# Segmental arches use an open head, a lit radial fanlight and an inset
# iron lattice. Pillars are also visible from the other side of the water.
func arch(p:Vector3,n:Vector3,w:float,h:float,colour:Color,hot:bool,deep:=true):
	var u:=Y.cross(n).normalized()
	var b:=Basis(u,Y,n)
	var a:=w*.5
	var v:=h-a
	var front:=p+n*.072
	var c:=front+Y*v
	var shade:=colour.darkened(.27)
	var shadow:=board(umber)
	var brick:=stone(Color("b18b68") if hot else Color("b0a187"))
	var band:=metal(iron)
	var corners:=11 if hot else 9
	glass.face(front-u*a,front+u*a,c+u*a,colour,n,c-u*a,shade)
	for i in corners:
		var r0:=PI*i/corners
		var r1:=PI*(i+.978)/corners
		var s:=cos(r0)*u+sin(r0)*Y
		var t:=cos(r1)*u+sin(r1)*Y
		glass.face(c,c+s*a,c+t*a,shade,n)
		var off:=n*.037
		rim.face(c+s*a+off,c+t*a+off,c+t*(a+.115)+off,brick.darkened(.15*float(i%2)),n,c+s*(a+.115)+off)
		rim.face(c+s*(a+.116)-n*.106,c+t*(a+.116)-n*.106,c+t*(a+.115)+off,shadow,s+t,c+s*(a+.115)+off)
		small.prism(c+s*a+off,c+t*a+off,.029,.03,band,4,false)
		if i%2==1:small.prism(c+off,c+(s+t).normalized()*a+off,.016,.014,band,4,false)
	rim.prism(c-u*a,c+u*a,.033,.033,shadow,5,false)
	rim.block(front+Y*v*.5+n*.021,Vector3(.067,v,.094),shadow,b)
	for side in [-1.,1.]:
		var sidep:Vector3=front+u*side*(a+.061)+Y*v*.5
		rim.block(sidep,Vector3(.166,v+.164,.208),brick,b)
		small.block(sidep+Y*(v*.5-.033),Vector3(.227,.135,.249),brick.lightened(.116),b)
		small.block(sidep+n*.079+u*side*-.079,Vector3(.049,v,.073),band,b)
		if deep:small.block(sidep+n*.043-u*side*(a*.49+.113),Vector3(.028,v,.042),band,b)
	var sill:=front-Y*.076
	rim.block(sill,Vector3(w+.319,.143,.391),brick.darkened(.142),b)
	var rows:=clampi(roundi(v/.319),2,6)
	for i in range(1,rows):
		var strip:=front+Y*v*float(i)/rows+n*.066
		small.block(strip,Vector3(w+.067,.044,.048),band,b)
		if hot:
			for k in [-1.,1.]:
				var stud:Vector3=strip+u*(a+.067)*k
				small.prism(stud,stud+n*.063,.043,.024,metal(gold),5)
func furnace(p:Vector3,side:float):
	var n:=Z
	var brick:=stone(Color("86523d"))
	var trim:=metal(Color("383534"))
	var copper:=metal(Color("ac653d"))
	rim.block(p+Y*2.214,Vector3(2.51,4.751,2.566),brick)
	for h in [.233,.747,3.628,4.433]:
		rim.block(p+Y*h,Vector3(2.635,.169 if h>1. else .193,2.697),trim)
	for s in [-1.,1.]:
		var q:Vector3=p+X*1.189+Z*s*1.197
		var k:Vector3=q-2.378*X
		for a in [q,k]:
			rim.block(a+Y*2.283,Vector3(.231,4.627,.243),brick.darkened(.141))
			for h in [.74,3.62,4.431]:small.block(a+Y*h,Vector3(.31,.261,.333),copper)
	arch(p+Z*1.305+Y*1.048,Z,1.026,1.494,Color("dd5d2a"),true)
	arch(p+X*side*1.266+Y*1.263,X*side,1.139,1.962,Color("c46c3a"),true)
	var hatch:=p+Z*1.352+Y*3.162
	rose(hatch,Z,X,.806,false)
	for s in [-1.,1.]:
		var base:Vector3=p+X*.862*s+Z*1.503
		rim.prism(base-Y*.069,base+Y*4.057,.12,.129,copper,7,false)
		for j in range(4):
			var q:=base+Y*(.631+j*.964)
			small.prism(q,q+Y*.108,.164,.162,trim,7,true)
		var cap:=base+Y*4.047
		rim.prism(cap,cap-Z*.317+Y*.236,.132,.128,copper,7,true)
		var inlet:Vector3=base+Y*.586+X*.457*s
		rim.prism(base+Y*.586,inlet,.126,.127,copper,7,true)
		rim.prism(inlet,inlet-Y*.669,.126,.126,copper,7,true)
func foundry_lights():
	for side in [-1.,1.]:
		for i in 2:
			var n:=Z
			var p:Vector3=X*side*(1.217+i*1.229)+Z*4.156+Y*.968
			arch(p,n,.821,2.233,Color("ffb15b") if i else Color("fa8e47"),true)
		var stack:Vector3=X*side*2.954+Z*4.153
		rim.block(stack+Y*2.135,Vector3(.222,4.218,.297),metal(iron))
		for h in [.511,2.127,3.654]:rim.block(stack+Y*h,Vector3(.304,.138,.36),metal(gold))
		small.prism(stack+Y*3.883,stack-X*side*2.414+Y*3.883,.069,.072,metal(Color("b78a5a")),7,false)
		var bowl:Vector3=stack-X*side*1.311+Y*3.879
		small.prism(bowl,bowl-Y*.374,.027,.021,metal(black),5,false)
		small.prism(bowl-Y*.371,bowl-Y*.535,.016,.284,board(umber),9,true)
		glass.prism(bowl-Y*.501,bowl-Y*.695,.132,.048,Color("ffcf7c"),7,true)
func dome(p:Vector3,w:float,c:Color):
	var brass:=metal(gold.darkened(.089))
	var c0:=metal(c)
	var slates:=metal(blue)
	var points:=[
		Vector2(1.,0.),Vector2(1.013,.134),Vector2(.994,.373),
		Vector2(1.092,.418),Vector2(1.056,.622),Vector2(.966,.82),
		Vector2(.79,1.072),Vector2(.597,1.256),Vector2(.342,1.419),Vector2(.078,1.529)]
	var count:=16
	for j in points.size()-1:
		var a:Vector2=points[j]*w
		var b:Vector2=points[j+1]*w
		var ring:=brass if j in [0,2,8] else (slates if j==1 else c0)
		rim.prism(p+Y*a.y,p+Y*b.y,a.x,b.x,ring,count,j in [0,2])
	for j in count:
		var dir:=Vector3(sin(j*TAU/count),0,cos(j*TAU/count))
		if j%2==0:
			for k in range(3,points.size()-1):
				var a:Vector2=points[k]*w
				var b:Vector2=points[k+1]*w
				small.prism(p+Y*a.y+dir*a.x,p+Y*b.y+dir*b.x,.039,.033,brass,4,false)
		rim.prism(p+Y*.14*w+dir*w,p+Y*.411*w+dir*w,.045,.062,brass,5,false)
	var finial:=p+Y*1.479*w
	rim.prism(finial,finial+Y*w*.653,.093*w,.005,brass,7,true)
	rim.prism(finial,finial+Y*.174,.147,.186,brass,8,true)
	small.prism(finial+Y*.174,finial+Y*.298,.186,.09,brass,8,true)
func chimney(p:Vector3,h:float):
	var body:=stone(Color("874934"))
	var dark:=metal(iron)
	var bright:=metal(Color("b78b54"))
	rim.prism(p,p+Y*h,1.382,.771,body,12,true)
	for v in [.249,.408,.67,.844,.955,1.]:
		var a:Vector3=p+Y*v*h
		var w:float=1.503-v*.607
		rim.prism(a,a+Y*.257,w,w,dark,12,true)
		small.prism(a+Y*.192,a+Y*.271,w+.037,w+.036,bright,12,true)
		for j in 12:
			var q:=a+Vector3(sin(j*TAU/12.),0.,cos(j*TAU/12.))*w
			small.prism(q,q+Y*.329,.067,.056,dark,5,true)
	var c:=p+Y*(h+.275)
	hoop(rim,c,Y,X,.884,.218,.182,body,12)
	glass.prism(c,c+Y*.014,.666,.666,Color("f19c47"),12,true)
	for side in [-1.,1.]:
		var a:Vector3=p+X*.242*side+Z*1.469+Y*(h*.186)
		var b:Vector3=c+X*.242*side+Z*1.072+Y*.432
		small.prism(a,b,.037,.032,dark,5,false)
	var rungs:=roundi(h*2.613)
	for j in rungs:
		var t:=float(j)/rungs
		var base:=p+Z*lerpf(1.469,1.072,t)+Y*lerpf(h*.186,h+.707,t)
		small.prism(base-X*.264,base+X*.264,.022,.026,bright,4,false)
func windmill(p:Vector3,h:float):
	var wall:=lime(Color("d5c19c"))
	var brick:=stone(Color("90745d"))
	var rails:=board(umber)
	var counts:=14
	var collar:=[Vector2(2.086,.0),Vector2(1.916,1.356),Vector2(1.859,1.613),Vector2(1.242,h-1.504),Vector2(1.299,h)]
	for j in 4:
		var a:Vector2=collar[j]
		var b:Vector2=collar[j+1]
		rim.prism(p+Y*a.y,p+Y*b.y,a.x,b.x,brick if j<2 else wall,counts,false)
	for j in [0.,1.503,h-2.479,h-1.211,h-.103]:
		var a:Vector3=p+Y*j
		var w:float=2.175-j*.097
		rim.prism(a,a+Y*.149,w,w,rails,counts,true)
		small.prism(a+Y*.124,a+Y*.181,w+.072,w+.071,board(dry),counts,true)
	var dye:=roof(Color("a23d2c"))
	var cap:=p+Y*h
	for j in 5:
		var a:=cap+Y*(j*.554)
		var radius:=1.776-.336*j
		rim.prism(a,a+Y*.591,radius,radius-.382,dye.darkened(.053*float(j%2)),counts,true)
	rim.prism(cap-Y*.026,cap+Y*.094,1.811,1.771,board(umber),counts,true)
	for j in counts:
		var a:=TAU*(j+.5)/counts
		var n:=Vector3(sin(a),0,cos(a))
		var x:=Y.cross(n)
		var bracket:=cap-Y*.061+n*1.665
		small.prism(bracket-n*.478-Y*.442,bracket,.061,.056,rails,5,true)
		if j%2==1:
			var foot:=p+n*1.683+Y*3.351
			arch(foot,n,.551,1.12,Color("bd975d"),false,false)
			var tiny:=p+n*1.538+Y*(h-3.832)
			window(tiny,x,n,.441,.769,Color("839797"),false)
		var beam:=p+n*1.839+Y*1.518
		if j%2==0:rim.prism(beam,p+n*1.263+Y*(h-.811),.087,.073,rails,6,false)
	var bal:=p+Y*(h-2.379)
	rim.prism(bal-Y*.216,bal,2.041,2.121,board(oak),counts,true)
	for j in counts:
		var n:=Vector3(sin(j*TAU/counts),0,cos(j*TAU/counts))
		var adjacent:=n.rotated(Y,TAU/counts)
		var a:=bal+n*2.058
		var b:=bal+adjacent*2.058
		rim.prism(a,a+Y*.787,.051,.041,rails,5,false)
		rim.prism(a+Y*.758,b+Y*.758,.059,.061,board(dry),5,false)
		small.prism(a+Y*.37,b+Y*.37,.033,.033,rails,5,false)
		small.prism(a-n*.57-Y*.761,a-Y*.15,.069,.078,board(oak),5,false)
		small.prism(a+Y*.736,a+Y*.879,.081,.051,metal(gold),5,true)
	door(p+Z*1.969,Basis.IDENTITY,red,russet)
func rotor(g:A.Batch):
	var spars:=board(oak)
	var bars:=board(umber)
	var sailcloth:=lime(Color("e3cc9f"))
	var vermeil:=board(Color("a63321"))
	for i in 4:
		var angle:=i*PI/2.
		var b:=Basis(Z,angle)
		var y:=b.y
		var x:=b.x
		var v:=5.843
		bar(g,y*.171,y*v,x,.136,.159,spars)
		g.prism(y*.267+x*.353,y*1.137,.056,.046,bars,5,false)
		var steps:=11
		for j in steps:
			var u:=float(j)/steps
			var a:=y*(1.087+u*4.581)
			var l:=.519+.53*u
			var s:=x*l-Z*l*.317
			var v0:=a+s
			var z:=y*(4.581/steps)
			var v1:=a+z+s+(x-Z*.317)*.53/steps
			g.prism(a,v0+x*.138,.034,.029,spars,5,false)
			g.prism(v0,v1,.037,.037,bars,4,false)
			if j>=2:
				var ink:=vermeil if j in [3,9] else sailcloth
				var m:=(a+v0)*.5+Z*.034
				var n:=(a+z+v1)*.5+Z*.034
				g.face(a+Z*.016,m,n,ink,Z+x*.281,a+z+Z*.016)
				g.face(m,v0,v1,ink.darkened(.036),Z+x*.341,n)
			if j in [1,2,7,10]:
				g.prism(a,a+z*.25,.123,.119,metal(iron),7,true)
		g.prism(y*.836,y*1.096+x*.561-Z*.169,.035,.032,bars,4,false)
		g.prism(y*5.686,y*5.686+x*1.151-Z*.31,.047,.039,spars,5,false)
	g.prism(-Z*.198,Z*.149,.419,.393,metal(iron),12,true)
	g.prism(Z*.139,Z*.227,.302,.281,metal(gold),10,true)
	g.prism(Z*.227,Z*.378,.169,.106,board(umber),8,true)
	for i in 8:
		var p:=Z*.147+(X*cos(TAU*i/8.)+Y*sin(TAU*i/8.))*.35
		g.prism(p,p+Z*.039,.031,.027,metal(gold),5,true)

# Hanging sums of individual weathered boards, a rope balustrade and iron
# mooring loops make the landing stages readable from the playable shores.
func line(a:Vector3,b:Vector3,slack:float,w:float,c:Color,steps:=6):
	var last:=a
	for j in range(1,steps+1):
		var u:=float(j)/steps
		var at:=a.lerp(b,u)-Y*(4.*slack*u*(1.-u))
		small.prism(last,at,w,w,c,4,false)
		last=at
func pier(q:Vector3,h:float,w:float,d:float):
	var p:=q+Y*h
	var plank:=board(Color("795039"))
	var post:=board(Color("55311e"))
	var tar:=metal(Color("45413f"))
	var rope:=board(Color("bd955e"))
	var on_edge:=w<3.4
	for s in [-1.,1.]:
		var last:=Vector3.ZERO
		for k in range(-1,2):
			var n:Vector3=X*s
			var base:Vector3=p+n*.436*w+Z*.433*d*k
			var foot:Vector3=base-Y*(h+2.016)
			var top:Vector3=base+Y*(1.141 if on_edge else .51)
			var w0:=r(.124,.155)
			rim.prism(foot,top,w0+.017,w0,post,7,true)
			small.prism(top-Y*.194,top-Y*.054,w0+.02,w0+.021,tar,7,true)
			small.prism(top-Y*.05,top+Y*.069,w0,w0*.917,board(dry),7,true)
			for m in 3:
				var a:=top-Y*(.234+m*.047)
				small.prism(a,a+Y*.042,w0+.021,w0+.023,rope,7,false)
			if k!=-1:
				if on_edge:
					line(top-Y*.231,last-Y*.231,.147,.036,rope,7)
					line(top-Y*.412,last-Y*.412,.167,.023,rope,7)
				rim.prism(last-Y*1.817,base-Y*.333,.089,.088,plank,5,false)
				small.prism(last-Y*.333,base-Y*1.817,.084,.077,plank,5,false)
			if k==1 and on_edge:
				var pivot:=base+Z*.154+Y*.507
				hoop(small,pivot,Z,X,.136,.033,.061,tar,9)
				var lamp:=top+Y*.173
				rim.prism(top,lamp,.093,.066,tar,5,true)
				glass.prism(lamp,lamp+Y*.311,.119,.166,Color("f8b85f"),6,true)
				rim.prism(lamp+Y*.291,lamp+Y*.421,.218,.021,tar,6,true)
			last=top
	var courses:=maxi(9,roundi(d*3.571))
	var l:=d/courses
	for j in courses:
		var a:=p+Z*((j+.5)*l-.5*d)
		var c:=plank.lightened(r(.0,.091))
		rim.block(a,Vector3(w+r(-.07,.06),.174,l-.014),c)
		if on_edge and not cheap:
			for s in [-1.,1.]:
				var peg:Vector3=a+X*s*.388*w+Y*.042
				small.prism(peg,peg+Y*.053,.021,.021,tar,5,true)
	for j in range(-1,2):
		var a:=p-Y*.191+X*j*w*.419
		rim.block(a,Vector3(.224,.277,d+.354),post)
		rim.block(p-Y*.256+Z*j*d*.434,Vector3(w+.257,.246,.219),board(umber))
	if on_edge:
		for j in [-1.,1.]:
			var p0:Vector3=p-Y*.498+Z*d*.433*j
			rim.prism(p0-X*w*.437,p0+X*w*.423-Y*1.841,.098,.102,plank,5,false)
			rim.prism(p0+X*w*.437,p0-X*w*.423-Y*1.841,.097,.104,plank,5,false)
		cask(p+X*w*.319-Z*d*.27+Y*.086,.719)
		box(p-X*w*.321+Z*.133+Y*.086,.561)
func cask(p:Vector3,h:float):
	var timber:=board(Color("784936"))
	var stave:=metal(Color("3a3735"))
	rim.prism(p,p+Y*h*.519,h*.316,h*.402,timber,9,false)
	rim.prism(p+Y*h*.519,p+Y*h,h*.402,h*.324,timber,9,true)
	for j in [.117,.51,.872]:
		var a:Vector3=p+Y*h*j
		var w:=h*(.42-absf(j-.51)*.171)
		small.prism(a,a+Y*.055,w,w,stave,9,true)
	hoop(small,p+Y*h,Y,X,h*.321,.036,.036,board(dry),9)
func box(p:Vector3,w:float):
	var m:=w*.5
	var c:=board(oak)
	rim.block(p+Y*m,Vector3.ONE*w,c)
	for j in [-1.,1.]:
		small.block(p+Y*(m+m*.873*j),Vector3(w*1.07,.07,w*1.07),board(dry))
		for k in [-1.,1.]:
			var v:Vector3=X*j*m*.965+Z*k*m*.965
			small.block(p+Y*m+v,Vector3(.071,w,.071),board(dry))
		bar(small,p+Z*j*m-X*m,p+Z*j*m+X*m+Y*w,Z,.061,.078,board(dry))
		bar(small,p+X*j*m-Z*m,p+X*j*m+Z*m+Y*w,X,.069,.061,board(dry))
func stores(p:Vector3):
	# The receiving platform carries the foundry's open cages of slag.
	for s in [-1.,1.]:
		var centre:Vector3=p+X*s*3.19+Z*5.926
		var plinth:=stone(Color("67564c"))
		var trim:=metal(Color("413b37"))
		rim.block(centre+Y*.166,Vector3(1.753,.339,.948),plinth)
		rim.block(centre+Y*.407,Vector3(1.643,.212,.827),trim)
		for k in 4:
			for j in 2:
				var pos:=centre+Vector3((k-1.5)*.381,r(.487,.584),(j-.5)*.376)
				var tip:=pos+Vector3(r(-.111,.111),r(.19,.352),r(-.111,.111))
				var body:=ridge(Color("393333"))
				rim.prism(pos-Y*.117,tip,r(.26,.343),.128,body,5,true)
		for k in range(-2,3):
			var pole:=centre+X*.394*k
			for j in [-1.,1.]:
				var pos:Vector3=pole+Z*j*.392
				small.prism(pos+Y*.423,pos+Y*.979,.038,.037,trim,4,false)
		for j in [-1.,1.]:small.block(centre+Y*.821+Z*j*.396,Vector3(1.679,.066,.071),trim)
		cask(centre-X*s*1.368,.981)
		box(centre-X*s*2.009+Z*.23,.518)
	for j in 5:
		var a:=p+Z*(4.855+j*.641)
		rim.block(a+Y*.038,Vector3(1.719+r(-.109,.109),.093,.607),stone(Color("776761")),Basis(Y,r(-.047,.047)))
# Small wind-cut shrubs use the same alpha-tested fronds as the close canopy.
var foliage:=A.Batch.new()
static func botanical()->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://nature/foliage.gdshader")
	mat.set_shader_parameter("pigment",preload("res://nature/jacaranda_tree/jacaranda_tree_leaves_diff_1k.jpg"))
	mat.set_shader_parameter("cutout",preload("res://nature/jacaranda_tree/jacaranda_tree_leaves_alpha_1k.jpg"))
	mat.set_shader_parameter("cutoff",.308)
	mat.set_shader_parameter("micro",.0)
	mat.set_shader_parameter("brightness",1.254)
	mat.set_shader_parameter("wind",.052)
	mat.set_shader_parameter("dawn",Color("d9de88"))
	mat.set_shader_parameter("dusk",Color("76a689"))
	mat.set_shader_parameter("oblique",true)
	return mat
func frond(a:Vector3,b:Vector3,v:Vector3,tint:float):
	var u:=v.cross(b-a)
	var n:=(u.normalized()*.427+Y*.731).normalized()
	var i:=foliage.verts.size()
	foliage.face(a-v,a+v,b+v,Color(.601,tint,.117),n,b-v,Color(.972,tint,.968))
	if foliage.verts.size()==i+4:
		foliage.uvs[i]=Vector2(.153,.0)
		foliage.uvs[i+1]=Vector2(.153,.48)
		foliage.uvs[i+2]=Vector2(.998,.48)
		foliage.uvs[i+3]=Vector2(.998,.0)
func bush(p:Vector3,height:float):
	var h:=height
	var limbs:=4 if cheap else 6
	for j in limbs:
		var angle:=2.399963*j+r(-.147,.24)
		var ray:=Vector3(sin(angle),0.,cos(angle))
		var side:=Y.cross(ray)
		var base:=p+ray*.027
		var tip:=p+(Y*r(.314,.868)+ray*r(.196,.461))*h
		small.prism(base,tip,.037,.008,board(umber),4,false)
		for k in 4:
			var v:=base.lerp(tip,k*.247+.126)
			var w:=ray.rotated(Y,1.871*k+.146*j)
			var n:=w.cross(Y)
			var end:=v+(Y*r(.127,.591)+w*r(.442,.673))*h
			var spread:=(n*r(.226,.317)+Y*r(-.176,.183))*h
			frond(v,end,spread,r(.271,.974))
		if j==2:
			for k in 4:
				var a:=tip+side*r(-.097,.136)+Y*r(-.121,.132)
				small.prism(a,a+Y*.084,.038,.055,leaf(Color("d2843c")),5,true)
func shoulder(a:Vector3,b:Vector3,s:float,industrial:bool):
	var n:=(a+b).normalized()
	var t:=a.direction_to(b)
	var count:=2 if cheap else 3
	for j in count:
		var q:=a.lerp(b,(j+r(.179,.853))/count)
		var width:=r(.35,1.139)
		var centre:=q-n*r(-.056,.331)
		var head:=centre+Y*r(-.141,.233)
		var body:=ridge(Color("6d685e") if industrial else Color("726b53"))
		var base:=centre-Y*r(.797,1.744)+t*r(-.261,.362)
		rim.prism(base,head,width*r(.327,.63),width*.807,body,6,false)
		rim.prism(head,head+Y*.149,width*.807,width*.474,body.lightened(.066),6,true)
		if j==0 or j==2:
			var u:=head+Y*.086
			var toe:=u-Y*s*r(.32,1.01)+n*r(-.777,.842)
			rim.prism(toe,u,.089,width*.637,ridge(Color("61625d")),5,false)
		if not industrial and j==0:
			bush(head-n*.19,r(.524,1.092))
			for k in (2 if cheap else 5):
				var bud:=head+n*.476+t*r(-.416,.416)
				var length:=r(.3,1.34)
				var end:=bud-Y*length+n*.165+t*r(-.237,.216)
				frond(bud,end,t*.322+n*.266,r(.194,.717))

func tower(p:Vector3,h:float,w:float,c:Color,spire:bool):
	var wall:=lime(Color("d5c1a1") if area not in ["aerie","copper"] else Color("b6aa99"))
	var brick:=stone(Color("837966"))
	var base:=metal(Color("394147"))
	var cornice:=stone(Color("a7987c"))
	var glint:=metal(gold)
	var n:=12
	var half:=TAU/n*.5
	var wide:=w*.931
	var s0:=sin(half)
	var c0:=cos(half)
	rim.prism(p,p+Y*h,w,wide,wall,n,true)
	rim.prism(p-Y*.011,p+Y*h*.182,w*1.162,w*1.017,brick,n,true)
	for t in [.183,.553,.933]:
		var a:Vector3=p+Y*h*t
		var r0:float=w*(1.092-.065*t)
		rim.prism(a,a+Y*.19,r0,r0-.036,base,n,true)
		small.prism(a+Y*.161,a+Y*.222,r0+.026,r0+.026,glint,n,true)
	var cap:=p+Y*h
	rim.prism(cap-Y*.594,cap,w*.974,w*1.167,cornice,n,false)
	rim.prism(cap-Y*.141,cap+Y*.171,w*1.153,w*1.147,base,n,true)
	for j in n:
		var ray:=Vector3(sin(j*TAU/n),0,cos(j*TAU/n))
		var face:=ray.rotated(Y,half)
		var u:=Y.cross(face)
		var high:=p+Y*h*.645+face*(w*.969*c0)
		var centre:=p+Y*h*.314+face*(w*.987*c0)
		var corbel:=cap+ray*w*1.071
		var mid:=p+Y*h*.54+ray*w*.966
		var lower:=p+Y*h*.177+ray*w*1.021
		small.prism(corbel-Y*.658-ray*.129,corbel-Y*.124,.092,.14,cornice,5,false)
		if j%2==0:
			rim.prism(lower,mid,.121,.09,cornice,5,false)
			rim.prism(mid,corbel-Y*.648-ray*.17,.084,.067,cornice,5,false)
			var band:=Y*h*.138
			var b:=w*s0*.674
			var ink:=Color("9bc2d3") if j%4 else Color("e7b57c")
			rim.face(high-u*(b+.083)-Y*.146,high+u*(b+.083)-Y*.146,high+u*(b+.083)+2.*band,board(black),face,high-u*(b+.083)+2.*band)
			var a:=high+face*.038
			var y:=band*1.491
			glass.face(a-u*b,a+u*b,a+u*b+y,ink.darkened(.367),face,a-u*b+y,ink)
			glass.face(a-u*b+y,a+u*b+y,a+y+Y*b,ink,face)
			rim.prism(a,a+y+Y*b,.028,.029,base,4,false)
			rim.prism(a-u*b+y*.621,a+u*b+y*.621,.026,.026,base,4,false)
			for k in [-1.,1.]:
				var q:Vector3=a+u*(b+.053)*k
				small.prism(q+Y*.041,q+y,.066,.057,cornice,5,false)
				small.prism(q+y,a+y+Y*(b+.116),.056,.059,cornice,5,false)
			var foot:=Basis(u,Y,face)
			rim.block(a-Y*.099,Vector3(2.*b+.314,.144,.224),brick,foot)
			var open:=centre+face*.048
			var z:=Y*minf(.887,h*.133)
			flat(rim,open+z*.5,face,u*.086,z*.536,board(black))
			flat(glass,open+z*.5+face*.021,face,u*.037,z*.464,Color("688289"))
		if not spire:
			var q:=cap+face*w*1.013+Y*.502
			rim.block(q,Vector3(w*.312,.756,.397),wall,Basis(u,Y,face))
			small.block(q+Y*.376,Vector3(w*.331,.124,.467),cornice,Basis(u,Y,face))
			small.block(q+face*.216,Vector3(.062,.377,.044),base,Basis(u,Y,face))
	if not spire:return
	var pigment:=c.lerp(Color("343444") if c.b>c.r else Color("633625"),.269)
	var shade:=roof(pigment)
	if c.g>c.r:shade=roof(c.lerp(Color("2f5759"),.391))
	var heights:=[Vector2(1.276,.082),Vector2(1.221,.221),Vector2(.877,.591),Vector2(.536,1.383),Vector2(.261,2.143),Vector2(.057,2.987)]
	for j in heights.size()-1:
		var a:Vector2=heights[j]*w
		var b:Vector2=heights[j+1]*w
		rim.prism(cap+Y*a.y,cap+Y*b.y,a.x+.037,b.x,shade.darkened(.113*float(j%2)),n,j==0)
		for k in range(0,n,2):
			var ray:=Vector3(sin(k*TAU/n),0,cos(k*TAU/n))
			small.prism(cap+ray*a.x+Y*a.y,cap+ray*b.x+Y*b.y,.051,.038,metal(Color("81603d")),4,false)
	for k in 3:
		var n0:=Vector3(sin(k*TAU/3.),0,cos(k*TAU/3.))
		var b:=cap+n0*w*.926+Y*w*.424
		var u:=Y.cross(n0)
		var frame:=Basis(u,Y,n0)
		small.block(b,Vector3(.415,.566,.519),wall,frame)
		small.prism(b+Y*.247,b+Y*.666,.431,.011,shade,4,true)
		small.block(b+n0*.27,Vector3(.172,.361,.067),board(black),frame)
	var spike:=cap+Y*w*2.922
	rim.prism(spike,spike+Y*.941,.102,.011,glint,7,true)
	rim.prism(spike,spike+Y*.207,.192,.211,glint,8,true)
	small.prism(spike+Y*.208,spike+Y*.314,.211,.102,glint,8,true)
func pennant(p:Vector3,h:float,c:Color):
	var tip:=p+Y*(h-.046)
	var dye:=board(c.darkened(.04))
	var seam:=metal(gold)
	rim.prism(p,tip,.057,.036,board(oak),6,true)
	rim.prism(tip,tip+Y*.316,.081,.004,seam,6,true)
	rim.prism(tip-Y*.082,tip+Y*.08,.113,.094,seam,7,true)
	var last:=tip-Y*.171
	var low:=last-Y*.881
	var edge:=Y*.062
	for i in 7:
		var t:=float(i+1)/7.
		var a:=tip+Vector3(2.014*t,-.171+.068*sin(t*6.14)-.126*t,.269*sin(t*5.771)*sqrt(t)+t*.197)
		var b:=a-Y*(.869-.247*t)
		var n:=Y.cross(last-a).normalized()
		var front:=n*.013
		rim.face(low,b,a,dye.darkened(.127),n,last,dye)
		small.face(last+front,a+front,a+front-edge,seam,n,last+front-edge)
		small.face(low+front,b+front,b+front+edge,seam,n,low+front+edge)
		if i==2 or i==3:
			var v:=last.lerp(low,.5)+front*2.
			var w:=a.lerp(b,.5)+front*2.
			if i==2:small.face(v,w+Y*.294,w-Y*.298,seam,n)
			else:small.face(w,v+Y*.294,v-Y*.298,seam,n)
		last=a
		low=b
	var mid:=last.lerp(low,.514)
	rim.face(last,mid,last+Vector3(.817,-.047,.267),dye,Z)
	rim.face(mid,low,low+Vector3(.891,.017,.264),dye,Z)
func stairs(p:Vector3,w:float,count:int=4):
	var stone0:=stone(Color("968571"))
	for j in count:
		var a:=p+Z*((count-j)*.328)
		rim.block(a+Y*(j+.94)*.073,Vector3(w-.088*j,.153*(j+1),.457),stone0)
func keep():
	var base:=stone(Color("877963"))
	var pale:=lime(Color("baac91"))
	var trim:=metal(Color("353f46"))
	var p:=Z*2.837
	rim.block(Y*2.086,Vector3(11.367,4.172,5.638),pale)
	rim.block(Y*.429,Vector3(11.481,.858,5.829),base)
	rim.block(Y*4.089,Vector3(11.562,.33,5.682),trim)
	for j in range(-5,6):
		for k in [-1.,1.]:
			var q:Vector3=X*j+Y*4.543+Z*2.593*k
			rim.block(q,Vector3(.596,.789,.498),pale)
			small.block(q+Y*.387,Vector3(.673,.137,.597),base)
	var face:=p+Z*.132
	rim.block(face+Y*2.317,Vector3(4.043,4.606,1.193),base)
	var front:=face+Z*.606
	arch(front+Y*.469,Z,2.224,3.2,Color("493729"),false)
	stairs(front,3.256,3)
	for s in [-1.,1.]:
		var q:Vector3=front+X*s*1.636
		rim.block(q+Y*1.947,Vector3(.44,3.887,.438),pale)
		rim.block(q+Y*.477,Vector3(.589,.863,.69),base)
		rim.block(q+Y*3.893,Vector3(.63,.291,.686),trim)
		var pennon:Vector3=q+Z*.307+Y*1.999
		flat(rim,pennon,Z,X*.213,Y*.917,board(red))
		small.face(pennon+Y*.396+Z*.024,pennon-X*.18+Z*.024,pennon-Y*.397+Z*.024,metal(gold),Z,pennon+X*.18+Z*.024)
		var lamp:=q+Z*.413+Y*3.248
		rim.prism(lamp-Y*.187,lamp,.161,.198,trim,7,true)
		glass.prism(lamp,lamp+Y*.374,.143,.2,Color("f1853c"),6,true)
		rim.prism(lamp+Y*.371,lamp+Y*.559,.241,.017,trim,7,true)
	rim.block(front+Y*4.172,Vector3(4.479,.358,.911),trim)
	for i in 5:rim.block(front+Y*4.651+X*(i-2)*.832,Vector3(.551,.712,.736),pale)
	rose(front+Y*4.26+Z*.506,Z,X,.886,true)
	for j in 4:rim.block(front+Y*.017+Z*(1.561+j*.796),Vector3(2.18,.093,.769),stone(Color("92826c")))
func portico():
	var brick:=stone(Color("8c8175"))
	var wall:=lime(Color("d8c5a3"))
	var metal0:=metal(Color("38495c"))
	var front:=Z*3.287
	for j in 6:
		var p:=X*(j-2.5)*1.963+front
		rim.prism(p,p+Y*.475,.625,.542,brick,8,true)
		rim.prism(p+Y*.394,p+Y*4.637,.397,.317,wall,10,false)
		for h in [.656,3.481,4.53]:
			var a:Vector3=p+Y*h
			rim.prism(a,a+Y*.174,.46,.453,metal0,10,true)
		rim.prism(p+Y*4.574,p+Y*5.244,.366,.658,brick,8,true)
		rim.block(p+Y*5.148,Vector3(1.142,.199,.971),metal(gold))
		if j<5:
			var centre:=p+X*.9815+Y*4.017
			var w:=.881
			for i in 10:
				var a:=B.v3(Vector2(cos(i*PI*.1),.0))+Y*sin(i*PI*.1)
				var b:=X*cos((i+.984)*PI*.1)+Y*sin((i+.984)*PI*.1)
				var u:=centre+Z*.319
				var col:=brick.lightened(.109*float(i%2))
				rim.face(u+a*w,u+b*w,u+b*1.188,col,Z,u+a*1.188)
				rim.face(u+a*w,u+b*w,u+b*w-Z*.623,brick.darkened(.234),-a-b,u+a*w-Z*.623)
			var pennon:=centre+Z*.107+Y*.03
			flat(rim,pennon,Z,X*.491,Y*.885,board(Color("273554") if area=="library" else red))
			rim.face(pennon-X*.491-Y*.881,pennon-Y*1.319,pennon+X*.491-Y*.881,board(Color("273554") if area=="library" else red),Z)
			hoop(small,pennon+Z*.036,Z,X,.337,.041,.018,metal(gold),11)
			flat(small,pennon+Z*.052,Z,X*.041,Y*.637,metal(gold))
			flat(small,pennon+Z*.053,Z,X*.388,Y*.036,metal(gold))
	rim.block(front+Y*5.422,Vector3(11.632,.58,1.267),metal0)
	rim.block(front+Y*5.807,Vector3(11.853,.194,1.38),brick)
	for j in range(-7,8):
		var top:=front+Y*5.984+X*.742*j
		rim.prism(top,top+Y*.46,.174,.032,brick,6,true)
		small.prism(top+Y*.364,top+Y*.613,.077,.014,metal(gold),5,true)
	rim.block(Z*2.+Y*.264,Vector3(11.831,.552,4.419),brick)
	stairs(Z*4.106,10.97,4)
	for s in [-1.,1.]:
		var a:Vector3=Z*5.413+X*4.312*s
		rim.prism(a,a+Y*.982,.389,.249,metal0,7,true)
		rim.prism(a+Y*.885,a+Y*1.423,.219,.518,metal(gold),7,true)
		glass.prism(a+Y*1.411,a+Y*1.816,.41,.29,Color("efb763"),7,true)
		rim.prism(a+Y*1.816,a+Y*2.197,.591,.03,metal0,7,true)
func arcade(p:Vector3,c:Color):
	var wall:=lime(Color("d6ba92"))
	var brick:=stone(Color("8f7764"))
	var roof0:=metal(Color("444555"))
	var awning:=board(c.darkened(.174))
	var bleached:=lime(Color("d4ba8c"))
	rim.block(p+Y*2.721,Vector3(6.74,5.44,5.162),wall)
	rim.block(p+Y*.457,Vector3(6.94,.908,5.314),brick)
	rim.block(p+Y*5.38,Vector3(7.379,.457,5.821),roof0)
	for i in 5:
		var q:=p+X*(i-2)*1.471+Z*2.731
		rim.prism(q,q+Y*5.312,.236,.178,brick,8,false)
		rim.prism(q+Y*4.817,q+Y*5.18,.217,.356,metal(gold),8,true)
		if i==4:continue
		arch(q+Y*2.864+X*.735-Z*.057,Z,.796,1.785,Color("e5ad81") if i%3 else Color("78939c"),false)
		var a:=q+Y*2.556
		var b:=a+Z*1.711-Y*.647
		flat(rim,q+Y*1.111+X*.734,Z,X*.54,Y*.89,board(Color("4b3132")))
		for j in 4:
			var offset:=X*.368*j
			var x:=X*.373
			var shade:=awning if j%2 else bleached
			var v:=a+offset
			for k in 4:
				var f:=float(k+1)/4.
				var w:=a.lerp(b,f)+offset-Y*(sin(f*PI)*.106)
				rim.face(v,v+x,w+x,shade,Vector3(.0,1.,.337),w)
				v=w
			rim.face(v,v+x,v+x-Y*.167,shade,Z,v-Y*.167)
			rim.face(v-Y*.167,v+x-Y*.167,v+x*.5-Y*.273,shade,Z)
		small.prism(q,q+Z*1.741+Y*1.916,.044,.046,board(umber),5,false)
		rim.prism(b-Y*2.014,b,.064,.057,board(oak),6,false)
		var counter:=q+Z*.912+X*.736+Y*.473
		rim.block(counter,Vector3(1.246,.914,.521),board(oak))
		small.block(counter+Y*.443,Vector3(1.377,.089,.621),board(dry))
		for j in 5:
			var dish:=counter+Y*.526+X*(j-2)*.247
			var dye:=metal(Color("bd7e4b") if j%2 else Color("4b8a81"))
			small.prism(dish,dish+Y*.199,.082,.133,dye,6,true)
			small.prism(dish+Y*.198,dish+Y*.348,.133,.043,dye,6,true)
	for i in 6:
		var top:=p+Y*5.789+X*(i-2.5)*1.226+Z*2.476
		rim.prism(top-Y*.193,top+Y*.188,.218,.226,metal(gold),7,true)
		rim.prism(top+Y*.184,top+Y*.642,.243,.019,roof0,7,true)
	stairs(p+Z*4.271,3.997,3)

func wetland(large:bool):
	# Half-landing between the jetty and the stilted cottages.
	var rail:=board(umber)
	var timber:=board(dry)
	var lashing:=board(Color("b28249"))
	for j in 7:
		var a:=Y*(1.839+j*.156)+Z*(6.815-j*.317)
		rim.block(a,Vector3(1.511,.148,.36),timber)
		for s in [-1.,1.]:
			var pos:Vector3=a+X*s*.759
			rim.block(pos,Vector3(.103,.237,.364),rail)
			if j in [0,3,6]:rim.prism(pos-Y*.117,pos+Y*.913,.069,.061,rail,5,true)
	for s in [-1.,1.]:
		var u:Vector3=X*.771*s+Y*2.693+Z*6.851
		rim.prism(u,u+Y*.951-Z*1.968,.057,.067,timber,5,true)
		var q:Vector3=X*2.461*s+Y*1.641+Z*2.13
		var w:=5.16 if large else 4.231
		var post:Vector3=X*s*w+Z*1.216+Y*(2.815+s*.831)
		for k in 6:
			var piece:=post.lerp(q,float(k)/6.)
			rim.block(piece,Vector3(.763,.169,.489),timber,Basis(Y,atan2(q.x-post.x,q.z-post.z)))
		rim.prism(q-Y*2.214,q+Y*.973,.091,.091,rail,6,true)
		var end:=Vector3(1.378*s,1.736,4.742)
		for k in 7:
			var a:=q.lerp(end,float(k)/7.)
			rim.block(a,Vector3(.843,.153,.457),timber,Basis(Y,atan2(q.x-end.x,q.z-end.z)))
		line(q+Y*.731,post+Y*.639,.319,.031,lashing)
		var centre:=q+Y*.812
		glass.prism(centre,centre+Y*.264,.138,.184,Color("fb914d"),6,true)
		rim.prism(centre+Y*.261,centre+Y*.433,.216,.014,metal(iron),6,true)
		for j in 5:
			var a:Vector3=X*s*r(2.317,4.341)+Z*r(2.94,6.516)
			var w0:=r(.147,.326)
			var hue:=leaf(Color("677e43").darkened(r(.0,.227)))
			small.prism(a,a+Y*.047,w0*.813,w0,hue,7,true)
			if j%2:small.prism(a+Y*.047,a+Y*.227,.047,.091,leaf(Color("dd9d87")),6,true)
		for j in 7:
			var a:Vector3=X*s*r(4.397,6.164)+Z*r(2.361,4.478)
			for i in 4:
				var b:=a+Vector3(r(-.197,.173),r(.347,.978),r(-.16,.217))
				small.prism(a,b,.024,.01,leaf(Color("879145")),4,false)
				if i%3==0:small.prism(b,b+(b-a)*.296,.043,.031,leaf(Color("9c5e35")),5,false)
		if s<0. or large:punter(Vector3(s*3.573,0.,5.273),-.581*s)
func punter(p:Vector3,yaw:float):
	var b:=Basis(Y,yaw)
	var front:=b.z
	var side:=b.x
	var wooden:=board(umber)
	var rails:=board(dry)
	for s in [-1.,1.]:
		var last:=p-front*2.046+Y*.484
		var bottom:=last-Y*.311+front*.193
		for j in range(1,9):
			var u:=float(j)/8.
			var spread:=sin(u*PI)
			var top:Vector3=p+front*lerpf(-2.046,2.046,u)+side*s*spread*.569+Y*(.487-.173*spread)
			var foot:Vector3=p+front*lerpf(-1.853,1.853,u)+side*s*spread*.426-Y*.038
			rim.face(bottom,foot,top,wooden,side*s,last,board(oak))
			rim.prism(last,top,.052,.057,rails,5,false)
			last=top
			bottom=foot
	rim.block(p+Y*.083,Vector3(.729,.057,2.227),wooden,b)
	for j in [-1.,1.]:rim.block(p+Y*.281+front*.531*j,Vector3(.93,.072,.283),rails,b)
	small.prism(p+Y*.442+front*1.123+side*.266,p+Y*.437-front*1.366-side*.294,.047,.046,board(bone),6,true)
func bells(p:Vector3,count:int):
	for i in count:
		var u:=(float(i)-(count-1)*.5)*1.129
		var a:=p+X*u
		var scale0:=1.-absf(u)*.169
		var clapper:=metal(Color("755037"))
		var bell:=metal(Color("c38a47"))
		var body:=a-Y*.282
		rim.prism(a,body,.048,.082,board(umber),7,false)
		rim.prism(body,body-Y*.253,.131,.292*scale0,bell,9,true)
		rim.prism(body-Y*.253,body-Y*.573,.292*scale0,.383*scale0,bell,9,false)
		rim.prism(body-Y*.574,body-Y*.731,.383*scale0,.451*scale0,bell,9,false)
		small.prism(body-Y*.719,body-Y*.814,.466*scale0,.466*scale0,bell,9,true)
		rim.prism(body-Y*.694,body-Y*.941,.102,.076,clapper,6,true)
func clockface(p:Vector3,w:float):
	rose(p,Z,X,w*1.41,true)
	var front:=p+Z*.146
	for i in 12:
		var a:=Vector3(cos(i*TAU/12.),sin(i*TAU/12.),0.)
		rim.prism(front+a*w*.566,front+a*w*.666,.031,.047,metal(gold),5,true)
	rim.prism(front,front+Vector3(-.361,.264,.0)*w,.071,.026,metal(black),4,true)
	rim.prism(front,front+Vector3(.227,.534,.0)*w,.067,.032,metal(black),4,true)
	small.prism(front,front+Z*.103,.116,.059,metal(gold),8,true)
func extra_district():
	match area:
		"choir":
			bells(Vector3(.0,7.477,4.02),5)
			rim.block(Vector3(.0,7.493,4.019),Vector3(5.622,.217,.338),board(umber))
			for s in [-1.,1.]:
				var pillar:Vector3=X*s*2.673+Y*5.892+Z*3.854
				rim.prism(pillar,pillar+Y*1.883,.149,.149,board(oak),6,true)
				rim.prism(pillar+Y*.862,pillar+Y*1.581-X*s*.711,.081,.071,board(oak),6,false)
			clockface(Vector3(.0,10.642,1.537),1.794)
		"library":
			for s in [-1.,1.]:
				var end:Vector3=Vector3(.0,6.081,4.226)+X*5.972*s
				var peak:=Vector3(.0,8.207,4.228)
				rim.face(end,peak,Vector3(.0,6.018,4.228),lime(bone),Z)
				bar(rim,end,peak,Z,.294,.343,metal(iron))
				var back:=Z*1.827
				rim.face(end,peak,peak-back,roof(blue),Vector3(.334*s,1.,.0),end-back)
			rose(Vector3(.0,6.957,4.376),Z,X,1.449,true)
			bells(Vector3(.0,3.751,3.766),1)
		"tribunal":
			clockface(Vector3(.0,5.572,1.887),1.266)
			for s in [-1.,1.]:
				var start:Vector3=X*s*1.487+Z*4.538
				rim.prism(start,start+Y*3.761,.126,.118,metal(iron),6,true)
				rim.prism(start+Y*3.62,start+Y*4.288,.117,.009,metal(gold),7,true)
				var v:=start+Y*2.878
				flat(rim,v,Z,X*.28,Y*.694,board(blue))
				hoop(small,v+Z*.026,Z,X,.232,.031,.029,metal(gold),12)
		"bazaar":
			for s in [-1.,1.]:
				var start:Vector3=Vector3(2.568*s,3.712,4.648)
				line(start,start-X*5.136*s,.551,.034,board(oak))
				for k in 3:
					var a:=float(k+1)/7.
					var light:Vector3=start-X*5.136*s*a-Y*(2.204*a*(1.-a))
					var col:=Color("e27545") if k%2 else Color("efbc64")
					glass.prism(light-Y*.077,light-Y*.278,.148,.248,col,8,true)
					glass.prism(light-Y*.278,light-Y*.521,.248,.109,col.darkened(.162),8,true)
					small.prism(light-Y*.492,light-Y*.661,.071,.043,board(russet),6,true)
		"mills":
			for i in 3:
				var q:=Vector3(5.62-.891*i,.0,3.461)
				cask(q,r(.812,1.039))
		"copper":
			clockface(Vector3(.0,5.463,4.214),1.719)
			pennant(Vector3(6.79,8.329,2.127),3.411,red)
func smokestack(p:Vector3):
	var band:=metal(iron)
	var rim0:=metal(Color("a37346"))
	var bricks:=stone(Color("6b4e42"))
	rim.prism(p,p+Y*4.221,2.142,1.364,bricks,12,true)
	for h in [.461,2.963,4.131]:
		var radius:float=2.236-h*.168
		var a:Vector3=p+Y*h
		rim.prism(a,a+Y*.181,radius,radius,band,12,true)
		small.prism(a+Y*.134,a+Y*.231,radius,radius,rim0,12,true)
	for i in 6:
		var dir:=Vector3(sin(i*PI/3.),.0,cos(i*PI/3.))
		var a:=p+Y*.19+dir*2.107
		var b:=p+Y*4.178+dir*1.366
		rim.prism(a,b,.109,.098,band,6,false)
		small.prism(a-dir*.087+Y*1.181,a-dir*.144+Y*1.563,.164,.164,rim0,6,true)

