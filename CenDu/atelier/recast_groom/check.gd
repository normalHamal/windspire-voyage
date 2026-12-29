## Roll, draw, streaming, split screen material sharing and the original eye rig.
extends SceneTree
const Budget=preload("res://world/rig_budget.gd")
const Courier=preload("res://world/courier.gd")
const Hairpin=preload("res://hairpin/mount.gd")
const Temple=preload("res://visage/temple.gd")
const Wind=preload("res://hairpin/fuyun.gd")
const F=preload("res://core/fighter.gd")
const A=preload("res://core/arsenal.gd")
var tests:=0
var errors:={}
var benches:={}
var old:={}
func _initialize():call_deferred("run")
func test(good:bool,code:String):
 tests+=1
 if not good:
  if not errors.has(code):printerr("FAILED ",code)
  errors[code]=errors.get(code,0)+1
func surfaces(m:ArrayMesh):
 var total=0
 for i in m.get_surface_count():total+=m.surface_get_array_index_len(i)
 return int(total/3)
func setup(seat:int):
 Budget.style=0
 var p:=F.new()
 p.setup(seat,Vector3.ZERO,.0)
 p.weapon="bow"
 var c:=Courier.new()
 root.add_child(c)
 c.setup(p,1<<seat,true,0)
 c.advance(.01,.0)
 var b=c.budget
 var head:MeshInstance3D
 var eyes:MeshInstance3D
 for m in b.parts:
  if "Hair and earstuds" in String(m.name):head=m
  if "Skin and eyes" in String(m.name):eyes=m
 assert(head!=null and eyes!=null)
 var src:ArrayMesh=b.parts[head]
 var binding=head.skin
 var pure=src.get_surface_count()
 var original=b.fittings.jewellery
 var source:ArrayMesh=original.mesh
 var original_eyes:=eyes.mesh
 test(Hairpin.mount(b.parts[eyes],1)==b.parts[eyes],"untouched eyes")
 var state:={}
 for i in c.skeleton.get_bone_count():state[i]=c.skeleton.get_bone_global_pose(i)
 for j in [0,1,2,0]:
  for active in [true,false,true,false]:
   Budget.style=int(active)
   b.install(j)
   b.fittings.apply()
   b.stream.upload()
   var raw=Hairpin.mount(src,j)
   var rank=min(j,1)
   if not benches.has(rank):benches[rank]=raw
   test(benches[rank]==raw,"mesh pooling")
   test(raw!=src and raw.get_meta("groom","")=="Guyan","groom cache")
   test(raw.get_meta("vellus",null)==(j==0),"vellus tags")
   test(raw==Hairpin.mount(raw,j),"idempotent")
   test(src.get_surface_count()==pure and not src.has_meta("groom"),"source immutable")
   test(original==b.fittings.jewellery,"single rigid split")
   if j==0:test(original_eyes==eyes.mesh,"live iris preserved")
   if j==0 and not active:test(source==original.mesh,"unchanged ornament and scalp")
   if j>0 and b.stream.allowed():test(b.stream.active,"streaming")
   if not active:
    var hero=Wind.mount(src,j)
    test(hero==src if j==0 else hero!=src,"safe full and small switch")
    test(surfaces(head.mesh)+surfaces(original.mesh)==surfaces(hero),"exact Fuyun surface count")
    if j>0:
     test(hero.get_meta("groom","")=="Fuyun","field groom selected")
     var signature=hero.get_meta("bone_names",PackedStringArray())
     test(signature.size()==binding.get_bind_count(),"bind signature")
     for id in hero.get_meta("bindings",[]): test(binding.get_bind_name(id)==StringName(signature[id]),"name correspondence")
    var new_count=0
    var new_silk=0
    for shape in [head,original]:
     for k in shape.mesh.get_surface_count():
      var mat=shape.mesh.surface_get_material(k)
      if not mat:continue
      if mat.resource_name=="Fuyun | Fine silk":new_silk+=1
      if mat.resource_name=="Hair cards | Fuyun":new_count+=1
      test(not mat.resource_name in ["Guyan | Fine silk","CenDu | Vellus","Hair cards | Cinder","Hair cards | Guyan"],"no stale vellus")
    if not b.stream.active:test(new_count==1,"Fuyun atlas")
    test(new_silk==int(j==0),"single Fuyun silk")
   if active:
    var embroidery:int=surfaces(Temple.FILAMENTS) if j==0 else 0
    test(surfaces(head.mesh)+surfaces(original.mesh)==raw.get_meta("triangles")+embroidery,"no duplicate geometry")
    var found=false
    var silk_count=0
    var old_count=0
    for shape in [head,original]:
     for k in shape.mesh.get_surface_count():
      var mat=shape.mesh.surface_get_material(k)
      if not mat:continue
      if mat.resource_name=="Guyan | Fine silk":
       silk_count+=1
       test(mat.transparency==BaseMaterial3D.TRANSPARENCY_ALPHA and mat.render_priority==1,"filament blend")
      if mat.resource_name=="Hair cards | Guyan":found=true
      if mat.resource_name in ["Hair cards | Cinder","CenDu | Vellus"]:old_count+=1
    test(silk_count==int(j==0),"one silk")
    test(old_count==0,"no stale old style")
    if not b.stream.active:test(found,"atlas reassigned")
   for i in state:test(c.skeleton.get_bone_global_pose(i).is_equal_approx(state[i]),"unaltered joints")
 return c
func run():
 var players:=[]
 for seat in 4:
  var c=setup(seat)
  players.append(c)
  Budget.style=int(seat%2==0)
  c.budget.install(seat%3)
 var clips=0
 var frames=0
 var poses={}
 var actor=players[0]
 Budget.style=0
 actor.budget.install(0)
 var sk=actor.skeleton
 var marker=actor.budget.fittings.jewellery
 var joints=[]
 for i in sk.get_bone_count():joints.append(String(sk.get_bone_name(i)))
 for clip:String in A.clips:
  actor.player.play(clip,0.)
  actor.player.advance(.0)
  var ticks=int(A.clips[clip].ticks)+1
  for i in ticks:
   actor.player.seek(float(i)/30.,true)
   sk.force_update_all_bone_transforms()
   actor.budget.fittings.apply()
   var expected=sk.get_bone_global_pose(sk.find_bone("head"))*sk.get_bone_global_rest(sk.find_bone("head")).affine_inverse()
   test(marker.transform.origin.distance_to(expected.origin)<.00012,"pin follows head")
   for id in ["head","hair_01","hair_02","hair_03","hair_04","neck_01","spine_03"]:test(sk.get_bone_global_pose(sk.find_bone(id)).is_finite(),"hair finite")
   frames+=1
  clips+=1
 for c in players:c.free()
 test(clips==47,"adventure takes")
 print("FUYUN_QA ",tests," tests ",errors.size()," failures, ",clips," clips ",frames," frames. ",errors)
 quit(0 if errors.is_empty() else 1)

