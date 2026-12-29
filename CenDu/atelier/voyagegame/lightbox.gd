## Playable capture, using a disposable vault. This exercises both the input
## layer and the real photo buffer, including close-and-return between views.
extends SceneTree
const Main=preload("res://main.gd")
var app=Main.new()
var s=preload("res://core/self_check.gd").new()
var art=false
var out=""
var filenames:Dictionary={}
func _initialize():
 call_deferred("start")
func pulse():
 await process_frame
 if art:RenderingServer.force_draw(false,1./60.)
func screen(tag:String):
 await pulse()
 await pulse()
 if art:
  await pulse()
  var im=root.get_texture().get_image()
  if not out.is_empty():s.check(im.save_png(out.path_join(tag+".png"))==OK,"write "+tag)
func activate(label:String,k:Key):
 var p=app.photo
 if not art:s.key(k);return
 var box:Rect2=p.hit.get(label,Rect2())
 s.check(box.has_area(),"target for "+label)
 for flag in [true,false]:
  s.at(p.origin+box.get_center()*p.factor,MOUSE_BUTTON_LEFT,flag)
func print_photo(tag:String):
 if not art:return
 var p=app.photo
 var im:Image
 var expected=p.output
 var begin=p.file_no
 if tag=="seaside":activate("photo",KEY_SPACE)
 elif tag=="braid":s.pad(JOY_BUTTON_A)
 else:s.key(KEY_SPACE)
 s.check(p.busy,"start exposure")
 s.key(KEY_SPACE)
 s.key(KEY_TAB)
 s.check(p.output==expected,"lock while writing")
 for i in 8:
  await pulse()
  if not p.busy:break
 s.check(not p.busy and p.file_no==begin+1,"completed exposure "+tag+" "+p.notice)
 if not FileAccess.file_exists(p.latest):return
 im=Image.load_from_file(p.latest)
 s.check(im!=null and not im.is_empty() and im.get_size()==expected,"exact size")
 s.check(not filenames.has(p.latest) and p.latest.begins_with(s.tmp+"/captures/"),"new file in vault")
 filenames[p.latest]=true
 s.check(not im.is_invisible(),"visible")
 if not out.is_empty():
  s.check(DirAccess.copy_absolute(p.latest,out.path_join(tag+".png"))==OK,"archive photo")
 print("Exposure ",tag," ",im.get_size()," ",p.latest.get_file())
 p.life=.0
 p.queue_redraw()
func contents():
 var data=app.sim.serialize()
 data.erase("when")
 return JSON.stringify(data)
