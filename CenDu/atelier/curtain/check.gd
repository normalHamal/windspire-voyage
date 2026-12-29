## Endings can be inspected from a completed journal without stepping time
## or writing another reply. Validate the shared controller on both films.
extends SceneTree
const Main=preload("res://main.gd")
const Return=preload("res://ui/aftermath.gd")
var app=Main.new()
var test=preload("res://core/self_check.gd").new()
func _initialize():
 call_deferred("begin")
func expect(value:bool,note:String):
 test.check(value,note)
func begin():
 test.install(app)
 root.add_child(app)
 for i in 7:await process_frame
 app.set_process(false);app.set_physics_process(false)
 test.key(KEY_F2)
 test.screen("prologue")
 if app.prologue:
  var g=app.prologue
  expect(g.duration>34. and g.markers.size()==11,"prologue timing")
  test.key(KEY_SPACE)
  g.seek(12.48)
  test.key(KEY_PERIOD)
  expect(g.paused and g.present>12.48,"prologue single frame")
  test.key(KEY_RIGHT)
  expect(g.present>13. and g.present<17.5,"prologue next cut")
  test.key(KEY_ESCAPE)
 test.screen("title")
 var scene=Main.Journey.new(1)
 app._start(scene,[Main.Ports.KB],-1)
 app.command("aftermath")
 test.screen("play")
 await process_frame
 for tag in ["moor","voices"]:
  scene.story.ending=tag
  app.switch("ending")
  var state=scene.story.snapshot().duplicate(true)
  var before=scene.local_time
  test.screen("ending")
  expect(app.menu.selected()=="bye","original default")
  app.menu.navigate("right")
  expect(app.menu.selected()=="aftermath","new movie entry")
  test.key(KEY_ENTER)
  test.screen("aftermath")
  if app.screen!="aftermath":break
  var watch=app.aftermath
  expect(watch.kind==tag and watch.alive and watch.markers.size()>1,"film selected")
  var end=watch.duration
  expect(end>=9. and end<=24.,"duration")
  watch.tick(.04)
  var p=watch.present
  test.pad(JOY_BUTTON_A)
  app._process(.06)
  expect(watch.paused and is_equal_approx(watch.present,p),"playback suspended")
  for endpoint in [.0,end]:
   watch.seek(endpoint)
   expect(is_zero_approx(watch.fade_amount()),"paused end frame stays visible")
  watch.seek(p)
  test.key(KEY_PERIOD)
  expect(watch.present>p,"next frame")
  test.key(KEY_RIGHT)
  expect(watch.present==watch.markers[1][0],"jump to next cut")
  test.key(KEY_EQUAL);watch.tick(.03)
  expect(watch.roll.zoom>.0,"zoom in")
  app._resize()
  watch.seek(end-.02)
  test.key(KEY_SPACE)
  watch.tick(.033333)
  expect(watch.present<.04 and not watch.paused and watch.roll.zoom==0.,"loop")
  for i in range(101):
   watch.seek(i*.01*end)
   expect(watch.roll.shot<watch.markers.size() and watch.roll.shot>=0,"within chapter")
   test.step(2)
  app._on_pad(3,false)
  expect(watch.paused,"pause on disconnect")
  app._on_pad(3,true)
  test.key(KEY_R)
  expect(not watch.paused and watch.present<.01,"replay")
  test.pad(JOY_BUTTON_B)
  test.screen("ending")
  expect(app.aftermath==null and app.menu.visible,"dialogue restored")
  expect(scene.story.snapshot()==state and scene.local_time==before,"no save, clocks or story mutation")
  for i in 3:await process_frame
  app.menu.select_id("bye")
  test.key(KEY_ENTER)
  test.screen("play")
 print("CURTAIN ",test.passed," checks, ",test.failed," failures")
 app.mix.finish()
 var drain=Time.get_ticks_msec()+360
 while Time.get_ticks_msec()<drain:
  await process_frame
  OS.delay_msec(6)
 test.app=null
 app.queue_free()
 for j in 6:await process_frame
 DirAccess.remove_absolute(test.tmp)
 quit(1 if test.failed else 0)
