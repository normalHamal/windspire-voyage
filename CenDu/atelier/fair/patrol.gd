## Smoke the market with pointer, keyboard, controller and all three save paths.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const B=App.B
const A=App.Atlas
var app=App.new()
var c=Check.new()
var args=[]
var shots=""
var name_tag=""
var quality=1
func _initialize():
 args=Array(OS.get_cmdline_user_args())
 shots=args[0]
 name_tag=args[1]
 quality=int(args[2])
 c.install(app)
 run.call_deferred()

func step(count:=3):
 for i in count:
  if app.screen=="builder":app.editor.tick(.032)
  else:
   if app.screen=="play":c.step(2)
   app.menu.tick(.032)
   app.menu.queue_redraw()
  if is_instance_valid(app.field):app.field.draw_frame(.032,app.game_dt)
  app.game_dt=0.
  await process_frame
  if DisplayServer.get_name()!="headless":RenderingServer.force_draw(true,1./30.)
 app.jump_guard=.0

func shoot(label:String,view=null):
 if DisplayServer.get_name()=="headless":return
 var scene=root if view==null else view
 var snap=scene.get_texture().get_image()
 var dest=shots.path_join(name_tag+"_"+label+".png")
 c.check(snap.get_size()==scene.size,"capture "+label)
 c.check(snap.save_png(dest)==OK,"write "+label)
 print("Capture ",dest.get_file()," ",snap.get_size())

func click_box(id:String):
 var e=app.editor
 c.check(e.targets.has(id),"target exists "+id)
 if not e.targets.has(id):return
 var r:Rect2=e.targets[id]
 var factor:=Vector2(root.size)/root.get_visible_rect().size
 var px=r.size*e.factor*factor
 c.check(px.x>=23.96 and px.y>=25.96,"minimum pointer target "+id)
 for x in [.101,.5,.899]:
  for y in [.136,.5,.864]:
   var p=((r.position+r.size*Vector2(x,y))*e.factor*factor).round()/factor
   c.check(e.hot_at(p/e.factor)==id,"inside "+id)
 var pos=(r.get_center()*e.factor*factor).round()
 app.set_process_input(true)
 for down in [true,false]:
  var event=InputEventMouseButton.new()
  event.pressed=down
  event.button_index=MOUSE_BUTTON_LEFT
  event.position=pos
  root.push_input(event,false)
 app.set_process_input(false)
func pointer():
 var e=app.editor
 var d=app.draft
 for i in 7:
  click_box("page"+str(i))
  c.check(d.page==i and d.tool==0,"open page "+str(i+1))
  await step(1)
 for i in B.FAIR.size():
  click_box("tool"+str(i))
  c.check(d.key()==B.FAIR[i],"picked "+B.FAIR[i])
  await step(2)
  c.check(is_instance_valid(e.ghost) and e.ghost.mesh.get_surface_count()==1,"preview "+B.FAIR[i])
  c.check(e.icons.has(B.FAIR[i]),"imported icon "+B.FAIR[i])
 c.key(KEY_7)
 c.check(d.is_stall() and d.key()=="fair_mail","numeric 7")
 c.key(KEY_TAB)
 c.check(d.page==0,"wrap from seventh to first")
 c.pad(JOY_BUTTON_LEFT_SHOULDER,3)
 c.check(d.page==6,"pad wraps left")
 c.pad(JOY_BUTTON_LEFT_SHOULDER,3)
 c.check(d.page==5,"guest next to market")
 c.pad(JOY_BUTTON_RIGHT_SHOULDER,3)
 c.check(d.page==6,"pad reaches seventh page")
 c.pad(JOY_BUTTON_DPAD_LEFT,3)
 c.check(d.key()=="fair_goods","pad changes object")
 c.pad(JOY_BUTTON_Y,3)
 c.check(d.angle==1,"pad rotates")
 d.focus=Vector2.ZERO
 await step(3)
 var target=d.cursor
 c.pad(JOY_BUTTON_A,3)
 c.check(d.info(target)==B.label("fair_goods"),"pad stamps")
 c.pad(JOY_BUTTON_X,3)
 c.check(d.plan.parts.is_empty(),"pad erases")
 c.key(KEY_7)
 c.key(KEY_RIGHT)
 c.key(KEY_SPACE)
 c.check(d.info(d.cursor)==B.label("fair_mail"),"keyboard stamps")
 c.key(KEY_Z,true)
 c.check(d.plan.parts.is_empty(),"keyboard undo")
 c.key(KEY_Y,true)
 c.check(d.plan.parts.size()==1,"keyboard redo")
 c.key(KEY_BACKSPACE)
 c.check(d.plan.parts.is_empty(),"keyboard erases")
 d.angle=0
 d.focus=Vector2.ZERO
 d.size=18.
 await step(3)
 var tile=Vector3(-4.,0.,0.)
 var aim=(e.project(tile)*e.factor).round()
 c.look(aim,Vector2(40.,-36.))
 await step(2)
 c.check(d.cursor==Vector2(-4.,0.),"project pointer")
 c.at(aim,MOUSE_BUTTON_LEFT,true)
 c.at(aim,MOUSE_BUTTON_LEFT,false)
 c.check(d.info(d.cursor)==B.label("fair_mail"),"mouse places")
 c.at(aim,MOUSE_BUTTON_RIGHT,true)
 c.at(aim,MOUSE_BUTTON_RIGHT,false)
 c.check(d.plan.parts.is_empty(),"mouse erases")
