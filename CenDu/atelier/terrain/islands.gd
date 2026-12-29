## Validate every quality tier, optionally save the high resolution render meshes.
## The same instances and materials are created during adventure startup.
extends SceneTree
const J=preload("res://core/journey.gd")
const B=J.B
const Atlas=preload("res://core/atlas.gd")
const Banks=preload("res://world/escarpment.gd")
const Grove=preload("res://nature/grove.gd")
const Brush=preload("res://world/brush.gd")
var errors:=0
var tests:=0
var counted:=0
var target:=""
var vault:FileAccess
var manifest:Dictionary={"maps":{},"grading":[],"bridges":[]}
var hash0:Dictionary={}

func check(ok:bool,detail:String):
 tests+=1
 if not ok:
  errors+=1
  if errors<11:printerr("FAIL ",detail)

func blocks(q)->Dictionary:
 var res={}
 for key in ["islands","spans","zones","walls","hazards","boxes","landmarks","props","machines","floor_cells","castles"]:
  res[key]=hash(q.get(key))
 return res
func _initialize():run.call_deferred()
func run():
 var game:=J.new()
 var land=game.land
 var args:=OS.get_cmdline_user_args()
 if not args.is_empty():
  target=args[0]
  vault=FileAccess.open(target+"/Islands.bin",FileAccess.WRITE)
 var fixed:=blocks(land)
 for id in [0,1,2,2]:
  var grove:=Grove.new()
  var terrain:=Banks.new()
  var parent:=Node3D.new()
  root.add_child(parent)
  parent.add_child(grove)
  grove.initialize(3329541)
  var rollback:int=grove.random.state
  var t:=Time.get_ticks_usec()
  terrain.build(parent,land,id,grove)
  var start_ms:=snappedf((Time.get_ticks_usec()-t)/1000.,.1)
  check(grove.random.state==rollback,"changed the woodland generator")
  check(fixed==blocks(land),"changed terrain data")
  check(terrain.records.size()==6,"incomplete apron")
  print("ESCARPMENT quality=",id," tris=",terrain.visible_faces," time=",start_ms," ms")
  var write:bool=id==2 and hash0.is_empty() and vault!=null
  var working_hash:Dictionary={}
  for site in land.islands:
   if site.id not in terrain.records:continue
   var name0:String=site.id
   var raw=terrain.records[name0]
   var source:MeshInstance3D=terrain.overall.get_node(name0.capitalize())
   var rim=Brush.arc_rect(site.half,site.r,5,4.4)
   var belt=terrain.rungs.size()
   var n:=0
   while n<raw.pos.size() and absf(raw.pos[n].y-site.h)<.00001:
    var probe:=B.flat(raw.pos[n])-Vector2(site.p)
    var distance:=1000.
    for j in rim.size():
     var hit:=Geometry2D.get_closest_point_to_segment(probe,rim[j],rim[(j+1)%rim.size()])
     distance=minf(distance,probe.distance_to(hit))
    check(distance<.00003,name0+" rim mismatch")
    n+=belt
   check(n/belt>=rim.size(),"walkable rim incomplete")
   if write:
    var contact:=[]
    for pt in rim:contact.append([pt.x+site.p.x,float(site.h),pt.y+site.p.y])
    manifest.maps[name0]={"name":Atlas.NAMES[name0],"at":[site.p.x,site.h,site.p.y],"loop":contact,"main":n,"columns":int(n/belt),"rings":belt,"parts":[]}
   inspect(source,name0,"Rocks",write,working_hash,land,site.h)
   for child in source.get_children():
    var label:="Bark" if child.name=="Exposed cedar roots" else "Vine"
    inspect(child,name0,label,write,working_hash,land,site.h)
  if id==2:
   if not hash0.is_empty():check(hash0==working_hash,"high quality replay changed geometry")
   else:hash0=working_hash
  if manifest.grading.size()<=id:manifest.grading.append(terrain.visible_faces)
  parent.free()
  await process_frame
 # The build island has a different authored footprint.
 var stub:=Grove.new()
 land.custom=true
 var other:=Banks.new()
 other.build(stub,land,2,stub)
 check(other.records.is_empty() and other.overall==null,"builder received story geometry")
 land.custom=false
 stub.free()
 if vault:
  for deck in land.spans:
   if deck.id not in ["haven","fen","kiln","bridge","keep"]:continue
   manifest.bridges.append({"id":deck.id,"a":[deck.a.x,deck.a.y,deck.a.z],"b":[deck.b.x,deck.b.y,deck.b.z],"w":deck.w})
  vault.close()
  var docs:=FileAccess.open(target+"/Islands.json",FileAccess.WRITE)
  docs.store_string(JSON.stringify(manifest," "))
  docs.close()
 print("ESCARPMENT ",tests," checks, ",counted," vertices, ",errors," failures")
 quit(1 if errors else 0)

func inspect(source:MeshInstance3D,key:String,part:String,write:bool,stamp:Dictionary,land:Atlas,altitude:float):
 var arrays:=source.mesh.surface_get_arrays(0)
 var p:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var colors:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
 var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
 var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var verified:=true
 var clear:=true
 for i in p.size():
  if not p[i].is_finite() or absf(normals[i].length()-1.)>.003 or not uv[i].is_finite():verified=false;break
  # Exclude the upper leaf tips and soft upright growth. A stone inside
  # the centre aisle must never extend up through a sloping bridge.
  if part!="Rocks" or colors[i].a>.17 or p[i].y<altitude-4.1:continue
  var pos:=B.flat(p[i])
  for bar in land.spans:
   var off:=pos-B.flat(bar.a)
   var s:=off.dot(bar.axis)
   if s<.003 or s>bar.length-.003 or absf(off.cross(bar.axis))>bar.w*.5-.13:continue
   if p[i].y>lerpf(bar.a.y,bar.b.y,s/bar.length)+.004:
    if clear:print("SHOULDER ",key," ",bar.id," ",p[i]," deck=",lerpf(bar.a.y,bar.b.y,s/bar.length))
    clear=false
 check(verified,"invalid vertex "+part+" "+key)
 check(clear,"bridge clearance "+key)
 check(p.size()==normals.size() and p.size()==uv.size() and p.size()==colors.size(),part+" attribute length")
 var small:=0
 var invalid:=0
 for j in range(0,indices.size(),3):
  var a:=indices[j]
  var b:=indices[j+1]
  var c:=indices[j+2]
  if mini(mini(a,b),c)<0 or maxi(maxi(a,b),c)>=p.size():
   invalid+=1
   continue
  if (p[b]-p[a]).cross(p[c]-p[a]).length_squared()<1.e-18:small+=1
 check(invalid==0,"indices "+part)
 check(small==0,"degenerate face %s on %s, count %d"%[part,key,small])
 counted+=p.size()
 var chunks=[p.to_byte_array(),normals.to_byte_array(),colors.to_byte_array(),uv.to_byte_array(),indices.to_byte_array()]
 stamp[key+"/"+part]=hash(chunks)
 if write:
  var start=vault.get_position()
  for row in chunks:vault.store_buffer(row)
  manifest.maps[key].parts.append({"name":part,"position":start,"vertices":p.size(),"indices":indices.size()})

