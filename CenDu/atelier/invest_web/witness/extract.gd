## Export the actor after setup. This captures the runtime hand atlas,
## split contact patches, reweighted canthi and the extra flyaway meshes.
## Diagnostic files only. No imported or original resources are modified.
extends SceneTree
const Actor=preload("res://invest_resident/grantor.gd")
const RATE=120
const COUNT=11*RATE+1
var start:=0

func _initialize():
 call_deferred("capture")

static func vec(x):
 match typeof(x):
  TYPE_COLOR:return [x.r,x.g,x.b,x.a]
  TYPE_VECTOR4:return [x.x,x.y,x.z,x.w]
  TYPE_VECTOR3:return [x.x,x.y,x.z]
  TYPE_TRANSFORM3D:return [x.basis.x.x,x.basis.x.y,x.basis.x.z,x.basis.y.x,x.basis.y.y,x.basis.y.z,x.basis.z.x,x.basis.z.y,x.basis.z.z,x.origin.x,x.origin.y,x.origin.z]
  _:return x

static func describe(material:Material)->Dictionary:
 var p:={"name":material.resource_name}
 if material is StandardMaterial3D:
  var m:=material as StandardMaterial3D
  p['albedo']=vec(m.albedo_color)
  p['roughness']=m.roughness
  p['specular']=m.metallic_specular
  p['metalness']=m.metallic
  p['two']=m.cull_mode==BaseMaterial3D.CULL_DISABLED
  p['tint']=m.vertex_color_use_as_albedo
  p['uv_scale']=vec(m.uv1_scale)
  p['normal_scale']=m.normal_scale
  if m.albedo_texture:p["image"]=[m.albedo_texture.get_width(),m.albedo_texture.get_height()]
 if material is ShaderMaterial:
  var m:=material as ShaderMaterial
  p['shader']=m.shader.resource_path.get_file().get_basename()
  for param in ["pigment","spacing","arc_top","move_top","bend_top","arc_low","move_low","bend_low","onset","shine","dye","tone","strength"]:
   var value=m.get_shader_parameter(param)
   if value!=null:p[param]=vec(value)
 return p

func mesh_data(w:Actor,file:FileAccess,doc:Dictionary):
 var mask=["position","normal","tangent","color","uv","uv2","","","","","bone","weight","index"]
 var sk:=w.sk
 doc["rig"]=[]
 for j in sk.get_bone_count():
  doc["rig"].append({"label":String(sk.get_bone_name(j)),"parent":sk.get_bone_parent(j),"rest":vec(sk.get_bone_global_rest(j)),"scale":vec(sk.get_bone_pose_scale(j))})
 doc["surfaces"]=[]
 var previous:=[]
 for child in w.actor.find_children("*","MeshInstance3D",true,false):
  if not child.is_visible_in_tree():continue
  var binding:=[]
  var skin=child.skin as Skin
  for i in skin.get_bind_count():
   var idx:=sk.find_bone(skin.get_bind_name(i))
   if idx<0:idx=skin.get_bind_bone(i)
   assert(idx>=0 and idx<sk.get_bone_count())
   binding.append(idx)
   var pose:=skin.get_bind_pose(i)
   var old=doc.rig[idx].get("inverse",null)
   if old==null:
    doc.rig[idx].inverse=vec(pose)
   else:
    assert(old==vec(pose))
  if previous:assert(previous==binding)
  previous=binding
  doc["binding"]=binding
  var mesh=child.mesh as ArrayMesh
  for j in mesh.get_surface_count():
   var material:=child.get_active_material(j) as Material
   var d:=describe(material)
   var arrays=mesh.surface_get_arrays(j)
   var section:={}
   var v:int=arrays[Mesh.ARRAY_VERTEX].size()
   var f:=0
   for n in arrays.size():
    if arrays[n]==null:continue
    assert(not mask[n].is_empty())
    var b:PackedByteArray=arrays[n].to_byte_array()
    section[mask[n]]=[file.get_position(),b.size()]
    file.store_buffer(b)
    if n==Mesh.ARRAY_INDEX:f=int(arrays[n].size()/3.)
   doc.surfaces.append({"material":d,"attributes":section,"count":v,"triangles":f})
   print("  ",v," ",f," ",d.name," ",d.get("shader","")," ",section.keys())
 for joint in doc.rig:assert(joint.has("inverse"))

func motion(w:Actor,file:FileAccess,doc:Dictionary):
 var sk:=w.sk
 var error:=.0
 var eye:=w.gaze
 var m:=eye.pupil.glasses[0][4] as ShaderMaterial
 doc["root"]=vec(sk.global_transform)
 doc["socket"]=vec(eye.socket)
 doc["dome"]=[vec(eye.chart[3]*.001),vec(eye.chart[4]*.001)]
 doc["rate"]=RATE
 doc["frames"]=COUNT
 doc["poses"]=file.get_position()
 for i in COUNT:
  w.seek(float(i)/RATE)
  var row:=PackedFloat32Array()
  for j in sk.get_bone_count():
   var p:=sk.get_bone_pose_position(j)
   var q:=sk.get_bone_pose_rotation(j).normalized()
   var scale:=sk.get_bone_pose_scale(j)
   var fixed:Array=doc.rig[j].scale
   error=maxf(error,scale.distance_to(Vector3(fixed[0],fixed[1],fixed[2])))
   row.append(p.x);row.append(p.y);row.append(p.z)
   row.append(q.x);row.append(q.y);row.append(q.z);row.append(q.w)
  for a in ["lid_flex","response","dome_l","dome_r","to_socket"]:
   row.append_array(PackedFloat32Array(vec(m.get_shader_parameter(a))))
  for x in w.eyes():row.append_array(PackedFloat32Array(vec(x)))
  file.store_buffer(row.to_byte_array())
 doc["scale_error"]=error
 assert(error<.000003)

func actor_card(folder:String,key:String)->bool:
 var w:=Actor.new()
 root.add_child(w)
 if not w.setup(key):
  push_error("Could not load "+key)
  return false
 var absolute:=folder.path_join(key)
 var out=FileAccess.open(absolute+".raw",FileAccess.WRITE)
 var doc={"region":key,"resident":w.role,"srgb":RenderingServer.get_current_rendering_method()=="gl_compatibility"}
 mesh_data(w,out,doc)
 motion(w,out,doc)
 doc["bytes"]=out.get_position()
 out.close()
 var data=FileAccess.open(absolute+".json",FileAccess.WRITE)
 data.store_string(JSON.stringify(doc,"  ",true,true)+"\n")
 data.close()
 print("EXPORT ",key," ",w.role," hdr ",doc.srgb," bound ",w.sk.get_bone_count()," size ",doc.bytes," scale err ",doc.scale_error," time ",Time.get_ticks_msec()-start)
 w.clear()
 w.free()
 return true

func capture():
 var args:=OS.get_cmdline_user_args()
 var folder:=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 start=Time.get_ticks_msec()
 for i in range(1,args.size()):
  if not actor_card(folder,args[i]):
   quit(1);return
 quit(0)
