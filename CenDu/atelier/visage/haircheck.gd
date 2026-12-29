## Pose the actual imported model through the largest observed bends. Render
## the free length relative to the head to keep the fast turns fully in frame.
extends SceneTree
const V=preload("res://folio/viewer.gd")
const SHOTS=[["Idle",12,-108],["Death",31,-135],["Fall",16,-120],["Fall",26,-81],["Rise",10,-136],["Rise",27,-147],["Hit_Heavy",31,-112],["Run",12,122],["Roll",17,-108],["Jump",31,-141],["Sword_Combo",43,145],["Sword_Combo",61,101]]
var scene=V.new()
var errors:=0
var count:=0
func check(result:bool,reason:String):
 count+=1
 if not result:
  errors+=1
  push_error(reason)
func _initialize():call_deferred("start")
func start():
 var args=OS.get_cmdline_user_args()
 var show=DisplayServer.get_name()!="headless"
 var folder:String=args[0]
 root.add_child(scene)
 scene.setup(Vector2i(732,688))
 scene.clean=true
 scene.select("hero",0)
 scene.studio.floor_plate.hide()
 scene.studio.shadow.hide()
 var c=scene.actor.courier
 var sk:Skeleton3D=c.skeleton
 var player:AnimationPlayer=c.player
 var head=sk.find_bone("head")
 var first=sk.find_bone("hair_01")
 var scalp=sk.get_bone_global_rest(head).affine_inverse()
 var bind=sk.get_bone_global_rest(first).affine_inverse()
 check(player.get_animation_list().size()>=47,"Animation count")
 var a=Vector3(-.004,1.882,-.059)
 for clip in player.get_animation_list():
  player.play(clip)
  var n=roundi(player.get_animation(clip).length*60.)
  for t in n+1:
   player.seek(t/60.,true)
   var relative=sk.get_bone_global_pose(first)*bind
   var base=sk.get_bone_global_pose(head)*scalp
   check((relative*a).distance_to(base*a)<.000024,"root play "+clip)
   check(relative.is_finite() and absf(relative.basis.determinant()-1.)<.00001,"transform")
 for lv in [0,1,2]:
  c.budget.install(lv)
  var part:MeshInstance3D
  for item in c.budget.parts:
   if "Hair and earstuds" in item.name:part=item
  check(part!=null,"hair surface")
  var tris=0
  for i in part.mesh.get_surface_count():tris+=part.mesh.surface_get_array_index_len(i)/3
  var shell=c.budget.fittings.jewellery
  if shell:
   for i in shell.mesh.get_surface_count():tris+=shell.mesh.surface_get_array_index_len(i)/3
  print("LOD ",lv," triangles ",tris)
  check((lv==0 and tris>100000) or (lv==1 and tris>=27000 and tris<32000) or (lv==2 and tris>=13000 and tris<18000),"budget")
  if show:
   for row in SHOTS:
    if lv>0 and row[0] not in ["Idle","Run"]:continue
    var tag="%s%02d_%d"%[row[0],row[1],lv]
    check(player.has_animation(row[0]),"clip "+tag)
    if not player.has_animation(row[0]):continue
    player.play(row[0]);player.seek(row[1]/30.,true)
    sk.force_update_all_bone_transforms()
    c.budget.fittings.apply()
    if c.budget.stream.active:c.budget.stream.upload()
    var m=sk.global_transform*sk.get_bone_global_pose(head)*scalp
    var angle=deg_to_rad(float(row[2]))
    var pivot=m*Vector3(.0,1.796,-.084)
    scene.lens.position=m*(Vector3(.0,1.796,-.084)+Vector3(sin(angle),.19,cos(angle))*1.397)
    scene.lens.look_at(pivot,m.basis.y)
    for j in 2:
     await process_frame
     RenderingServer.force_draw(false,1./60.)
    var shot=scene.get_texture().get_image()
    check(shot.save_png(folder+"/"+tag+".png")==OK,"output "+tag)
 scene.wipe()
 scene.free()
 await process_frame
 print("Hair checks ",count," failures ",errors)
 quit(0 if not errors else 1)

