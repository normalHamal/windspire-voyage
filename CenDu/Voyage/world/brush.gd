## A material library and small vertex-painted mesh builder.
extends RefCounted
const Pigment=preload("res://shaders/pigment.gdshader")
const Finishes=preload("res://world/finishes.gd")
const Ground=preload("res://shaders/ground.gdshader")
const Lumen=preload("res://shaders/lumen.gdshader")
const Terrain={
	"grass":[0,"3d914f","b3ca47"],"stone":[1,"918d7c","d7ccaa"],"wood":[2,"83462c","e6a05b"],
	"mud":[3,"583528","ad7144"],"ice":[4,"347fc3","91daf5"],"lava":[5,"ff8823","dc3519"],
	"poison":[6,"361c65","d25bea"],"spike":[7,"333c41","887676"]
}
const GOLD=Color("f7c46a")
const MINT=Color("64ffdc")
const NIGHT=Color("23394a")
const TEAL=Color("1f716a")
const WOOD=Color("895034")
const CREAM=Color("f8ebcd")
const RED=Color("e34d28")
const STONE=Color("a6a79d")
static var models:Dictionary={}
static var forms:Dictionary={}
const Wares=preload("res://artifacts/wares.gd")
var weather:=Finishes.new()
var paint:=ShaderMaterial.new()
var glow:ShaderMaterial
var foliage:ShaderMaterial
var breeze:ShaderMaterial
var cloth:ShaderMaterial
var far:ShaderMaterial
var grounds:Dictionary={}
var finishes:Dictionary={}
var rng:=RandomNumberGenerator.new()
var low:=false

func _init():
	rng.seed=471173
	paint.shader=Pigment
	foliage=pigment({"cutaway":1.89})
	glow=pigment({"emission":.56})
	breeze=pigment({"bend":.138,"lightness":1.034})
	cloth=pigment({"bend":.211})
	far=pigment({"mist":1.06})
	for key in Terrain:
		var info:Array=Terrain[key]
		var mat:=ShaderMaterial.new()
		mat.shader=Ground
		weather.base(mat,key)
		mat.set_shader_parameter("surface",info[0])
		mat.set_shader_parameter("a",Color(info[1]))
		mat.set_shader_parameter("b",Color(info[2]))
		grounds[key]=mat
func tick(t:float):
	breeze.set_shader_parameter("clock",t)
	cloth.set_shader_parameter("clock",t)
	for k in ["lava","poison"]:grounds[k].set_shader_parameter("clock",t)
func pigment(options:Dictionary={})->ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=Pigment
	for k in options:m.set_shader_parameter(k,options[k])
	return m
static func group(root:Node,title:String,p:Vector3=Vector3.ZERO)->Node3D:
	var n:=Node3D.new()
	n.name=title
	n.position=p
	root.add_child(n)
	return n
static func source(k:String)->PackedScene:
	if not models.has(k):models[k]=load("res://models/"+k+".glb")
	return models[k]
func model(root:Node,k:String,pos:Vector3=Vector3.ZERO,s:=1.,yaw:=0.,mat:Material=null,shadow:=true)->Node3D:
	if k in Wares.TYPES and mat==null:
		var item:=Wares.craft(k)
		if item:
			item.position=pos
			item.scale=Vector3.ONE*s
			item.rotation.y=yaw
			if not shadow:
				for part in item.find_children("*","GeometryInstance3D",true,false):part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(item)
			return item
	var result:Node3D=source(k).instantiate()
	if mat==null:mat=weather.prop(k)
	result.position=pos
	result.scale=Vector3.ONE*s
	result.rotation.y=yaw
	root.add_child(result)
	for child in result.get_children():
		if child is MeshInstance3D:
			child.name=String(child.name).trim_prefix(k+"_")
			child.material_override=mat if mat!=null else paint
			if child.name=="sky" or child.name=="spark":child.material_override=glow
			child.lod_bias=1.42
			if not shadow:child.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return result
