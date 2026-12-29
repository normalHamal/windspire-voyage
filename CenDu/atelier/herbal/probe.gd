extends SceneTree
const Herbs=preload("res://herbal/herbarium.gd")
const Field=preload("res://herbal/field.glb")
var checks=0
var errors=0
func verify(value:bool,caption:String):
 checks+=1
 if not value:
  printerr("FAILED ",caption)
  errors+=1
func inspect(id:String,mesh:ArrayMesh)->Dictionary:
 verify(mesh.get_surface_count()==1,"single surface "+id)
 var a=mesh.surface_get_arrays(0)
 var tri=a[Mesh.ARRAY_INDEX].size()/3
 var v:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var c:PackedColorArray=a[Mesh.ARRAY_COLOR]
 var uv:PackedVector2Array=a[Mesh.ARRAY_TEX_UV]
 var count={}
 var wrong:=0
 var peak:=.0
 var first:Color=c[0]
 for j in v.size():
  var kind:=roundi(.5*uv[j].y-.25)
  if kind<0 or kind>10:wrong+=1
  else:count[kind]=true
  var weight:=clampf(pow(maxf(.0,v[j].y-.011),1.343)*1.071,.0,1.)
  peak=maxf(peak,absf(c[j].a-weight))
 verify(wrong==0,"role "+id)
 verify(peak<.006,"wind "+id)
 verify(count.size()>3,"parts "+id)
 verify(7 in count,"root "+id)
 verify(mesh.get_aabb().position.y<0. and mesh.get_aabb().position.y>-.056,"ground "+id)
 print(id," tris ",tri," verts ",v.size()," organs ",count.keys()," pigment ",first," wind error ",peak)
 return {"triangles":tri,"vertices":v.size(),"organs":count.keys(),"wind_error":peak}
func _initialize():call_deferred("run")
func run():
 var d=OS.get_cmdline_user_args()[0]
 var stats={}
 verify(Herbs.ORDER.size()==7,"registry")
 verify(Herbs.craft("")==null,"unknown")
 verify(Herbs.focus("missing")==Vector3.ZERO,"fallback")
 for id in Herbs.ORDER:
  var spec=Herbs.craft(id)
  verify(spec!=null,id)
  if not spec:continue
  root.add_child(spec)
  var sample:=spec.get_node_or_null("BotanicalStudy") as MeshInstance3D
  verify(sample!=null,"child")
  verify(not spec.is_processing(),"inactive")
  verify(sample.mesh.get_aabb().grow(.008).has_point(Herbs.focus(id)),"point")
  var art=Herbs.entry(id)
  verify(art.size()==6 and art[5]=="" and len(art[0])>2,"layout")
  spec.pose(4.273)
  var phase:float=spec.leaf.get_shader_parameter("cycle")
  var other=Herbs.craft(id)
  other.pose(.0)
  verify(not is_same(other.leaf,spec.leaf),"private material")
  verify(is_same(other.sample.mesh,sample.mesh),"shared geometry")
  verify(is_equal_approx(spec.leaf.get_shader_parameter("cycle"),phase),"separate phase")
  spec.pose(12.273)
  verify(is_equal_approx(spec.leaf.get_shader_parameter("cycle"),phase),"loop")
  verify(Herbs.focus(id,12.273).is_equal_approx(Herbs.focus(id,4.273)),"tracking")
  verify(Herbs.focus(id,2.06).distance_to(Herbs.focus(id))<.056,"stability")
  stats["plate_"+id]=inspect(id,sample.mesh)
  other.free()
  spec.free()
 var field=Field.instantiate()
 var children=field.find_children("*","MeshInstance3D",true,false)
 verify(children.size()==14,"two maps")
 for n in children:
  stats[n.name]=inspect(n.name,n.mesh)
  verify(stats[n.name].triangles<=(490 if n.name.begins_with("thin") else 3100),"budget")
 field.free()
 var out=FileAccess.open(d+"/QA/readout.json",FileAccess.WRITE)
 out.store_string(JSON.stringify(stats," ",true))
 out.close()
 print("Herbarium assets ",checks," checks and ",errors," errors")
 quit(errors)

