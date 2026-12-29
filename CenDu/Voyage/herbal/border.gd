## Permanent roadside growth. A single, shared root for all split-screen
## views. Session terrain, player cells and all RNG streams remain read-only.
extends Node3D
const Atlas=preload("res://core/atlas.gd")
const B=preload("res://core/book.gd")
const Beds=preload("res://herbal/beds.gd")
const Notes=preload("res://herbal/register.gd")
const Veil=preload("res://herbal/pigment.gdshader")
const Field=preload("res://herbal/field.glb")
var rows:Array=[]
var leaf:ShaderMaterial
var capacity:=0

func _layer(terrain:Atlas,at:Vector2)->float:
 # Flower feet meet the actual painted rim. User floors are evaluated only
 # by reserve(), so deleting a tile reveals the same original growth.
 var level:=terrain.base_height(at)
 for i in range(terrain.zones.size()-1,-1,-1):
  if Atlas.in_rect(at,terrain.zones[i]):
   level+=.019+minf(.022,i*.0011)
   break
 return level-.0026

func _batch(mesh:Mesh,row:Dictionary,layer:String,begin:float,stop:float):
 var total:int=row.stems.size()
 var data:=MultiMesh.new()
 data.transform_format=MultiMesh.TRANSFORM_3D
 data.mesh=mesh
 data.instance_count=total
 data.visible_instance_count=0
 var node:=MultiMeshInstance3D.new()
 node.name="Sprig_"+row.id+"_"+layer
 node.multimesh=data
 node.material_override=leaf
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 # A shared, wind-expanded box guarantees matching distance decisions for
 # the two versions of a bed, even when players cover individual roots.
 node.custom_aabb=row.bounds
 node.lod_bias=3.71
 node.visibility_range_begin=begin
 node.visibility_range_end=stop
 row.layers.append(node)
 add_child(node)

func setup(terrain:Atlas,detail:int,seats:int):
 if terrain.custom or leaf!=null:return
 name="WildHerbs"
 leaf=ShaderMaterial.new()
 leaf.shader=Veil
 leaf.set_shader_parameter("roadside",true)
 leaf.set_shader_parameter("strength",.931)
 var pool:={}
 var donor:=Field.instantiate()
 for part in donor.find_children("*","MeshInstance3D",true,false):pool[str(part.name)]=part.mesh
 donor.free()
 var light:=detail==0 or seats>=3
 var reach:=float(21. if detail==0 else (25. if seats>=3 else (31. if detail==1 else 37.)))
 var full:=float(11.3 if detail==1 or seats==2 else 15.1)
 for bed in Beds.BEDS:
  var id:String="herb_"+bed[0]
  var row:={"id":bed[1],"kind":id,"layers":[],"stems":[],"mask":-1}
  var body:Mesh=pool[id]
  var thin:Mesh=pool["thin_"+bed[0]]
  var local:=thin.get_aabb().merge(body.get_aabb())
  var area:=AABB()
  for source:Vector4 in bed[2]:
   if light and source.w<.614:continue
   var at:=Vector2(source.x,source.y)
   var origin:=Vector3(at.x,_layer(terrain,at),at.y)
   var frame:=Basis(Vector3.UP,deg_to_rad(source.z))
   var fall:=sin(at.x*.916+at.y*2.26)
   var lean:=Basis(Vector3.FORWARD,.047*fall)
   var proportion:=Vector3(1.+.074*fall,1.,1.-.037*fall)*source.w
   var tr:=Transform3D(lean*frame*Basis.from_scale(proportion),origin)
   var margin:float=Notes.BOUNDS[id].x*source.w*1.083+.083
   var box:AABB=tr*local
   area=area.merge(box) if not row.stems.is_empty() else box
   row.stems.append({"pose":tr,"p":at,"r":margin})
   capacity+=1
  if row.stems.is_empty():continue
  row.bounds=area.grow(.113)
  var fine:=full
  if light:
   # The visibility distance is measured from the centre of the entire
   # group. Cover even its outlying members when inspected up close.
   var centre:=area.get_center()
   fine=6.723
   for stem in row.stems:
    fine=maxf(fine,centre.distance_to(stem.pose.origin)+1.074)
  # Visibility ranges include both endpoints. Use adjacent float32 values
  # at the transition to keep exactly one draw on the boundary.
  var bits=PackedFloat32Array([fine]).to_byte_array().to_int32_array()
  bits[0]+=1
  var twig_start:=bits.to_byte_array().to_float32_array()[0]
  _batch(body,row,"flower",.0,fine)
  _batch(thin,row,"twig",twig_start,reach)
  rows.append(row)

static func _shields(parts:Array)->Array:
 var list:=[]
 for d in parts:
  var p:=Vector2(d.x,d.z)
  var k:String=d.k
  var rad:=1.029
  if d.type=="object":
   if k==B.Hall.KEY:rad=3.969
   elif k in B.KEEP or k in B.Market.BODY:
    for pier in Atlas.masonry(k,p,float(d.get("rot",0))*PI*.5):
     list.append(Rect2(pier.p-pier.half,pier.half*2.).grow(.146))
   elif k=="arch":
    var a:=float(d.get("rot",0))*PI*.5
    var axis:=Vector2(cos(a),-sin(a))*3.25*B.scale_of(k)
    for d0 in [-1.,1.]:list.append(Rect2(p+axis*d0,Vector2.ZERO).grow(.957*B.scale_of(k)))
   elif k in ["axe","hammer"]:rad=4.594
   elif k=="spawn":rad=1.743
  list.append(Rect2(p,Vector2.ZERO).grow(rad))
 return list

func reserve(parts:Array):
 var free:=_shields(parts)
 for row in rows:
  var mask:=0
  for i in row.stems.size():
   var stem:Dictionary=row.stems[i]
   for rect:Rect2 in free:
    if rect.grow(stem.r).has_point(stem.p):
     mask|=1<<i
     break
  if mask==row.mask:continue
  row.mask=mask
  var n:=0
  for i in row.stems.size():
   if (mask&(1<<i))!=0:continue
   for layer in row.layers:layer.multimesh.set_instance_transform(n,row.stems[i].pose)
   n+=1
  for layer in row.layers:
   layer.multimesh.visible_instance_count=n
   layer.visible=n>0

func pose(seconds:float):
 if leaf!=null:leaf.set_shader_parameter("cycle",fposmod(seconds,8.)*(TAU/8.))


