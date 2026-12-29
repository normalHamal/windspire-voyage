## Skeleton and skin records for the in-engine grip comparison.
extends SceneTree
var names:Array=[]
var links:Array=[]
var s:Skeleton3D
func frame(t:Transform3D)->Array:
 return [t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z,t.origin.x,t.origin.y,t.origin.z]

func chunk(file:FileAccess,a:PackedByteArray)->Array:
 var start:=file.get_position()
 file.store_buffer(a)
 return [start,a.size()]

func descriptor(ob:MeshInstance3D,q:int,raw:FileAccess)->Dictionary:
 var m:Mesh=ob.mesh
 var surf:=m.surface_get_arrays(q)
 var mat:=m.surface_get_material(q)
 var src:=mat.resource_name if mat else ""
 var title:=String(ob.name)
 var d:={"name":title,"mesh":m.resource_name,"surface":q,"material":src}
 d.vertices=chunk(raw,surf[Mesh.ARRAY_VERTEX].to_byte_array())
 if surf[Mesh.ARRAY_INDEX]!=null:d.triangles=chunk(raw,surf[Mesh.ARRAY_INDEX].to_byte_array())
 else:d.triangles=[0,0]
 if ob.skin and surf[Mesh.ARRAY_BONES]!=null:
  d.bones=chunk(raw,surf[Mesh.ARRAY_BONES].to_byte_array())
  d.weights=chunk(raw,surf[Mesh.ARRAY_WEIGHTS].to_byte_array())
  d.bind=[]
  for i in ob.skin.get_bind_count():
   var id:=ob.skin.get_bind_bone(i)
   if id<0:id=s.find_bone(ob.skin.get_bind_name(i))
   assert(id>=0)
   d.bind.append([id,frame(ob.skin.get_bind_pose(i))])
 else:
  if not ob in links:links.append(ob)
  d.rigid=s.get_bone_count()+links.find(ob)
 return d

