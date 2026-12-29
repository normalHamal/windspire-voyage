## The Blender decimator and Godot normal/tangent generation need not retain
## the index order of the interchange file. Recover the active vertex order.
extends SceneTree
const Citizen=preload("res://world/locals.gd")
func _initialize():
 run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var dir=args[0]
 DirAccess.make_dir_recursive_absolute(dir)
 var tally=0
 for key in Citizen.TRAITS.keys():
  if args.size()>1 and not key in args and not "all" in args:continue
  var resident=Citizen.new()
  root.add_child(resident)
  assert(resident.setup(key,true))
  var done:=0
  for m in resident.model.find_children("*","MeshInstance3D",true,false):
   if not m.mesh or not "Bells |" in m.mesh.resource_name:continue
   var mesh:ArrayMesh=m.mesh
   var id:int=resident.rig.find_bone("head")
   var head:Transform3D=resident.rig.get_bone_global_rest(id)
   var v:Vector3=resident.rig.get_bone_global_pose(id).origin
   print(key," ",mesh.resource_name," ",m.skeleton," bind ",head.origin," pose ",v)
   var h=FileAccess.open(dir.path_join(key+".rig"),FileAccess.WRITE)
   for axis in [head.basis.x,head.basis.y,head.basis.z,head.origin]:
    for i in 3:h.store_double(axis[i])
   var bind:Skin=m.skin
   var held:=-1
   for j in bind.get_bind_count():
    if bind.get_bind_name(j)=="head":held=j
   assert(held>=0)
   h.store_32(held)
   h.close()
   for i in mesh.get_surface_count():
    var mat=mesh.surface_get_material(i)
    if not mat:continue
    var name=mat.resource_name
    if not name=="Hair cards | Silk" and not name.begins_with("Complexion |"):continue
    var tag=("veil" if name=="Hair cards | Silk" else "skin")
    var a=mesh.surface_get_arrays(i)
    var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
    var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
    var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
    var out=FileAccess.open(dir.path_join(key+"_"+tag+".raw"),FileAccess.WRITE)
    assert(uv.size()==p.size() and c.size()==p.size())
    out.store_32(p.size())
    out.store_buffer(p.to_byte_array())
    out.store_buffer(uv.to_byte_array())
    out.store_buffer(c.to_byte_array())
    out.close()
    print("  ",name," ",p.size()," tangents ",a[Mesh.ARRAY_TANGENT].size() if a[Mesh.ARRAY_TANGENT] else 0," uv2 ",a[Mesh.ARRAY_TEX_UV2].size() if a[Mesh.ARRAY_TEX_UV2] else 0)
    done+=1
  assert(done==2)
  resident.free()
  tally+=1
 print("Measured ",tally," pairs.")
 quit()
