## One visual description for adventure and player-authored scenery.
extends Node3D
const B=preload("res://core/book.gd")
const Atlas=preload("res://core/atlas.gd")
const J=preload("res://core/journey.gd")
const Art=preload("res://world/brush.gd")
const Wild=preload("res://herbal/border.gd")
var wild:Wild
const Verge=preload("res://fair/verge.gd")
const Pavilion=preload("res://invest_hall/atrium.gd")
var galleries:Dictionary={}
var cuttings:Verge
const Street=preload("res://fair/pieces.gd")
var market:Street
const Arcade=preload("res://arcade/joinery.gd")
const Carving=preload("res://carvings/blocks.gd")
const Escarpment=preload("res://world/escarpment.gd")
const Undercroft=preload("res://world/undercroft.gd")
const Shore=preload("res://world/shore.gd")
var shore:=Shore.new()
const Bloom=preload("res://shaders/lumen.gdshader")
const Canticle=preload("res://canticle/canticle.gd")
var canticle:Canticle
const Citadel=preload("res://world/citadel.gd")
const Packet=preload("res://world/packet.gd")
const Woods=preload("res://world/woodlands.gd")
const Boroughs=preload("res://world/boroughs.gd")
const Alcoves=preload("res://world/alcoves.gd")
var woods:=Woods.new()
var boroughs:Boroughs
var fortress:Citadel
var vessels:Array=[]
const Vapour=preload("res://world/vapour.gd")
var smoke:ShaderMaterial
var brush:Art
var land:Atlas
var sim:J
var rng:=RandomNumberGenerator.new()
var chests:Dictionary={}
var lamps:Dictionary={}
var traps:Dictionary={}
var gates:Dictionary={}
var openings:Dictionary={}
var slabs:Art.Batch
var planks:Art.Batch
var shapes:Art.Batch
var spike_cells:Dictionary={}
var spike_cover:Array=[]
var fixed_spikes:MultiMeshInstance3D
var sharp:=ShaderMaterial.new()
var lawn:Art.Batch
var plants:Dictionary={}
var stones:Dictionary={}
var architecture:Dictionary={}
var shade_tiles:Dictionary={}
var rough:Dictionary={}
var idle:Array=[]
var sunspots:Array=[]
var doors:Array=[]
var playing:=true
var group:Node3D
var mods:Node3D
var current:Dictionary={}
var plans:Dictionary={}
var starts:Array=[]
var quick:Dictionary={}
var low:=false
var built_overlay:Dictionary={}

func r(a:float,b:float)->float:return rng.randf_range(a,b)
func build(a:Art,session:J,quality:int=2):
	brush=a
	sharp.shader=preload("res://shaders/teeth.gdshader")
	sim=session
	land=sim.land
	low=quality<=0
	for finish in brush.grounds.values():finish.set_shader_parameter("regions",not land.custom)
	rng.seed=2347169
	add_child(woods)
	woods.setup(land,quality,sim.limit)
	group=Art.group(self,"Sanctuary")
	mods=Art.group(self,"Craft")
	planks=Art.Batch.new()
	slabs=Art.Batch.new()
	shapes=Art.Batch.new()
	lawn=Art.Batch.new()
	for s in land.islands:
		if s.id!="lift":_island(s,Undercroft.use(s,land))
	for span in land.spans:_crossing(span)
	for i in land.zones.size():_zone(land.zones[i],i)
	if not land.custom:
		# The bevel beneath the edge of the boardwalk meets the stone quay.
		slabs.block(Vector3(42.684,1.31,-9.07),Vector3(.648,.197,1.866),Art.CREAM.lerp(Art.STONE,.3))
		_moorings()
		boroughs=Boroughs.new()
		group.add_child(boroughs)
		boroughs.build(brush,low)
		fortress=Citadel.new()
		group.add_child(fortress)
		fortress.build(brush,sim,quality)
		canticle=Canticle.new()
		group.add_child(canticle)
		canticle.build(fortress,sim,quality)
		var alcoves:=Alcoves.new()
		group.add_child(alcoves)
		alcoves.fill(land,brush,woods,quality)
		_gate("seal",-10.1,1.4,2.95)
		_gate("knight",-48.,3.1,3.46)
		_mosaic(Vector3(0,5.475,-70.),8.86)
		_mosaic(Vector3(0,1.459,0),4.73)
	for q in land.props:
		if not _authored(B.flat(q.pos),q.k):_prop(group,q.k,q.pos,q.angle,q.size,true)
	for c in land.boxes:
		if not c.id.begins_with("b:"):_chest(group,c)
	for l in land.markers:
		if not l.id.begins_with("b:"):_camp(group,l)
	for t in land.hazards:
		if not _authored(B.flat(t.pos),t.k):_trap(group,t)
	for s in land.islands:
		if s.id not in ["lift","drain","bell","choir","forge"]:woods.populate(s)
	Escarpment.new().build(group,land,mini(quality,1 if sim.limit>2 else 2),woods.grove)
	Undercroft.new().build(group,land,mini(quality,1 if sim.limit>2 else 2),brush)
	woods.build()
	if not land.custom:
		wild=Wild.new()
		group.add_child(wild)
		wild.setup(land,quality,sim.limit)
	for k in rough:
		if not rough[k].indices.is_empty():Art.mesh(group,rough[k].form(),brush.grounds[k],Vector3.ZERO,k=="wood")
	for pair in [[shapes,brush.weather.material("cliff"),true],[slabs,brush.weather.material("ashlar"),true],[planks,brush.weather.material("timber"),true],[lawn,brush.breeze,false]]:
		if not pair[0].indices.is_empty():Art.mesh(group,pair[0].form(),pair[1],Vector3.ZERO,pair[2])
	shore.run(group)
	rough.clear()
	for k in plants:
		for sector in plants[k]:
			brush.repeat(group,k,plants[k][sector],null,false,26. if low else 42.)
	for k in stones:
		for sector in stones[k]:
			brush.repeat(group,k,stones[k][sector],null,true,74.)
	for k in architecture:
		# Preserve the original section boundaries and one hardware batch per key.
		var guide:Node3D=Art.Wares.craft(k) if k in Art.Wares.STREET else null
		if guide:
			var face:MeshInstance3D=guide.get_node("body")
			for sector in architecture[k]:
				var posts:=brush.multimesh(group,face.mesh,face.material_override,architecture[k][sector],true)
				posts.lod_bias=.864
			guide.free()
		else:
			for sector in architecture[k]:
				brush.repeat(group,k,architecture[k][sector],brush.foliage if k in ["pine","cedar","fir"] else null,true)
	if not shade_tiles.is_empty():
		var sample:=brush.shadow(group,Vector3.ZERO,1.,.41)
		for sector in shade_tiles:
			var cover:=brush.multimesh(group,sample.mesh,sample.material_override,shade_tiles[sector],false)
			cover.visibility_range_end=42.
		sample.free()
	architecture.clear()
	shade_tiles.clear()
	plants.clear()
	stones.clear()
	slabs=null
	planks=null
	shapes=null
	lawn=null
	sync_mods(land.plans)
	tick(0.,0.)
