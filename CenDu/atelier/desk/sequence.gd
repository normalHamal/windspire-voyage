## Input and presentation proof. This runs under the real shell with an isolated vault.
## Use --headless for logic, or append a directory after -- for UI captures.
extends SceneTree
const Main=preload("res://main.gd")
const Ritual=preload("res://desk/ritual.gd")
var app=Main.new()
var test=preload("res://core/self_check.gd").new()
var out:=""
var now
var fast:=false
var story:Dictionary
func _initialize():call_deferred("run")
func expect(value:bool,note:String):test.check(value,note)
func tick(sec:float):
 var n:=ceili(sec*30.)
 for j in n:app._process(sec/n)
func snap(label:String):
 if out.is_empty():return
 if app.impress:
  app.impress.view.paper.render_target_update_mode=SubViewport.UPDATE_ONCE
  app.impress.view.update_image()
  app.impress.queue_redraw()
 for j in 2:await process_frame
 await RenderingServer.frame_post_draw
 var im=root.get_texture().get_image()
 expect(im!=null and im.save_png(out.path_join(label+".png"))==OK,"save "+label)
 print("PLATE ",label," ",im.get_size())
func branch(slot:int,full:bool):
 expect(now.view.index==slot and now.phase=="tray","select "+str(slot))
 test.pad(JOY_BUTTON_A)
 tick(1.15)
 expect(now.phase=="study","picked up")
 if full:
  test.stick(3,JOY_AXIS_RIGHT_X,.863)
  test.stick(3,JOY_AXIS_TRIGGER_RIGHT,.45)
  tick(.111)
  expect(now.view.spin>.1 and now.view.zoom>.0,"pad orientation")
  test.stick(3,JOY_AXIS_RIGHT_X,.0)
  test.stick(3,JOY_AXIS_TRIGGER_RIGHT,.0)
  test.pad(JOY_BUTTON_RIGHT_STICK)
  expect(now.view.spin==0. and now.view.zoom==0.,"reset right stick")
  var pt:=Vector2(437.,452.)
  test.at(pt,MOUSE_BUTTON_LEFT,true)
  test.look(pt+Vector2(47.,-27.),Vector2(47.,-27.))
  test.at(pt,MOUSE_BUTTON_LEFT,false)
  expect(now.view.spin>.135,"mouse motion")
  test.at(pt,MOUSE_BUTTON_WHEEL_UP,true)
  expect(now.view.zoom>.0,"scroll")
  test.key(KEY_R)
  await snap("held")
 test.pad(JOY_BUTTON_X)
 tick(.666)
 expect(now.view.flip>.999,"show underside")
 var mark:Node3D=now.view.pads[slot]
 var q:Vector3=-mark.global_basis.y
 var up:Vector3=-mark.global_basis.z
 expect(q.dot(now.view.lens.global_basis.z)>.99999 and up.dot(now.view.lens.global_basis.y)>.99999,"mirror orientation")
 if full:await snap("under")
 test.key(KEY_ENTER)
 expect(now.phase=="ink","press began")
 tick(1.107)
 expect(mark.global_position.distance_to(now.view.pad)<.000002,"ink contact")
 expect(now.view.last_ink[slot]>=.996,"dye")
 if full:await snap("dip")
 tick(1.287)
 expect(not now.view.paper.stamped,"no print before contact")
 tick(.055)
 expect(now.view.paper.stamped,"impression")
 var plane:Transform3D=now.view.bench.spot.global_transform
 var centre:=plane*(Ritual.Sheets.contact()-Vector3.UP*.026)
 var die:=mark.global_transform*(Vector3.DOWN*.026)
 expect(die.distance_to(centre)<.000002,"paper contact")
 expect(plane.basis.is_equal_approx(mark.global_basis),"same XZ axes")
 if full:await snap("seal")
 tick(.486)
 if full:await snap("reveal")
 tick(1.047)
 expect(now.phase=="letter","reply ready")
 expect(mark.global_position.distance_to(now.view.home())<.000002,"returned to seat")
 if full:
  await snap("reply")
  test.key(KEY_F)
  expect(now.phase=="read","open enlarged text")
  await snap("openread")
  if not out.is_empty():
   now.album=out.path_join("album")
   test.pad(JOY_BUTTON_Y)
   var first:String=now.latest
   test.key(KEY_P)
   var second:String=now.latest
   expect(now.prints==2 and first!=second and FileAccess.file_exists(first) and FileAccess.file_exists(second),"two distinct names")
   var card=Image.load_from_file(first)
   expect(card!=null and card.get_size()==Vector2i(1800,2400),"full size")
  test.pad(JOY_BUTTON_B)
  expect(now.phase=="letter","close reading lens")
 expect(story==app.sim.story.snapshot() and app.sim.local_time==.0,"no writes or world tick")
 test.key(KEY_ESCAPE)
 tick(1.187)
 expect(now.phase=="tray","return to tray")
 if full:
  test.key(KEY_ENTER)
  tick(1.179)
  expect(now.phase=="study" and not now.view.paper.stamped,"fresh stationery")
  test.key(KEY_ESCAPE)
  tick(1.19)
