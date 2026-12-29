## Exercise both geometry sources, all material slots and switching at runtime.
extends SceneTree
const Field=preload("res://world/playfield.gd")
const Stream=preload("res://world/joint_stream.gd")
const F=Field.J.Fighter
var errors=0
var checks=0
var close_triangles=0
var street_triangles=0
func check(ok:bool,message:String):
 checks+=1
 if not ok:
  errors+=1
  if errors<10:printerr("FAIL ",message)
func _initialize():run.call_deferred()
func run():
 var g=Field.J.new()
 var art=Field.Art.new()
 var count=0
 for d in g.land.townsfolk:
  var p=F.new().setup_villager(d)
  var pawn=Field.Puppet.new()
  root.add_child(pawn)
  pawn.build(art,p)
  count+=1
  for level in [2,1,0,1]:
   for distance in [9.,6.,2.,6.9,12.,19.]:
    var far=distance>16.
    var stopped=pawn.reduced(far,distance*distance,level)
    check(pawn.local_ready,"pose unavailable "+d.id)
    check(stopped==far,"distant "+d.id)
    var budget=pawn.local_costume
    if stopped:
     check(not pawn.local_actor.visible,"far actor still present "+d.id)
     continue
    pawn.gesture=.6
    pawn.tick(.04,.808+distance)
    check(pawn.local_actor.visible and not pawn.silhouette.visible,"double "+d.id)
    check(budget.compact!=null,"compact "+d.id)
    if distance==9.:check(not budget.nearest,"LOD "+d.id)
    if distance==2.:check(budget.nearest,"full "+d.id)
    check(budget.stream.active==(Stream.allowed() and (level>0 or not budget.nearest)),"stream "+d.id)
    check(budget.body.mesh.get_surface_count()==budget.original.get_surface_count(),"material count "+d.id)
    for i in budget.body.mesh.get_surface_count():
     var m=budget.body.get_active_material(i)
     check(m!=null,"material "+d.id+" "+str(i))
     var n=budget.body.mesh.surface_get_array_index_len(i)
     check(n>0,"geometry "+d.id)
     if budget.nearest:
      check(n==budget.original.surface_get_array_index_len(i),"full triangles "+d.id)
     else:
      check(n==budget.compact.surface_get_array_index_len(i),"compact triangles "+d.id)
  for i in pawn.local_costume.original.get_surface_count():
   close_triangles+=pawn.local_costume.original.surface_get_array_index_len(i)/3
   street_triangles+=pawn.local_costume.compact.surface_get_array_index_len(i)/3
  pawn.queue_free()
  await process_frame
 await process_frame
 print("RESIDENTS ",count," people, stream ",Stream.allowed(),", ",checks," checks, ",errors," failures, close ",close_triangles," street ",street_triangles)
 quit(0 if errors==0 and count==14 else 1)