func _authored(p:Vector2,k:String)->bool:
	for obj in land.plans.parts:
		if obj.type=="object" and obj.k==k and p.is_equal_approx(Vector2(obj.x,obj.z)):return true
	return false

# Standalone island captures keep their full shell. Only a complete world
# has the shared wall, bridge and hoist supports of the Undercroft.
func _island(q:Dictionary,replacement:=false):
	# Keep the original random sequence on all islands so the existing
	# decoration, bridge stones and collision layout remain in sync.
	var outer:=not Escarpment.use(q,land) and not replacement
	var p:=B.v3(q.p,q.h)
	var ring:=Art.arc_rect(q.half,q.r,6,2.92)
	var layers:=[[-31.,.64,"4d5771"],[-18.,.744,"505969"],[-6.4,.951,"6c7d83"],[-2.26,1.01,"838a81"],
		[-.73,1.003,"b49968"],[-.41,1.016,"b4a478"],[-.292,1.012,"729746"],[-.062,1.005,"8ebc4a"],[0.,1.,"93b74a"]]
	if q.k=="stone":
		layers=[[-28.,.61,"445469"],[-7.,.911,"596579"],[-1.75,1.015,"717a7c"],[-1.42,1.026,"8b9586"],
			[-.671,1.007,"bac6a3"],[-.458,1.031,"32585f"],[-.162,1.031,"bf9f5c"],[0.,1.,"ddd1ac"]]
	var last:=PackedVector3Array()
	for j in layers.size():
		var layer:Array=layers[j]
		var next:=PackedVector3Array()
		for pt in ring:
			var noise:=r(-.094,.069) if layer[0]< -2. else 0.
			next.append(p+B.v3(pt*(layer[1]+noise),layer[0]+noise*14.))
		if j>0:
			for i in ring.size():
				var k:=(i+1)%ring.size()
				var a:Vector3=next[i]
				var b:Vector3=next[k]
				var normal:=B.v3((ring[k]-ring[i]).orthogonal().normalized(),.09)
				var col:=Color(layer[2])*r(.947,1.021)
				if outer:shapes.face(last[i],last[k],b,col,normal,a,col.lightened(.042))
				if j==3 and i%2==0:
					var x:=p.lerp(a,1.008)
					x.y-=1.7
					var lower:=x+Vector3.DOWN*r(8.,22.)
					var tip:=r(.1,.7)
					var wide:=r(.9,2.2)
					if outer:shapes.prism(lower,x,tip,wide,Color("82878d"),5)
		last=next
	_tile(q.k,p,q.half,q.r,0.)
func _tile(key:String,p:Vector3,half:Vector2,rad:float,y:float):
	if not rough.has(key):rough[key]=Art.Batch.new()
	var batch:Art.Batch=rough[key]
	var ring:=Art.arc_rect(half,rad,5,4.4)
	var center:=p+Vector3.UP*y
	for i in ring.size():batch.face(center,center+B.v3(ring[i]),center+B.v3(ring[(i+1)%ring.size()]),Color.WHITE,Vector3.UP)
