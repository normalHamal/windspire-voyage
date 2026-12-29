extends RefCounted
## data.x/y/z is a vent in the current island's space, data.w scales its plume.
static func install(parent:Node3D,ports:Array,low:=false)->ShaderMaterial:
	var mat:=ShaderMaterial.new()
	mat.shader=preload("res://shaders/vapour.gdshader")
	if ports.is_empty():return mat
	var shape:=QuadMesh.new()
	shape.size=Vector2.ONE
	var mesh:=MultiMesh.new()
	mesh.transform_format=MultiMesh.TRANSFORM_3D
	mesh.use_custom_data=true
	mesh.mesh=shape
	var density:=5 if low else 9
	mesh.instance_count=density*ports.size()
	var range0:=AABB()
	for i in ports.size():
		var p:Vector4=ports[i]
		var a:=Vector3(p.x,p.y,p.z)
		var extent:=AABB(a+Vector3(-8.6,-2.4,-5.8)*p.w,Vector3(14.1,13.7,11.6)*p.w)
		range0=extent if not i else range0.merge(extent)
		for j in density:
			var k:=i*density+j
			mesh.set_instance_custom_data(k,Color(fposmod(float(k)*.46227+.247,1.),float(j)/density,0.,1.))
			mesh.set_instance_transform(k,Transform3D(Basis.from_scale(Vector3.ONE*p.w),a))
	var node:=MultiMeshInstance3D.new()
	node.name="Thermals"
	node.multimesh=mesh
	node.material_override=mat
	node.custom_aabb=range0
	node.visibility_range_end=47. if low else 79.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return mat

