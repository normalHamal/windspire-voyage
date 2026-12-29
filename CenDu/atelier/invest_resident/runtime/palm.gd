## Project the five independent anatomical charts on each bare hand, without
## affecting facial skin, lashes or clothing that share the original material.
extends RefCounted
const Guides=preload("res://invest_resident/charts.gd")
const Albedo=preload("res://invest_resident/hands.png")
const Relief=preload("res://invest_resident/cuticle.gdshader")
const MaterialName:="Grantor | Fingers"

static func chart(a:Array,skin:Skin,key:String)->Array:
 if not Guides.REGIONS.has(key):return []
 var guides={}
 var palm:Dictionary={}
 for j in skin.get_bind_count():
  var name:=String(skin.get_bind_name(j))
  if name in ["hand_l","hand_r"]:palm[j]=true
  var parts:=name.split("_")
  if parts.size()!=3:continue
  var limb:=parts[0]+"_"+parts[2]
  if Guides.REGIONS[key].has(limb):
   guides[j]=Guides.REGIONS[key][limb]
   palm[j]=true
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var b:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var active:=PackedByteArray()
 var uv:=PackedVector2Array()
 var fade:=PackedVector2Array()
 active.resize(p.size())
 uv.resize(p.size())
 fade.resize(p.size())
 var touched:=0
 for i in p.size():
  var id:=-1
  var strength:=.0
  for j in range(i*4,i*4+4):
   if w[j]>strength:
    strength=w[j]
    id=b[j]
  if not palm.has(id):continue
  active[i]=1
  uv[i]=Vector2(.5,1.)
  if not guides.has(id):continue
  var frame:Array=guides[id]
  var v:=Vector4(p[i].x,p[i].y,p[i].z,1.)
  var u:=v.dot(frame[0])
  var t:=v.dot(frame[1])
  var dorsal:=v.dot(frame[2])
  uv[i]=Vector2(u,clampf(t,.0,1.))
  fade[i]=Vector2(clampf(dorsal,-.35,1.25),1.-smoothstep(.644,.98,t))
  touched+=1
 if touched==0:return []
 var hand:=PackedInt32Array()
 var n:=0
 for j in range(0,ix.size(),3):
  var x:=ix[j]
  var y:=ix[j+1]
  var z:=ix[j+2]
  if active[x] and active[y] and active[z]:
   hand.append(x)
   hand.append(y)
   hand.append(z)
  else:
   ix[n]=x
   ix[n+1]=y
   ix[n+2]=z
   n+=3
 if hand.is_empty() or n<3:return []
 ix.resize(n)
 var piece:=a.duplicate(false)
 a[Mesh.ARRAY_INDEX]=ix
 piece[Mesh.ARRAY_INDEX]=hand
 piece[Mesh.ARRAY_TEX_UV]=uv
 piece[Mesh.ARRAY_TEX_UV2]=fade
 return piece

static func add(target:ArrayMesh,piece:Array):
 if piece.is_empty():return
 var coat:=ShaderMaterial.new()
 coat.resource_name=MaterialName
 coat.shader=Relief
 coat.set_shader_parameter("chart",Albedo)
 target.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,piece)
 target.surface_set_material(target.get_surface_count()-1,coat)
