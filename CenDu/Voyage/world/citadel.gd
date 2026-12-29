## Fortification kit. Interior details are batched by room, distant towers stay on the skyline.
extends Node3D
const Art=preload("res://world/brush.gd")
const Bellworks=preload("res://bellworks/works.gd")
const Arcade=preload("res://arcade/joinery.gd")
const Carving=preload("res://carvings/blocks.gd")
const J=preload("res://core/journey.gd")
const B=preload("res://core/book.gd")
const G=preload("res://core/clockwork.gd")
const CREAM=Color("e6dbc1")
const CUT=Color("b2b2a5")
const WALL=Color("999e98")
const SHALE=Color("566677")
const ROOF=Color("203849")
const BLUE=Color("194d62")
const COPPER=Color("ac603a")
const GOLD=Color("efb45e")
const COAL=Color("1c2435")
const SUN=Color("ffb740")
const LIGHT=Color("ffec90")
const TEAL=Color("227879")
const WINE=Color("7a2333")
var brush:Art
var sim:J
var rng:=RandomNumberGenerator.new()
var bundles:Dictionary={}
var beacons:Array=[]
var flames:Array=[]
var lamp_seats:Array=[]
var fire_mesh:=QuadMesh.new()
var firelight:=ShaderMaterial.new()
var points:Array=[]
var bells:Array=[]
var wheels:Array=[]
var gears:Dictionary={}
var exits:Dictionary={}
var detectors:Dictionary={}
var dart_nodes:Dictionary={}
var shutters:Array=[]
var chamber:ShaderMaterial
var glass:=preload("res://artifacts/clerestory.gd").new()
var rock:Node3D
var fitted:=true
var works:Bellworks
var cage:Node3D
var crest:MeshInstance3D
var models:Dictionary={}
var low:=false
func batch(p:Vector3)->Art.Batch:
	var cell:=Vector2i(floor((p.x+12.)/23.),floor((p.z+10.)/24.))
	if not bundles.has(cell):bundles[cell]=Art.Batch.new()
	return bundles[cell]
func build(art:Art,s:J,quality:int):
	sim=s
	brush=art
	low=quality==0
	if fitted:
		works=Bellworks.new()
		works.economical=low or sim.limit>2
	rng.seed=291749
	fire_mesh.size=Vector2(1.15,1.33)
	fire_mesh.center_offset=Vector3(0.,.51,0.)
	firelight.shader=preload("res://shaders/brazier.gdshader")
	firelight.render_priority=1
	chamber=art.weather.material("hall")
	add_child(glass)
	for d in sim.land.castles:
		_occlude(d)
		match d.k:
			"wall","gallery","base","roof":wall(d)
			"fire":brazier(d.pos)
			"belfry":
				var b:=brush.model(self,d.k,d.pos,d.s,d.angle,chamber)
				bells.append(b.get_node("bell"))
				glass.place(d.k,d.pos,d.angle,d.s,_seal(d.pos))
			_:precast(d.k,d.pos,d.s,d.angle)
	for d in sim.land.fixtures:fixture(d)
	for d in sim.land.machines:
		if d.k=="plate":plate(d)
		if d.k=="roller":boulder()
	bridge()
	vaults()
	furnace()
	lift()
	parapet()
	Arcade.decorate(brush,self,sim.land)
	Carving.lamps(brush,self,lamp_seats)
	lamp_seats.clear()
	glass.build()
	for cell in bundles:
		var n:=Art.mesh(self,bundles[cell].form(),chamber)
		n.visibility_range_end=72.
	for key in models:
		for cell in models[key]:
			var near:bool=key in ["gonfalon","lancet"]
			brush.repeat(self,key,models[key][cell],chamber,true,44. if near else 107.)
	bundles.clear()
	models.clear()
	for j in (0 if low else 4):
		var point:=OmniLight3D.new()
		add_child(point)
		point.light_color=Color("ff9e48")
		point.light_energy=1.51
		point.omni_range=6.49
		point.omni_attenuation=1.372
		point.shadow_enabled=false
		point.hide()
		points.append(point)
	tick(0.)