func run():
 var args:=OS.get_cmdline_user_args()
 if not args.is_empty() and DisplayServer.get_name()!="headless":
  out=args[0]
  DirAccess.make_dir_recursive_absolute(out)
 fast="brief" in args
 test.install(app)
 root.add_child(app)
 for i in 5:await process_frame
 app.set_process(false)
 app.set_physics_process(false)
 var scene=Main.Journey.new(1)
 app._start(scene,[Main.Ports.KB],-1)
 app.opts.quality=2
 tick(.275)
 test.key(KEY_F2)
 test.screen("book")
 test.key(KEY_R)
 test.screen("book")
 expect(app.menu.msg_time>.0,"locked feedback")
 scene.story.seals["fen"]=true
 test.key(KEY_TAB)
 expect(app.menu.page==1,"mail page")
 test.pad(JOY_BUTTON_RIGHT_STICK)
 test.screen("impress")
 if not app.impress:
  await finish()
  return
 now=app.impress
 expect(now.view.entries.keys()==[2] and now.view.index==2,"single acquired")
 test.key(KEY_SPACE)
 test.key(KEY_1)
 test.key(KEY_Q)
 expect(now.view.index==2 and now.notice_time>.0,"keep unearned slot empty")
 await snap("one")
 test.pad(JOY_BUTTON_B)
 test.screen("book")
 expect(app.menu.page==1,"resume mail page")
 for id in Main.Journey.Chronicle.ORDER:scene.story.seals[id]=true
 story=scene.story.snapshot()
 test.key(KEY_TAB)
 tick(.53)
 await snap("book")
 test.key(KEY_R)
 test.screen("impress")
 now=app.impress
 expect(now.view.entries.size()==7,"all seven")
 await snap("closed")
 tick(1.831)
 await snap("chest")
 var index:int=now.view.index
 for i in (1 if fast else 7):
  if i>0:
   test.key(KEY_E)
   index=(index+1)%7
  await branch(index,i==0)
 test.key(KEY_ENTER)
 tick(1.287)
 test.pad(JOY_BUTTON_LEFT_SHOULDER)
 tick(2.328)
 expect(now.phase=="study" and now.view.index==(index+6)%7,"replace while inspecting")
 test.key(KEY_ENTER)
 tick(.713)
 test.key(KEY_ESCAPE)
 test.screen("book")
 expect(story==app.sim.story.snapshot(),"cancel unchanged")
 test.key(KEY_F2)
 test.screen("play")
 await finish()
func finish():
 print("STAMP ",test.passed," checks, ",test.failed," failures")
 app.mix.finish()
 test.app=null
 app.queue_free()
 for j in 7:await process_frame
 DirAccess.remove_absolute(test.tmp)
 quit(1 if test.failed else 0)