func _zone(q:Dictionary,i:int):
	var p:=B.v3(q.p,q.h)
	var y:=.019+minf(.022,i*.0011)
	if q.k in ["mud","poison","lava","ice"]:
		if not rough.has(q.k):rough[q.k]=Art.Batch.new()
		Shore.edge(rough[q.k],p+Vector3.UP*y,q.half,q.r)
	else:_tile(q.k,p,q.half,q.r,y)
	if q.k=="spike":
		_spikes(null,p+Vector3.UP*y,q.half)
	elif q.k in ["mud","poison","lava","ice"]:
		_rim(q,p,y)
		if q.k in ["poison","lava"] and not low:
			var tone:=Color("f4aaff") if q.k=="poison" else Color("ffbd4d")
			for k in int(q.half.x*q.half.y*.63):
				var pos:=p+Vector3(r(-q.half.x,q.half.x),.089,r(-q.half.y,q.half.y))
				if land.material(B.flat(pos))!=q.k:continue
				var spark:=brush.light(group,pos,.097,tone,.898,0.,true,true)
				sunspots.append([spark,pos,r(.083,.197),r(.64,1.32),r(0.,8.)])
func _rim(q:Dictionary,p:Vector3,y:float):
	var ring:=Art.arc_rect(q.half,q.r,8,.43)
	for i in ring.size():
		var point:=p+B.v3(ring[i],y-.026)
		var w:=r(.126,.368)
		var c:=Color("936f48")
		if q.k=="poison":c=Color("6b596b").lerp(Color("8e7877"),r(.05,.57))
		if q.k=="ice":c=Color("91dfe3").lerp(Art.CREAM,r(.05,.43))
		if q.k=="lava":c=Color("4b4146").lerp(Color("a64537"),r(.1,.46))
		var rot:=Basis(Vector3.UP,r(0.,6.28))*Basis(Vector3.RIGHT,r(-.34,.34))
		var dim:=Vector3(w,w*r(.34,.79),r(.19,.5))
		var clear:=true
		for z in land.zones:
			if z.k==q.k and z.p!=q.p and Atlas.in_rect(B.flat(point),z,.017):
				clear=false
				break
		if clear:shore.bank(q.k,point,dim,rot,c,low)
		if i%4==0 and q.k in ["poison","mud"]:
			for j in 4:
				var t:=point+Vector3(r(-.133,.133),0,r(-.133,.133))
				var top:=t+Vector3(r(-.141,.141),r(.39,.94),r(-.13,.13))
				if clear:shore.reed(t,top,q.k=="poison",j,low)
		elif i%6==0 and q.k=="ice":
			var peak:=point+Vector3(r(-.24,.24),r(.24,.63),r(-.24,.24))
			if clear:shore.crystal(point,peak,low)
func _spikes(batch:Art.Batch,p:Vector3,half:Vector2):
	var w:=maxi(1,int(half.x*4.8))
	var d:=maxi(1,int(half.y*4.8))
	for i in w:
		for j in d:
			var base:=p+Vector3((float(i+.5)*2./w-1.)*half.x,.008,(float(j+.5)*2./d-1.)*half.y)
			var high:=r(.44,.69)
			if batch!=null:
				_tooth(batch,base,high)
			else:
				var cell:=Atlas.cell(B.flat(base))
				if not spike_cells.has(cell):spike_cells[cell]=[]
				spike_cells[cell].append(Transform3D(Basis.from_scale(Vector3(1.,high/.56,1.)),base))
func _tooth(batch:Art.Batch,base:Vector3,high:float):
	# A faceted steel bodkin, hollow-ground on four sides, seated into the
	# brass lips of a black-iron socket. Its footprint is shared by builder tiles.
	var bolt:=base+Vector3.UP*high*.126
	var lip:=base+Vector3.UP*high*.173
	var tip:=base+Vector3.UP*high
	batch.prism(base,bolt,.213,.192,Color("343842"),8,false)
	batch.prism(bolt,lip,.192,.154,Color("c48537"),8,false)
	for j in 8:
		var ax:=Vector3.RIGHT.rotated(Vector3.UP,TAU*j/8.)
		var side:=Vector3.RIGHT.rotated(Vector3.UP,TAU*(j+1)/8.)
		var edge:=ax*(.147 if j%2==0 else .072)
		var inset:=side*(.072 if j%2==0 else .147)
		var a:=lip+edge
		var b:=lip+inset
		batch.face(lip+ax*.154,lip+side*.154,b,Color("1c1e26"),Vector3.UP,a)
		var normal:=(b-a).cross(tip-a).normalized()
		if normal.dot(ax)<0.:normal=-normal
		batch.face(a,b,tip,Color("8995a6") if j%2 else Color("647383"),normal,null,Color("fcf1da"))
