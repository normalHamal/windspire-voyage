## Drive keyboard, controller, pointer and save isolation through the main app.
extends SceneTree
const App=preload("res://main.gd")
const Test=preload("res://core/self_check.gd")
const Flight=preload("res://prologue/airmail.gd")
var app=App.new()
var q=Test.new()
var written:=false
var folder:=""
var before:={}
func _initialize():
 q.install(app)
 if DisplayServer.get_name()!="headless":
  folder=OS.get_cmdline_user_args()[0]
  written=true
 begin.call_deferred()
func contents()->Dictionary:
 var data={}
 for file in DirAccess.get_files_at(q.tmp):
  data[file]=FileAccess.get_sha256(q.tmp.path_join(file))
 return data
func frame(tag:=""):
 app.jump_guard=0.
 for i in (3 if written else 1):
  app.menu.queue_redraw()
  if app.screen=="prologue":app.prologue.queue_redraw()
  await process_frame
  if written:RenderingServer.force_draw(false,1./30.)
 if written and tag!="":
  var img:=root.get_texture().get_image()
  q.check(img!=null and img.save_png(folder+"/"+tag+".png")==OK,"capture "+tag)
func anchor(k:String)->Vector2:
 var movie=app.prologue
 return movie.anchor+movie.buttons[k].get_center()*movie.ratio
func ensure_title(view,selection,cam:Transform3D):
 q.screen("title")
 q.check(app.prologue==null and app.field.visa.visible,"original vista restored")
 q.check(app.menu.visible and app.menu.selected()==selection,"title selection restored")
 q.check(app.field.views.size()==1 and app.field.views[0].cam==view.cam,"reused one camera")
 q.check(cam.is_equal_approx(view.cam.transform),"no camera drift")
 q.check(is_zero_approx(view.lens.get_shader_parameter("soft")),"menu sharp")
 q.check(before==contents(),"vault unchanged")
 q.check(app.sim==null and app.trail.is_empty() and app.draft==null,"no quest state")