# Only opaque masonry gets occluders. Leave arches open and omit protruding trim.
func _stone_box(p:Vector3,size:Vector3):
	var node:=OccluderInstance3D.new()
	var solid:=BoxOccluder3D.new()
	solid.size=size
	node.occluder=solid
	node.position=p
	add_child(node)
func _occlude(d:Dictionary):
	var p:Vector3=d.pos
	var s:float=d.get("s",1.)
	match d.k:
		"wall","roof","gallery","base":
			var size:Vector3=d.size
			_stone_box(p+Vector3.UP*size.y*.5,size*.975)
		"belfry":
			_stone_box(p+Vector3.UP*6.43*s,Vector3(6.11,12.82,5.81)*s)
		"turret","bastion","needle":
			var h:float=8. if d.k=="bastion" else (12.81 if d.k=="turret" else 16.6)
			_stone_box(p+Vector3.UP*h*.5*s,Vector3(3.,h,3.)*s)
		"gatehouse":
			var sideways:=absf(sin(d.angle))>.7
			for sign in [-1.,1.]:
				var q:Vector3=p+Vector3.RIGHT.rotated(Vector3.UP,d.angle)*5.251*s*sign+Vector3.UP*5.*s
				_stone_box(q,(Vector3(2.28,10.,3.416) if sideways else Vector3(3.416,10.,2.28))*s)
			_stone_box(p+Vector3.UP*9.162*s,(Vector3(1.4,1.44,7.1) if sideways else Vector3(7.1,1.44,1.4))*s)

func _seal(p:Vector3)->int:
	if p.z< -4.:return 2
	if p.x>37.:return 1
	return 0
func precast(k:String,p:Vector3,s:float,yaw:float):
	if k in ["glass","gatehouse","lancet"]:
		glass.place(k,p,yaw,s,_seal(p))
		if k=="glass":return
	if not models.has(k):models[k]={}
	var sector:=Vector2i(floor(p.x/30.),floor(p.z/32.))
	if not models[k].has(sector):models[k][sector]=[]
	models[k][sector].append(Art.transform(p,yaw,s))
func wall(d:Dictionary):
	var p:Vector3=d.pos
	var size:Vector3=d.size
	var w:=maxf(size.x,size.z)
	var dep:=minf(size.x,size.z)
	var h:=size.y
	var q:=Basis(Vector3.UP,0. if size.x>size.z else PI*.5)
	var a:=batch(p)
	var y:=Vector3.UP
	if d.k=="roof":
		a.block(p+y*h*.5,size,SHALE)
		var n:=ceili(w/2.1)
		for j in n+1:
			var v:Vector3=p+q.x*(w*(float(j)/n-.5))
			a.block(v,Vector3(.176,.538,dep+.32),ROOF,q)
			a.block(v-y*.318,Vector3(.078,.139,dep+.342),GOLD,q)
		a.block(p+y*1.221,Vector3(size.x+.182,1.591,size.z+.189),BLUE)
		_roof(a,p+y*1.964,q,w,dep)
		return
	a.block(p+y*(h*.5-.731),size+y*1.462,WALL)
	for layer in [[.297,.94,.37,SHALE],[.87,.286,.22,CUT],[1.134,.117,.268,CREAM],[h-.74,.46,.096,SHALE],[h-.38,.276,.268,CUT],[h,.23,.431,CREAM],[h+.152,.086,.376,GOLD]]:
		a.block(p+y*layer[0],Vector3(w+.04,layer[1],dep+layer[2]),layer[3],q)
	var n:=maxi(1,roundi(w/1.476))
	for j in n:
		var v:=p+q.x*(w*((j+.5)/n-.5))
		a.block(v+y*(h+.683),Vector3(.854,1.09,dep+.031),CUT,q)
		a.block(v+y*(h+1.251),Vector3(.976,.181,dep+.194),CREAM,q)
		a.block(v+y*(h+1.347),Vector3(.871,.096,dep+.15),BLUE,q)
		a.block(v+y*(h-1.037),Vector3(.41,1.154,dep+.3),CUT,q)
	for side in [-1.,1.]:
		var v:Vector3=p+q.z*(dep*.5*side)
		var count:=int(maxf(.0,w*h/9.61))
		for j in count:
			var x:=rng.randf_range(-.482,.482)*w
			var z:float=rng.randf_range(.019,.036)*side
			var elevation:=floorf(rng.randf_range(1.29,h-.831)*2.)*.5+.25
			var col:Color=[CUT,Color("979e9e"),Color("8b908e"),Color("9c9d8f")][rng.randi()%4]
			a.block(v+q.x*x+y*elevation+q.z*z,Vector3(rng.randf_range(.46,1.173),.458,.066),col,q)
		if d.k!="gallery":continue
		var windows:=maxi(1,floori(w/4.021))
		for i in windows:
			var at:Vector3=v+q.x*(w*((i+.5)/windows-.5))+q.z*side*.086
			var scale:=clampf((h-2.62)/6.95,.55,1.233)
			var angle:float=(.0 if size.x>size.z else PI*.5)+(.0 if side>0. else PI)
			precast("glass",at+y*2.032,scale,angle)
			var col:Vector3=v+q.x*(w*(float(i)/windows-.5))
			a.block(col+y*h*.411,Vector3(.578,h*.819,.78),SHALE,q)
			a.block(col+y*h*.4,Vector3(.414,h*.791,.86),CUT,q)
			for alt in [1.36,h*.767]:a.block(col+y*alt,Vector3(.821,.374,.95),CREAM,q)
