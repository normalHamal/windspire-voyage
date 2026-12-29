extends SceneTree
const Hall := preload("res://invest_hall/atrium.gd")
var tests:=0
var failures:=0

func test(value:bool,label:String)->void:
 if not value:
  push_error(label)
  failures+=1
 else: tests+=1

func _initialize()->void:
 call_deferred("go")

func go()->void:
 var m:=Hall.new()
 root.add_child(m)
 m.seek(1.2345)
 m.setup()
 m.setup("spire")
 var n:=Hall.new()
 root.add_child(n)
 n.setup("fen")
 test(m.get_child_count()==2,"repeated setup")
 test(m._wood!=n._wood,"shader instance")
 test(n._nodes.size()==m._nodes.size(),"identical count")
 test(m._wood.get_shader_parameter("playhead")-1.2345<.00001,"deterministic preload")
 test(m._nodes.size()==25,"all parts")
 test(m._nodes.has("Offering"),"stand loaded")
 test(m._nodes.has("PortBell"),"pavilion loaded")
 if failures>0:
  print("LOADED ",m._nodes.keys())
  quit(1)
  return
 var census:={}
 var total:=0
 var calls:=0
 var light:=0
 var bounds:=AABB()
 var roof:=AABB()
 var closest:=INF
 var shoulder:=Vector3(-.083,1.145,0.)
 for mesh:MeshInstance3D in m.find_children("*","MeshInstance3D",true,false):
  var label:=String(mesh.name)
  test(mesh.material_override==m._wood,"single tint")
  test(mesh.mesh.get_surface_count()==1,"one draw")
  var data:=mesh.mesh.surface_get_arrays(0)
  var pos:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
  var col:PackedColorArray=data[Mesh.ARRAY_COLOR]
  var idx:PackedInt32Array=data[Mesh.ARRAY_INDEX]
  if mesh.visible:
   calls+=1
   total+=idx.size()/3
   if mesh.cast_shadow!=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:light+=1
  test(col.size()==pos.size(),"palette size")
  test(data[Mesh.ARRAY_TANGENT].size()==pos.size()*4,"tangent count")
  for shade in col:
   var key:=roundi(shade.a*255.)%8
   census[key]=census.get(key,0)+1
  var box:=mesh.transform*mesh.get_aabb()
  if label in Hall.OUTLOOK: continue
  bounds=bounds.merge(box)
  if label=="Offering":
   test(box.end.y<=1.145001 and box.end.y>=1.144999,"datum")
   test(absf(box.size.x-.088)<.00001 and absf(box.size.z-.088)<.00001,"disc")
   test(absf(box.get_center().x+.083)<.00001 and absf(box.get_center().z)<.00001,"reception position")
   test(shoulder.distance_to(Hall.SEAT-Vector3.UP*.026)<.0000001,"seal")
  elif label=="Counter":
   test(absf(box.position.y)<.000001,"feet")
   test(absf(box.size.x-1.24)<.000001 and absf(box.size.z-.404)<.000001,"counter width")
   test(box.end.y<=1.260001,"tools height")
   var intrusion:=0
   for p in pos:
    if p.y>1.085001 and absf(p.x)<.446:intrusion+=1
   test(intrusion==0,"hand clearance")
  else:
   roof=roof.merge(box)
   for v in pos:
    var p:=mesh.transform*v
    if p.y>.01 and p.y<2.39:closest=minf(closest,Vector2(p.x,p.z).length())
  print(label,"  ",idx.size()/3," tris   ",box)
 test(closest>2.56,"camera clearance")
 test(census.size()==7,"palette families")
 test(total>60000 and total<=152000,"budget")
 test(calls<=20,"draw budget")
 test(light==2,"unblocked key light")
 var a:=Vector3.ZERO
 for i in 7:
  m.setup(Hall.ORDER[i])
  test(m.district==Hall.ORDER[i],"selected district")
  test(n.district=="fen","other district")
  for j in 7:test(m._nodes[Hall.CRAFT[j]].visible==(i==j),"selected medallion")
  m.builder()
  for key in Hall.OUTLOOK:test(not m._nodes[key].visible,"builder")
  m.set_exterior(true)
  for key in Hall.OUTLOOK:test(m._nodes[key].visible,"vista")
  test(m._nodes["Ground"].visible,"plank floor")
  test(m._nodes["Tiles"].visible,"roof")
  for k in range(331):
   var t:float=k/30.
   m.seek(t)
   var b:Transform3D=m._nodes["BowBell"].global_transform
   var c:Transform3D=m._nodes["PortBell"].global_transform
   test(absf(m._wood.get_shader_parameter("playhead")-t)<.00001,"uniform")
   test(b.origin.distance_to(Vector3(-2.864,2.894,1.328))<.000001 and c.origin.distance_to(Vector3(-2.864,2.894,-1.328))<.000001,"bell seat")
   m.seek(fmod(t*4.732686+1.361,11.))
   m.seek(t)
   test(b.is_equal_approx(m._nodes["BowBell"].global_transform),"bow reverse")
   test(c.is_equal_approx(m._nodes["PortBell"].global_transform),"port reverse")
   if k==0: a=b.basis.y
   if k==90: test(a.distance_to(b.basis.y)>.001,"bell motion")
 # The open walls are true geometry. Applying an arbitrary ghost material cannot
 # reveal the ceiling. The uncut master is intentionally untouched by this toggle.
 var trimmed:=Hall.new()
 trimmed.cutaway(true)
 trimmed.builder(true)
 trimmed.setup("bell")
 root.add_child(trimmed)
 var paper:=StandardMaterial3D.new()
 for body:MeshInstance3D in trimmed.find_children("*","MeshInstance3D",true,false):
  body.material_override=paper
 var cut_count:=0
 var cut_tris:=0
 var cuts:=AABB()
 for key:String in trimmed._nodes:
  var ob:MeshInstance3D=trimmed._nodes[key]
  test(ob.visible==(key in ["Ground","Skirt","Counter","Offering"]),"ghost visibility "+key)
  if ob.visible:
   cut_count+=1
   cuts=cuts.merge(ob.transform*ob.get_aabb())
   cut_tris+=ob.mesh.surface_get_array_index_len(0)/3
 test(absf(cuts.end.y-1.49)<.000002,"exact cap")
 test(cut_count==4 and cut_tris==33523,"ghost budget")
 for k in range(11):
  trimmed.setup(Hall.ORDER[k%7])
  trimmed.cutaway(k%2==0)
  trimmed.builder(k%3==0)
  trimmed.seek(k*.318128)
  test(trimmed._nodes["Tiles"].visible==(k%2==1),"unroof")
  test(trimmed._nodes["Skirt"].visible==(k%2==0),"restore")
  test(trimmed._nodes["Daybreak"].visible==(k%2==1 and k%3!=0),"uncut outlook")
  test(trimmed.get_child_count()==3,"one extension")
  test(trimmed._nodes["Counter"].material_override==paper,"ghost persists")
  test(trimmed._nodes["Skirt"].material_override==paper,"caps remain plain")
  test(m._nodes.size()==25 and not m._cut,"original master")
 print("Section ",cut_count," batches ",cut_tris," tris ",cuts)
 trimmed.free()
 print("total ",total," tris, ",calls," draws, ",light," casters. Near ",closest,"m")
 print("Families ",census,"   Bounds ",bounds)
 print("HALL ",tests," passed / ",failures," failed")
 m.free()
 n.free()
 quit(int(failures>0))
