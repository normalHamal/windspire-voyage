## Validate the native meshes and emit their actual vertices in XYZ metres
## for clearances.py. No save, scene or user installation is required.
extends SceneTree
const J=preload("res://core/journey.gd")
const Art=preload("res://world/brush.gd")
const Foot=preload("res://world/undercroft.gd")
const Escarp=preload("res://world/escarpment.gd")
const Hall=preload("res://world/citadel.gd")
const Glass=preload("res://artifacts/clerestory.gd")
const B=J.B

var output=""
var stream:FileAccess
var archive={"surfaces":[],"floors":[],"panes":[],"sleeves":[],"seams":[]}
var checks=0
var errors=0

func _initialize():start.call_deferred()

func verify(ok:bool,note:String):
 checks+=1
 if ok:return
 errors+=1
 if errors<8:print("FAIL ",note)

func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func write(a:PackedByteArray)->Array:
 var at=stream.get_position()
 stream.store_buffer(a)
 return [at,a.size()]

func stamp(mesh:Mesh,tag:String,tier:int)->Dictionary:
 var source=mesh.surface_get_arrays(0)
 var pos:PackedVector3Array=source[Mesh.ARRAY_VERTEX]
 var ids:PackedInt32Array=source[Mesh.ARRAY_INDEX]
 return {"tag":tag,"tier":tier,"p":write(pos.to_byte_array()),"i":write(ids.to_byte_array())}

func finish(sector:Node3D,tier:int):
 var nodes=sector.find_children("*","MeshInstance3D",true,false)
 var actual=0
 var primary=0
 verify(nodes.size()==8,"eight surfaces")
 for obj in nodes:
  var name0=String(sector.get_path_to(obj))
  verify(obj.global_transform==Transform3D.IDENTITY,"metre space")
  verify(obj.mesh.get_surface_count()==1,"one surface "+name0)
  verify(obj.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no shadow passes")
  var m:ShaderMaterial=obj.material_override
  var shader=m.shader.resource_path.get_file()
  verify(shader==("strata.gdshader" if name0.ends_with("Crag") else "antique.gdshader"),"shader identity")
  verify(obj.visibility_range_begin==(15. if name0=="Spandrels" else .0),"detail sampling")
  verify(obj.visibility_range_end==(44. if name0=="Datum" else .0),"visibility end")
  var entry=stamp(obj.mesh,name0,tier)
  var a=obj.mesh.surface_get_arrays(0)
  entry.normals=write(a[Mesh.ARRAY_NORMAL].to_byte_array())
  entry.uv=write(a[Mesh.ARRAY_TEX_UV].to_byte_array())
  entry.color=write(a[Mesh.ARRAY_COLOR].to_byte_array())
  entry.triangles=a[Mesh.ARRAY_INDEX].size()/3
  actual+=entry.triangles
  if obj.visibility_range_begin==.0:primary+=entry.triangles
  archive.surfaces.append(entry)
 print("TIER ",tier," primary ",primary," distant ",actual-primary," total ",actual)
 return actual

func floors(game):
 for f in game.land.islands+game.land.spans:
  var low=f.p-f.half
  var high=f.p+f.half
  if high.x<14.:continue
  var origin=B.v3(f.p,f.h) if f.has("h") else f.a
  var gradient=Vector2.ZERO if f.has("h") else f.axis*((f.b.y-f.a.y)/f.length)
  var height=origin.y-B.flat(origin).dot(gradient)
  if f.id=="lift":height=1.4
  archive.floors.append({"label":f.id,"bounds":[low.x,low.y,high.x,high.y],
   "plane":[gradient.x,gradient.y,height],"radius":f.r})
 for wall in game.land.castles:
  if wall.pos.x<20 or wall.k not in ["wall","roof","gallery"]:continue
  archive.sleeves.append([wall.k,xyz(wall.pos),xyz(wall.size)])

func panes():
 for i in 3:
  var model:Mesh=Glass._asset(Glass.GLASS[i])
  var old=stamp(model,Glass.GLASS[i],-1)
  var entries=[]
  for q in [0,2]:
   var design=Foot.new()
   design.tier=q
   design._jamb(Vector3.ZERO,Vector3.BACK,1.,i)
   var new_panel=stamp(design.tracery.form(),"distant",q)
   entries.append(new_panel)
  archive.panes.append([old,entries])

func footing(holder,art,game,q):
 var design=Foot.new()
 design.build(holder,game.land,q,art)
 var top=0
 var count=0
 for f in game.land.islands:
  if not Foot.use(f,game.land):continue
  verify(not Escarp.use(f,game.land),"independent sectors")
  count+=1
  var centers=design.seams[f.p]
  var ring=Art.arc_rect(f.half,f.r,5,4.4)
  var points=[]
  verify(ring.size()==centers.size(),"equal edge stations")
  for j in ring.size():
   var expected=B.v3(f.p,f.h)+B.v3(ring[j])
   verify(centers[j]==expected,"identical edge point")
   points.append(xyz(expected))
   top+=1
  if q==0:archive.seams.append(points)
 verify(count==6 and design.seams.size()==6,"six head courses")
 verify(design.panes==38,"same 38 outward facing tracery centres")
 verify(design.total==finish(design.overall,q),"all native triangles")
 print("SEATS ",count," non-duplicated perimeter vertices ",top)
 design.overall.free()

func start():
 var args=OS.get_cmdline_user_args()
 if args.size()!=1:quit(2);return
 output=args[0]
 DirAccess.make_dir_recursive_absolute(output)
 stream=FileAccess.open(output.path_join("vertices.bin"),FileAccess.WRITE)
 var art=Art.new()
 var game=J.new()
 var holder=Node3D.new()
 root.add_child(holder)
 floors(game)
 panes()
 for q in 3:footing(holder,art,game,q)
 var studio=J.new(2,J.Atlas.blank(true))
 var none=Foot.new()
 none.build(holder,studio.land,2,art)
 verify(holder.get_child_count()==0,"no building on custom islands")
 for f in studio.land.islands:verify(not Foot.use(f,studio.land),"studio shell intact")
 var hall=Hall.new()
 holder.add_child(hall)
 hall.build(art,game,2)
 var box=hall.cage.mesh.get_aabb()
 archive.cage=[xyz(box.position),xyz(box.end),xyz(hall.cage.global_position)]
 holder.free()
 stream.close()
 var manifest=FileAccess.open(output.path_join("manifest.json"),FileAccess.WRITE)
 manifest.store_string(JSON.stringify(archive,"  ",true,true)+"\n")
 manifest.close()
 print("FOOTING ",checks," checks ",errors," failures")
 quit(1 if errors else 0)