func open_market():
 var e=app.editor
 var d=app.draft
 d.angle=0
 for i in range(-5,6):
  for j in range(-1,3):c.place(i*2,j*2,"stone" if (i+j)%3 else "wood")
 for i in B.FAIR.size():c.place((i-4)*2,0,B.FAIR[i])
 for i in 7:
  c.place(i*2-8,2,B.Visitors.ORDER[i*2])
  d.angle=2
  c.place(i*2-8,-2,B.Visitors.ORDER[i*2+1])
  d.angle=0
 c.key(KEY_7)
 c.key(KEY_E)
 c.key(KEY_E)
 d.focus=Vector2(-1.,.0)
 d.size=16.
 d.life=0.
 await step(5)
 var target=(e.project(Vector3(8.,0.,0.))*e.factor).round()
 c.look(target,Vector2(50.,12.))
 await step(3)
 c.check(e.ghost.visible and d.cursor==Vector2(8.,.0),"legal ghost")
 shoot("editor")
 c.key(KEY_6)
 await step(3)
 shoot("guests")
 c.key(KEY_7)
 var guest=(e.project(Vector3(-4.,.0,2.))*e.factor).round()
 c.look(guest,Vector2(0.,60.))
 await step(3)
 c.check(not e.ghost.visible and d.allowed(d.cursor)!="","guest protected")
 shoot("protected")
 c.pad(JOY_BUTTON_DPAD_LEFT,3)
 c.pad(JOY_BUTTON_Y,3)
 await step(3)
 shoot("controller")
 c.key(KEY_F5)
 c.screen("plans")
 c.go("slot3")
 c.screen("builder")
 var restored=app.vault.read("scene",3)
 c.check(restored.has("plan") and restored.plan.parts.size()==d.plan.parts.size(),"saved blueprint")
 var cache=app.field.stage.market.cache
 c.check(cache.size()==8,"one batch per market in editor")
 c.key(KEY_ENTER)
 c.screen("play")
 c.check(app.sim.land.custom,"sandbox")
 c.check(app.sim.land.plans.parts.size()==restored.plan.parts.size(),"applied market")
 c.check(app.field.stage.market.cache.size()==8,"live market")
 c.check(app.field.invited.size()==14,"14 guests in world")
 c.check(app.vault.read("slot",app.active_slot).plan.parts.size()==restored.plan.parts.size(),"game save")
func play():
 var pl=app.sim.players[0]
 var view=app.field.views[0]
 pl.note_time=0.
 app.sim.help=false
 var was=view.vp.size
 if DisplayServer.get_name()!="headless" and quality>0:view.vp.size=Vector2i(1280,720)
 for row in [["entry",.71,7.28,-.156,-.111],["first",-6.81,4.18,.126,-.117],["apothecary",-2.48,3.98,.133,-.094],["bells",.818,3.76,-.012,-.157],["carrier",5.522,4.527,-.189,-.135],["behind",-3.136,-4.127,3.04,-.074]]:
  pl.pos=Vector3(row[1],0.,row[2])
  pl.yaw=row[3]
  pl.body_yaw=row[3]
  pl.pitch=row[4]
  pl.velocity=Vector2.ZERO
  view.rig.reset()
  await step(4)
  shoot(row[0],view.vp)
  if row[0]=="entry":shoot("self")
 var close=app.field.stage.market.cache
 for v in close:
  var block=close[v].node
  c.check(block.get_child_count()==2,"paired LOD")
  var near=block.get_child(0)
  var far=block.get_child(1)
  c.check(near.custom_aabb==far.custom_aabb,"matched culling")
  c.check(near.visibility_range_end==far.visibility_range_begin,"no visibility gap")
  c.check(near.material_override==far.material_override,"shared banking")
 view.vp.size=was
 pl.pos=Vector3(-8.45,.0,3.14)
 pl.yaw=.163
 pl.body_yaw=pl.yaw
 view.rig.reset()
 await step(3)
 c.key(KEY_E)
 await step(3)
 c.screen("talk")
 if app.screen=="talk":
  shoot("dialogue")
  c.pad(JOY_BUTTON_B,3)
  await step(2)
func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=quality
 app._configure("quality")
 await process_frame
 await process_frame
 app.set_process(false)
 c.go("workshop")
 c.go("island")
 c.screen("builder")
 await step(4)
 print("Editor ",root.size," logical ",root.get_visible_rect().size," header target px ",Vector2(48.,52.)*app.editor.factor*Vector2(root.size)/root.get_visible_rect().size)
 await pointer()
 if c.failed==0:await open_market()
 if app.screen=="play":await play()
 app.closing=true
 app.mix.finish()
 if is_instance_valid(app.editor):app._drop_editor()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(c.tmp):DirAccess.remove_absolute(c.tmp.path_join(item))
 DirAccess.remove_absolute(c.tmp)
 print("MARKET UI ",c.passed," checks ",c.failed," failures")
 quit(int(c.failed>0))