static func mesh(root:Node,g:Mesh,mat:Material,pos:=Vector3.ZERO,shadow:=true)->MeshInstance3D:
	var n:=MeshInstance3D.new()
	n.mesh=g
	n.material_override=mat
	n.position=pos
	if not shadow:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	return n
func multimesh(root:Node,geo:Mesh,mat:Material,poses:Array,shadow:=true,layers:=1)->MultiMeshInstance3D:
	if poses.is_empty():return null
	var m:=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.mesh=geo
	m.instance_count=poses.size()
	for i in poses.size():m.set_instance_transform(i,poses[i])
	var n:=MultiMeshInstance3D.new()
	n.multimesh=m
	n.material_override=mat
	n.layers=layers
	if not shadow:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(n)
	return n
func repeat(root:Node,k:String,poses:Array,mat:Material=null,shadow:=true,limit:=0.)->MultiMeshInstance3D:
	if poses.is_empty():return null
	var mod=source(k).instantiate()
	if mat==null:mat=weather.prop(k)
	var n=multimesh(root,mod.get_child(0).mesh,paint if mat==null else mat,poses,shadow)
	n.visibility_range_end=limit
	mod.free()
	return n
func solid(c:Color,lit:=false,overlay:=false)->StandardMaterial3D:
	var key:=[c,lit,overlay]
	if finishes.has(key):return finishes[key]
	var m:=StandardMaterial3D.new()
	m.albedo_color=c
	m.roughness=.861
	m.metallic_specular=.13
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	if not lit:m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
	if c.a<.998:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
	if overlay:
		m.no_depth_test=true
		m.render_priority=4
	finishes[key]=m
	return m
func box(root:Node,p:Vector3,size:Vector3,c:Color,lit:=true)->MeshInstance3D:
	if not forms.has("box"):forms.box=BoxMesh.new()
	var n:=mesh(root,forms.box,solid(c,lit),p,lit)
	n.scale=size
	return n
func bar(root:Node,a:Vector3,b:Vector3,r:float,c:Color,lit:=true,n:=7)->MeshInstance3D:
	if not forms.has(n):
		var g:=CylinderMesh.new()
		g.radial_segments=n
		g.top_radius=1.
		g.bottom_radius=1.
		g.height=1.
		g.rings=0
		forms[n]=g
	var m:=mesh(root,forms[n],solid(c,lit),(a+b)*.5,lit)
	aim(m,a,b,r)
	return m
static func aim(m:Node3D,a:Vector3,b:Vector3,r:float):
	m.position=(a+b)*.5
	var v:=a.direction_to(b)
	if not v.is_zero_approx():m.basis=Basis(Quaternion(Vector3.UP,v)).scaled_local(Vector3(r,a.distance_to(b),r))
func light(root:Node,p:Vector3,r:float,c:Color,edge:=1.,hole:=0.,face:=true,star:=false)->MeshInstance3D:
	if not forms.has("plane"):
		forms.plane=PlaneMesh.new()
		forms.quad=QuadMesh.new()
		forms.quad.size=Vector2(2,2)
	var key:=[c,edge,hole,face,star]
	if not finishes.has(key):
		var m:=ShaderMaterial.new()
		m.shader=Lumen
		m.set_shader_parameter("color",c)
		m.set_shader_parameter("inner",hole)
		m.set_shader_parameter("soft",edge)
		m.set_shader_parameter("face_camera",face)
		m.set_shader_parameter("sparkle",star)
		if face:m.render_priority=1
		finishes[key]=m
	var obj:=mesh(root,forms.quad if face else forms.plane,finishes[key],p,false)
	obj.scale=Vector3.ONE*r
	return obj
func shadow(root:Node,p:Vector3,r:=.86,alpha:=.29)->MeshInstance3D:
	return light(root,p+Vector3.UP*.04,r,Color(.113,.135,.184,alpha),.98,0.,false)
static func transform(p:Vector3,angle:float,s:float)->Transform3D:
	return Transform3D(Basis(Vector3.UP,angle).scaled(Vector3.ONE*s),p)
