## Sky, wind wheel, floating landscape and distant streams.
extends Node3D
const B=preload("res://core/book.gd")
const Art=preload("res://world/brush.gd")
const SkyPaint=preload("res://shaders/summit.gdshader")
const Highlands=preload("res://nature/highlands.gd")
const Temple=preload("res://nature/architecture.gd")
const Ridge=preload("res://shaders/distant_peak.gdshader")
const Water=preload("res://shaders/cascade.gdshader")
const Strata=preload("res://world/strata.gd")
var brush:Art
var rng:=RandomNumberGenerator.new()
var sky:=ShaderMaterial.new()
var falls:=ShaderMaterial.new()
var wheel:Node3D
var halo:Node3D
var jewel:Node3D
var sun:DirectionalLight3D
var bounce:=DirectionalLight3D.new()
var rim:=DirectionalLight3D.new()
var environment:WorldEnvironment
var drifts:Array=[]
var flock:=preload("res://raptor/flock.gd").new()
var terrain:Strata
var snippets:={}
var clock:=0.
var stands={}
var ridgewood:=Highlands.new()
var outposts:=0
var time_scale:=1.

func build(art:Art,quality:int=2):
	brush=art
	rng.seed=132409
	environment=WorldEnvironment.new()
	var env:=Environment.new()
	env.background_mode=Environment.BG_SKY
	env.sky=Sky.new()
	sky.shader=SkyPaint
	env.sky.sky_material=sky
	env.sky.process_mode=Sky.PROCESS_MODE_REALTIME
	env.sky.radiance_size=Sky.RADIANCE_SIZE_32 if RenderingServer.get_current_rendering_method()=="gl_compatibility" else Sky.RADIANCE_SIZE_256
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("d5e0eb")
	env.ambient_light_energy=.506
	env.fog_enabled=true
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=6.118
	env.fog_depth_end=116.7
	env.fog_depth_curve=.886
	env.fog_density=.928
	env.fog_light_color=Color("b5c4c8")
	env.fog_light_energy=.938
	env.fog_sky_affect=.092
	env.fog_sun_scatter=.157
	env.fog_height=-3.7
	env.fog_height_density=.096
	environment.environment=env
	add_child(environment)
	sun=DirectionalLight3D.new()
	add_child(sun)
	sun.name="Morning"
	sun.light_color=Color("ffdfb7")
	sun.light_energy=1.014
	sun.rotation_degrees=Vector3(-38.4,57.7,-1.)
	add_child(bounce)
	bounce.name="Overcast"
	bounce.light_color=Color("c2d9f3")
	bounce.light_energy=.216
	bounce.rotation_degrees=Vector3(-42.,-63.,.0)
	add_child(rim)
	rim.name="Separation"
	rim.light_color=Color("ffdebc")
	rim.light_energy=.527
	rim.light_cull_mask=32+64+128+256
	rim.rotation_degrees=Vector3(-29.,-141.,.0)
	sun.shadow_normal_bias=1.52
	sun.shadow_bias=.069
	sun.directional_shadow_blend_splits=true
	quality_level(quality)
	terrain=Strata.new()
	falls.shader=Water
	add_child(ridgewood)
	ridgewood.initialize(663159)
	_skyline()
	for cell in stands:ridgewood.treeline(stands[cell])
	stands.clear()
	var ridge:=ShaderMaterial.new()
	ridge.shader=Ridge
	ridge.set_shader_parameter("stone_diff",load("res://nature/lichen_rock/lichen_rock_diff_1k.jpg"))
	ridge.set_shader_parameter("stone_nor",load("res://nature/lichen_rock/lichen_rock_nor_gl_1k.jpg"))
	Art.mesh(self,terrain.cliff.form(),terrain.shale(),Vector3.ZERO,false).name="Hanging gardens"
	Art.mesh(self,terrain.peaks.form(),ridge,Vector3.ZERO,false).extra_cull_margin=3.41
	var spray:=Art.mesh(self,terrain.river.form(),falls,Vector3.ZERO,false)
	spray.name="Headwaters"
	spray.extra_cull_margin=3.17
	# These pillars only stand on inaccessible sky islands. Preserve their
	# capital and plinth as silhouettes, with one light mesh shared by all.
	for k in snippets:
		if k!="pillar":
			brush.repeat(self,k,snippets[k],brush.weather.material("castle"),false,99.)
			continue
		var column:=Art.Batch.new()
		for layer in [[-.06,.47,.974,.881,Art.STONE],[.47,.716,.745,.571,Art.CREAM],[.716,4.611,.573,.497,Art.STONE],[4.61,4.86,.632,.69,Art.GOLD],[4.86,5.157,.887,.919,Art.CREAM],[5.156,5.438,.946,.72,Art.TEAL]]:
			column.prism(Vector3.UP*layer[0],Vector3.UP*layer[1],layer[2],layer[3],layer[4],8)
		var row:=brush.multimesh(self,column.form(),brush.weather.material("castle"),snippets[k],false)
		row.visibility_range_end=115.
	terrain=null
	_wheel()
	_birds()

