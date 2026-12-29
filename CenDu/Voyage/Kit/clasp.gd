## A shield has a fixed boss, a braided handle and two hinged steel bridges.
## Keep all original topology, colour, UVs and materials. The bracket pivots
## inside the shell without rotating the guard or changing its rim clearance.
extends RefCounted
# Triangle ranges on the two authored discs. Replaced art falls back intact.
const LAYOUT={
 "Shield":[4598,3618,3690,3410],
 "Mirror":[2682,1702,8026,7746]}
const HILT=[["Voyage | Steel",800],["Voyage | Wire",256],["Voyage | Hide",2188]]
const SOCKET=.116
const FEATHER=.055
static var shelves:Dictionary={}
static var arrows:Dictionary={}
var grip:MeshInstance3D
var braces:Array[MeshInstance3D]=[]

# Preserve the fork and the entire shaft. Moving both bindings with the three
# fletches leaves space to draw and release with a gloved hand.
static func arrow(source:ArrayMesh)->ArrayMesh:
 if arrows.has(source):return arrows[source]
 var result:=ArrayMesh.new()
 result.resource_name=source.resource_name
 for id in source.get_surface_count():
  var a:=source.surface_get_arrays(id)
  var mat:=source.surface_get_material(id)
  if mat and mat.resource_name=="Voyage | Cord":
   var vertices:PackedVector3Array=a[Mesh.ARRAY_VERTEX]
   for k in vertices.size():
    if vertices[k].y>.018 and vertices[k].y<.173:vertices[k].y+=FEATHER
   a[Mesh.ARRAY_VERTEX]=vertices
  result.add_surface_from_arrays(source.surface_get_primitive_type(id),a)
  result.surface_set_material(id,mat)
 arrows[source]=result
 return result

static func _add(mesh:ArrayMesh,data:Array,triangles:PackedInt32Array,mat:Material,compact:bool):
 var row:=data.duplicate(false)
 if compact:
  var lo:=triangles[0]
  var hi:=lo
  for k in triangles:
   lo=mini(lo,k)
   hi=maxi(hi,k)
  for k in triangles.size():triangles[k]-=lo
  for j in Mesh.ARRAY_INDEX:
   if row[j]==null:continue
   var size:=4 if j==Mesh.ARRAY_TANGENT else 1
   row[j]=row[j].slice(lo*size,(hi+1)*size)
 row[Mesh.ARRAY_INDEX]=triangles
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,row)
 mesh.surface_set_material(mesh.get_surface_count()-1,mat)

static func _take(source:ArrayMesh,tag:String)->Array:
 if shelves.has(source):return shelves[source]
 if source.get_surface_count()!=6 or tag not in LAYOUT:return []
 var spec:Array=LAYOUT[tag]
 var counts:=[spec[0],spec[2],2660]
 var start:=[spec[1],spec[3],0]
 var surfaces:=[1,2,4]
 for j in 3:
  var id:int=surfaces[j]
  var check:=source.surface_get_material(id)
  if not check or check.resource_name!=HILT[j][0] or source.surface_get_array_index_len(id)!=counts[j]*3:return []
 var body:=ArrayMesh.new()
 var inner:=ArrayMesh.new()
 var span0:=ArrayMesh.new()
 var span1:=ArrayMesh.new()
 body.resource_name=source.resource_name
 inner.resource_name="Swivel | Braided hide"
 for id in source.get_surface_count():
  var row:=source.surface_get_arrays(id)
  var mat:=source.surface_get_material(id)
  if tag=="Shield" and id==1:
   # The original iron boss has a hidden half-sphere below the wooden
   # panel. Shallow the socket inside the shield, keeping the outer dome.
   var points:PackedVector3Array=row[Mesh.ARRAY_VERTEX]
   for k in points.size():
    var v:=points[k]
    if v.z>.063 and v.z<.129:
     var cup:=Vector3(v.x/.112,v.y/.112,(v.z-.129)/.064)
     if absf(cup.length_squared()-1.)<.00042:points[k].z=.129+cup.z*.020
   row[Mesh.ARRAY_VERTEX]=points
  var j:=surfaces.find(id)
  if j==-1:
   body.add_surface_from_arrays(source.surface_get_primitive_type(id),row)
   body.surface_set_material(id,mat)
   continue
  var begin:int=3*start[j]
  var end:int=begin+3*HILT[j][1]
  var ix:PackedInt32Array=row[Mesh.ARRAY_INDEX]
  _add(body,row,ix.slice(0,begin)+ix.slice(end),mat,false)
  var part:=ix.slice(begin,end)
  if j==0:
   # Original rails terminate in fixed shoes on the shield back.
   _add(span0,row,part.slice(248*3,388*3),mat,true)
   _add(span1,row,part.slice(524*3,664*3),mat,true)
   part=part.slice(0,248*3)+part.slice(388*3,524*3)+part.slice(664*3)
  _add(inner,row,part,mat,true)
 var out:=[body,inner,span0,span1]
 shelves[source]=out
 return out

func _part(parent:MeshInstance3D,m:ArrayMesh,title:String)->MeshInstance3D:
 var obj:=MeshInstance3D.new()
 obj.name=title
 obj.mesh=m
 obj.layers=parent.layers
 obj.cast_shadow=parent.cast_shadow
 parent.add_child(obj)
 return obj

func mount(ob:MeshInstance3D,tag:String):
 var pack:=_take(ob.mesh,tag)
 if pack.is_empty():return
 ob.mesh=pack[0]
 grip=_part(ob,pack[1],"WrappedGrip")
 braces.append(_part(ob,pack[2],"LowerHinge"))
 braces.append(_part(ob,pack[3],"UpperHinge"))

func swing(axis:Vector3):
 if not grip:return
 axis=axis.normalized()
 var rot:=Basis(Quaternion(Vector3.UP,axis))
 # The short telescoping pommels retract as the sleeve folds flat.
 var k:=1.-.172*smoothstep(.69,.978,absf(axis.z))
 grip.basis=rot.scaled_local(Vector3(.967,k,.967))
 for j in 2:
  var side:=-1. if j==0 else 1.
  var plate:=Vector3(.0,side*.144,.112)
  var rest:=Vector3(.0,side*SOCKET,.0)-plate
  var reach:=axis*(side*SOCKET*k)-plate
  var rot0:=Basis(Quaternion(rest.normalized(),reach.normalized()))
  # Axial stretch between the two pins. The section stays circular.
  var extension:=reach.length()/rest.length()-1.
  var n:=rest.normalized()
  var basis:=Basis.IDENTITY
  basis.y+=n*(n.y*extension)
  basis.z+=n*(n.z*extension)
  basis=rot0*basis
  braces[j].transform=Transform3D(basis,plate-basis*plate)