func _eastern_cup(p:Vector3):
	var a:=batch(p)
	var up:=Vector3.UP
	a.prism(p-up*3.36,p-up*.26,.114,.098,SHALE,8)
	a.prism(p-up*.804,p-up*.616,.174,.191,GOLD,8)
	a.prism(p-up*.438,p-up*.11,.179,.427,ROOF,8)
	a.prism(p-up*.152,p-up*.079,.43,.451,GOLD,8)
	for i in 6:
		var v:=p+B.v3(Vector2.from_angle(i*TAU/6.))*.352
		a.prism(v-up*.152,v+up*.201,.086,.013,COPPER,4)

func brazier(p:Vector3):
	if p.x>20.:_eastern_cup(p)
	else:lamp_seats.append(p)
	var up:=Vector3.UP
	var mesh:=Art.mesh(self,fire_mesh,firelight,p,false)
	mesh.extra_cull_margin=.72
	var glare:=brush.light(self,p+up*.218,1.436,Color(1.,.34,.036,.513))
	var core:=brush.light(self,p+up*.24, .728,Color(1.,.653,.209,.576))
	for m in [mesh,glare,core]:m.visibility_range_end=41.
	flames.append([mesh,glare,core,p,p.x*1.763+p.z*1.239])
	beacons.append(p)
# Raised slate ridge, ribbed copper flashing and paired leaded skylights.
func _roof(a:Art.Batch,p:Vector3,q:Basis,w:float,d:float):
	var x:=q.x
	var z:=q.z
	var y:=Vector3.UP
	var ridge:=clampf(d*.265,2.112,4.561)
	var high:=p+y*ridge
	var full:=x*(w*.5+.257)
	var edge:=d*.5+.277
	var n:=ceilf(w/4.716)
	for s in [-1.,1.]:
		var end:Vector3=p+full*s
		var side:Vector3=z*edge*s
		var span:=side-y*ridge
		var nrm:Vector3=(y+z*ridge*s/edge).normalized()
		a.face(end-z*edge,end+z*edge,end+y*ridge,CREAM,x*s)
		var tip:Vector3=high+full*s
		for dir in [-1.,1.]:
			a.prism(tip,end+z*edge*dir,.173,.193,ROOF,6)
			a.prism(tip+x*s*.139,end+z*edge*dir+x*s*.139,.052,.061,GOLD,6)
		a.prism(end,tip,.191,.175,SHALE,6)
		for j in range(1,6):
			var slope:=high+span*(j/5.)
			var prev:=slope-span*.201
			var c:Color=[BLUE,Color("2d5677"),Color("244c67")][j%3]
			a.quad(slope-full,slope+full,prev+full,prev-full,c,nrm)
			a.prism(slope-full,slope+full,.068,.068,ROOF,6,false)
		var pitch:=w/n
		for i in int(n):
			var base:=high+x*(pitch*(i+.5)-w*.5)+nrm*.124
			var h:=base+span*.253
			var foot:=base+span*.773
			var dx:=x*pitch*.205
			var tone:=Color("64a7bd")
			a.quad(h-dx,h+dx,foot+dx,foot-dx,tone,nrm)
			for off in [-1.,0.,1.]:a.prism(h+dx*off,foot+dx*off,.093,.092,ROOF,5,false)
			for j in 4:
				var u:=h.lerp(foot,j/3.)
				a.prism(u-dx,u+dx,.076,.075,GOLD if j==0 else CREAM,5,false)
			if i>0:
				var rib:=base-x*pitch*.5
				a.prism(rib,rib+span,.156,.178,ROOF,6)
		a.block(p+side,Vector3(w+.719,.381,.351),ROOF,q)
		a.block(p+side-y*.219,Vector3(w+.725,.104,.316),GOLD,q)
	a.block(high+y*.041,Vector3(w+.844,.425,.548),ROOF,q)
	a.block(high+y*.248,Vector3(w+.854,.127,.559),GOLD,q)
	for s in [-1.,1.]:
		var sp:Vector3=high+full*s
		a.prism(sp,sp+y*1.976,.176,.009,GOLD,6)
		a.prism(sp+y*.386,sp+y*.774,.293,.311,BLUE,6)
