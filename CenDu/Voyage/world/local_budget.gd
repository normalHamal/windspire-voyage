## A three-level bystander. Close-up uses the complete animated mesh. At
## street distance a smaller mesh references the very same rig and materials.
## Distant bystanders use Puppet's one-draw standing pose.
extends RefCounted
const Stream=preload("res://world/joint_stream.gd")
const Eyes=preload("res://world/iris.gd")
const Performer=preload("res://world/performer.gd")
var stream:=Stream.new()
var actor:Node3D
var body:MeshInstance3D
var original:ArrayMesh
var compact:ArrayMesh
var current:=-1
var nearest:=false

func bind(root:Node3D,id:String):
 actor=root
 var actors=root.find_children("*","MeshInstance3D",true,false)
 if actors.size()!=1:return
 body=actors[0]
 original=body.mesh as ArrayMesh
 var path="res://assets/lod/local_"+id+".res"
 if not original or not ResourceLoader.exists(path):return
 var level=load(path) as ArrayMesh
 if not level or level.get_meta("signature","")!=String(body.name):return
 var counts=level.get_meta("source_counts",[])
 if counts.size()!=original.get_surface_count():return
 for i in counts.size():
  if counts[i]!=original.surface_get_array_index_len(i):return
 compact=Performer.mesh_for(level,0)
 if not compact.surface_get_material(0):
  for i in counts.size():compact.surface_set_material(i,original.surface_get_material(i))
 body.extra_cull_margin=.71

func attend(square_distance:float,level:int):
 var range_m:float=[6.35,4.813,3.597][level]
 var ready=not compact or square_distance<=(range_m+(.683 if nearest else .0))**2
 var selected=0 if ready else 1
 var native=ready and level==0
 var key=selected+(2 if native else 0)
 if current==key:return
 nearest=ready
 stream.restore()
 if is_instance_valid(body) and original:
  for i in body.mesh.get_surface_count():body.set_surface_override_material(i,null)
  body.mesh=original if ready else compact
 if native or not stream.install(actor):Eyes.coat(actor)
 current=key

func update():
 stream.upload()