# A painted tile replaces the hazard below it. Show it again on erase/undo.
func _update_teeth(floors:Dictionary):
	if spike_cells.is_empty():return
	var covered:=[]
	for cell in spike_cells:
		if floors.has(cell):covered.append(cell)
	if fixed_spikes!=null and spike_cover==covered:return
	spike_cover=covered
	if fixed_spikes==null:
		var tooth:=Art.Batch.new()
		_tooth(tooth,Vector3.ZERO,.56)
		var poses:=[]
		for cell in spike_cells:poses.append_array(spike_cells[cell])
		fixed_spikes=brush.multimesh(group,tooth.form(),sharp,poses,true)
	var active:=0
	for cell in spike_cells:
		if floors.has(cell):continue
		for pose in spike_cells[cell]:
			fixed_spikes.multimesh.set_instance_transform(active,pose)
			active+=1
	fixed_spikes.multimesh.visible_instance_count=active

func _crossing(d:Dictionary):
	var dir:=B.v3(d.axis)
	var right:=Vector3(-dir.z,0.,dir.x)
	var plank:=.375 if d.k=="wood" else .536
	var n:=ceili(d.length/plank)
	var depth:float=d.length/n
	var wood:bool=d.k=="wood"
	var front:Vector3=d.a.direction_to(d.b)
	var basis:=Basis(right,(-front).cross(right),-front)
	# The stone road continues across these spans. Preserve every block and
	# ramp normal, changing only the batch that receives those same vertices.
	var path:Art.Batch=planks if wood else slabs
	if d.k=="stone" and d.id in ["haven","keep"]:path=rough.get("stone",slabs)
	for i in n:
		var mid:Vector3=d.a.lerp(d.b,(i+.5)/n)
		var h:=r(.086,.127)
		var c:=Color("854636").lerp(Color("d5975b"),r(.196,.95)) if wood else Art.CREAM.lerp(Art.STONE,r(.15,.68))
		path.block(mid+Vector3.DOWN*.082,Vector3(d.w+r(-.039,.085),.191,depth*(1.024 if not wood else .998)),c,basis)
		if wood:
			for j in 2:
				var u:=mid+right*r(-d.w*.29,d.w*.29)+Vector3.UP*.017+dir*r(-.13,.041)
				planks.face(u,u+dir*h*.23,u+right*r(.16,.59),c.darkened(.23),Vector3.UP)
		for t in [-1.,1.]:
			var pt:Vector3=mid+right*(t*(d.w*.5-.179))
			if wood:planks.prism(pt,pt+Vector3.UP*.026,.034,.034,Color("70504a"),6)
			else:planks.block(pt+Vector3.UP*.06,Vector3(.294,.126,depth),c.darkened(.094),basis)
	var crafted:=Carving.rails(brush,group,d)
	for side in [-1.,1.]:
		var offset:Vector3=right*side*(d.w*.5-.088)
		var p:Vector3=d.a+offset
		var q:Vector3=d.b+offset
		planks.prism(p+Vector3.DOWN*.212,q+Vector3.DOWN*.212,.112,.11,Art.WOOD,7)
		if crafted or d.rail==0 or (d.rail==1 and side>0.):continue
		var posts:=ceili(d.length/2.38)
		var last:=p
		for k in posts+1:
			var a:=p.lerp(q,float(k)/posts)
			if wood:
				planks.prism(a+Vector3.DOWN*.414,a+Vector3.UP*1.03,.123,.097,Art.WOOD,7)
				planks.prism(a+Vector3.UP*.726,a+Vector3.UP*.917,.13,.126,Art.GOLD,7)
				planks.prism(a+Vector3.UP*.972,a+Vector3.UP*1.06,.125,.106,Art.TEAL,7)
			else:
				planks.block(a+Vector3.UP*.41,Vector3(.44,1.23,.44),Art.STONE)
				planks.block(a+Vector3.UP*.951,Vector3(.605,.223,.605),Art.TEAL)
				planks.prism(a+Vector3.UP*1.04,a+Vector3.UP*1.34,.313,.04,Art.GOLD,4)
			if k>0:
				for h in [.36,.79]:
					var mid:Vector3=a.lerp(last,.5)+Vector3.UP*(h-(.17 if wood else 0.))
					var rr:=.037 if wood else .092
					var c:=Color("e1b369") if wood else Art.CREAM
					for e in [a,last]:planks.prism(e+Vector3.UP*h,mid,rr,rr,c,6,false)
			last=a

func _mosaic(p:Vector3,rad:float):
	var tile:=Art.Batch.new()
	for j in [1.,.926,.852,.346,.314]:
		for i in 60:
			var a:=B.v3(Vector2.from_angle(i*TAU/60.))
			var b:=B.v3(Vector2.from_angle((i+1)*TAU/60.))
			var h:float=rad*j
			var width:float=.108 if j==1. or j==.346 else .064
			var c:=Art.GOLD if j==.926 or j==.314 else Art.TEAL
			tile.quad(p+a*h,p+b*h,p+b*(h-width),p+a*(h-width),c)
	for i in 24:
		var u:=B.v3(Vector2.from_angle(i*PI/12))
		var v:=u.cross(Vector3.UP)
		var q:=p+u*rad*.732
		var w:=rad*.052
		tile.quad(q+v*w,q+u*w*1.66,q-v*w,q-u*w*(4.17 if i%3==0 else 1.84),Art.TEAL if i%3==0 else Color("b99a61"))
		if i%3==0:
			var x:=p+u*rad*.204
			tile.face(x+v*w,x-v*w,p+u*rad*.034,Art.GOLD,Vector3.UP)
	Art.mesh(group,tile.form(),brush.weather.material("mechanism"),Vector3.ZERO,false)