func vaults():
	for r in [[Vector3(0,3.1,-38.),10.46,8.072,12.89],[Vector3(29.,1.2,27.),6.26,11.32,10.01],[Vector3(46.,-2.66,27.),9.658,11.15,15.279],[Vector3(65.,3.2,27.),8.333,10.856,11.71]]:
		var p:Vector3=r[0]
		var a:=batch(p)
		var anchor:=p+Vector3.UP*float(r[3])
		var ceiling:=anchor-Vector3.UP*2.33
		if not sim.land.custom and is_zero_approx(p.x):Arcade.cross_vault(self,p)
		else:_vault_body(a,r,anchor,ceiling)
		brush.light(self,ceiling-Vector3.UP*.381,3.441,Color(1.,.67,.183,.44)).visibility_range_end=42.
func _vault_body(a:Art.Batch,r:Array,anchor:Vector3,ceiling:Vector3):
	for x in [-1.,1.]:
		for z in [-1.,1.]:
			var origin:=anchor+Vector3(r[1]*x,-5.69,r[2]*z)
			var mid:=anchor+Vector3(r[1]*x*.719,-1.5,r[2]*z*.719)
			a.prism(origin,mid,.597,.437,CUT,8)
			a.prism(mid,anchor,.437,.246,CUT,8)
			a.prism(origin-Vector3.UP*.32,mid-Vector3.UP*.239,.192,.156,GOLD,7)
			a.prism(mid-Vector3.UP*.239,anchor-Vector3.UP*.17,.168,.134,GOLD,7)
	a.prism(anchor-Vector3.UP*.336,anchor,.851,1.021,GOLD,10)
	# Cross-braced chandelier. The centre of the bridge is kept clear of moving blades.
	a.prism(anchor,ceiling,.043,.046,COAL,6)
	for i in 10:
		var u:=B.v3(Vector2.from_angle(i*TAU/10.))
		var v:=B.v3(Vector2.from_angle((i+1)*TAU/10.))
		var start:=ceiling+u*1.974-Vector3.UP
		var end:=ceiling+v*1.974-Vector3.UP
		a.prism(start,end,.117,.117,GOLD,6)
		a.prism(ceiling,start,.035,.036,COPPER,6)
		a.prism(start,start+Vector3.UP*.312,.095,.089,CREAM,6)
		a.prism(start+Vector3.UP*.291,start+Vector3.UP*.674,.098,.002,LIGHT,5)