func quality_level(q:int,views:=1):
	flock.quality(q,views)
	sun.shadow_enabled=q>0
	bounce.visible=q>0
	rim.visible=views<=2
	if views>=3:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance=19.
	elif views==2 or q==1:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
		sun.directional_shadow_max_distance=20.
	else:
		sun.directional_shadow_mode=DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance=36.
	sun.directional_shadow_split_1=.246
	sun.directional_shadow_split_2=.283
	sun.directional_shadow_split_3=.564
func r(a:float,b:float)->float:return rng.randf_range(a,b)
func obj(key:String,p:Vector3,s:float):
	if not snippets.has(key):snippets[key]=[]
	snippets[key].append(Art.transform(p,r(-PI,PI),s))
func fir(p:Vector3,h:float):
	terrain.pines.append(p)
	var cell:=Vector2i(floori(p.x/48.),floori(p.z/48.))
	if not stands.has(cell):stands[cell]=[]
	stands[cell].append(Art.transform(p,r(-PI,PI),h))
func _outpost(at:Vector3,scale0:float):
	var k:=Temple.new()
	add_child(k)
	outposts+=1
	var y:=atan2(at.x,at.z+21.)
	if outposts%3==1:k.gate(at,y,scale0*.841)
	else:k.tower(at,y,scale0*.861,false,true)
	k.build()
	for member in k.get_children():
		member.lod_bias=.446
		member.visibility_range_end=105.
		member.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
func _skyline():
	# Directional silhouette bands. Vertical fluting keeps the islands legible through mist.
	for band in 2:
		var n:=45 if band==0 else 29
		for i in n:
			var a:=TAU*(i+r(-.47,.47))/n
			var pos:=Vector2(cos(a),sin(a))*r(87.,142.)*(1. if band==0 else 1.51)
			pos.y=pos.y*1.17-25.
			var peak:=r(11.,39.) if band==0 else r(28.,64.)
			if absf(pos.x)<37. and pos.y< -48.:peak*=.4
			if pos.x>37. and pos.y> -61. and pos.y<86.:pos.x+=36.
			_mountain(pos,peak,r(14.,34.)*(1. if band==0 else 1.61))
	for a in [[-29.511,1.776,-23.674,9.4],[-33.014,6.117,25.788,8.9],[89.,8.,44.,6.46],[43.,16.,-39.,10.62],
		[24.,12.,-62.,5.8],[-36.,6.,-67.,12.],[-20.,12.,-88.,5.1],[21.,16.,-86.,5.84],
		[-57.,8.,-15.72,7.],[97.,6.,6.,9.],[6.,8.,57.,6.2],[46.,15.,48.,8.12],
		[-40.,17.,-98.,10.63],[61.,11.,-84.,13.34],[-19.,-5.,17.,3.7],[21.,-2.891,-32.868,3.4]]:
		_float(Vector3(a[0],a[1],a[2]),a[3])
	for i in 39:
		var v:=Vector2.from_angle(i*TAU/39.)
		var mid:=v*r(45.,78.)*Vector2(1.15,1.71)+Vector2(0,-26)
		if mid.length()<33.:continue
		if mid.x>17. and mid.x<84. and mid.y> -31. and mid.y<48.:mid.x+=47.
		var s:=r(1.19,5.35)
		var h:=r(-8.,28.)
		for pair in preload("res://world/boroughs.gd").HILLS:
			if mid.distance_to(B.flat(pair[1]))<s+pair[3]*pair[2]+1.:
				mid=mid.normalized()*(mid.length()+27.)
				break
		_float(B.v3(mid,h),s)
