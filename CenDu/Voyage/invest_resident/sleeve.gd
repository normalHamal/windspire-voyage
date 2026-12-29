## Take the everyday tool out of the selected hand for the ceremony.
## Only disconnected islands with full weight on the wrist are set aside.
## No shared mesh, skin or actual village costume is edited.
extends RefCounted
const Finish=preload("res://invest_resident/finish.gd")
const Palm=preload("res://invest_resident/palm.gd")
const SIDES={"ling":"r","lu":"l","su":"l","chi":"l","ke":"r","lou":"l","yuan":"l"}
const NUMBER={"ling":150,"lu":716,"su":626,"chi":1988,"ke":2136,"lou":1536,"yuan":1508}

static func clear_tools(root:Node3D,person:String)->int:
 var removed:=0
 for part in root.find_children("*","MeshInstance3D",true,false):
  if not part.mesh is ArrayMesh or not part.skin:continue
  var mesh:ArrayMesh=part.mesh
  var skin:Skin=part.skin
  var palm:=-1
  for j in skin.get_bind_count():
   if skin.get_bind_name(j)=="hand_"+str(SIDES[person]):
    palm=j
    break
  if palm<0:continue
  var alt:=ArrayMesh.new()
  alt.resource_name=mesh.resource_name
  var hand:=[]
  for i in mesh.get_surface_count():
   var a:=mesh.surface_get_arrays(i)
   var ix:PackedInt32Array=a[Mesh.ARRAY_INDEX]
   if ix.is_empty():continue
   var b:PackedInt32Array=a[Mesh.ARRAY_BONES]
   var w:PackedFloat32Array=a[Mesh.ARRAY_WEIGHTS]
   var prop:=PackedByteArray()
   prop.resize(a[Mesh.ARRAY_VERTEX].size())
   var found:=false
   for j in b.size():
    if b[j]==palm and w[j]>.99995:
     prop[j>>2]=1
     found=true
   if found:
    # Keep every part of the palm sharing an edge with another joint.
    var growing:=true
    while growing:
     growing=false
     for j in range(0,ix.size(),3):
      var p:=ix[j]
      var q:=ix[j+1]
      var r:=ix[j+2]
      var n:=prop[p]+prop[q]+prop[r]
      if n==0 or n==3:continue
      prop[p]=0
      prop[q]=0
      prop[r]=0
      growing=true
    var count:=0
    var length:=ix.size()
    for j in range(0,length,3):
     if prop[ix[j]]:
      removed+=1
      continue
     for k in 3:ix[count+k]=ix[j+k]
     count+=3
    if not count:continue
    ix.resize(count)
    a[Mesh.ARRAY_INDEX]=ix
   Finish.soften(a,skin)
   var mat:=mesh.surface_get_material(i)
   if mat and mat.resource_name=="Journey | Soft":hand=Palm.chart(a,skin,person)
   var target:=alt.get_surface_count()
   alt.add_surface_from_arrays(mesh.surface_get_primitive_type(i),a)
   if mat:alt.surface_set_material(target,mat.duplicate(false))
  Palm.add(alt,hand)
  part.mesh=alt
 return removed