func bridge():
	# Edge girders and support stations beneath the suspension bridge.
	var a:=batch(Vector3(46,2.,25.))
	for side in [-1.,1.]:
		var start:=Vector3(36.,.99,25.25+side*1.143)
		a.prism(start,start+Vector3(20,2,0),.213,.211,SHALE,8)
		for j in 10:
			var pt:=start+Vector3(j*2.,j*.2,0)
			a.prism(pt-Vector3.UP*.217,pt+Vector3.UP*.178,.087,.086,GOLD,6)
	# Seat each cap inside the sloping deck. Keep the centre column plumb.
	var normal:=Vector3(-.1,1.,0.).normalized()
	for x in [37.,43.,49.,55.]:
		var up:=Vector3(x,1.118+(x-36.)*.1,25.25)
		var down:=Vector3(x,-3.5,25.25)
		a.prism(down,up,.652,.411,CUT,9)
		a.prism(up-normal*1.194,up,.31,1.159,SHALE,9)
		a.prism(up-normal*.29,up,.994,1.165,COPPER,9)
	for j in 3:
		# Driven gear sits on the axle between the swinging hub and the wooden beam.
		wheel(Vector3(40.461+j*6.32,6.677+.632*j,25.25),PI*.5,.985,1.051 if j%2 else -.914)
		var q:=Vector3(39.739+j*6.32,-2.638,25.25)
		for sign in [-1.,1.]:
			var clamp:=q+Vector3(0,5.+j*.632,4.*sign)
			var hook:=clamp-Vector3.UP*1.266
			a.prism(hook,clamp,.112,.142,ROOF,8)
			a.prism(hook-Vector3.UP*.431,hook,.335,.235,COPPER,8)
			a.prism(hook-Vector3.UP*.534,hook-Vector3.UP*.418,.361,.365,GOLD,8)
			a.prism(clamp,clamp+Vector3(0,.357,1.681*sign),.159,.24,SHALE,8)
	for z in [17.328,38.236]:
		var p:=Vector3(36.,-1.81,z)
		a.prism(p,p+Vector3.RIGHT*20.,.24,.24,COPPER,9)
		for j in range(10):
			var q:=p+Vector3.RIGHT*2.*j
			a.prism(q,q+Vector3.RIGHT*.157,.291,.291,ROOF,8)

func furnace():
	var a:=batch(Vector3(65,3,32))
	for i in 4:
		var p:=Vector3(62.086+i*2.624,3.113,30.412)
		a.prism(p,p+Vector3.UP*5.831,.134,.131,COPPER,8)
		a.prism(p+Vector3.UP*4.829,p+Vector3.UP*6.642,.12,.913,SHALE,8)
		a.prism(p+Vector3.UP*4.958,p+Vector3.UP*5.297,.219,.231,GOLD,8)
		a.prism(p+Vector3.UP*6.64,p+Vector3.UP*12.1,1.185,1.017,ROOF,8)
		if i%2:beacons.append(p+Vector3.UP*.68)
		brush.light(self,p+Vector3.UP*.542,2.27,Color(1.,.194,.008,.639)).visibility_range_end=43.
	for y in [6.34,6.84]:
		a.prism(Vector3(57.,y,37.812),Vector3(73.,y,37.812),.147,.147,COPPER,7)
	wheel(Vector3(64.742,7.716,37.451),0.,2.172,.43)
	wheel(Vector3(68.37,8.75,37.442),0.,1.366,-.718)
	wheel(Vector3(59.178,8.063,23.181),PI*.5,2.23,.61)
	# Striped shoulders mark safe lanes on the rolling staircase.
	for side in [-1.,1.]:
		var start:=Vector3(65.+side*1.773,3.243,16.)
		var end:=Vector3(65.+side*1.773,10.243,-5.)
		a.prism(start,end,.065,.065,COAL,6)
		for j in 21:
			var at:=start.lerp(end,(j+.5)/21.)
			var rail:Vector3=at+Vector3.RIGHT*side*1.824
			a.block(at,Vector3(.167,.116,.58),SUN,Basis(Vector3.RIGHT,.32175))
			a.block(rail,Vector3(2.141,.046,.15),Color("b1a684"),Basis(Vector3.RIGHT,.32175))
		for z in [12.37,5.34,-1.35]:
			var at:=Vector3(65.+side*3.,3.298+(16.-z)/3.,z)
			for s in [-1.,1.]:
				a.prism(at+Vector3(s*.287,-.079,.249),at+Vector3(0,.098,-.277),.052,.05,TEAL,5)
		a.prism(Vector3(65.+side*1.99,9.977,-5.4),Vector3(65.+side*1.99,14.01,-5.4),.172,.136,COAL,8)
	var release:=Vector3(65.,13.594,-5.4)
	a.block(release,Vector3(4.273,.452,.644),ROOF)
	for j in 9:a.prism(release+Vector3(-1.692+j*.423,-.105,0),release+Vector3(-1.692+j*.423,-.798,0),.142,.0,GOLD,5)
	crest=brush.light(self,release+Vector3.BACK*.536,.853,Color("ff7e39"),1.,0.,true,true)
