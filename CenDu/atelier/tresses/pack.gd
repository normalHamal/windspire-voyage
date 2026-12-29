## Store in compressed .res files while keeping skinned coordinates native.
## Do not set ARRAY_FLAG_COMPRESS_ATTRIBUTES on skinned surfaces in the GL
## renderer. Test the actual deformed silhouette with study.gd register.
## No scripts, textures, skeletons or dynamic dependencies are embedded.
extends SceneTree
func _initialize():
 var args=OS.get_cmdline_user_args()
 assert(args.size()>=2)
 var base:String=args[0]
 var dest:String=args[1]
 DirAccess.make_dir_recursive_absolute(dest)
 var count:=0
 var weight:=0
 for leaf in DirAccess.get_files_at(base):
  if not leaf.ends_with(".bundle"):continue
  var key:String=leaf.get_basename()
  if args.size()>2 and not key in args and not "all" in args:continue
  var input=FileAccess.open(base.path_join(leaf),FileAccess.READ)
  assert(input and input.get_32()==0x54524553)
  var n:=input.get_32()
  var m:=input.get_32()
  var cards:=input.get_32()
  var occlusion:=input.get_32()
  var skin_samples:=input.get_32()
  var card_samples:=input.get_32()
  var size=Vector2i(input.get_32(),input.get_32())
  var pigment=Color(input.get_float(),input.get_float(),input.get_float())
  var style=Vector3(input.get_float(),input.get_float(),input.get_float())
  var head:=input.get_32()
  var data=[]
  data.resize(Mesh.ARRAY_MAX)
  data[Mesh.ARRAY_VERTEX]=vec3(input,n)
  data[Mesh.ARRAY_NORMAL]=vec3(input,n)
  data[Mesh.ARRAY_TANGENT]=input.get_buffer(n*16).to_float32_array()
  data[Mesh.ARRAY_TEX_UV]=vec2(input,n)
  data[Mesh.ARRAY_COLOR]=colours(input,n)
  data[Mesh.ARRAY_INDEX]=input.get_buffer(m*4).to_int32_array()
  var bones:=PackedInt32Array()
  var weights:=PackedFloat32Array()
  bones.resize(n*4)
  weights.resize(n*4)
  for i in n:
   bones[4*i]=head
   weights[4*i]=1.
  data[Mesh.ARRAY_WEIGHTS]=weights
  data[Mesh.ARRAY_BONES]=bones
  var result:=ArrayMesh.new()
  result.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data)
  result.resource_name="Tresses | "+key
  result.set_meta("head",head)
  result.set_meta("silk",pigment)
  result.set_meta("look",style)
  result.set_meta("original_count",size)
  result.set_meta("profile",vec2(input,cards))
  result.set_meta("contact",vec2(input,occlusion))
  result.set_meta("skin",vec4(input,skin_samples))
  result.set_meta("cards",vec4(input,card_samples))
  assert(input.get_position()==input.get_length())
  input.close()
  var file=dest.path_join(key+".res")
  var err=ResourceSaver.save(result,file,ResourceSaver.FLAG_COMPRESS)
  assert(err==OK)
  var reopened=ResourceLoader.load(file,"ArrayMesh",ResourceLoader.CACHE_MODE_IGNORE) as ArrayMesh
  assert(reopened and reopened.get_surface_count()==1)
  var decoded=reopened.surface_get_arrays(0)
  var p:PackedVector3Array=decoded[Mesh.ARRAY_VERTEX]
  var old:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var delta:=.0
  for i in p.size():delta=maxf(delta,p[i].distance_to(old[i]))
  assert(delta<.000012)
  assert(decoded[Mesh.ARRAY_INDEX]==data[Mesh.ARRAY_INDEX])
  assert(decoded[Mesh.ARRAY_WEIGHTS]==weights and decoded[Mesh.ARRAY_BONES]==bones)
  for tag in ["original_count","profile","contact","skin","cards"]:
   assert(reopened.get_meta(tag)==result.get_meta(tag))
  var size_on_disk:int=FileAccess.open(file,FileAccess.READ).get_length()
  print(key," / ",n," vertices / ",m/3," faces / ",size_on_disk," B / ",snappedf(delta*1000000.,.001)," micrometres")
  weight+=size_on_disk
  count+=1
 print("PACKED ",count," layers in ",weight," bytes.")
 quit()
func vec2(f:FileAccess,n:int)->PackedVector2Array:
 var v:=PackedVector2Array()
 v.resize(n)
 var a=f.get_buffer(n*8).to_float32_array()
 for i in n:v[i]=Vector2(a[i*2],a[i*2+1])
 return v
func vec3(f:FileAccess,n:int)->PackedVector3Array:
 var v:=PackedVector3Array()
 v.resize(n)
 var a=f.get_buffer(n*12).to_float32_array()
 for i in n:v[i]=Vector3(a[i*3],a[i*3+1],a[i*3+2])
 return v
func vec4(f:FileAccess,n:int)->PackedVector4Array:
 var v:=PackedVector4Array()
 v.resize(n)
 var a=f.get_buffer(n*16).to_float32_array()
 for i in n:v[i]=Vector4(a[i*4],a[i*4+1],a[i*4+2],a[i*4+3])
 return v
func colours(f:FileAccess,n:int)->PackedColorArray:
 var v:=PackedColorArray()
 v.resize(n)
 var a=f.get_buffer(n*16).to_float32_array()
 for i in n:v[i]=Color(a[i*4],a[i*4+1],a[i*4+2],a[i*4+3])
 return v
