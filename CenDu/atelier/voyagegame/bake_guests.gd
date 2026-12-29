## Freeze the actual plated costumes in each resident's natural quiet stance.
## The three distance levels share one vertex buffer and one material. No
## skinning upload or individual image files are needed in the landscape.
## Invoke through atelier/voyagegame/build_byways.py after Godot --import.
extends SceneTree
const Locals=preload("res://world/locals.gd")
const Surface=preload("res://world/performer.gd")
const Visitors=preload("res://core/visitors.gd")
const DEST="res://assets/lod/"
var totals=[0,0,0,0]
var linear:=false
var reducer:=""
var transaction:=""
var coverage:=PackedFloat32Array()
const TILE=192
const FOLIO=DEST+"portrait_sheet.res"
var sheet:Image
var faces:={}
func portrait_slot(key:String,part:String,tex:Image)->int:
 var slot:=14 if part=="Iris" else Visitors.ORDER.find(key)
 if faces.has(slot):return slot
 if not tex or tex.is_empty():return -1
 var small=tex.duplicate() as Image
 small.resize(TILE,TILE,Image.INTERPOLATE_LANCZOS)
 small.convert(Image.FORMAT_RGB8)
 sheet.blit_rect(small,Rect2i(0,0,TILE,TILE),Vector2i(slot%4,slot/4)*TILE)
 faces[slot]=true
 return slot

var verbose:=false
var errors:=0
var images:={}
const KEEP={
 "Complexion":[1580,946,595],
 "Iris":[141,84,47],
 "Hair cards":[700,501,366],
 "Journey | Roots":[660,406,273],
 "Journey | Soft":[1170,738,531],
 "Journey | Leather":[1240,858,671],
 "Journey | Cloth":[2920,1780,1390],
 "Journey | Metal":[1176,716,526],
 "Journey | Jewels":[86,58,32]
}

