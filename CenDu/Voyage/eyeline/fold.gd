## Give the outer part of the eyelid the falloff of the adjacent tissue.
## The original surface and its bind pose remain available for every world
## and split-screen camera. There is no duplicate draw, following or skin bake.
extends RefCounted
var source:ArrayMesh
var target:MeshInstance3D
var count:=0
var cost:=0
var hair:=preload("res://tresses/tresses.gd").new()

func swap(mesh:ArrayMesh):
 var paint:Array[Material]=[]
 for surface in target.mesh.get_surface_count():
  paint.append(target.get_surface_override_material(surface))
 target.mesh=mesh
 for surface in paint.size():
  if paint[surface]:target.set_surface_override_material(surface,paint[surface])

func clear():
 hair.clear()
 if is_instance_valid(target) and source:swap(source)
 source=null
 target=null
 count=0

func install(actor:Node3D,first:Vector3,second:Vector3,amount:float):
 clear()
 var since:=Time.get_ticks_usec()
 for child in actor.find_children("*","MeshInstance3D",true,false):
  if not child.mesh is ArrayMesh or not child.skin:continue
  if not "Bells |" in child.mesh.resource_name:continue
  var skin:Skin=child.skin
  var use:Dictionary={}
  for i in skin.get_bind_count():use[String(skin.get_bind_name(i))]=i
  if not use.has_all(["head","lid_upper_l","lid_upper_r","lid_lower_l","lid_lower_r"]):continue
  var centre:=(first+second)*.5
  var radius:=first.x-centre.x
  var skull:int=use.head
  var high:=Vector2i(use.lid_upper_l,use.lid_upper_r)
  var low:=Vector2i(use.lid_lower_l,use.lid_lower_r)
  target=child
  source=target.mesh
  hair.open(target)
  var stage:=ArrayMesh.new()
  stage.resource_name=source.resource_name
  for surface in source.get_surface_count():
   var material=source.surface_get_material(surface)
   var arrays=source.surface_get_arrays(surface)
   var name:String=material.resource_name if material else ""
   if name.begins_with("Complexion |") or name in ["Journey | Soft","Journey | Roots"]:
    var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var bones:PackedInt32Array=arrays[Mesh.ARRAY_BONES]
    var w:PackedFloat32Array=arrays[Mesh.ARRAY_WEIGHTS]
    for j in p.size():
     var site:=p[j]-centre
     if site.z<.004 or absf(site.y-.001)>.0084:continue
     var x:=absf(site.x)-radius
     if x<.0077 or x>.0188:continue
     var side:=0 if site.x>.0 else 1
     var base:=-1
     var upper:=-1
     var lower:=-1
     for slot in 4:
      var q:=j*4+slot
      var bone:=bones[q]
      if bone==skull:base=q
      elif bone==high[side]:upper=q
      elif bone==low[side]:lower=q
     if base<0 or (upper<0 and lower<0):continue
     var taper:=smoothstep(.0077,.01265,x)*(1.-smoothstep(.0141,.0188,x))
     taper*=1.-smoothstep(.00471,.0084,absf(site.y-.001))
     taper*=amount*smoothstep(.004,.007,site.z)
     for edge in [upper,lower]:
      if edge<0:continue
      var gain:=w[base]*taper*smoothstep(.0,.31,w[edge])
      if gain<.000025:continue
      w[base]-=gain
      w[edge]+=gain
      count+=1
    arrays[Mesh.ARRAY_WEIGHTS]=w
   hair.paint(surface,arrays)
   stage.add_surface_from_arrays(source.surface_get_primitive_type(surface),arrays)
   stage.surface_set_material(surface,material)
  if count>0:
   swap(stage)
   hair.attach()
  cost=Time.get_ticks_usec()-since
  return