func parapet():
	# An inlaid procession carpet marks the main chapel axis.
	for room in [[0.,3.1,-38.,9.742,8.218],[0.,5.42,-70.,14.073,11.96],[62.,10.2,-14.,11.34,8.168]]:
		var p:=Vector3(room[0],room[1]+.051,room[2])
		var a:=batch(p)
		for s in [-1.,1.]:
			for j in 2:
				var rail:float=room[3]-.351*j-.828
				a.block(p+Vector3(s*rail,.0,0),Vector3(.102,.028,room[4]*2.-.46),GOLD if j==0 else ROOF)
			var v:=p+Vector3(0,.0,s*(room[4]-1.483))
			if room[0]==0.:
				a.block(v,Vector3(3.238,.032,3.25),WINE)
				a.block(v+Vector3.RIGHT*1.487,Vector3(.119,.051,3.236),GOLD)
				a.block(v-Vector3.RIGHT*1.487,Vector3(.119,.051,3.236),GOLD)
				for x in [-1.,1.]:
					a.prism(v+Vector3(.663*x,.023,.078),v+Vector3(.0,.023,-.477),.058,.114,GOLD,6)
	# Brazier sockets fill the gateway jambs near the hazard.
	for sign in [-1,1]:
		brazier(Vector3(2.45*sign,3.487,-7.19))
		brazier(Vector3(2.53*sign,5.12,-27.31))
func wheel(at:Vector3,angle:float,r:float,rate:float):
	var a:=Art.Batch.new()
	for i in 16:
		var u:=Basis(Vector3.BACK,i*PI/8.)
		var v:=Basis(Vector3.BACK,(i+1)*PI/8.)
		a.prism(u.y*r*.902,v.y*r*.902,r*.119,r*.119,COPPER,7)
		a.prism(u.y*r*.779,v.y*r*.779,r*.063,r*.063,GOLD,6)
		a.block(u.y*r,Vector3(.137,.254,.168)*r,SHALE,u)
		if i%2==0:a.block(u.y*r*.447,Vector3(.114,.81,.104)*r,SHALE,u)
	a.prism(Vector3.BACK*r*.176,Vector3.FORWARD*r*.176,r*.228,r*.228,GOLD,10)
	a.prism(Vector3.BACK*r*.211,Vector3.FORWARD*r*.211,r*.153,r*.153,COAL,8)
	var node:=Art.mesh(self,a.form(),brush.weather.material("mechanism"),at)
	node.visibility_range_end=54.
	wheels.append([node,angle,rate])
func fixture(d:Dictionary):
	var p:Vector3=d.pos
	if d.k=="ride":return
	if fitted:
		works.fixture(self,brush,d,gears)
		return
	var q:=Basis(Vector3.UP,d.angle)
	var a:=batch(p)
	if d.k=="chain":
		var top:float=1.284 if p.x<41. else 3.382
		for s in [-1.,1.]:
			var start:Vector3=p+q.x*.368*s
			a.prism(start,start+Vector3.UP*(top-start.y+1.238),.026,.026,GOLD,6)
		for i in ceili((top-p.y+.48)/.37):
			var v:=p+Vector3.UP*(i+.391)*.37
			a.prism(v-q.x*.39,v+q.x*.39,.044,.044,CREAM,6)
		brush.light(self,p+Vector3.UP*1.344,.564,Art.MINT,1.,0.,true,true).visibility_range_end=24.
		return
	a.prism(p,p+Vector3.UP*.14,.651,.526,SHALE,8)
	a.prism(p+Vector3.UP*.133,p+Vector3.UP*.928,.404,.239,ROOF,8)
	a.prism(p+Vector3.UP*.851,p+Vector3.UP*.949,.313,.35,GOLD,8)
	var pivot:=p+Vector3.UP*1.025
	if d.k=="call":
		a.prism(pivot-Vector3.UP*.11,pivot+Vector3.UP*.067,.237,.201,TEAL,8)
		brush.light(self,pivot+Vector3.UP*.117,.337,Art.MINT).visibility_range_end=24.
		return
	a.prism(pivot-q.x*.338,pivot+q.x*.338,.16,.16,COPPER,9)
	var handle:=Art.Batch.new()
	handle.prism(Vector3.ZERO,Vector3.UP*.764,.071,.05,GOLD)
	handle.prism(Vector3(-.261,.767,0),Vector3(.261,.767,0),.109,.109,WINE,9)
	for s in [-1.,1.]:
		var x:=Vector3(.234*s,.767,0)
		handle.prism(x,x+Vector3.RIGHT*.062*s,.118,.132,GOLD,8)
	var stem:=Art.mesh(self,handle.form(),brush.weather.material("mechanism"),pivot)
	var spark:=brush.light(stem,Vector3.UP*.767,.385,Color("ffae32"),1.,0.,true,true)
	var glow:=brush.light(self,pivot,.333,Art.MINT)
	gears[d.id]=[stem,q,spark,glow]
