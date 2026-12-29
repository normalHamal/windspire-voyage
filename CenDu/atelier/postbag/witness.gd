extends SceneTree
const Post=preload("res://postbag/postbag.gd")
var checks:int=0
var fails:int=0
func check(ok:bool,label:String):
 checks+=1
 if not ok:
  fails+=1
  if fails<8:print("FAIL ",label)
func _initialize():
 call_deferred("run")
func run():
 var post:=Post.new()
 root.add_child(post)
 post.position=Vector3(.172,.782,-.450)
 post.rotation=Vector3(-.143,.86,.071)
 var path=ProjectSettings.globalize_path("res://../Sampling.json")
 var frames=[]
 for field in [false,true]:
  post.setup(field)
  for key in Post.IDS:
   check(is_instance_valid(post.piece(key)),"Mail "+key)
  var bird=post.add_bird()
  bird.position=Vector3(.13,.21,.14)
  bird.rotation=Vector3(.03,-2.44,.55)
  var rest=bird.global_transform
  var local=post.beak_tip()
  var main=post.piece("main")
  check(main==post.piece("haven"),"First letter")
  check(main.transform.origin.distance_to(Vector3(-.007,.074,.034))<.00001,"Rest")
  for i in range(109):
   var t=float(i)/108.
   post.pose(t,t)
   post.fly(t,12.3*t)
   check(post.beak_tip().distance_to(local)<.00001,"Bird")
   check(bird.global_transform.is_equal_approx(rest),"Root")
   post._skeleton.force_update_all_bone_transforms()
   var m=main.transform
   var u=t*t*(3.-2.*t)
   check(m.origin.distance_to(Vector3(-.007,.074+.141*u,.034+.0039*u))<.00001,"Letter position")
   check(m.basis.z.distance_to(Vector3.BACK)<.00001,"Address")
   var arm=post.to_local(post.catch_tip())
   var tip=post.to_local(post.strap_tip())
   var shot={"low":field,"t":t,"arm":[arm.x,arm.y,arm.z],"tab":[tip.x,tip.y,tip.z]}
   frames.append(shot)
   if i in [0,24,46,78,108]:print(i," ",arm," / ",tip)
  check((post.to_local(post.catch_tip())).distance_to(Vector3(0.,.063,.07838))<.000016,"Release")
  check(post.to_local(post.strap_tip()).y>.35,"Open")
  check(main.transform.basis.is_equal_approx(Basis.IDENTITY),"Address plane")
  post.pose(.0,.0)
  var back=main.transform
  post.pose(1.,1.)
  post.pose(0.,0.)
  check(back.is_equal_approx(main.transform),"Repeatable")
  main.reparent(root,true)
  var held=main.global_transform
  post.pose(1.,1.)
  check(main.global_transform.is_equal_approx(held),"Released")
  main.free()
  bird.free()
 post.free()
 var fp=FileAccess.open(path,FileAccess.WRITE)
 fp.store_string(JSON.stringify(frames,"",true,true))
 fp.close()
 print("GUITING_POST_QA ",checks," tests, ",fails," failures")
 quit(1 if fails else 0)

