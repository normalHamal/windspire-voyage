## Confirm measurements on the live paired mesh. No renderer required.
extends SceneTree
const Citizen=preload("res://world/locals.gd")
const Wrinkle=preload("res://eyeline/fold.gd")
var checks:=0
var notes:=[]
var record:=[]
var output_dir:=""
func verify(q:bool,label:String):
 checks+=1
 if not q:
  notes.push_back(label)
  if notes.size()<6:push_error(label)
func _initialize():
 run.call_deferred()
func separation(a:Transform3D,b:Transform3D)->float:
 var m:=a.origin.distance_to(b.origin)
 for d in [Vector3(.064,.118,.09),Vector3(-.081,.072,-.091),Vector3(.0,.0,.077)]:
  m=maxf(m,(a*d).distance_to(b*d))
 return m
func inspect(key:String):
 var actor=Citizen.new()
 root.add_child(actor)
 verify(actor.setup(key,true),key+" setup")
 var rig:Skeleton3D=actor.rig
 var top:=rig.find_bone("head")
 var views:=Wrinkle.new()
 var l=rig.get_bone_global_rest(rig.find_bone("eye_l")).origin
 var r=rig.get_bone_global_rest(rig.find_bone("eye_r")).origin
 views.install(actor.model,l,r,.96)
 var layer=views.hair
 var target=views.target
 var source=views.source
 verify(views.count>0 and is_instance_valid(target),key+" resident independent")
 if key=="mu":
  verify(not layer.sample and not layer.mount,key+" keep shaved head")
  views.clear()
  actor.free()
  return
 verify(layer.sample!=null and layer.mount!=null,key+" active layer")
 if not layer.sample or not layer.mount:
  views.clear()
  actor.free()
  return
 var mount:MeshInstance3D=layer.mount
 var joint:int=mount.mesh.get_meta("head")
 verify(mount.get_node(mount.skeleton)==rig and mount.skin==target.skin and mount.skin.get_bind_name(joint)=="head",key+" shared head")
 verify(mount.mesh.get_surface_count()==1 and mount.material_override==layer.details and not mount.cast_shadow,key+" single companion surface")
 verify(mount.layers==target.layers,key+" camera layers")
 var hair=mount.mesh.surface_get_arrays(0)
 var snapshot=FileAccess.open(output_dir.path_join(key+".vertices"),FileAccess.WRITE)
 snapshot.store_buffer(hair[Mesh.ARRAY_VERTEX].to_byte_array())
 snapshot.close()
 var bone_ids:PackedInt32Array=hair[Mesh.ARRAY_BONES]
 var weights:PackedFloat32Array=hair[Mesh.ARRAY_WEIGHTS]
 var fixed:bool=true
 for n in hair[Mesh.ARRAY_VERTEX].size():
  if bone_ids[n*4]!=joint or weights[n*4]!=1. or weights[n*4+1]+weights[n*4+2]+weights[n*4+3]!=0.:fixed=false
 verify(fixed,key+" all hairs rigid")
 var hair_bind=mount.skin.get_bind_pose(joint)
 var native_bind=rig.get_bone_global_rest(top).affine_inverse()
 var veil:int=layer.cards
 verify(target.get_surface_override_material(veil)==layer.veil,key+" isolated card material")
 verify(target.get_surface_override_material(veil)!=target.mesh.surface_get_material(veil),key+" original material identity")
 var body=target.mesh.surface_get_arrays(layer.skin)
 var native=source.surface_get_arrays(layer.skin)
 verify(body[Mesh.ARRAY_COLOR]!=native[Mesh.ARRAY_COLOR],key+" contact light")
 for i in source.get_surface_count():
  var a=source.surface_get_arrays(i)
  var b=target.mesh.surface_get_arrays(i)
  # Repacking an ArrayMesh quantises normals and tangents. Compare those
  # two attributes with an unmodified round trip through the same encoder.
  var round_trip=ArrayMesh.new()
  round_trip.add_surface_from_arrays(source.surface_get_primitive_type(i),a)
  var encoded=round_trip.surface_get_arrays(0)
  for element in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_TEX_UV,Mesh.ARRAY_INDEX,Mesh.ARRAY_BONES]:
   verify(a[element]==b[element],key+" native shape "+str(i)+" / "+str(element))
  for element in [Mesh.ARRAY_NORMAL,Mesh.ARRAY_TANGENT]:
   verify(encoded[element]==b[element],key+" shading basis "+str(i)+" / "+str(element))
  if i!=layer.skin:verify(a[Mesh.ARRAY_COLOR]==b[Mesh.ARRAY_COLOR],key+" pigment")
  if i!=layer.cards:verify(a[Mesh.ARRAY_TEX_UV2]==b[Mesh.ARRAY_TEX_UV2],key+" native parameterisation")
  else:verify(b[Mesh.ARRAY_TEX_UV2]==layer.sample.get_meta("profile"),key+" gap map")
 var max_gap:=.0
 for i in 33:
  var t:=.971+i*.179
  actor.advance(.179,t,.43*cos(t*2.5),.1*sin(3.17*t),.45+.435*sin(t*2.21),.51+.474*cos(t*2.9))
  rig.force_update_all_bone_transforms()
  var pose:Transform3D=rig.get_bone_global_pose(top)
  var ideal:Transform3D=pose*native_bind
  var actual:Transform3D=pose*hair_bind
  var err:=separation(actual,ideal)
  max_gap=maxf(max_gap,err)
  verify(err<.000003,key+" frame "+str(i))
 verify(layer.sample.get_surface_count()==1,key+" validated mesh")
 var count:int=layer.sample.surface_get_array_index_len(0)/3
 var cost=layer.cost
 var detail:Vector3=layer.sample.get_meta("look")
 print(key," ",int(detail.z)," strands / ",count," tri / ",cost," us / mm ",max_gap*1000.)
 record.append({"key":key,"strands":int(detail.z),"triangles":count,"install_us":cost,"frame_error_mm":max_gap*1000.})
 var original=layer.under
 views.clear()
 verify(target.mesh==source and target.get_surface_override_material(veil)==original,key+" return")
 verify(not is_instance_valid(mount) and not layer.target and not layer.sample,key+" release")
 actor.free()
func run():
 var args=OS.get_cmdline_user_args()
 DirAccess.make_dir_recursive_absolute(args[0])
 output_dir=args[0]
 for key in Citizen.TRAITS.keys():
  if args.size()>1 and not key in args and not "all" in args:continue
  inspect(key)
 var out=FileAccess.open(args[0].path_join("fit.json"),FileAccess.WRITE)
 out.store_string(JSON.stringify({"checks":checks,"issues":notes,"details":record}," ",true,true))
 out.close()
 print("TRESSES ",checks," checks, ",notes.size()," issues")
 quit(0 if notes.is_empty() else 1)
