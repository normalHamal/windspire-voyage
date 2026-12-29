## Bake a single frame of geometry by intercepting the actual island builder.
## Batch surfaces stay independent of sky, camera, VFX, world edits and saves.
extends SceneTree
const Art=preload("res://world/brush.gd")
const District=preload("res://world/boroughs.gd")
const Catalog=preload("res://folio/catalog.gd")
class Archive extends District:
	var pieces:=[]
	var serial:=0
	var active:=""
	var offsets:=[]
	var markers:=[]
	var crest:=""
	func mark(next:String):
		var full:=[batch.indices.size(),light.indices.size(),filigree.indices.size(),hamlet.foliage.indices.size()]
		if not offsets.is_empty() and offsets!=full:pieces.append([active,offsets,full])
		offsets=full
		active=next
	func start(next:String,p:Vector3):
		serial+=1
		var key:="%s.%02d"%[next,serial]
		markers.append([key,[p.x,p.y,p.z]])
		mark(key)
	func end():mark("courtyard")
	func chalet(at:Vector3,bearing:float,h:float,w:float,c:Color,plaster:=PLASTER):
		start("manor" if w>5. else "house",at)
		super(at,bearing,h,w,c,plaster)
		end()
	func flag(p:Vector3,h:float,c:Color):
		if active.begins_with("windmill"):
			super(p,h,c)
			return
		start("pennant",p)
		super(p,h,c)
		end()
	func mill(p:Vector3,h:float):
		start("windmill",p)
		crest=active
		super(p,h)
		end()
	func tower(p:Vector3,h:float,r:float,roof:Color,spike:=true):
		start("spire" if spike else "tower",p)
		super(p,h,r,roof,spike)
		end()
	func jetty(p:Vector3,h:float,w:float,d:float):
		start("landing",p)
		super(p,h,w,d)
		end()
	func cupola(p:Vector3,r:float,c:Color):
		start("cupola",p)
		super(p,r,c)
		end()
	func chimney(p:Vector3,h:float):
		start("flue",p)
		super(p,h)
		end()
	func prepare(art:Art):
		brush=art
		cheap=false
		lang.seed=926371
		add_child(ridgewood)
		ridgewood.initialize(28199)
		built=brush.weather.material("village")
		windows=brush.pigment({"mist":.734,"emission":.152})
	func make(q:Array):
		route=q[0]
		pieces=[]
		markers=[]
		offsets=[]
		active=""
		crest=""
		serial=0
		sail=[]
		conifers=[]
		scene=A.group(self,route,q[1])
		scene.rotation.y=q[4]
		scene.scale=Vector3.ONE*q[2]
		batch=A.Batch.new()
		light=A.Batch.new()
		filigree=A.Batch.new()
		hamlet=Detail.new(batch,filigree,light,route,false)
		mark("foundation")
		outcrop(q[3])
		mark("courtyard")
		compose()
		mark("identity")
		hamlet.extra_district()
		mark("end")
		var trees:=[]
		for t in conifers:trees.append(basis_array(t))
		var data:={
			"id":route,"placement":basis_array(scene.transform),"pieces":pieces,"pivots":markers,
			"trees":trees,"banks":[batch,light,filigree,hamlet.foliage],"labels":["stone","glow","ornament","leaves"]}
		if not sail.is_empty():
			var s:Array=sail[0]
			data["rotor"]={"frame":basis_array(s[0].transform),"parent":crest,"speed":s[1],"yaw":s[2]}
			data.banks.append(s[0].mesh)
			data.labels.append("rotor")
		if not conifers.is_empty():
			data.banks.append(ridgewood.conifers)
			data.labels.append("pine")
		return data
	static func basis_array(t:Transform3D):
		var result:=[]
		for v in [t.basis.x,t.basis.y,t.basis.z,t.origin]:
			for i in 3:result.append(v[i])
		return result
var out:=""
var collection:=Archive.new()
func _initialize():
	out=OS.get_cmdline_user_args()[0]
	call_deferred("run")
func write_bank(bank,stream:FileAccess):
	var p:PackedVector3Array
	var n:PackedVector3Array
	var c:PackedColorArray
	var u:PackedVector2Array
	var ids:PackedInt32Array
	if bank is Art.Batch:
		p=bank.verts
		n=bank.normals
		c=bank.colors
		u=bank.uvs
		ids=bank.indices
	else:
		var a:Array=bank.surface_get_arrays(0)
		p=a[Mesh.ARRAY_VERTEX]
		n=a[Mesh.ARRAY_NORMAL]
		c=a[Mesh.ARRAY_COLOR]
		u=a[Mesh.ARRAY_TEX_UV]
		if a[Mesh.ARRAY_INDEX]!=null:ids=a[Mesh.ARRAY_INDEX]
		else:
			for i in p.size():ids.append(i)
	assert(p.size()==n.size() and p.size()==u.size() and p.size()==c.size())
	var off:=stream.get_position()
	stream.store_buffer(p.to_byte_array())
	stream.store_buffer(n.to_byte_array())
	stream.store_buffer(c.to_byte_array())
	stream.store_buffer(u.to_byte_array())
	stream.store_buffer(ids.to_byte_array())
	var end:=stream.get_position()
	assert(end-off==(p.size()*12+ids.size())*4)
	return {"start":off,"vertices":p.size(),"indices":ids.size()}
func run():
	DirAccess.make_dir_recursive_absolute(out)
	var a:=Art.new()
	root.add_child(collection)
	collection.prepare(a)
	var all:=[]
	for idx in District.HILLS.size():
		var q:Array=District.HILLS[idx]
		var data:Dictionary=collection.make(q)
		data["caption"]=Catalog.HORIZON[q[0]]
		var stem:=out+"/"+str(data.id)
		var f:=FileAccess.open(stem+".bin",FileAccess.WRITE)
		var banks:Dictionary={}
		var count:=0
		for i in data.banks.size():
			var tag:String=data.labels[i]
			banks[tag]=write_bank(data.banks[i],f)
			count+=int(banks[tag].indices)*(data.trees.size() if tag=="pine" else 1)
		data["triangles"]=count/3
		f.close()
		data.banks=banks
		data.erase("labels")
		all.append(data)
		print("District ",data.id," groups ",data.pivots.size()," triangles ",count/3)
	var file:=FileAccess.open(out+"/archipelago.json",FileAccess.WRITE)
	file.store_string(JSON.stringify(all,"\t",false,true))
	file.close()
	collection.free()
	quit()

