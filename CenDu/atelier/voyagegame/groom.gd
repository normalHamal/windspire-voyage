## Live UI, skin cache, pose continuity, per-view responsiveness and settings.
## Exercise the same hardware events as the desktop build. Never touch a real save.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const Budget=preload("res://world/rig_budget.gd")
var app:=App.new()
var c:=Check.new()
var out:=""
var write_stills:=false
func _initialize():
 c.install(app)
 var argv=OS.get_cmdline_user_args()
 if argv.size() and DisplayServer.get_name()!="headless":
  out=argv[0]
  DirAccess.make_dir_recursive_absolute(out)
  write_stills=true
 go.call_deferred()
func frame(name:=""):
 app.jump_guard=0.
 for i in 3:
  if is_instance_valid(app.folio):
   app.folio.tick(1./60.)
   app.folio.queue_redraw()
  elif app.screen=="settings":
   app.menu.tick(.017)
   app.menu.queue_redraw()
  await process_frame
  if write_stills:RenderingServer.force_draw(false,1./60.)
 if name!="" and write_stills:
  var tex=root.get_texture().get_image()
  c.check(tex.save_png(out+"/"+name+".png")==OK,"saved plate "+name)
func check_hair(budget,desired:int):
 c.check(budget.applied==desired and desired==Budget.style,"shared preference")
 c.check(budget.parts.size()>=3,"budget active")
 c.check(is_instance_valid(budget.fittings.jewellery),"rigid clasps present")
 var moving
 for node in budget.parts:
  if "Hair and" in node.name:moving=node
 c.check(moving!=null and moving.mesh and moving.visible,"visible moving hair")
 c.check(budget.fittings.jewellery.mesh.get_surface_count()>=1,"rigid fittings")
 c.check(moving.mesh.get_surface_count()>=1,"deforming tail")
 return moving.mesh
func inspect():
 c.go("folio")
 await frame("Fuyun")
 c.screen("folio")
 if app.screen!="folio":return
 var panel=app.folio
 var stage=panel.exhibit
 c.check(stage.code=="hero","starts on actor")
 var budget=stage.actor.courier.budget
 var fresh=check_hair(budget,0)
 c.check(stage.pupil.glasses.size()==1,"light meter installed")
 c.key(KEY_C)
 c.key(KEY_V)
 await frame()
 c.key(KEY_SPACE)
 await frame("Fuyun_Still")
 var time=stage.clock
 var lens=stage.mode
 var angle=stage._angle
 var values=[]
 for i in stage.eyes.get_bone_count():values.append(stage.eyes.get_bone_pose(i))
 var pupil=stage.pupil.glasses[0][4]
 c.key(KEY_K)
 # The camera keeps interpolating after a lens change even when the
 # animation is paused. Compare before the next focus() call.
 for i in values.size():c.check(stage.eyes.get_bone_pose(i).is_equal_approx(values[i]),"no pose jump "+str(i))
 await frame("Guyan_Still")
 var old=check_hair(budget,1)
 c.check(old!=fresh,"alternatives use different data")
 c.check(stage.frozen and stage.clock==time and stage.mode==lens and stage._angle==angle,"pause, time, light, view")
 c.check(stage.pupil.glasses.size()==1 and stage.pupil.glasses[0][4]==pupil,"same skin and iris")
 c.check(panel.hit.has("hair"),"button on hero")
 if panel.hit.has("hair"):
  var point=panel.hit.hair.get_center()
  c.check(panel.at(point)=="hair","button not masked")
  var m=panel.origin+point*panel.factor
  c.at(m,MOUSE_BUTTON_LEFT,true)
  c.at(m,MOUSE_BUTTON_LEFT,false)
  await frame()
  c.check(check_hair(budget,0)==fresh,"click restores exact cached mesh")
 stage.frame(4,true)
 c.pad(JOY_BUTTON_LEFT_STICK)
 await frame("Guyan_Pad")
 c.check(check_hair(budget,1)==old and panel.using_pad,"stick restores ties")
 c.check(panel.hit.has("hair") and not panel.hit.has("gaze"),"LS on hair view")
 stage.frame(2,true)
 var follow=stage.gaze
 c.pad(JOY_BUTTON_LEFT_STICK)
 await frame("Gaze_Pad")
 c.check(stage.gaze!=follow and panel.hit.has("gaze") and not panel.hit.has("hair"),"LS on a portrait switches gaze")
 c.key(KEY_D)
 await frame()
 c.key(KEY_K)
 c.check(Budget.style==1 and stage.code!="hero" and not panel.hit.has("hair"),"residents keep style")
 c.key(KEY_A)
 await frame()
 c.check(check_hair(stage.actor.courier.budget,1)==old,"return to actor")
 c.key(KEY_ESCAPE)
 await frame()
 c.screen("title")
 c.check(not app.needs_save and app.vault.settings().hair==1,"saved on exit")
func play():
 app._start(App.Journey.new(4,App.Trial.make()),[App.Ports.KB,App.Ports.KEYS,2,3],-1)
 c.screen("play")
 app.field.draw_frame(.016,.016)
 app.switch("pause")
 app.open_menu("settings","hair")
 await frame("Settings")
 c.screen("settings")
 c.check(app.menu.selected()=="hair","hair in settings")
 for cycle in 4:
  app.menu.adjust(1)
  for p in app.sim.players:
   var g=app.field.bodies[p.id].courier.budget
   c.check(g.index==p.index and g.current==2,"seat and detail grade")
   check_hair(g,cycle%2)
 app.menu.adjust(1)
 app.back()
 c.check(not app.needs_save and app.vault.settings().hair==0,"saved from menu")
 var config=app.vault.settings()
 for bad in [-15,68]:
  config.hair=bad
  c.check(app.vault.write("settings",0,config),"temporary settings")
  c.check(app.vault.settings().hair==clampi(bad,0,1),"bounds")
 config.erase("hair")
 c.check(app.vault.write("settings",0,config) and app.vault.settings().hair==0,"preference migration")
func go():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process(false)
 app.set_process_input(false)
 c.check(app.opts.hair==0,"fresh default")
 await frame()
 await inspect()
 if c.failed==0:await play()
 app.closing=true
 await app.mix.shutdown()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(c.tmp):DirAccess.remove_absolute(c.tmp.path_join(item))
 DirAccess.remove_absolute(c.tmp)
 print("COIFFURE ",c.passed," checks passed, ",c.failed," failures")
 quit(int(c.failed>0))

