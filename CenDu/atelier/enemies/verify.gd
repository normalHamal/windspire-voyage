## Run as a SceneTree script in an isolated import of the Voyage project.
extends SceneTree
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
const Brush=preload("res://world/brush.gd")
const Puppet=preload("res://world/puppet.gd")
const MOVES={"guard":"chop","elite":"cleave","boss":"smite","scout":"chop","archer":"bolt"}
var errors := []
var poses := {}
var max_grip_error := .0
var lowest_sole := {}
var highest_sole := {}

func _soles(state:String, rig) -> void:
 if state in ["down","rise","dead"]:
  return
 var lowest:=9.
 for side:String in ["R","L"]:
  var node:Node3D=rig.parts["foot"+side]
  var rel:Transform3D=rig.base.global_transform.affine_inverse()*node.global_transform
  for z in [-.08,.228]:
   var point:Vector3=rel*Vector3(.0,-.1016,z)
   lowest=minf(lowest,point.y)
 lowest_sole[state]=minf(lowest_sole.get(state,9.),lowest)
 highest_sole[state]=maxf(highest_sole.get(state,-9.),lowest)
 _check(lowest>=-.001,state+" sole below flat ground")
 if state!="stride":
  _check(lowest<.002,state+" sole above flat ground")

func _handles(kind:String, rig) -> void:
 for id:String in rig.attachments:
  var item:Node3D=rig.attachments[id]
  if not item.is_visible_in_tree():
   continue
  var handle:Node3D=item.get_node("body")
  var shield:bool=id in Puppet.SHIELDS
  var palm:Node3D=rig.parts.handL if shield or id=="bow" else rig.parts.handR
  var grip:Vector3=palm.to_global(Vector3(0.,-.065,.022))
  var shaft:Vector3=handle.to_global(Vector3(0.,.0,-.058) if shield else Vector3.ZERO)
  var deviation:=grip.distance_to(shaft)
  max_grip_error=maxf(max_grip_error,deviation)
  _check(deviation<.00005,kind+" "+id+" grip")

func _initialize() -> void:
 call_deferred("_test")

func _check(ok:bool, text:String):
 if not ok and text not in errors:
  errors.append(text)

func _matrix(q:Transform3D) -> Array:
 var data:=[]
 for v in [q.basis.x,q.basis.y,q.basis.z,q.origin]:
  data.append([v.x,v.y,v.z])
 return data

func _snapshot(actor, rig, state:String) -> void:
 var data := {}
 for obj in rig.enemy_kit.pieces:
  if not obj.is_visible_in_tree():
   continue
  var key := String(obj.mesh.resource_name)
  if obj.name=="FaceMid":
   continue
  if obj.name=="FaceNear":
   key="portrait"
  if obj.name=="body" and obj!=rig.parts.body:
   for label in rig.attachments:
    if rig.attachments[label]==obj.get_parent():
     key="item_"+label
   if actor.kind=="archer" and rig.arrow==obj.get_parent():
    key="item_arrow"
  elif key!="portrait":
   key=String(obj.name)
  data[key]=_matrix(rig.base.global_transform.affine_inverse()*obj.global_transform)
 poses[actor.kind+"/"+state]=data

func _test() -> void:
 var brush:=Brush.new()
 var total:=0
 for kind:String in MOVES:
  var info := {"id":kind+"00","k":kind,"pos":Vector3.ZERO,"angle":.0}
  var p:=F.new()
  p.setup_enemy(info,1)
  var rig:=Puppet.new()
  root.add_child(rig)
  rig.build(brush,p,false)
  if not rig.enemy_kit:
   errors.append("No costume "+kind)
   rig.free()
   continue
  var near:=0
  var mid:=0
  for obj in rig.enemy_kit.pieces:
   var size:=0
   for i in obj.mesh.get_surface_count():
    size+=obj.mesh.surface_get_array_index_len(i)/3
   if obj.name!="FaceNear":
    mid+=size
   if obj.name!="FaceMid":
    near+=size
   _check(obj.mesh.get_surface_count()>0,kind+" empty "+str(obj.name))
  print("HQA ",kind," meshes ",rig.enemy_kit.pieces.size()," triangles ",near," / ",mid)
  _check(mid<=50000 and near<73200,kind+" density")
  _check(absf(rig.origin.head.y-.62)<.002,kind+" neck")
  _check(rig.reduced(true),kind+" old LOD")
  _check(not rig.reduced(false),kind+" LOD return")
  var count:=0
  for state in ["idle","stride","guard","attack","block","hurt","stagger","down","rise","dead"]:
   p.action=state if state!="stride" else "idle"
   p.move=MOVES[kind]
   p.guard_pose=1. if state in ["guard","block"] else .0
   p.force=2
   p.velocity=Vector2(1.,2.51) if state=="stride" else Vector2.ZERO
   p.duration=1.11
   if state=="attack":
    var m:Array=B.MOVES[p.move]
    p.duration=m[0]+m[1]+m[2]
   for j in range(0,31):
    p.elapsed=j*p.duration/30.
    p.flash=.107 if state=="hurt" and j<5 else .0
    rig.tick(1./30.,count/30.)
    count+=1
    _check(rig.parts.body.global_transform.is_finite() and rig.parts.head.global_transform.is_finite(),kind+" transform")
    _check(rig.parts.head.position.distance_to(rig.origin.head)<.001,kind+" head attachment")
    _check(rig.parts.armR.position.distance_to(rig.origin.armR)<.001,kind+" shoulder")
    _check(rig.parts.elbowL.position.distance_to(rig.origin.elbowL)<.001,kind+" forearm")
    _check(rig.parts.footR.position.distance_to(rig.origin.footR)<.001,kind+" boot")
    _handles(kind,rig)
    _soles(state,rig)
    if p.flash>.0:
     _check(rig.parts.body.material_overlay!=null,kind+" contact")
    if j==15 or (state=="attack" and j in [5,10,13,17,22]):
     _snapshot(p,rig,state if j==15 else "attack"+str(j))
  total+=count
  rig.free()
 if OS.get_environment("POSES")=="1":
  var file:=FileAccess.open("res://hostile-poses.json",FileAccess.WRITE)
  file.store_string(JSON.stringify(poses))
  file.close()
 print("HQA lowest sole (m) ",lowest_sole)
 print("HQA highest sole (m) ",highest_sole)
 print("HQA largest grip error (m) ",max_grip_error)
 print("HQA checked ",total," samples. Failures ",errors)
 quit(0 if errors.is_empty() else 1)