func begin():
 root.add_child(app)
 app.set_process(false)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.menu.select_id("workshop")
 app.field.draw_frame(.071,.0)
 var selection=app.menu.selected()
 var view=app.field.views[0]
 var camera=view.cam.transform
 before=contents()
 await frame("title")
 q.key(KEY_F2)
 q.screen("prologue")
 if not app.prologue:
  quit(1)
  return
 var movie=app.prologue
 q.check(not app.field.visa.visible and not app.menu.visible,"title hidden")
 q.check(is_instance_valid(movie.stage.pier),"pier ready")
 q.check(movie.alive and movie.stage.installed,"installed")
 movie.seek(1.632)
 await frame("first")
 q.key(KEY_SPACE)
 q.check(movie.paused,"pause key")
 app._process(.08)
 q.check(is_equal_approx(movie.present,1.632),"pause on one frame")
 q.key(KEY_RIGHT)
 q.check(movie.roll.shot==1,"next chapter")
 q.key(KEY_LEFT)
 q.check(movie.roll.shot==0,"previous chapter")
 q.key(KEY_PERIOD)
 q.check(is_equal_approx(movie.present,1./30.),"one frame forward")
 q.key(KEY_COMMA)
 q.check(is_zero_approx(movie.present),"one frame backward")
 q.pad(JOY_BUTTON_RIGHT_SHOULDER)
 q.check(movie.roll.shot==1,"next shoulder")
 q.pad(JOY_BUTTON_DPAD_RIGHT)
 q.check(absf(movie.present-4.4-1./30.)<.00001,"one frame gamepad")
 q.pad(JOY_BUTTON_DPAD_UP)
 q.stick(3,JOY_AXIS_RIGHT_X,.72)
 app._process(.06)
 q.check(movie.roll.zoom>0. and movie.roll.drift.x>0.,"stick and zoom")
 q.stick(3,JOY_AXIS_RIGHT_X,.0)
 q.pad(JOY_BUTTON_RIGHT_STICK)
 q.check(movie.roll.zoom==.0 and movie.roll.drift.is_zero_approx(),"reset gamepad")
 q.pad(JOY_BUTTON_Y)
 q.check(not movie.caption,"toggle captions")
 q.key(KEY_C)
 q.check(movie.caption,"restore captions")
 q.at(Vector2(100,100),MOUSE_BUTTON_WHEEL_UP,true)
 q.check(movie.roll.zoom>0.,"zoom wheel")
 q.at(movie.anchor+Vector2(329.,411.)*movie.ratio,MOUSE_BUTTON_LEFT,true)
 q.look(movie.anchor+Vector2(429.,371.)*movie.ratio,Vector2(100.,-40.))
 q.at(movie.anchor+Vector2(429.,371.)*movie.ratio,MOUSE_BUTTON_LEFT,false)
 q.check(movie.roll.drift.x<0. and movie.roll.drift.y<0.,"drag")
 q.key(KEY_0)
 var timeline=movie.RUNWAY
 var t0=movie.anchor+movie.ratio*timeline.get_center()
 var t1=t0+Vector2(.211*timeline.size.x*movie.ratio,0)
 q.at(t0,MOUSE_BUTTON_LEFT,true)
 q.look(t1,t1-t0)
 q.at(t1,MOUSE_BUTTON_LEFT,false)
 q.check(absf(movie.present-.711*Flight.END)<.017 and movie.paused,"drag precision and state")
 movie.seek(23.405)
 app._process(.018)
 await frame("paused")
 if written:
  q.check(movie.buttons.has("leave") and movie.buttons.has("reset"),"laid out")
  var p=anchor("previous")
  q.at(p,MOUSE_BUTTON_LEFT,true)
  q.at(p,MOUSE_BUTTON_LEFT,false)
  q.check(movie.roll.shot==7,"restart active cue")
  q.at(p,MOUSE_BUTTON_LEFT,true)
  q.at(p,MOUSE_BUTTON_LEFT,false)
  q.check(movie.roll.shot==6,"prior cue")
  movie.idle=4.
  movie.paused=false
  movie.hidden_controls=true
  for t in [2.03,4.251,6.711,8.261,8.713,9.395,9.959,10.459,11.241,12.372,13.883,15.93,17.71,19.481,21.367,22.671,23.618,24.692,25.173,27.19,28.384,29.181,31.339,32.893]:
   movie.seek(t)
   await frame("cue_%04d"%roundi(t*30.))
  movie.hidden_controls=false
 q.pad(JOY_BUTTON_X)
 q.check(not movie.paused and movie.present==0.,"replay")
 q.pad(JOY_BUTTON_A)
 q.check(movie.paused,"controller pause")
 movie.seek(16.61)
 await frame("pad")
 app._resize()
 q.check(view.tex.size==movie.area.size,"fit after resize")
 var orphan=weakref(movie.stage)
 q.key(KEY_ESCAPE)
 await frame("returned")
 ensure_title(view,selection,camera)
 q.check(not orphan.get_ref(),"no stage retained")
 q.pad(JOY_BUTTON_RIGHT_SHOULDER)
 q.screen("prologue")
 if not app.prologue:
  quit(1)
  return
 app.prologue.seek(.837)
 q.pad(JOY_BUTTON_B)
 await frame()
 ensure_title(view,selection,camera)
 if written:
  q.check(app.menu.targets.has("prologue"),"title target")
  var p=app.menu.origin+app.menu.factor*app.menu.targets.prologue.get_center()
  q.at(p,MOUSE_BUTTON_LEFT,true)
  q.at(p,MOUSE_BUTTON_LEFT,false)
 else:q.go("prologue")
 q.screen("prologue")
 if app.prologue:
  app.prologue.seek(Flight.END-.045)
  app._process(.058)
 await frame()
 ensure_title(view,selection,camera)
 q.go("folio")
 q.screen("folio")
 app.pop_menu()
 await frame()
 ensure_title(view,"folio",camera)
 app.closing=true
 app.mix.finish()
 if written:
  for i in 4:
   await process_frame
   RenderingServer.force_draw(false,.033)
 # Defer freeing mixer buses until the dummy audio thread drains the last click.
 var end0=Time.get_ticks_msec()+326
 while Time.get_ticks_msec()<end0:await process_frame
 app.field.clear()
 app.queue_free()
 for i in 4:
  await process_frame
  if written:RenderingServer.force_draw(false,.033)
 for file in DirAccess.get_files_at(q.tmp):DirAccess.remove_absolute(q.tmp.path_join(file))
 DirAccess.remove_absolute(q.tmp)
 print("TRANSPORT ",q.passed," checks ",q.failed," failures")
 quit(int(q.failed>0))