func plate(d:Dictionary):
	if fitted:
		detectors[d.id]=works.battery(self,brush,d)
		return
	var p:Vector3=d.pos
	var tile:=Art.Batch.new()
	tile.block(Vector3.UP*.023,Vector3(1.985,.071,1.988),SHALE)
	tile.block(Vector3.UP*.047,Vector3(1.831,.072,1.816),COPPER)
	tile.block(Vector3.UP*.077,Vector3(1.277,.031,1.277),ROOF,Basis(Vector3.UP,.785))
	for i in 6:tile.block(Vector3(.0,.087,-.648+.26*i),Vector3(1.231-absf(i-2.5)*.28,.016,.065),GOLD)
	var surface:=Art.mesh(self,tile.form(),brush.weather.material("mechanism"),p)
	var light:=brush.light(self,p+Vector3.UP*.143,1.056,Color(1.,.23,.052,.917),.218,.84,false)
	var u:Vector3=d.dir.cross(Vector3.UP)
	var a:=batch(d.start)
	var mouth:=brush.light(self,d.start+d.dir*.426,.791,Color(1.,.442,.05,.945))
	for j in range(-1,2):
		var v:Vector3=d.start+u*.583*j
		a.prism(v-d.dir*.081,v+d.dir*.11,.31,.29,ROOF,8)
		a.prism(v+d.dir*.119,v+d.dir*.345,.223,.246,COPPER,8)
		a.prism(v+d.dir*.31,v+d.dir*.38,.133,.14,COAL,8)
	detectors[d.id]=[surface,p.y,light,mouth]
func boulder():
	rock=Art.group(self,"Flywheel")
	Art.mesh(rock,preload("res://world/flywheel.gd").shape(),Art.Wares.surface())
	brush.light(rock,Vector3.ZERO,1.694,Color(1.,.341,.087,.19))
func lift():
	var p:Vector3=sim.land.landmarks.cage.pos
	if fitted:
		cage=works.build_lift(self,p)
		brush.light(cage,Vector3.UP*.058,1.033,Art.MINT,.192,.87,false)
		return
	var a:=batch(p)
	var g:=Art.Batch.new()
	g.block(Vector3.DOWN*.217,Vector3(3.05,.414,4.01),ROOF)
	for i in 13:g.block(Vector3(0,.0,(i-6)*.31),Vector3(2.922,.035,.292),Color("b87c46"))
	for s in [-1.,1.]:
		for t in [-1.,1.]:
			var at:=Vector3(1.329*s,0,1.821*t)
			g.prism(at,at+Vector3.UP*3.82,.094,.094,COPPER)
			g.prism(at+Vector3.UP*.813,at+Vector3.UP*1.134,.122,.122,GOLD)
			var pillar:=p+Vector3(1.515*s,0,2.095*t)
			a.prism(Vector3(pillar.x,-.48,pillar.z),Vector3(pillar.x,16.218,pillar.z),.124,.11,SHALE,7)
		for i in 8:
			var rim:=Vector3(1.334*(i/3.5-1.),0,1.84*s)
			g.prism(rim,rim+Vector3.UP*3.71,.031,.034,COAL,6)
		g.block(Vector3(0,1.061,1.84*s),Vector3(2.942,.137,.142),GOLD)
		g.block(Vector3(s*1.264,.017,0),Vector3(.152,.041,3.993),GOLD)
		g.prism(Vector3(s*1.23,3.647,0),Vector3(s*1.23,14.167,0),.059,.059,COAL,6)
	a.block(Vector3(p.x,16.23,p.z),Vector3(3.791,.433,4.872),ROOF)
	g.block(Vector3(0,3.735,0),Vector3(3.073,.181,4.17),SHALE)
	cage=Art.mesh(self,g.form(),brush.weather.material("mechanism"),p)
	brush.light(cage,Vector3.UP*.058,1.033,Art.MINT,.192,.87,false)
	for i in [-1,1]:wheel(Vector3(p.x,15.842,p.z+i*2.022),0.,1.149,i*.673)
