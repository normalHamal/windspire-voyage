## Localized normal blending on the baked nail rim. The contact silhouette
## and every weight, face and original colour remain on their authoring mesh.
extends RefCounted

static func soften(a:Array,skin:Skin):
 var b:PackedInt32Array=a[Mesh.ARRAY_BONES]
 var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
 var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
 var normal:PackedVector3Array=a[Mesh.ARRAY_NORMAL]
 var p:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
 if normal.size()!=p.size():return
 var joints:=PackedByteArray()
 joints.resize(skin.get_bind_count())
 for i in joints.size():
  var label:=String(skin.get_bind_name(i))
  if label.begins_with("index_") or label.begins_with("middle_") or label.begins_with("ring_") or label.begins_with("pinky_") or label.begins_with("thumb_"):
   joints[i]=1 if "_02_" in label or "_03_" in label else 0
 var focus:=PackedFloat32Array()
 focus.resize(p.size())
 var live:=0
 for j in b.size():
  if w[j]>.0 and joints[b[j]]:
   focus[j>>2]+=w[j]
   live+=1
 if live==0:return
 var arcs:=PackedInt32Array()
 for i in range(0,ix.size(),3):
  var a0:=ix[i]
  var a1:=ix[i+1]
  var a2:=ix[i+2]
  if focus[a0]+focus[a1]+focus[a2]==.0:continue
  arcs.append(a0);arcs.append(a1)
  arcs.append(a1);arcs.append(a2)
  arcs.append(a2);arcs.append(a0)
 for stage in 2:
  var blend:=normal.duplicate()
  for i in range(0,arcs.size(),2):
   var j:=arcs[i]
   var k:=arcs[i+1]
   var gain:=.88/(1.+154.*p[j].distance_to(p[k]))
   blend[j]+=gain*normal[k]
   blend[k]+=gain*normal[j]
  for j in normal.size():
   if focus[j]>.0:normal[j]=normal[j].lerp(blend[j].normalized(),.82*focus[j]).normalized()
 a[Mesh.ARRAY_NORMAL]=normal
