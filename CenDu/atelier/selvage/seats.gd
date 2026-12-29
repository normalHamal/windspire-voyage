## Read the actual surfaces that the campaign uses in split-screen, with
## the two hairstyles. No display or saved game is needed for this check.
extends SceneTree
const Actor=preload("res://assets/CD.glb")
const Style=preload("res://hairpin/mount.gd")
const LOW="res://assets/lod/"
func _initialize():
 var dest=OS.get_cmdline_user_args()[0]
 var actor=Actor.instantiate()
 var indices:Dictionary={}
 var list:Array=[]
 var file:=FileAccess.open(dest+".bin",FileAccess.WRITE)
 for node in actor.find_children("*","MeshInstance3D",true,false):
  var key=String(node.name).split("|")[-1].strip_edges().split(" ")[0].to_lower()
  if not key in ["clothing","skin","hair"]:continue
  var binds:=[]
  for i in node.skin.get_bind_count():binds.append(str(node.skin.get_bind_name(i)))
  indices[key]=binds
  for level in [0,1,2]:
   var mesh:ArrayMesh=node.mesh if level==0 else load(LOW+key+"_"+str(level)+".res")
   if key=="hair" and level>0:
    mesh=preload("res://hairpin/fuyun.gd").mount(node.mesh,level)
    write_mesh(mesh,null,key,level,file,list)
   else:write_mesh(mesh,node.mesh,key,level,file,list)
   if key=="hair":write_mesh(Style.mount(node.mesh,level),null,"guyan",level,file,list)
 file.close()
 actor.free()
 var header:=FileAccess.open(dest+".json",FileAccess.WRITE)
 header.store_string(JSON.stringify({"names":indices,"surfaces":list}))
 header.close()
 print("READ ",list.size()," surfaces, ",indices.keys())
 quit(0 if indices.size()==3 else 1)
func write_mesh(mesh:ArrayMesh,base,tag:String,level:int,file:FileAccess,list:Array):
 for i in mesh.get_surface_count():
  var a=mesh.surface_get_arrays(i)
  var z=mesh if base==null else base
  var s=z.surface_get_material(i)
  var pos:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
  var ids:PackedInt32Array=a[Mesh.ARRAY_BONES]
  var ws:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
  var tri:PackedInt32Array=a[Mesh.ARRAY_INDEX]
  if tri.is_empty():
   for j in pos.size():tri.append(j)
  assert(ws.size()==4*pos.size() and ids.size()==ws.size() and tri.size()%3==0)
  list.append([tag,level,s.resource_name if s else "",file.get_position(),pos.size(),tri.size()])
  file.store_buffer(pos.to_byte_array())
  file.store_buffer(ids.to_byte_array())
  file.store_buffer(ws.to_byte_array())
  file.store_buffer(tri.to_byte_array())