func _batch_prop(dest:Dictionary,k:String,p:Vector3,angle:float,s:float):
	var sector:=Vector2i(floor(p.x/20.),floor(p.z/20.))
	if not dest.has(k):dest[k]={}
	if not dest[k].has(sector):dest[k][sector]=[]
	dest[k][sector].append(Art.transform(p,angle,s))
func _moorings():
	# The mail boats ride the updraft just outside the players' walkable paths.
	for d in [["airmail",-14.489,-.371,22.583,1.78,1.113],["airmail",13.535,1.22,15.611,-.327,.887],
		["airmail",-19.769,2.361,11.358,-.614,.733],["airmail",.628,.237,36.084,-2.892,1.02],
		["ferry",-44.836,1.014,-2.294,1.427,1.188],["ferry",-30.728,.994,13.021,-.071,1.082],
		["ferry",-32.078,.589,-13.264,.106,.81]]:
		var refit:bool=d[0] in Art.Wares.TYPES and ResourceLoader.exists("res://artifacts/"+d[0]+".glb")
		var f:=brush.model(group,d[0],Vector3(d[1],d[2],d[3]),d[5],d[4],null if refit else Packet.surface(d[0]=="airmail"))
		if not refit:Packet.adorn(f,d[0]=="airmail",brush)
		for m in f.get_children():
			m.visibility_range_end=63.
		vessels.append([f,f.position,d[4]])
	smoke=Vapour.install(group,[Vector4(34.682,10.13,-10.488,1.2),Vector4(40.544,8.067,5.991,.888)],low)
func _prop(root:Node,k:String,p:Vector3,angle:float,s:float,base:bool=false)->Node3D:
	var model:Node3D
	if k in Woods.TREES or k=="rock":
		if base:woods.anchor(k,p,angle,s)
		else:model=woods.authored(root,k,p,angle,s)
	elif k=="stack":model=Carving.kiln(root,p,s,angle)
	elif base and k in ["wall","pillar","broken","flag"]:
		_batch_prop(architecture,k,p,angle,s)
	else:model=brush.model(root,k,p,s,angle,brush.weather.material("guild") if k in ["apothecary","scrivener"] and k not in Art.Wares.TYPES else null)
	if model!=null and k in ["letterbox","scrivener","apothecary","anvil","font","folio","orrery","wheelshop"]:
		for part in model.get_children():
			if part is GeometryInstance3D:part.visibility_range_end=33.
	if k in ["lantern"]:
		brush.light(model,Vector3(0,1.86,0),.73,Color(1.,.775,.282,.46))
	if k not in ["arch","wall"] and k not in B.KEEP:
		var rad:=1.4 if k in ["maple","willow","fir","pine","rock","cedar"] else .963
		if base:
			var sector:=Vector2i(floor(p.x/20.),floor(p.z/20.))
			if not shade_tiles.has(sector):shade_tiles[sector]=[]
			shade_tiles[sector].append(Art.transform(p+Vector3.UP*.04,0.,rad*s))
		else:brush.shadow(root,p,rad*s,.41)
	return model


func _chest(root:Node,d:Dictionary):
	var obj:=brush.model(root,"chest",d.pos,1.,d.angle)
	var lid:=obj.get_node("lid")
	var star:=brush.light(obj,Vector3(.02,1.09,.276),.285,Color("fff6c9"),.83,0.,true,true)
	var glow:=brush.light(obj,Vector3(0,.943,.09),1.229,Color(1.,.779,.167,.52))
	var ring:=brush.light(obj,Vector3(0,.063,0),1.36,Color(.984,.783,.264,.54),.196,.89,false)
	brush.shadow(obj,Vector3.ZERO,1.186,.55)
	chests[d.id]={"node":obj,"lid":lid,"light":glow,"spark":star,"ring":ring,"guard":d.guard,"progress":1. if sim.opened.has(d.id) else 0.}
func _camp(root:Node,d:Dictionary):
	var obj:=brush.model(root,"camp",d.pos)
	var star:=brush.light(obj,Vector3(0,2.1,.32),.334,Color("efffe7"),1.,0.,true,true)
	var glow:=brush.light(obj,Vector3(0,2.09,.02),1.22,Color(.28,1.,.821,.47))
	var ring:=brush.light(obj,Vector3(0,.058,0),1.86,Color(.32,1.,.864,.66),.11,.91,false)
	brush.shadow(obj,Vector3.ZERO,1.216,.44)
	lamps[d.id]={"node":obj,"gem":obj.get_node("sky"),"star":star,"glow":glow,"ring":ring}
