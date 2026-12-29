extends SceneTree
const Case:=preload("res://sealcase/case.gd")
var good:=0
var bad:=0

func test(q:bool,what:String)->void:
 if not q:
  push_error(what)
  bad+=1
 else:good+=1

func _initialize()->void:
 call_deferred("go")

func go()->void:
 var setpiece:=Node3D.new()
 root.add_child(setpiece)
 var case:=Case.new()
 setpiece.add_child(case)
 case.pose(.333)
 case.setup()
 var ink:=Case.ink()
 var cap:=Case.cap()
 setpiece.add_child(ink)
 setpiece.add_child(cap)
 case.setup()
 case.print_tree_pretty()
 test(case.get_child_count()==8,"repeated setup")
 test(case.amount==.333,"preload opening")
 test(case.lid!=null and case.latch!=null,"pivots")
 if not is_instance_valid(case.lid):
  quit(1)
  return
 var meshes:=setpiece.find_children("*","MeshInstance3D",true,false)
 test(meshes.size()==5,"five streams")
 var census:={}
 var total:=0
 for mesh:MeshInstance3D in meshes:
  test(mesh.material_override is ShaderMaterial,"material")
  test(mesh.mesh.get_surface_count()==1,"one draw")
  if mesh.name=="House":test(absf(mesh.get_aabb().position.y)<.000001,"level on desk")
  var data:=mesh.mesh.surface_get_arrays(0)
  var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var col:PackedColorArray=data[Mesh.ARRAY_COLOR]
  var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
  total+=idx.size()/3
  test(col.size()==pos.size(),"palette size")
  test(data[Mesh.ARRAY_TANGENT].size()==pos.size()*4,"tangent count")
  for shade in col:
   var key:=roundi(shade.a*7.)
   census[key]=census.get(key,0)+1
  print(mesh.name," ",idx.size()/3," triangles ",mesh.get_aabb())
 print("total ",total," palette ",census)
 test(census.size()==7,"surface keys")
 test(total>=40000 and total<=100000,"budget")
 var frame:=case.lid.global_transform
 for i in 241:
  var value:=i/120. if i<=120 else (240-i)/120.
  case.pose(value)
  var spin:=Basis(Vector3.RIGHT,-deg_to_rad(121.)*smoothstep(.16,1.,value))
  test(case.lid.global_position.distance_to(Case.HINGE)<.000002,"pivot")
  test(case.latch.global_position.distance_to(Case.HINGE+spin*(Case.CLASP-Case.HINGE))<.000002,"upper keeper")
  if i==40 or i==200:
   test(frame.basis.z.distance_to(case.lid.global_basis.z)<.0012,"repeatability")
  for j in 7:
   var seat:=case.slot(j)
   test(seat.name=="Seat_"+Case.PLACES[j],"seat id")
   test(seat.position.is_equal_approx(Case.seat(j)),"position")
   test(absf(seat.position.y-.026-.013)<.000001,"bearing")
   test(seat.basis==Basis.IDENTITY,"upright")
 case.pose(1.2)
 test(absf(case.lid.rotation.x+deg_to_rad(121.))<.0001,"fully open")
 case.pose(-.2)
 test(case.lid.rotation.x==.0 and case.latch.rotation.x==.0,"shut")
 for x in [-.17,.0,1.12]:
  case.rotation.y=x
  case.position=Vector3(.02,x,.12)
  case.pose(.74)
  for j in 7:
   test(case.slot(j).global_position.distance_to(case.to_global(Case.seat(j)))<.000001,"placed on angled desk")
 test(Case.dip().distance_to(Vector3(0,.047,0))<.000001,"ink contact")
 setpiece.free()
 print("Sealcase ",good," passed, ",bad," failed")
 quit(int(bad>0))