func _mountain(p:Vector2,h:float,s:float):
	var loft:=[]
	var n:=rng.randi_range(17,26)
	var shift:=Vector2(r(-.45,.37),r(-.38,.37))*s
	var off:=r(-PI,PI)
	var ridges:=[]
	for i in n:ridges.append(r(.756,1.26))
	for j in 11:
		var f:=j*.1
		var pts:=PackedVector3Array()
		var shift0:=shift*f
		for k in n:
			var theta:=TAU*k/n+off+.124*f
			var basis:float=ridges[k]*(1.187+.127*sin(2.746*theta))
			var cut:=1.+.051*sin(f*25.17+theta)+r(-.067,.059)
			var width:=s*pow(maxf(.0,1.-f),.627)*basis*cut
			var ridge:=Vector2.from_angle(theta)*width
			var altitude:=lerpf(-34.,h,f)
			if j not in [0,10]:
				var cut_height:=s*(.164*sin(theta*2.91)+r(-.116,.128))
				altitude+=cut_height*.549+(h+34.)*.019*sin(theta*5.+f*6.31)
				altitude=minf(altitude,h-.814)
			pts.append(B.v3(p+ridge+shift0,altitude))
		loft.append(pts)
	terrain.summit(loft,off)
func _float(p:Vector3,s:float):
	var pts:=PackedVector2Array()
	var n:=rng.randi_range(8,11)
	for k in n:pts.append(Vector2.from_angle(k*TAU/n)*s*r(.85,1.19))
	# Keep the exact outline and consume each weathering sample in the
	# original order. The cliff workshop has a private seed per island.
	var drift:=Vector2.from_angle(r(0.,TAU))*s*.376
	var age:=PackedFloat32Array()
	for i in n:age.append(r(.872,1.086))
	terrain.island(p,s,pts,drift,age)
	for j in maxi(1,int(s*1.42)):
		var off:=Vector2.from_angle(r(0,TAU))*r(.32,.873)*s
		fir(p+B.v3(off),r(3.642,9.731)*minf(1.,s*.341))
	if s>4.1:
		if s>8. or (p.z>48. and p.z<66. and absf(p.x)<9.):_outpost(p,s*.117)
		else:obj("obelisk",p,s*.125)
		for j in 2:obj("pillar",p+B.v3(Vector2.from_angle((j+1)*2.09)*s*.653),r(.74,1.47))
		var v:=Vector2(0.,-22.)-B.flat(p)
		_river(p+B.v3(v.normalized()*s*.87,.098),v.normalized(),s*.31)
	elif rng.randf()<.4:obj("broken",p,s*.47)
func _river(start:Vector3,dir:Vector2,width:float):
	var flow:=PackedFloat32Array()
	for j in 8:flow.append(r(.77,1.17))
	terrain.cascade(start,dir,width,flow)