func _trap(root:Node,d:Dictionary):
	var obj:=Art.group(root,"Trap",d.pos)
	obj.rotation.y=d.angle
	var crafted:=Arcade.gate_arm(d,land.custom)
	if crafted:Arcade.frame(obj)
	else:_trap_frame(obj,d)
	var swing:=brush.model(obj,d.k,Vector3.UP*5.13)
	if crafted:Arcade.wheel(swing)
	var shadow:=brush.shadow(obj,Vector3.ZERO,.991,.49)
	var warning:=brush.light(obj,Vector3.UP*.069,.809,Color(1.,.45,.142,.814),.16,.77,false)
	# Kinematic parts rotate around their Blender pivot.
	traps[d.id]={"obj":swing,"data":d,"shade":shadow,"warn":warning,"last":0.}
func _trap_frame(obj:Node3D,d:Dictionary):
	var stand:=Art.Batch.new()
	for side in [-1.,1.]:
		var p:=Vector3(side*3.98,0.,0.)
		stand.prism(p+Vector3.DOWN*.73,p+Vector3.UP*5.69,.33,.241,Art.WOOD,8)
		stand.prism(p+Vector3.UP*3.6,p*.496+Vector3.UP*5.46,.167,.17,Art.WOOD,7)
		for h in [.45,1.47,3.59,4.831,5.39]:
			stand.prism(p+Vector3.UP*h,p+Vector3.UP*(h+.174),.39,.395,Art.GOLD if h!=1.47 else Art.RED,8)
	stand.block(Vector3(0,5.301,0),Vector3(8.92,.434,.479),Art.TEAL)
	stand.block(Vector3(0,5.516,0),Vector3(9.27,.127,.567),Art.GOLD)
	if (not land.custom and not d.id.begins_with("b:")) or land.base_height(B.flat(d.pos))==Atlas.VOID:
		stand.block(Vector3(0,-.611,0),Vector3(8.86,.392,.73),Art.WOOD)
		stand.block(Vector3(0,-.846,0),Vector3(9.04,.103,.79),Art.TEAL)
		for side in [-1.,1.]:
			stand.prism(Vector3(side*3.88,-.63,0),Vector3(side*.64,-3.56,0),.185,.263,Art.WOOD,6)
			stand.prism(Vector3(side*.64,-.37,0),Vector3(side*.64,-4.17,0),.234,.19,Art.TEAL,8)
			stand.prism(Vector3(side*.64,-3.8,0),Vector3(side*.64,-4.17,0),.307,.256,Art.GOLD,8)
			stand.prism(Vector3(side*3.98,-.53,0),Vector3(side*3.98,-1.2,0),.44,.07,Art.GOLD,8)
	# The arms swing in front of the posts. An axle connects the headstock
	# to the bearing, leaving the same local point for hit tests and warnings.
	var axle:=Vector3.UP*5.13
	var depth:=Vector3.BACK*Atlas.TRAP_DEPTH
	stand.prism(axle,axle-depth,.159,.134,Art.GOLD,12)
	stand.prism(axle+Vector3.FORWARD*.281,axle+Vector3.FORWARD*.346,.223,.212,Art.TEAL,12)
	Art.mesh(obj,stand.form(),brush.weather.material("timber"),depth)
func _gate(key:String,z:float,h:float,w:float):
	var n:=Art.group(group,"Seal",Vector3(0.,h,z+.178))
	var glows:=Carving.grille(n,key,w)
	brush.light(n,Vector3(0,2.34,.462),.953,Color(1.,.543,.231,.35))
	gates[key]={"node":n,"y":h,"shards":glows,"progress":0.}

