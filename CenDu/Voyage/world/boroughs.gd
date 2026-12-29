## Neighbouring islands on the far side of the shipping lanes. All use local metres.
## Each community has an architectural silhouette, a distinct trade and a separate horizon.
extends Node3D
const A=preload("res://world/brush.gd")
const Detail=preload("res://world/hamlet.gd")
const B=preload("res://core/book.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const Z=Vector3.BACK
const T=Color("4a3c39")
const OAK=Color("8d543c")
const HONEY=Color("d29255")
const PLASTER=Color("ffe1a1")
const CHALK=Color("f7ebd0")
const BLUE=Color("204569")
const SAGE=Color("20787a")
const GILT=Color("f7bc54")
const TILE=Color("bb3d24")
const IRON=Color("354055")
const LIT=Color("ffeda5")
const HILLS=[
	["post",Vector3(-19.9,-2.,40.9),.81,9.4,2.241],
	["mills",Vector3(21.36,-2.73,45.),.93,9.2,-2.313],
	["tribunal",Vector3(-11.58,-.72,-18.916),.85,7.46,.372],
	["bazaar",Vector3(12.62,-1.86,-19.29),.87,8.2,-.447],
	["stilts",Vector3(-59.67,-2.681,4.549),.941,10.7,1.885],
	["piers",Vector3(-46.99,-.638,18.172),.82,8.11,2.462],
	["kilns",Vector3(28.87,1.442,-21.358),1.,8.2,.183],
	["copper",Vector3(83.65,6.37,-26.7),1.23,10.2,-.684],
	["aerie",Vector3(-23.48,3.7,-43.59),1.226,8.,1.153],
	["choir",Vector3(-24.957,9.36,-78.361),1.14,8.8,1.07],
	["library",Vector3(30.57,11.431,-81.536),1.27,9.71,-1.02]]
var brush:A
var hamlet:Detail
var hamlets:Array[Node3D]=[]
var botanical:=Detail.botanical()
var filigree:A.Batch
var batch:A.Batch
var light:A.Batch
var sail:Array=[]
var windows:ShaderMaterial
var built:ShaderMaterial
var signals:MultiMeshInstance3D
var mail:MultiMeshInstance3D
var ridgewood=preload("res://nature/highlands.gd").new()
var conifers=[]
var lang:=RandomNumberGenerator.new()
var state:="--"
var scene:Node3D
var route:=""
var cheap:=false
func build(art:A,low:bool):
	brush=art
	cheap=low
	lang.seed=926371
	add_child(ridgewood)
	ridgewood.initialize(28199)
	built=brush.weather.material("village")
	windows=brush.pigment({"mist":.734,"emission":.152})
	for q in HILLS:
		route=q[0]
		scene=A.group(self,route,q[1])
		scene.rotation.y=q[4]
		scene.scale=Vector3.ONE*q[2]
		hamlets.append(scene)
		batch=A.Batch.new()
		light=A.Batch.new()
		filigree=A.Batch.new()
		hamlet=Detail.new(batch,filigree,light,route,low)
		outcrop(q[3])
		compose()
		hamlet.extra_district()
		if not conifers.is_empty():
			ridgewood.treeline(conifers)
			ridgewood.get_child(-1).reparent(scene,false)
			conifers.clear()
		if not hamlet.foliage.indices.is_empty():
			var leaves:=A.mesh(scene,hamlet.foliage.form(),botanical,Vector3.ZERO,false)
			leaves.visibility_range_end=41. if cheap else 67.
		for g in [batch,light,filigree]:
			if g.indices.is_empty():continue
			var m:=A.mesh(scene,g.form(),windows if g==light else built,Vector3.ZERO,g==batch and not cheap)
			m.visibility_range_end=85. if cheap else 123.
			if g==filigree:m.visibility_range_end=27. if cheap else 43.
	hamlet=null
	filigree=null
	batch=null
	light=null
	scene=null
func outcrop(r:float):
	var top:=Color("76a348")
	if route in ["stilts","piers"]:top=Color("529477")
	if route in ["kilns","copper","choir","library"]:top=Color("aba6a0")
	var n:=14
	var edge:=[]
	var colors:=[Color("414659"),Color("52677b"),Color("79858a"),Color("928778"),Color("ae8d60"),top.darkened(.13)]
	for i in n:
		var v:=Vector2.from_angle(i*TAU/n)*lang.randf_range(.898,1.107)*r
		edge.append(B.v3(v))
	var rad:=[.04,.48,.87,.95,1.,1.02,1.]
	var ys:=[-2.6,-1.53,-.717,-.324,-.12,-.051,0.]
	for i in n:
		var v:Vector3=edge[i]
		var w:Vector3=edge[(i+1)%n]
		var mantle:=Detail.soil(top.lerp(Color("736752"),.391))
		if route in ["piers","stilts"]:mantle=Color(top,.918)
		batch.face(v,w,Vector3.ZERO,mantle,Y)
		hamlet.shoulder(v,w,r,route in ["kilns","copper","choir","library"])
		var normal:=(v+w).normalized()
		for j in colors.size():
			var u:=Y*float(ys[j])*r
			var t:=Y*float(ys[j+1])*r
			var shade:Color=colors[j].lightened(lang.randf_range(.0,.068))
			batch.quad(u+v*rad[j],u+w*rad[j],t+w*rad[j+1],t+v*rad[j+1],Detail.ridge(shade),normal-Y*.18)
		if i%2==0:
			var axis:=v*.809
			batch.prism(axis-Y*r*lang.randf_range(.65,1.902),axis-Y*r*.079,.17,r*.175,Detail.ridge(colors[2]),5,false)
func block(p:Vector3,dim:Vector3,c:Color,basis:=Basis.IDENTITY):
	batch.block(p,dim,c,basis)
func rod(p:Vector3,h:float,lo:float,hi:float,c:Color,n:=8,top:=false):
	batch.prism(p,p+Y*h,lo,hi,c,n,top)
func flag(p:Vector3,h:float,c:Color):
	hamlet.pennant(p,h,c)
func chalet(at:Vector3,bearing:float,h:float,w:float,c:Color,plaster:=PLASTER):
	hamlet.chalet(at,bearing,h,w,c,plaster)
func pine(p:Vector3,h:float):
	conifers.append(A.transform(p,h*.574,h*1.31))
func mill(p:Vector3,h:float):
	hamlet.windmill(p,h)
	flag(p+Y*(h+2.665),1.713,TILE)
	var hub:=p+Y*(h-.681)+Z*2.611
	batch.prism(hub-Z*2.321,hub+Z*.11,.347,.196,Detail.board(T),8)
	var rotor:=A.Batch.new()
	hamlet.rotor(rotor)
	var blades:=A.mesh(scene,rotor.form(),built,hub,not cheap)
	blades.scale=Vector3(.879,.879,.952)
	blades.visibility_range_end=94.
	sail.append([blades,lang.randf_range(.164,.25),lang.randf_range(.03,2.)])
func tower(p:Vector3,h:float,r:float,roof:Color,spike:=true):
	hamlet.tower(p,h,r,roof,spike)
func jetty(p:Vector3,h:float,w:float,d:float):
	hamlet.pier(p,h,w,d)
func cupola(p:Vector3,r:float,c:Color):
	hamlet.dome(p,r,c)
func chimney(p:Vector3,h:float):
	hamlet.chimney(p,h)
func compose():
	match route:
		"post","mills":
			chalet(Vector3(-4.54,0,2.732),.35,3.55,4.213,TILE if route=="post" else SAGE,CHALK)
			chalet(Vector3(4.83,0,-.716),-.62,4.863,3.901,TILE if route=="post" else SAGE)
			chalet(Vector3(1.9,0,4.978),-.361,3.09,3.681,TILE,CHALK)
			mill(Vector3(-.63,0,-2.918),10.062 if route=="post" else 10.211)
			for k in 5:pine(Vector3(-6.741+k*2.55,0.,-2.66-sin(k*.725)*3.541),lang.randf_range(3.5,6.73))
			jetty(Vector3(-1.21,0.,8.391),.26,3.036,4.746)
			for j in 6:
				block(Vector3(-1.371,.049,j*1.264+.213),Vector3(1.328,.117,1.123),Detail.stone(Color("b7a68d")),Basis(Y,lang.randf_range(-.086,.086)))
			for i in 5:
				var p:=Vector3(4.761+i*.652,0.,2.791)
				rod(p,.721,.124,.094,OAK,4,true)
				if i>0:block(p+Y*.374-X*.32,Vector3(.734,.137,.114),OAK)
			for s in [-1.,1.]:
				pine(Vector3(s*6.097,.0,4.214),3.271)
				for i in 4:
					var p:=Vector3(s*lang.randf_range(4.31,5.624),0.,lang.randf_range(4.891,5.862))
					hamlet.bush(p,lang.randf_range(.598,1.238))
		"tribunal","bazaar":
			var cloth:=SAGE if route=="tribunal" else TILE
			var p:=Vector3(.0,.0,-1.17)
			hamlet.arcade(p,cloth)
			cupola(p+Y*5.62,2.342,cloth)
			tower(Vector3(-4.256,0.,-.571),8.51,1.44,cloth)
			tower(Vector3(4.256,0.,-.571),8.51,1.44,cloth)
			for s in [-1.,1.]:chalet(Vector3(3.64*s,0.,3.748),-.61*s,2.618,3.056,cloth)
		"piers","stilts":
			var large:=route=="stilts"
			for j in [-1,0,1]:
				var p:=Vector3(j*(5.16 if large else 4.231),0.,2.35-absf(j*3.74))
				var h:float=2.831+.831*j
				jetty(p,h,5.026 if large else 4.151,5.19)
				chalet(p+Y*h,-.184*j,3.152 if j else 4.268,4.155 if large else 3.58,SAGE)
				rod(p+Z*2.218-X*1.462,h+1.07,.152,.159,OAK,5)
			jetty(Vector3(0.,0.,6.717),1.721,3.189,5.477)
			for j in [-1.,1.]:
				pine(Vector3(j*3.177,0.,-5.601),7.231)
				pine(Vector3(j*5.77,0.,2.65),4.992)
			hamlet.wetland(large)
			flag(Vector3(-1.413,1.721,7.841),4.113,SAGE)
		"kilns","copper":
			chalet(Vector3(.0,.0,1.173),.0,4.316,6.684,IRON,Color("d48150"))
			for i in range(-1,2):
				var p:=Vector3(i*3.957,.0,-2.469)
				chimney(p,12.491-i*2.046)
				hamlet.smokestack(p)
			for s in [-1.,1.]:
				var a:=Vector3(s*4.68,0.,3.416)
				hamlet.furnace(a,s)
				cupola(a+Y*4.51,1.521,Color("985234"))
			preload("res://world/vapour.gd").install(scene,[
				Vector4(-3.957,14.896,-2.469,1.143),Vector4(0.,12.857,-2.469,1.36),Vector4(3.957,10.795,-2.469,1.032)],cheap)
			hamlet.foundry_lights()
			hamlet.stores(Vector3.ZERO)
			if route=="copper":tower(Vector3(6.58,.0,-.238),13.168,1.983,IRON)
		"aerie":
			hamlet.keep()
			tower(Vector3(0.,0.,-2.75),11.634,2.513,BLUE)
			for i in [-1.,1.]:
				tower(Vector3(i*4.48,.0,2.371),6.14,2.118,Color("b51436"),false)
				flag(Vector3(i*2.218,4.,.0),4.767,Color("b51436"))
		"choir","library":
			for i in range(-2,3):
				var x:=i*3.47
				var h:=8.82+cos(.917*i)*4.648
				tower(Vector3(x,0.,-.18-absf(i)*.813),h,1.58,Color("384c9a"),i!=0)
				if not i:cupola(Y*(h+.34),1.687,Color("a8752b"))
				if i<2:block(Vector3(x+1.741,3.118,-.981),Vector3(3.517,6.237,2.176),CHALK)
			hamlet.portico()
			for s in [-1.,1.]:pine(Vector3(5.885*s,0.,4.085),5.966)
func reserve(parts:Array):
	# A player may bridge out beyond the existing islands. Clear the distant backdrop for them.
	for i in HILLS.size():
		var q:Array=HILLS[i]
		var node:Node3D=hamlets[i]
		node.visible=true
		for piece in parts:
			if Vector2(piece.x,piece.z).distance_to(B.flat(q[1]))<=q[2]*q[3]+4.46:
				node.visible=false
				break
var glows:MultiMeshInstance3D
var lanterns:=[]
var ships:=[]
func _voices():
	if signals!=null:
		signals.show()
		glows.show()
		return
	var group:=[]
	for row in [[0.,23.,0.,12.681,20],[0.,0.,1.4,12.69,26],[-32.,0.,1.4,12.767,24],[32.,0.,1.4,10.521,24],[0.,-38.,3.1,8.78,16],[0.,-69.23,5.42,11.417,38],[63.,-13.87,10.2,10.26,19]]:
		for i in (int(row[4]) if not cheap else int(row[4])>>1):
			var angle:=lang.randf_range(.0,TAU)
			var dist:float=lang.randf_range(.433,1.063)*row[3]
			var p:=Vector3(row[0]+dist*sin(angle),row[2]+3.493,row[1]+dist*cos(angle))
			lanterns.append([p,lang.randf_range(.026,.056),lang.randf_range(0.,1.),lang.randf_range(.25,.571)])
			group.append(Transform3D.IDENTITY)
	var lit:=A.Batch.new()
	lit.prism(-Y*.59,-Y*.422,.411,.461,Color("c64321"),6)
	lit.prism(-Y*.422,Y*.611,.461,.632,Color("ffb94c"),6)
	lit.prism(Y*.612,Y*.913,.627,.404,LIT,6)
	lit.prism(Y*.912,Y,.409,.349,Color("db442d"),6)
	signals=brush.multimesh(self,lit.form(),brush.pigment({"emission":.978,"mist":.445}),group,false)
	var halo:=brush.light(self,Vector3.ZERO,1.,Color(1.,.493,.102,.62),1.,.0,true)
	glows=brush.multimesh(self,halo.mesh,halo.material_override,group,false)
	halo.free()
func _moor():
	if mail!=null:
		mail.show()
		return
	var group:=[]
	for row in [[-3.,40.3,25.,4.39,4],[6.1,13.2,19.,13.121,3],[-48.,2.49,6.42,22.1,3],[18.581,-37.28,3.164,14.61,3],[-17.,-55.,23.,4.2,4],[60.,-29.7,18.36,4.43,3]]:
		for i in int(row[4]):
			ships.append([Vector3(row[0],lang.randf_range(5.617,9.087)+(7. if row[1]<-21. else .0),row[1]),Vector2(row[2],row[3]),
				lang.randf_range(.78,1.187),TAU*i/row[4]+lang.randf_range(-.166,.16),.031 if row[1]>1. else -.046])
			group.append(Transform3D.IDENTITY)
	var convoy:=A.Wares.craft("airmail_far")
	if convoy:
		var hull:=convoy.get_node_or_null("body") as MeshInstance3D
		if hull:mail=brush.multimesh(self,hull.mesh,hull.material_override,group,false)
		convoy.free()
	if not mail:
		mail=brush.repeat(self,"airmail",group,preload("res://world/packet.gd").surface(true),false)
func tick(t:float,ending:String):
	for q in sail:q[0].rotation.z=q[2]-t*q[1]
	if state!=ending:
		state=ending
		if signals!=null:
			signals.hide()
			glows.hide()
		if mail!=null:mail.hide()
		if state=="voices":_voices()
		elif state=="moor":_moor()
		windows.set_shader_parameter("emission",1.5 if state=="voices" else .156)
	match ending:
		"voices":
			for i in lanterns.size():
				var q:Array=lanterns[i]
				var u:=fposmod(t*q[1]+q[2],1.)
				var v:=t*.359+7.02*i
				var p:Vector3=q[0]+Vector3(1.837*sin(v),u*13.66,.892*cos(v*.668))
				var scale:float=q[3]*maxf(.002,smoothstep(.0,.117,u)*(1.-smoothstep(.837,1.,u)))
				signals.multimesh.set_instance_transform(i,Transform3D(Basis.from_euler(Vector3(.147*sin(v),v,.181*cos(v))).scaled(Vector3.ONE*scale),p))
				glows.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3.ONE*scale*2.769),p))
		"moor":
			for i in ships.size():
				var q:Array=ships[i]
				var theta:float=t*q[4]+q[3]
				var xy:=Vector2.from_angle(theta)
				var p:Vector3=q[0]+B.v3(xy*q[1],.443*sin(t*.85+7.441*i))
				var front:Vector2=xy.orthogonal()*q[1]*signf(q[4])
				var b:=Basis.from_euler(Vector3(.067*cos(theta*8.),atan2(front.x,front.y),.057*sin(t*.573+i)))
				mail.multimesh.set_instance_transform(i,Transform3D(b.scaled(Vector3.ONE*q[2]),p))