func _wheel():
	var shrine:=Art.group(self,"Skywell",Vector3(1.9,23.7,-101.5))
	# Fixed outer stones and a slowly turning bronze mechanism.
	shrine.scale=Vector3.ONE*.924
	var anchor:=Art.Batch.new()
	for t in [-1.,1.]:
		var p:=Vector3(13.7*t,-18.46,1.3)
		anchor.prism(p+Vector3.DOWN*10.,p+Vector3.UP*22.7,2.67,1.35,Art.STONE,6)
		for y in [2.,12.,17.,21.4]:
			var z:Vector3=p+Vector3.UP*y
			var r:float=2.4-y*.044
			anchor.prism(z,z+Vector3.UP*.84,r+.33,r+.45,Art.TEAL,6)
			anchor.prism(z+Vector3.UP*.83,z+Vector3.UP*1.12,r+.47,r+.41,Art.GOLD,6)
		anchor.prism(p+Vector3.UP*22.,p+Vector3.UP*28.,1.83,.02,Art.GOLD,6)
	Art.mesh(shrine,anchor.form(),brush.weather.material("castle"),Vector3.ZERO,false)
	wheel=Art.group(shrine,"Ring")
	halo=Art.group(shrine,"Cloud compass")
	for j in 2:
		var segs:=24 if j==0 else 36
		var scale_r:=10.62 if j==0 else 8.67
		var hoop:=Art.Batch.new()
		for i in segs:
			var a:=i*TAU/segs
			var p:=Vector3(cos(a),sin(a),0.)*scale_r
			var mat:=Basis(Vector3.BACK,a)
			var dir:=p.normalized()
			var length:=scale_r*TAU/segs
			if j==0:
				hoop.block(p,Vector3(1.89,length*.977,1.78),Art.CREAM,mat)
				hoop.block(p+Vector3.BACK*.9,Vector3(1.12,length*.91,.14),Art.TEAL,mat)
				hoop.block(p+Vector3.BACK*1.01,Vector3(.79,.79,.22),Art.GOLD,mat*Basis(Vector3.BACK,.785))
				hoop.block(p+dir*1.034,Vector3(.169,length*1.14,1.626),Art.GOLD,mat)
				if i%3==0:
					hoop.prism(p,p+dir*(4.17 if i%6==0 else 2.78),1.36,.019,Art.GOLD,5)
					hoop.prism(p-dir*.32,p-dir*3.1,.82,.049,Art.MINT,5)
			else:
				hoop.block(p,Vector3(.35,length*1.01,.67),Art.GOLD,mat)
				if i%3==0:hoop.block(p,Vector3(1.58,.32,.79),Art.CREAM,mat)
		Art.mesh(wheel if j==0 else halo,hoop.form(),brush.weather.material("mechanism"),Vector3.ZERO,false)
	jewel=Art.group(shrine,"Dawn shard")
	var gem:=Art.Batch.new()
	for t in [-1.,1.]:
		gem.prism(Vector3.ZERO,Vector3.UP*t*6.6,2.42,.01,Art.MINT if t>0 else Color("2ac1bd"),5)
	Art.mesh(jewel,gem.form(),brush.pigment({"mist":.48,"lightness":1.12,"emission":.48}),Vector3.ZERO,false)
	brush.light(shrine,Vector3(0,0,1.5),10.43,Color(.45,1.,.9,.369))
	brush.light(shrine,Vector3(0,0,2.5),4.21,Color(1.,1.,.82,.83),.98,0.,true,true)
func _birds():
	for i in 13:
		flock.add(self,r(0.,TAU),r(12.,28.),r(9.,16.),r(-34.,9.))

func tick(t:float):
	clock=t
	sky.set_shader_parameter("clock",t)
	falls.set_shader_parameter("clock",t)
	wheel.rotation.z=t*.038
	halo.rotation.z=-t*.097
	jewel.rotation.y=t*.761
	jewel.position.y=sin(t*1.13)*.41
	for c in drifts:c[0].position.x=c[1]+17.*sin(t*c[2]*.098+c[3])
	flock.tick(t,get_parent())

func concord(key:String):
	var sunset:=key=="moor"
	var dusk:=key=="voices"
	var prologue:=key=="title"
	flock.display(not prologue)
	var env=environment.environment
	sky.set_shader_parameter("starlight",1. if dusk else 0.)
	sky.set_shader_parameter("zenith",Color("404875") if sunset else (Color("172440") if dusk else Color("215070")))
	sky.set_shader_parameter("air",Color("c57767") if sunset else (Color("34537b") if dusk else Color("779db8")))
	sky.set_shader_parameter("mist",Color("ffd48d") if sunset else (Color("819fbe") if dusk else Color("f6e3c2")))
	sun.light_color=Color("ffb179") if sunset else (Color("afc7f2") if dusk else Color("ffdfb7"))
	sun.light_energy=.906 if sunset else (.57 if dusk else (1.097 if prologue else 1.032))
	sun.rotation_degrees=Vector3(-23.,-137.,.0) if prologue else Vector3(-39.,57.5,.0)
	bounce.rotation_degrees=Vector3(-28.,-38.,.0) if prologue else Vector3(-42.,-63.,.0)
	bounce.light_energy=.486 if prologue else .204
	sky.set_shader_parameter("sun_dir",sun.transform.basis.z)
	env.fog_light_color=Color("edaa81") if sunset else (Color("7191ae") if dusk else (Color("ccb99b") if prologue else Color("aebfc4")))
	env.fog_depth_begin=4.7 if prologue else 5.97
	env.fog_depth_end=82. if prologue else 114.1
	env.ambient_light_color=Color("d5d3d8") if sunset else (Color("96add5") if dusk else Color("d1dfef"))
	env.ambient_light_energy=.504