## A patch contains at most 6 × 6 grid cells. Only the changed patches are
## rebuilt during painting. Each material gets a single draw per patch.
var patches:Dictionary={}
func _patch(parts:Array)->Node3D:
	var node:=Art.group(mods,"Tiles")
	var deck:=Art.Batch.new()
	var materials:={}
	var teeth:=[]
	for d in parts:
		var key:String="wood" if d.k=="bridge" else d.k
		if not materials.has(key):materials[key]=Art.Batch.new()
		var g:Art.Batch=materials[key]
		var ground:=land.base_height(Vector2(d.x,d.z))
		var t:=Vector3(d.x,d.h+(.064 if ground>Atlas.VOID else .003),d.z)
		var x:=Vector3.RIGHT
		var z:=Vector3.BACK
		g.quad(t-x-z,t+x-z,t+x+z,t-x+z,Color.WHITE)
		var depth:=.234 if d.k=="bridge" else (minf(d.h-ground+.371,3.49) if ground>Atlas.VOID else 1.62)
		var wood:bool=key=="wood"
		if ground==Atlas.VOID or d.h-ground>.029 or d.k=="bridge":
			deck.block(t+Vector3.DOWN*(depth*.5+.016),Vector3(1.999,depth,1.999),Art.WOOD if wood else Color("687877"))
		if ground==Atlas.VOID and not wood:
			for h in [.117,.332,1.26]:
				deck.block(t+Vector3.DOWN*h,Vector3(2.,.146 if h<.2 else .068,2.),Art.CREAM if h<.2 else (Art.GOLD if h<1. else Art.TEAL))
			var drop:=.75+.9*absf(sin(d.x*11.3+d.z*4.53))
			deck.prism(t+Vector3.DOWN*1.38,t+Vector3.DOWN*(1.72+drop),1.29,.56,Color("536771"),4)
		if d.k=="bridge":
			var yaw:float=d.rot*PI*.5
			var axis:=Vector3.FORWARD.rotated(Vector3.UP,yaw)
			var side:=Vector3.LEFT.rotated(Vector3.UP,yaw)*.9
			deck.prism(t+side-Vector3.UP*.41,t+side+Vector3.UP, .094,.068,Art.WOOD)
			deck.prism(t+side+Vector3.UP*.921,t+side+Vector3.UP*1.027,.081,.082,Art.GOLD,6)
			deck.prism(t+side-axis+Vector3.UP*.82,t+side+axis+Vector3.UP*.82,.045,.045,Art.GOLD)
			for dir in [-1.,1.]:
				var edge:Vector3=t+side*dir-Vector3.UP*.21
				deck.prism(edge-axis,edge+axis,.147,.147,Color("673a2c"),5)
		elif d.k=="spike":teeth.append(Art.transform(t,0.,1.))
	if not teeth.is_empty():
		if not Art.forms.has("teeth"):
			var piece:=Art.Batch.new()
			_spikes(piece,Vector3.ZERO,Vector2.ONE)
			Art.forms.teeth=piece.form()
		brush.multimesh(node,Art.forms.teeth,sharp,teeth,true)
	for k in materials:Art.mesh(node,materials[k].form(),brush.grounds[k],Vector3.ZERO,false)
	if not deck.indices.is_empty():Art.mesh(node,deck.form(),brush.weather.material("timber"))
	return node
func _ground_update(plan:Dictionary)->Dictionary:
	var next:={}
	var floors:={}
	for d in plan.parts:
		if d.type!="floor":continue
		var grid:=Atlas.cell(Vector2(d.x,d.z))
		floors[grid]=d.h
		var zone:=Vector2i(floori(grid.x/6.),floori(grid.y/6.))
		if not next.has(zone):next[zone]={"parts":[],"ids":[]}
		next[zone].parts.append(d)
		next[zone].ids.append(d.id)
	for k in patches.keys():
		if not next.has(k) or next[k].ids!=patches[k].ids:
			patches[k].node.hide()
			patches[k].node.queue_free()
			patches.erase(k)
	for k in next:
		if not patches.has(k):
			patches[k]={"ids":next[k].ids,"node":_patch(next[k].parts)}
	return floors

func make_part(root:Node,d:Dictionary,base_height:float)->Node3D:
	var h:float=float(d.get("h",base_height))
	var p:=Vector3(d.x,h,d.z)
	var yaw:float=d.rot*PI*.5
	var node:=Art.group(root,"Piece")
	if d.k==B.Hall.KEY:
		var house:=Pavilion.new()
		node.add_child(house)
		house.setup(B.Hall.theme(d))
		house.builder(true)
		house.cutaway(not playing)
		house.position=p
		house.rotation.y=yaw
		if playing:
			# Keep the far silhouette while culling trim on split-screen.
			for mesh in house.find_children("*","MeshInstance3D",true,false):
				mesh.visibility_range_end=53. if low or sim.limit>2 else 81.
				mesh.visibility_range_end_margin=3.17
		galleries[node]=house
	elif d.k=="chest":_chest(node,{"id":d.id,"pos":p,"guard":"","angle":yaw})
	elif d.k=="camp":_camp(node,{"id":d.id,"pos":p})
	elif d.k in ["axe","hammer"]:_trap(node,{"id":d.id,"k":d.k,"pos":p,"angle":yaw,"shift":0.})
	elif d.k=="spawn":
		var marker:=brush.light(node,p+Vector3.UP*.097,.594,Art.MINT,.11,.82,false)
		brush.box(node,p+Vector3.UP*.157+Vector3.BACK.rotated(Vector3.UP,yaw)*.198,Vector3(.108,.074,.631),Art.MINT,false).rotation.y=yaw
		starts.append(node)
	elif not B.FOES.has(d.k):_prop(node,d.k,p,yaw,B.scale_of(d.k))
	return node