static func arc_rect(half:Vector2,radius:float,steps:=5,side_step:=6.)->PackedVector2Array:
	var out:=PackedVector2Array()
	var r:=clampf(radius,.013,minf(half.x,half.y)-.004)
	var corners:=[Vector2(1,1),Vector2(-1,1),Vector2(-1,-1),Vector2(1,-1)]
	for j in 4:
		var center:Vector2=corners[j]*(half-Vector2.ONE*r)
		for i in steps+1:
			var point:=center+Vector2.from_angle(PI*.5*(j+float(i)/steps))*r
			out.append(point)
			if i==steps:
				var span:Vector2=(corners[(j+1)%4]-corners[j])*(half-Vector2.ONE*r)
				var n:=ceili(span.length()/side_step)
				for k in range(1,n):out.append(point+span*(float(k)/n))
	return out

class Batch:
	var verts:=PackedVector3Array()
	var colors:=PackedColorArray()
	var normals:=PackedVector3Array()
	var indices:=PackedInt32Array()
	var uvs:=PackedVector2Array()
	func face(a:Vector3,b:Vector3,c:Vector3,col:Color,n:Vector3=Vector3.ZERO,d=null,end:Color=Color.TRANSPARENT):
		var i:=verts.size()
		var cross:=(b-a).cross(c-a)
		if cross.length_squared()<.0000000001:return
		var normal:=n.normalized() if not n.is_zero_approx() else cross.normalized()
		var rev:=cross.dot(normal)>0.
		var p:=col.srgb_to_linear()
		var q:=p if end.a==0 else end.srgb_to_linear()
		verts.append(a);verts.append(b);verts.append(c)
		normals.append(normal);normals.append(normal);normals.append(normal)
		colors.append(p);colors.append(p);colors.append(q)
		uvs.append(Vector2.ZERO);uvs.append(Vector2.RIGHT);uvs.append(Vector2.ONE)
		indices.append(i);indices.append(i+(2 if rev else 1));indices.append(i+(1 if rev else 2))
		if d!=null:
			verts.append(d);normals.append(normal);colors.append(q);uvs.append(Vector2.DOWN)
			indices.append(i);indices.append(i+(3 if rev else 2));indices.append(i+(2 if rev else 3))
	func quad(a:Vector3,b:Vector3,c:Vector3,d:Vector3,col:Color,n:=Vector3.UP):
		face(a,b,c,col,n,d)
	func prism(a:Vector3,b:Vector3,r:float,s:float,c:Color,n:=7,cap:=true):
		if a.distance_squared_to(b)<.000001:return
		var axis:=a.direction_to(b)
		var u:=(Vector3.RIGHT if absf(axis.x)<.8 else Vector3.UP).cross(axis).normalized()
		var v:=axis.cross(u)
		for i in n:
			var ang:=TAU*i/n
			var x:=cos(ang)*u+sin(ang)*v
			var y:=cos(ang+TAU/n)*u+sin(ang+TAU/n)*v
			var norm:=(x+y).normalized()+(r-s)*axis/a.distance_to(b)
			face(a+x*r,a+y*r,b+y*s,c,norm,(b+x*s) if s>.0001 else null,c.lightened(.037))
			if cap:
				if s>.0001:face(b,b+x*s,b+y*s,c,-(-axis))
				face(a,a+y*r,a+x*r,c,-axis)
	func block(p:Vector3,dim:Vector3,c:Color,rot:Basis=Basis.IDENTITY):
		var basis:=rot.scaled_local(dim*.5)
		for i in 3:
			var u:Vector3=basis[(i+1)%3]
			var v:Vector3=basis[(i+2)%3]
			for sign in [-1.,1.]:
				var n:Vector3=basis[i]*sign
				quad(p+n-u-v,p+n+u-v,p+n+u+v,p+n-u+v,c,n)
	func form()->ArrayMesh:
		var surf:=ArrayMesh.new()
		if indices.is_empty():return surf
		var a:=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=verts
		a[Mesh.ARRAY_COLOR]=colors
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_TEX_UV]=uvs
		a[Mesh.ARRAY_INDEX]=indices
		surf.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		return surf

