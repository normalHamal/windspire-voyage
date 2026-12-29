## Short-lived arcs, flying sparks and expanding shock fronts in shared world space.
extends Node3D
const B=preload("res://core/book.gd")
const Art=preload("res://world/brush.gd")
const J=preload("res://core/journey.gd")
const Kit=preload("res://Kit/kit.gd")
const Shaft=preload("res://Kit/Arrow.glb")
var brush:Art
var sim:J
var low:=false
var bits:Array=[]
var waves:Array=[]
var slashes:Array=[]
var bolts:Dictionary={}
var seedling:=RandomNumberGenerator.new()
var shard:Mesh
var burst:MultiMesh
const SPARK_LIMIT=320
const FIRE=Color("ff9337")
const PALE=Color("fff7be")
const COLD=Color("6cfbff")
const ROSE=Color("ff6342")
func build(art:Art,game:J,quality:int):
	brush=art
	sim=game
	low=quality==0
	seedling.seed=99235
	var form:=Art.Batch.new()
	form.prism(Vector3.DOWN*.42,Vector3.UP*.41,.103,0.,PALE,4)
	shard=form.form()
	burst=MultiMesh.new()
	burst.transform_format=MultiMesh.TRANSFORM_3D
	burst.use_colors=true
	burst.mesh=shard
	burst.instance_count=SPARK_LIMIT
	burst.visible_instance_count=0
	var stream:=MultiMeshInstance3D.new()
	stream.multimesh=burst
	var flash:=StandardMaterial3D.new()
	flash.vertex_color_use_as_albedo=true
	flash.cull_mode=BaseMaterial3D.CULL_DISABLED
	flash.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	stream.material_override=flash
	stream.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(stream)
func r(lo:float,hi:float)->float:return seedling.randf_range(lo,hi)
func scatter(pos:Vector3,c:Color,count:int,speed:float,s:float,gravity:=10.,drift:=Vector3.ZERO):
	var n:=ceili(count*.52) if low else count
	for i in n:
		if bits.size()>=SPARK_LIMIT:break
		var v:=Vector3(r(-1.,1.),r(-.65,1.15),r(-1.,1.)).normalized()*r(.29,1.)*speed+drift
		var size:=r(.53,1.39)*s
		var tint:=c if i%3>0 else PALE
		var idx:=bits.size()
		burst.set_instance_transform(idx,Transform3D(Basis(Quaternion(Vector3.UP,v.normalized())).scaled_local(Vector3.ONE*size),pos))
		burst.set_instance_color(idx,tint)
		var life:=r(.19,.52)
		bits.append({"p":pos,"c":tint,"v":v,"s":size,"t":life,"end":life,"g":gravity})
	burst.visible_instance_count=bits.size()
func ripple(pos:Vector3,c:Color,to:float,life:float,flat:=false,ring:=true,star:=false):
	var n:=brush.light(self,pos,.036,c,.113 if ring else .956,.924 if ring else 0.,not flat,star)
	n.material_override=n.material_override.duplicate()
	waves.append({"n":n,"color":c,"end":life,"t":life,"rad":to,"ring":ring})
func arc(pos:Vector3,yaw:float,c:Color,rad:float,up:=.25,half:=1.07):
	var batch:=Art.Batch.new()
	for i in 18:
		var t:=i/18.
		var p:=Vector2.from_angle(lerpf(-PI*.5-half,-PI*.5+half,t))
		var q:=Vector2.from_angle(lerpf(-PI*.5-half,-PI*.5+half,(i+1.)/18.))
		var w:=.014+.066*sin(t*PI)
		batch.quad(B.v3(p),B.v3(q),B.v3(q*(1.-w),w*.42),B.v3(p*(1.-w),w*.52),c)
	var n:=Art.mesh(self,batch.form(),brush.solid(c),pos,false)
	n.rotation=Vector3(.11,-yaw,up)
	n.scale=Vector3.ONE*rad*.54
	slashes.append({"n":n,"rad":rad,"t":0.,"base":pos,"a":yaw,"c":c})