func _initialize():bake.call_deferred()
func bake():
 reducer=OS.get_environment("VOYAGE_MESH_COMPILER")
 if not reducer.is_absolute_path() or not FileAccess.file_exists(reducer):
  printerr("Run atelier/voyagegame/build_byways.py with the Godot editor available.")
  quit(1)
  return
 transaction=OS.get_cache_dir().path_join("Byways_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 var tags=OS.get_cmdline_user_args()
 if tags.size()>int("--verbose" in tags) and ResourceLoader.exists(FOLIO):
  sheet=(load(FOLIO) as Image).duplicate()
  sheet.clear_mipmaps()
 else:
  if tags.size()>int("--verbose" in tags) and tags.size()-int("--verbose" in tags)!=Visitors.ORDER.size():
   printerr("Bake all fourteen profiles once before rebuilding individual people.")
   quit(1)
   return
  sheet=Image.create(TILE*4,TILE*4,false,Image.FORMAT_RGB8)
  sheet.fill(Color("b2a497"))
 verbose="--verbose" in tags
 var count=0
 linear=RenderingServer.get_current_rendering_method()!="gl_compatibility"
 for key in Visitors.ORDER:
  if tags.size()>int(verbose) and key not in tags:continue
  clear()
  var pawn:=Locals.new()
  root.add_child(pawn)
  if not pawn.setup(key):printerr("Missing ",key);errors+=1
  else:
   var time:float=fposmod(1.12-pawn.offset,3.786+sin(pawn.offset)*.59)/sqrt(pawn.pace)
   pawn.advance(.0,time,.0,-.048,.0,.0)
   pawn.rig.force_update_all_bone_transforms()
   if write(key,pawn):count+=1
   else:errors+=1
  pawn.free()
  await process_frame
 clear()
 if count==Visitors.ORDER.size() and faces.size()!=Visitors.ORDER.size()+1:errors+=1
 if count>0 and errors==0:
  sheet.generate_mipmaps()
  if ResourceSaver.save(sheet,FOLIO,ResourceSaver.FLAG_COMPRESS)!=OK:errors+=1
 for extension in [".in",".out"]:
  if FileAccess.file_exists(transaction+extension):DirAccess.remove_absolute(transaction+extension)
 print("CROWD ",count," single-material people, triangles ",totals,", ",errors," failures")
 quit(int(errors!=0))
func clear():
 images.clear()
 Surface._surfaces.clear()
 Surface._shared.clear()
 Surface._looks.clear()
func palette(texture:Texture2D)->Image:
 if texture==null:return null
 if images.has(texture):return images[texture]
 var source:=texture.get_image()
 if source==null or source.is_empty():return null
 if source.is_compressed():source.decompress()
 source.clear_mipmaps()
 if source.get_width()>256:source.resize(256,256,Image.INTERPOLATE_LANCZOS)
 images[texture]=source
 return source
func at(paint:Image,uv:Vector2)->Color:
 if not paint:return Color.WHITE
 var pixel:Vector2=(uv-uv.floor())*Vector2(paint.get_size())
 return paint.get_pixel(clampi(int(pixel.x),0,paint.get_width()-1),clampi(int(pixel.y),0,paint.get_height()-1))
func category(mat:Material)->String:
 for prefix in KEEP:
  if mat.resource_name.begins_with(prefix):return prefix
 return "Journey | Soft"
func compile(baked:Array,mesh:Mesh)->Array:
 var f=FileAccess.open(transaction+".in",FileAccess.WRITE)
 if not f:return []
 f.store_32(baked.size())
 for i in baked.size():
  var part:=category(mesh.surface_get_material(i))
  var data=baked[i]
  var count:int=data[Mesh.ARRAY_INDEX].size()/3
  for q in KEEP[part]:f.store_32(mini(q,count))
  f.store_32(data[Mesh.ARRAY_VERTEX].size())
  f.store_32(data[Mesh.ARRAY_INDEX].size()/3)
  f.store_32(1 if part in ["Complexion","Iris"] else (2 if part=="Hair cards" else 0))
  for channel in [Mesh.ARRAY_VERTEX,Mesh.ARRAY_NORMAL,Mesh.ARRAY_COLOR,Mesh.ARRAY_INDEX]:
   f.store_buffer(data[channel].to_byte_array())
 f.close()
 var out=[]
 if OS.execute(reducer,[transaction+".in",transaction+".out"],out,true)!=0:
  printerr("Index reducer failed ",out)
  return []
 var bands=[]
 f=FileAccess.open(transaction+".out",FileAccess.READ)
 if not f:return []
 for i in baked.size():
  var sets=[]
  for j in 3:
   var n=f.get_32()
   if n<0 or n%3!=0 or n>baked[i][Mesh.ARRAY_INDEX].size():return []
   var t=f.get_buffer(n*4).to_int32_array()
   if n!=t.size():return []
   sets.append(t)
  bands.append(sets)
 coverage=f.get_buffer(12).to_float32_array()
 if coverage.size()!=3 or f.get_position()!=f.get_length():return []
 f.close()
 return bands
func write(key:String,pawn:Locals)->bool:
 var actor:MeshInstance3D=pawn.find_children("*","MeshInstance3D",true,false)[0]
 var mesh:ArrayMesh=actor.mesh
 var spine:Array[Transform3D]=[]
 var skin=actor.skin
 for i in skin.get_bind_count():
  var bind=pawn.rig.find_bone(skin.get_bind_name(i))
  if bind<0:bind=skin.get_bind_bone(i)
  if bind<0:return false
  spine.append(pawn.rig.get_bone_global_pose(bind)*skin.get_bind_pose(i))
 var baked:=[]
 var original=0
 var seen=[]
 for i in mesh.get_surface_count():
  var mat=mesh.surface_get_material(i) as StandardMaterial3D
  if not mat:return false
  var part=category(mat)
  var source=mesh.surface_get_arrays(i)
  var verts:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
  var norms:PackedVector3Array=source[Mesh.ARRAY_NORMAL]
  var colors:PackedColorArray=source[Mesh.ARRAY_COLOR]
  var coords:PackedVector2Array=source[Mesh.ARRAY_TEX_UV] if source[Mesh.ARRAY_TEX_UV]!=null else PackedVector2Array()
  var weights:PackedFloat32Array=source[Mesh.ARRAY_WEIGHTS]
  var bones:PackedInt32Array=source[Mesh.ARRAY_BONES]
  var tex:=palette(mat.albedo_texture)
  var rough:=palette(mat.roughness_texture)
  var tile:=portrait_slot(key,part,tex) if part in ["Complexion","Iris"] else -1
  if not tex and mat.albedo_texture!=null:return false
  if weights.size()!=verts.size()*4 or bones.size()!=weights.size():return false
  var packed:=PackedVector2Array()
  packed.resize(verts.size())
  for j in verts.size():
   var pos:=Vector3.ZERO
   var normal:=Vector3.ZERO
   for slot in range(j*4,j*4+4):
    if weights[slot]<=.0:continue
    var transform:Transform3D=spine[bones[slot]]
    pos+=(transform*verts[j])*weights[slot]
    normal+=(transform.basis*norms[j])*weights[slot]
   if not pos.is_finite() or not normal.is_finite():return false
   verts[j]=pos
   norms[j]=normal.normalized()
   var cv=colors[j].linear_to_srgb() if linear else colors[j]
   var dye=mat.albedo_color
   var uv=coords[j] if j<coords.size() else Vector2.ZERO
   var sample=at(tex,uv)
   if part=="Hair cards":
    # Hair cards have transparent boundaries. The strand color is
    # represented by the pigment inside the cards, never by black edges.
    sample=Color(.73,.69,.652,1.)
   if not part=="Iris" and mat.vertex_color_use_as_albedo:dye*=cv
   if tile<0:dye*=sample
   dye.a=clampf(mat.metallic_specular,.08,.44)
   colors[j]=dye
   if tile>=0:
    # The forehead, lips and dark pupils survive projection into a
    # ten-pixel face through the same UV as the full bust.
    var pt=(Vector2(tile%4,tile/4)*TILE+Vector2.ONE*1.5+uv.clamp(Vector2.ZERO,Vector2.ONE)*(TILE-3))/(TILE*4.)
    packed[j]=Vector2(-1.-pt.x,pt.y)
   else:
    var rm:float=at(rough,uv).g
    packed[j]=Vector2(clampf(mat.roughness*rm,.24,.899),mat.metallic)
  var result=[]
  result.resize(Mesh.ARRAY_MAX)
  result[Mesh.ARRAY_VERTEX]=verts
  result[Mesh.ARRAY_NORMAL]=norms
  result[Mesh.ARRAY_COLOR]=colors
  result[Mesh.ARRAY_TEX_UV]=packed
  result[Mesh.ARRAY_INDEX]=source[Mesh.ARRAY_INDEX]
  baked.append(result)
  var source_count=mesh.surface_get_array_index_len(i)
  original+=source_count/3
  seen.append(source_count)
 var combinations=compile(baked,mesh)
 if combinations.is_empty():return false
 var vertices:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var tints:=PackedColorArray()
 var properties:=PackedVector2Array()
 var variants=[PackedInt32Array(),PackedInt32Array(),PackedInt32Array()]
 for i in baked.size():
  var part=category(mesh.surface_get_material(i))
  var src=baked[i]
  var levels=combinations[i]
  if verbose:
   var counts=[]
   for table in levels:counts.append(table.size()/3)
   print(part," ",counts)
  var reduced=PackedInt32Array()
  reduced.resize(src[Mesh.ARRAY_VERTEX].size())
  reduced.fill(-1)
  for band in 3:
   var chosen=levels[band]
   var ids=PackedInt32Array()
   ids.resize(chosen.size())
   for n in ids.size():
    var idx=chosen[n]
    if reduced[idx]<0:
     reduced[idx]=vertices.size()
     vertices.append(src[Mesh.ARRAY_VERTEX][idx])
     normals.append(src[Mesh.ARRAY_NORMAL][idx])
     tints.append(src[Mesh.ARRAY_COLOR][idx])
     properties.append(src[Mesh.ARRAY_TEX_UV][idx])
    ids[n]=reduced[idx]
   variants[band].append_array(ids)
 var lists:={}
 if variants[1].size()<variants[0].size():lists[.038]=variants[1]
 if variants[2].size()<variants[1].size():lists[.091]=variants[2]
 var data=[]
 data.resize(Mesh.ARRAY_MAX)
 data[Mesh.ARRAY_VERTEX]=vertices
 data[Mesh.ARRAY_NORMAL]=normals
 data[Mesh.ARRAY_COLOR]=tints
 data[Mesh.ARRAY_TEX_UV]=properties
 data[Mesh.ARRAY_INDEX]=variants[0]
 var surface:=ArrayMesh.new()
 surface.resource_name="Market | "+key
 surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,data,[],lists)
 var counts=[original]
 for level in variants:counts.append(level.size()/3)
 surface.set_meta("tiers",counts)
 surface.set_meta("worst_iou",coverage)
 surface.set_meta("signature",String(actor.name))
 surface.set_meta("source_counts",seen)
 if surface.get_surface_count()!=1 or surface.get_aabb().size.y<1.58:return false
 var code=ResourceSaver.save(surface,DEST+"guest_"+key+".res",ResourceSaver.FLAG_COMPRESS)
 if code!=OK:return false
 for i in 4:totals[i]+=counts[i]
 print("GUEST ",key," ",vertices.size()," vertices ",counts," silhouette ",coverage)
 return true