func start():
 var args=OS.get_cmdline_user_args()
 art=DisplayServer.get_name()!="headless"
 if art and args.size() and args[0].is_absolute_path():
  out=args[0]
  DirAccess.make_dir_recursive_absolute(out)
 s.install(app)
 root.add_child(app)
 await process_frame
 app.command("new")
 app.switch("play")
 s.screen("play")
 for i in 11:await process_frame
 app.set_physics_process(false)
 s.step(2)
 app._process(.016)
 var saved=contents()
 var at=app.field.views[0].cam.global_transform
 var live=app.field.bodies[app.sim.players[0].id].courier
 var before=live.budget.current
 var rig:Skeleton3D=live.skeleton
 var poses=[]
 for b in rig.get_bone_count():poses.append(rig.get_bone_pose(b))
 s.key(KEY_F3)
 s.screen("photo")
 if app.photo==null:quit(2);return
 var p=app.photo
 var q=p.still
 s.check(not app.menu.visible and app.field.views[0].vp.render_target_update_mode==SubViewport.UPDATE_DISABLED,"only one live view")
 s.check(q.actor==live and q.frame_id==3 and q.expression==-1 and p.output==Vector2i(2560,1440),"adventure face")
 s.check(q.pupil.glasses.size()==1,"temporary iris override")
 var cornea=q.pupil.glasses[0] if not q.pupil.glasses.is_empty() else []
 var primary=q.pupil.value
 await screen("lens")
 activate("feel",KEY_C)
 s.check(q.expression==0,"first expression")
 s.key(KEY_C)
 s.key(KEY_G)
 s.check(q.expression==1 and q.track,"smile, tracking")
 await screen("frame")
 await print_photo("seaside")
 s.key(KEY_V)
 s.check(q.frame_id==4,"eyes")
 s.pad(JOY_BUTTON_START)
 s.check(p.grid,"grid")
 await screen("eye_option")
 s.pad(JOY_BUTTON_X)
 s.pad(JOY_BUTTON_DPAD_RIGHT)
 s.check(q.frame_id==5 and q.cut==1 and p.output==Vector2i(1920,1920),"hair, square")
 s.pad(JOY_BUTTON_LEFT_STICK)
 s.pad(JOY_BUTTON_Y)
 s.check(not q.track and q.light==1,"warm key")
 s.check(q.pupil.value.x<primary.x,"warm focus")
 await screen("square")
 await print_photo("braid")
 s.pad(JOY_BUTTON_DPAD_UP)
 s.check(q.expression==2 and q.frame_id==3,"listening")
 s.pad(JOY_BUTTON_DPAD_DOWN)
 s.check(q.expression==1,"back a face")
 s.key(KEY_Y)
 s.key(KEY_TAB)
 s.key(KEY_L)
 s.key(KEY_X)
 s.key(KEY_Z)
 s.check(q.depth==2 and q.light==2 and q.cut==2 and p.output==Vector2i(1600,2000) and not p.grid,"soft focus, moonlight, vertical")
 s.check(q.pupil.value.x>primary.x,"moon pupil")
 s.key(KEY_B)
 s.key(KEY_UP)
 s.check(q.zoom<1. and q.frame_id==2,"closer waist")
 var angle=q.angle
 var u=Vector2(740.,416.)*p.factor+p.origin
 s.at(u,MOUSE_BUTTON_LEFT,true)
 s.look(u+Vector2(97.,-8.),Vector2(97.,-8.))
 s.at(u,MOUSE_BUTTON_LEFT,false)
 s.check(not is_equal_approx(q.angle,angle),"mouse orbit")
 s.at(u,MOUSE_BUTTON_RIGHT,true)
 s.look(u+Vector2(11.,8.),Vector2(11.,8.))
 s.at(u,MOUSE_BUTTON_RIGHT,false)
 s.check(q.pan.length()>.0,"mouse shift")
 await screen("vertical")
 s.key(KEY_H)
 s.check(p.clean,"clean preview")
 await screen("clean")
 await print_photo("portrait")
 s.key(KEY_ESCAPE)
 s.check(not p.clean,"back once restores overlay")
 s.pad(JOY_BUTTON_RIGHT_STICK)
 s.check(q.pan.is_zero_approx() and q.zoom==1. and is_equal_approx(q.angle,angle),"reset")
 s.stick(4,JOY_AXIS_RIGHT_X,.78)
 s.stick(4,JOY_AXIS_TRIGGER_RIGHT,.77)
 s.stick(4,JOY_AXIS_LEFT_Y,.53)
 p.tick(.01666)
 s.check(q.zoom<1. and not is_equal_approx(q.angle,angle) and q.pan.length()>.0,"pad controls")
 app._on_pad(4,false)
 s.check(p.axes.is_empty() and p.grip==0,"unplug cancels")
 for i in 9:
  var n=q.expression
  s.key(KEY_C)
  s.check(q.expression==(n+2)%9-1,"face cycle")
 s.key(KEY_F3)
 s.screen("unplug")
 app._on_pad(4,true)
 s.screen("play")
 s.check(saved==contents(),"frozen state")
 s.check(cornea.size()>0 and cornea[0].get_surface_override_material(cornea[2])!=cornea[4],"photo cannot leak its iris material")
 s.check(app.photo==null and app.field.views[0].cam.global_transform.is_equal_approx(at),"camera restored")
 s.check(live.budget.current==before and app.field.views[0].vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"single detail and viewport")
 for b in rig.get_bone_count():
  s.check(rig.get_bone_pose(b).is_equal_approx(poses[b]),"original pose "+str(rig.get_bone_name(b)))
 await pulse()
 s.key(KEY_ESCAPE)
 s.screen("pause")
 app.menu.select_id("photo")
 s.check(app.menu.selected()=="photo","pause row")
 await screen("pause")
 s.key(KEY_ENTER)
 s.screen("photo")
 s.key(KEY_ESCAPE)
 s.screen("pause")
 s.check(app.menu.selected()=="photo","pause focus")
 app._begin([Main.Ports.KB,3,4,5])
 s.screen("play")
 s.step(2)
 app._process(.02)
 s.check(app.sim.limit==4 and app.field.views.size()==4,"four cameras")
 var levels=[]
 for h in app.sim.players:
  levels.append(app.field.bodies[h.id].courier.budget.current)
 saved=contents()
 s.key(KEY_F3)
 s.screen("photo")
 q=app.photo.still
 s.key(KEY_Q)
 s.check(q.seat==3 and q.actor.budget.current==0,"previous wrap and full detail")
 s.pad(JOY_BUTTON_RIGHT_SHOULDER)
 s.check(q.seat==0,"next pad")
 s.key(KEY_E)
 s.pad(JOY_BUTTON_RIGHT_SHOULDER)
 s.check(q.seat==2 and q.subject()==app.sim.players[2],"third portrait")
 s.pad(JOY_BUTTON_DPAD_UP)
 s.pad(JOY_BUTTON_LEFT_STICK)
 await screen("party")
 s.pad(JOY_BUTTON_B)
 s.screen("play")
 s.check(contents()==saved,"four saved states")
 for h in app.sim.players:
  s.check(levels[h.index]==app.field.bodies[h.id].courier.budget.current,"restored detail "+str(h.index))
  s.check(app.field.views[h.index].vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"restored viewport "+str(h.index))
 s.step(1)
 await screen("return")
 print("Lightbox checks ",s.passed," failed ",s.failed)
 app.closing=true
 await app.mix.shutdown()
 s.app=null
 app.queue_free()
 for i in 3:await process_frame
 var album=s.tmp.path_join("captures")
 if DirAccess.dir_exists_absolute(album):
  for file in DirAccess.get_files_at(album):DirAccess.remove_absolute(album.path_join(file))
  DirAccess.remove_absolute(album)
 for file in DirAccess.get_files_at(s.tmp):DirAccess.remove_absolute(s.tmp.path_join(file))
 DirAccess.remove_absolute(s.tmp)
 quit(1 if s.failed else 0)