func sync_mods(plan:Dictionary):
	if boroughs!=null:boroughs.reserve(plan.parts)
	if wild!=null:wild.reserve(plan.parts)
	plans=plan
	var floors:=_ground_update(plan)
	_update_teeth(floors)
	var live:={}
	var shops:=[]
	var gardens:=[]
	var halls:Array=plan.parts.filter(func(d):return d.k==B.Hall.KEY)
	for d in plan.parts:
		if d.type!="object":continue
		var p:=Vector2(d.x,d.z)
		var h:float=floors.get(Atlas.cell(p),land.base_height(p))
		if not halls.is_empty():h+=B.Hall.deck_height(halls,p)
		if d.k in Verge.KIND:
			if h>Atlas.VOID:gardens.append([d,h])
			continue
		if d.k in B.Market.BODY:
			if h>Atlas.VOID:shops.append([d,h])
			continue
		var key:String=d.id+"."+str(h)
		live[key]=true
		if not built_overlay.has(key):built_overlay[key]=make_part(mods,d,h)
		elif d.k==B.Hall.KEY:
			var house:Pavilion=galleries[built_overlay[key]]
			house.cutaway(not playing)
			for mesh in house.find_children("*","MeshInstance3D",true,false):mesh.visibility_range_end=.0 if not playing else 81.
	if cuttings==null and not gardens.is_empty():cuttings=Verge.new()
	if cuttings!=null:cuttings.layout(mods,brush,woods.grove,gardens,not playing,low or sim.limit>2)
	if market==null and not shops.is_empty():market=Street.new()
	if market!=null:market.layout(mods,brush,shops,not playing,low or sim.limit>2)
	for k in built_overlay.keys():
		if not live.has(k):
			galleries.erase(built_overlay[k])
			built_overlay[k].hide()
			built_overlay[k].queue_free()
			built_overlay.erase(k)
	for n in starts:
		if is_instance_valid(n):n.visible=not playing
func tick(t:float,dt:float):
	Art.Wares.trade_wind(t)
	Street.wind(t)
	if playing:
		for house in galleries.values():house.seek(t)
	if fortress!=null:fortress.tick(t)
	if canticle!=null:canticle.tick(t,sim)
	if boroughs!=null:boroughs.tick(t,sim.story.ending)
	if wild!=null:wild.pose(t)
	for d in vessels:
		var moment:float=t*.931+d[1].z*.93
		d[0].position=d[1]+Vector3(sin(moment*.536)*.114,.188*sin(moment),.06*cos(moment*.711))
		d[0].rotation=Vector3(.072*sin(moment*.842),d[2]+.039*cos(moment*.451),.041*cos(moment))
	if smoke:smoke.set_shader_parameter("wind",t)
	for id in lamps.keys():
		var d:Dictionary=lamps[id]
		if not is_instance_valid(d.node):
			lamps.erase(id)
			continue
		d.gem.rotation.y=t*1.68
		d.gem.position.y=2.12+.088*sin(t*3.)
		d.star.position.y=d.gem.position.y
		d.star.scale=Vector3.ONE*(.222+.086*sin(t*4.))
		d.glow.scale=Vector3.ONE*(1.16+.14*cos(t*3.))
		d.ring.visible=sim.lamps.has(id)
	for id in chests.keys():
		var d:Dictionary=chests[id]
		if not is_instance_valid(d.node):
			chests.erase(id)
			continue
		var opened:=sim.opened.has(id)
		var locked:bool=d.guard!="" and not sim.fallen.has(d.guard)
		d.progress=move_toward(d.progress,1. if opened else 0.,dt*1.84)
		d.lid.rotation.x=-1.994*B.smooth(d.progress)
		d.node.get_node("spark").visible=not opened
		d.light.visible=not opened
		d.ring.visible=not opened and not locked
		d.spark.visible=not opened and not locked
		d.light.scale=Vector3.ONE*(1.171+.253*sin(t*2.72))*(.46 if locked else 1.)
		d.spark.position.y=1.35+.081*sin(t*3.7)
		d.spark.scale=Vector3.ONE*(.34+.122*sin(t*3.1))
	for id in traps.keys():
		var d:Dictionary=traps[id]
		if not is_instance_valid(d.obj):
			traps.erase(id)
			continue
		var a:=sim.gears.swing(d.data,t)
		d.obj.rotation.z=a
		d.shade.position.x=4.15*sin(a)
		d.shade.visible=absf(d.shade.position.x)<1.11 or land.custom or id.begins_with("b:")
		d.warn.scale=Vector3.ONE*(.51+.43*absf(cos(a*1.62)))
		if d.last*a<0. and playing and dt>0.:sim.signal_at("swing",d.data.pos,id)
		d.last=a
	for id in gates:
		var d:Dictionary=gates[id]
		var open:bool=sim.land.unlocked>=2 if id=="seal" else sim.land.elite_done
		d.progress=move_toward(d.progress,1. if open else 0.,1. if dt==0. else dt*.839)
		d.node.position.y=d.y+6.*B.smooth(d.progress)
		d.node.visible=d.progress<1.
		if id=="seal":
			for i in d.shards.size():
				d.shards[i].material_override=Carving.lens(sim.land.unlocked>i)
	for a in sunspots:
		var progress:=fposmod(t*a[3]+a[4],1.)
		a[0].position=a[1]+Vector3(sin(progress*5.+a[4])*.119,progress*1.017,cos(progress*4.+a[4])*.131)
		a[0].scale=Vector3.ONE*maxf(.001,sin(PI*progress)*a[2])

