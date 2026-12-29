## Bank geometry is cosmetic. Sampling the generator that populates the island
## would move actors, trees and other authored details, so use a private seed.
extends RefCounted
const A=preload("res://world/brush.gd")
const B=preload("res://core/book.gd")
const Y=Vector3.UP
const Rocks=preload("res://nature/masonry.gd")
var g:=A.Batch.new()
var dice:=RandomNumberGenerator.new()
func _init():
	dice.seed=3213599
func rangef(a:float,b:float)->float:return dice.randf_range(a,b)
func run(root:Node):
	if not g.indices.is_empty():
		var surface:=ShaderMaterial.new()
		surface.shader=preload("res://shaders/verge.gdshader")
		Rocks.maps(surface,"dark_rock","rock")
		var m:=A.mesh(root,g.form(),surface,Vector3.ZERO,false)
		m.name="Fracture and sedges"
	g=A.Batch.new()
static func edge(batch:A.Batch,p:Vector3,half:Vector2,rad:float):
	# The shader reads the first half metre of bank from the mesh. Use the
	# same rounded footprint as the original floor, with a concentric inset.
	var size:=minf(.481,minf(half.x,half.y)*.324)
	var outer:=A.arc_rect(half,rad,5,1000.)
	var inner:=A.arc_rect(half-Vector2.ONE*size,maxf(.013,rad-size),5,1000.)
	for i in outer.size():
		var j:=(i+1)%outer.size()
		var a:=p+B.v3(inner[i])
		var b:=p+B.v3(inner[j])
		batch.face(p+B.v3(outer[i]),p+B.v3(outer[j]),b,Color.BLACK,Y,a,Color.WHITE)
		batch.face(p,a,b,Color.WHITE,Y)
func color(c:Color,group:float)->Color:return Color(c,group)
func flake(p:Vector3,dim:Vector3,basis:Basis,tone:Color,low:bool):
	var sides:=dice.randi_range(5,7) if not low else 4
	var lower:=PackedVector3Array()
	var ledge:=PackedVector3Array()
	var cap:=PackedVector3Array()
	var slope:=Vector3(rangef(-.19,.12),.57,rangef(-.17,.213))
	var lift:=basis*(slope*dim)
	var f:=rangef(.368,.761)
	for i in sides:
		var v:=B.v3(Vector2.from_angle((i+rangef(-.172,.183))*TAU/sides)*rangef(.43,.62))
		lower.append(p+basis*((v-Y*.468)*dim))
		ledge.append(p+basis*((v*rangef(.834,1.134)+Y*rangef(.038,.411))*dim))
		cap.append(p+lift+basis*((v*f+Y*rangef(-.156,.174))*dim))
	var on_top:=tone.lightened(rangef(.02,.095))
	var underwater:=tone.darkened(.471)
	for i in sides:
		var j:=(i+1)%sides
		var wall:=tone.darkened(rangef(.02,.272))
		var normal:=((ledge[i]+ledge[j])*.5-p).normalized()
		g.face(lower[i],lower[j],ledge[j],underwater,normal,ledge[i],wall)
		var up:=(cap[i]-ledge[i]).cross(ledge[j]-ledge[i]).normalized()
		if up.y<0.:up=-up
		g.face(ledge[i],ledge[j],cap[j],wall,up,cap[i],on_top)
		up=(cap[i]-p-lift).cross(cap[j]-p-lift).normalized()
		if up.y<0.:up=-up
		g.face(cap[i],cap[j],p+lift,on_top,up)
func bank(k:String,p:Vector3,dim:Vector3,rot:Basis,c:Color,low:bool):
	var tone:=c
	if k=="mud":tone=tone.lerp(Color("532d1b"),rangef(.26,.76))
	if k=="ice":tone=tone.lerp(Color("618ca8"),rangef(.27,.63))
	if k=="lava":tone=tone.lerp(Color("23232a"),rangef(.424,.787))
	if k=="poison":tone=tone.lerp(Color("413947"),rangef(.313,.729))
	tone=color(tone,.831 if k=="ice" else .371)
	var scale:=rangef(.611,1.279)
	if dice.randf()<.107:scale*=1.291
	if k in ["poison","mud"]:scale*=.771
	flake(p,dim*Vector3(1.216,.902,1.173)*scale,rot,tone,low)
	if low or dice.randf()<.394:return
	for i in dice.randi_range(1,3):
		var s:=rangef(.187,.652)
		var offset:=rot*Vector3(rangef(-.29,.267),.013,rangef(-.342,.283))
		offset.y=.014
		flake(p+offset,dim*Vector3(.958,.7,1.236)*s,rot*Basis(Y,s*11.238),tone.lightened(rangef(.031,.133)),true)
func reed(p:Vector3,t:Vector3,poison:bool,salt:int,low:bool):
	var a:=color(Color("454822") if poison else Color("53421f"),.124)
	var b:=color(Color("b29c51") if poison else Color("889346"),.124)
	var axis:=p.direction_to(t)
	var h:=p.distance_to(t)*rangef(.784,1.008)
	var k:=p+axis*h
	g.prism(p,k,.011,.006,b.darkened(.161),4,false)
	if salt!=1:
		var h0:=h*rangef(.113,.212)
		var seed:=color(Color("b37748") if not poison else Color("944f36"),.128)
		var turn:=k+axis*h0
		g.prism(k-axis*.031,k,.007,.021,seed.darkened(.406),5,false)
		g.prism(k,turn,.021,.024,seed.darkened(.234),5,false)
		g.prism(turn,turn+axis*.033,.024,.002,seed,5,false)
	for j in 2 if low else 4:
		var dir:=B.v3(Vector2.from_angle(rangef(-.215,.314)+j*1.782+salt*2.211))
		var u:=Y.cross(dir)*rangef(.012,.024)
		var top:=p+(axis*rangef(.246,.569)+dir*rangef(.142,.331))*h
		var bend:=p.lerp(top,.574)+Y*rangef(.045,.171)*h
		var n:=(dir+Y*.572).normalized()
		g.face(p-u*.42,p+u*.42,bend+u,a,n,bend-u,b)
		g.face(bend-u,bend+u,top,b,(n+Y).normalized(),null,b.lightened(.189))
func crystal(p:Vector3,tip:Vector3,low:bool):
	var c:=color(Color("9bdded"),.855)
	for j in 1 if low else dice.randi_range(2,4):
		var h:=(tip-p)*.742
		if j:h=Basis(Y,j*2.144)*h*rangef(.43,.86)
		var start:=p+Vector3(h.x*.421,0,h.z*.421)
		var b:=start+h*.707
		var w:=rangef(.048,.106)
		g.prism(start,b,w,w*.722,c.darkened(rangef(.07,.291)),5,false)
		g.prism(b,start+h,w*.722,.002,c.lightened(.149),5,false)