func tick(t:float):
	var g:=sim.gears
	for b in bells:b.rotation.z=sin(t*2.42+b.position.x)*.174
	for pair in wheels:
		pair[0].basis=Basis(Vector3.UP,pair[1])*Basis(Vector3.BACK,pair[2]*g.time)
	for key in gears:
		var x:Array=gears[key]
		var set_gear:=g.solved.has(key)
		x[0].basis=x[1]*Basis(Vector3.RIGHT,.646 if set_gear else -.627)
		x[2].visible=not set_gear
		x[3].visible=set_gear
	for k in detectors:
		var r:Array=detectors[k]
		var delay:float=g.delay.get(k,.0)
		r[0].position.y=r[1]-.057 if delay>1.72 else r[1]
		r[2].visible=delay>1.983
		r[3].visible=delay>1.773
		if fitted:r[4].position.y=Bellworks.tension(delay)
	rock.visible=not g.solved.has("diverter")
	rock.position=g.boulder()
	rock.basis=Basis(Vector3.RIGHT,(rock.position.z+5.)/1.307)*Basis(Vector3.BACK,PI*.5)
	crest.visible=rock.visible and (g.rolling>G.STROKE-.144 or g.rolling<.26)
	cage.position.y=sim.land.lift.h
	if fitted:
		works.follow(sim.land.lift.h)
		works.aperture.watch(sim.players)
	var active:={}
	for dart in g.darts:
		active[dart.id]=true
		if not dart_nodes.has(dart.id):
			var obj:=brush.model(self,"arrow",dart.p,1.17,0.,brush.paint,false)
			obj.basis=Basis.looking_at(dart.v).scaled(Vector3.ONE*1.17)
			brush.light(obj,Vector3.FORWARD*.774,.197,Color("ff6443"))
			dart_nodes[dart.id]=obj
		dart_nodes[dart.id].position=dart.p
	for id in dart_nodes.keys():
		if not active.has(id):
			dart_nodes[id].queue_free()
			dart_nodes.erase(id)
	for r in flames:
		var fire:float=sin(t*7.+r[4]+cos(t*13.6+r[4])*.84)
		r[0].scale.y=1.+.156*fire
		r[1].scale=Vector3.ONE*(1.414+.106*fire)
		r[2].scale=Vector3.ONE*(.704+.107*fire)
	_illuminate(t)
func _illuminate(t:float):
	if points.is_empty():return
	var nearest:=[]
	var taken:={}
	var per_player:=maxi(1,floori(4./sim.limit))
	for player in sim.players:
		var candidates:=[]
		for p in beacons:
			var len2:float=p.distance_squared_to(player.pos)
			if len2>117. or taken.has(p):continue
			var cost:float=len2+maxf(.0,B.flat(player.pos-p).dot(player.front()))*4.5
			candidates.append([cost,p])
		candidates.sort_custom(func(a,b):return a[0]<b[0])
		for i in mini(candidates.size(),per_player):
			nearest.append(candidates[i][1])
			taken[candidates[i][1]]=true
	for j in points.size():
		var p:OmniLight3D=points[j]
		p.visible=j<nearest.size()
		if p.visible:
			p.position=nearest[j]+Vector3.UP*.371
			p.light_energy=2.21+.197*sin(7.373*t+p.position.x)