func handle(e:Dictionary):
	var p:Vector3=e.p
	var f=sim.all.get(e.id)
	var strength:int=int(e.data.get("force",0))
	match e.k:
		"hit","block","break","parry":
			var perfect:bool=e.k=="parry"
			var yellow:bool=e.k in ["block","break"]
			var c:=COLD if perfect else (PALE if yellow else FIRE)
			var mag:float=1.+strength*.27
			if perfect:mag=1.78
			var close:bool=f.hero
			if f.hero:
				# A parry flashes at the boss of the guard's shield. Hits land on the body.
				if yellow or perfect:p=f.pos+Vector3.UP*1.269+B.v3(f.front()*.765-f.right()*.102)
				else:p=f.center()+Vector3.UP*.162+B.v3(e.data.dir*.318)
			var spark:=.171 if close else .226
			var drift:Vector3=B.v3(f.front())*1.676 if close else Vector3.ZERO
			scatter(p,c,35 if perfect else 14+strength*4,(3.61 if close else 5.19)*mag,spark*mag,12.3,drift)
			if close:mag*=.938
			ripple(p,Color(c,.74),.79*mag,.227,false,false)
			ripple(p,Color(PALE,.93),1.13*mag,.174,false,false,true)
			if perfect or yellow:
				ripple(p,Color(c,.96),.828*mag,.331)
				if perfect:
					ripple(p,Color(COLD,.86),1.75,.46)
					ripple(f.pos+Vector3.UP*.083,Color(COLD,.892),3.16,.488,true)
					arc(p,f.yaw,Color(.55,1.,1.,.78),1.147,-.56)
			if e.k=="break":scatter(p,ROSE,22,6.,.46,15.)
		"swish":
			var user:bool=f.hero
			if user and f.move in J.A.edges:
				# The skinned weapon has its own sub-frame edge ribbon.
				return
			elif user and f.move in ["jab","riposte","thrust","lance"]:
				var dir:Vector3=f.facing()
				var at:Vector3=f.eye()+dir*2.27-Vector3.UP*.122
				scatter(at,PALE,5+strength,1.344,.173,0.,dir*4.8)
			else:
				var col:=Color(.958,.988,.767,.58) if user else Color(1.,.46,.193,.62)
				arc(p,f.yaw,col,B.MOVES[e.data.move][5]*.804,-.473 if e.data.move in ["return","cut"] else .395,1.383 if strength>0 else .962)
		"wind":
			for i in 3:
				arc(p,f.yaw,Color(.351,1.,.881,.741),3.55+i*2.2,.24-i*.19,1.199)
			ripple(f.pos+Vector3.UP*.116,Color(.253,1.,.839,.797),7.66,.494,true)
			scatter(p+f.facing()*1.61,COLD,33,6.45,.51,3.,f.facing()*8.81)
		"quake":
			for i in 3:
				ripple(p+Vector3.UP*(.116+i*.076),Color(1.,.519,.16,.823),e.data.radius*(1.-i*.136),.413+i*.151,true)
			scatter(p+Vector3.UP*.179,ROSE,39,13.6,.723,17.,Vector3.UP*5.3)
		"chest","revive","lamp","heal","bless":
			var c:=PALE if e.k=="chest" else Art.MINT
			ripple(p+Vector3.UP*.919,Color(c,.731),1.217,.59,false,false,true)
			ripple(p+Vector3.UP*.081,Color(c,.936),2.9 if e.k!="bless" else 7.,.572,true)
			scatter(p+Vector3.UP*.901,c,22,2.39,.293,-.957,Vector3.UP*1.87)
		"fallen":
			scatter(p,PALE,28 if e.data.large else 14,4.6,.451,6.,Vector3.UP*1.3)
			ripple(p,Color(FIRE,.453),.86,.38,false,false)
		"gate":
			scatter(p+Vector3.UP*2.,Art.MINT,36,5.34,.426,-1.,Vector3.UP*3.)
		"arrow_hit":
			scatter(p,PALE,6,3.17,.22)
		"toxic","poison":
			scatter(p+Vector3.UP*.459,Color("e499ff"),7,1.58,.197,-1.)
		"burn":
			scatter(p+Vector3.UP*.14,FIRE,8,1.29,.179,-.34,Vector3.UP*2.11)
		"step":
			if e.data.mat in ["mud","poison","ice","lava"]:
				var tone:=Color(B.FLOORS[e.data.mat][1])
				scatter(p+Vector3.UP*.111,tone,4,2.36,.174,15.,Vector3.UP*.74)
			elif e.data.land and not low:scatter(p,Color("c9b98f"),6,1.91,.184,14.)
func tick(dt:float):
	for i in range(bits.size()-1,-1,-1):
		var d:Dictionary=bits[i]
		d.t-=dt
		if d.t<=0.:
			bits.remove_at(i)
			continue
		d.v.y-=dt*d.g
		d.p+=d.v*dt
	burst.visible_instance_count=bits.size()
	for j in bits.size():
		var d:Dictionary=bits[j]
		var s:float=d.s*(d.t/d.end)
		for p in sim.players:
			var d2:float=p.eye().distance_squared_to(d.p)
			if d2<.83:s*=maxf(.001,smoothstep(.087,.83,d2))
		burst.set_instance_transform(j,Transform3D(Basis(Quaternion(Vector3.UP,d.v.normalized())).scaled_local(Vector3.ONE*s),d.p))
		burst.set_instance_color(j,d.c)
	for i in range(waves.size()-1,-1,-1):
		var d:Dictionary=waves[i]
		d.t-=dt
		if d.t<=0.:
			d.n.queue_free()
			waves.remove_at(i)
			continue
		var f:float=d.t/d.end
		d.n.scale=Vector3.ONE*maxf(.008,d.rad*(1.-f*f))
		d.n.material_override.set_shader_parameter("color",Color(d.color,d.color.a*minf(1.,f*1.81)))
	for i in range(slashes.size()-1,-1,-1):
		var d:Dictionary=slashes[i]
		d.t+=dt
		var f:float=d.t/.219
		if f>=1.:
			d.n.queue_free()
			slashes.remove_at(i)
			continue
		d.n.scale=Vector3.ONE*(d.rad*(.56+.44*sqrt(f)))
		d.n.rotation.y=-d.a+.64*(f-.47)
	var active:={}
	for arrow in sim.arrows:
		var k:String=arrow.id
		active[k]=true
		if not bolts.has(k):
			var m:=Node3D.new()
			add_child(m)
			var shaft:Node3D=Shaft.instantiate()
			m.add_child(shaft)
			shaft.rotation.x=-PI*.5
			for shape in shaft.find_children("*","MeshInstance3D",true,false):
				if shape.mesh is ArrayMesh:shape.mesh=Kit._for_renderer(shape.mesh)
				shape.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var c:=Color("ffb343") if not sim.all[arrow.from].hero else PALE
			brush.light(m,Vector3(0,0,-.767),.113,c)
			brush.bar(m,Vector3(0,0,.9),Vector3(0,0,.075),.013,Color(c,.61),false,4)
			bolts[k]=m
		var n:Node3D=bolts[k]
		n.position=arrow.pos-arrow.v.normalized()*.784
		n.basis=Basis.looking_at(arrow.v.normalized(),Vector3.UP)
	for k in bolts.keys():
		if not active.has(k):
			bolts[k].queue_free()
			bolts.erase(k)

