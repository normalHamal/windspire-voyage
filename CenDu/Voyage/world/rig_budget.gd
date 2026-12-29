## The portrait, solo, and couch layouts have different screen-space budgets.
## Lower levels keep exactly the bind vertices selected at authoring time. The original
## materials and skin remain shared. If upstream geometry changes, prefer the full mesh.
extends RefCounted
const Eyes=preload("res://world/iris.gd")
const Performer=preload("res://world/performer.gd")
var parts:Dictionary={}
var fittings:=preload("res://world/fittings.gd").new()
var stream:=preload("res://world/joint_stream.gd").new()
const Hairpin=preload("res://hairpin/mount.gd")
const COIFFURES=["拂云","归雁"]
static var style:=0
var applied:=-1
var current:=-1
var index=0
var root:Node3D
const FOLDER="res://assets/lod/"
static func grade(quality:int,seats:int)->int:
 if seats>2 or quality==0:return 2
 if seats==2 or quality==1:return 1
 return 0
func bind(model:Node3D,seat:int,level:int):
 root=model
 index=maxi(0,seat)
 for obj in root.find_children("*","MeshInstance3D",true,false):
  if "Sleet" in obj.name or not obj.mesh is ArrayMesh:continue
  parts[obj]=obj.mesh
 install(level)
func install(level:int):
 if level==current and style==applied:return
 # At portrait resolution the iris response and all non-hair surfaces can
 # stay untouched during a restyle, including a change of illumination.
 var hair_only:=level==0 and current==0
 if not hair_only:stream.restore()
 for obj in parts:
  if hair_only and not "Hair and" in obj.name:continue
  var src:ArrayMesh=parts[obj]
  var small=src
  if style==1 and "Hair and" in obj.name:
   small=Hairpin.mount(src,level)
  elif level>0 and "Hair and" in obj.name:
   small=preload("res://hairpin/fuyun.gd").mount(src,level)
  elif level>0:
   var key=String(obj.name).split("|")[-1].strip_edges().split(" ")[0].to_lower()
   var path=FOLDER+key+"_"+str(level)+".res"
   if ResourceLoader.exists(path):
    var mesh:=load(path) as ArrayMesh
    if mesh and mesh.get_meta("signature","")==String(obj.name):
     var counts=mesh.get_meta("source_counts",[])
     var valid=counts.size()==src.get_surface_count()
     if valid:
      for j in counts.size():
       if counts[j]!=src.surface_get_array_index_len(j):
        valid=false
        break
     if valid:
      if not mesh.surface_get_material(0):
       for j in counts.size():mesh.surface_set_material(j,src.surface_get_material(j))
      small=mesh
  obj.mesh=small
  if obj.has_meta("prepared"):obj.remove_meta("prepared")
 Performer.prepare(root,index)
 fittings.bind(root)
 if not hair_only and (level==0 or not stream.install(root)):Eyes.coat(root)
 current=level
 applied=style

