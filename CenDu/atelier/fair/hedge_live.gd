## Smoke the market with pointer, keyboard, controller and all three save paths.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const L=preload("res://fair/lanes.gd")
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


func look():
 var pl=app.sim.players[0]
 var view=app.field.views[0]
 pl.note_time=0.
 app.sim.help=false
 var was=view.vp.size
 var shots3=[
  ["spawn",.0,12.,.0,-.11],
  ["main",.0,8.34,.0,-.083],
  ["post",-5.32,9.92,-.141,-.112],
  ["merchant",5.183,10.03,.115,-.057],
  ["oath",-3.88,3.427,-.141,-.057],
  ["mint",-7.41,.201,-1.598,-.083],
  ["forge",4.367,3.447,-.107,-.094],
  ["armor",7.421,-.201,1.557,-.061],
  ["upper",.0,-2.33,-.428,-.08],
  ["bells",-5.583,-4.31,-.136,-.085],
  ["stars",5.617,-4.68,.137,-.063],
  ["parade",.0,-10.91,PI,-.157]
 ]
 shots3=shots3.filter(func(q):return q[0] in ["spawn","post","merchant","mint"])
 if DisplayServer.get_name()!="headless":view.vp.size=Vector2i(1280,720) if quality else Vector2i(992,558)
 for row in shots3:
  pl.pos=app.sim.land.position(row[1],row[2])
  pl.yaw=row[3]
  pl.body_yaw=row[3]
  pl.pitch=row[4]
  pl.velocity=Vector2.ZERO
  pl.grounded=true
  pl.note_time=0.
  view.rig.reset()
  await step(5)
  c.check(not app.sim.land.blocked(pl.xy(),pl.pos.y,pl.radius),"walk "+row[0])
  shoot(row[0],view.vp)
  if row[0]=="spawn":shoot("hud")
  print(row[0]," at ",pl.pos," lens ",view.cam.global_position," FOV ",view.cam.fov," time ",app.sim.local_time)
 var cam:Camera3D=view.cam
 cam.cull_mask=0xfffff
 for row in [
  ["plant",Vector3(-10.3,1.05,6.73),Vector3(-12.,.34,6.),38.],
  ["field",Vector3(-10.,1.05,7.76),Vector3(-11.,.46,5.59),48.],
  ["stone",Vector3(10.2,1.37,11.44),Vector3(12.,.637,10.),42.],
  ["far",Vector3(-3.02,3.65,19.71),Vector3(-10.31,.67,8.72),39.],
  ["green",Vector3(12.63,1.473,15.02),Vector3(9.961,.889,5.92),47.3]
 ]:
  cam.global_position=row[1]
  cam.look_at(row[2])
  cam.fov=row[3]
  for i in 3:
   await process_frame
   if DisplayServer.get_name()!="headless":RenderingServer.force_draw(true,1./30.)
  shoot(row[0],view.vp)
 view.vp.size=was
func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=quality
 app._configure("quality")
 await process_frame
 await process_frame
 app.set_process(false)
 var p=L.make()
 app._edit(p,true)
 app.editor.perform("page1")
 app.editor.perform("tool7")
 app.draft.life=.0
 app.draft.size=30.
 app.draft.focus=Vector2.ZERO
 c.look(Vector2(31.,183.),Vector2(62.,13.))
 c.screen("builder")
 await step(6)
 shoot("editor")
 app.editor.perform("tool6")
 await step(3)
 shoot("rocks")
 c.check(app.field.stage.market.cache.size()==8,"one batch per shop")
 c.key(KEY_F5)
 c.screen("plans")
 c.go("slot3")
 c.screen("builder")
 c.check(app.vault.read("scene",3).plan.parts.size()==p.parts.size(),"saved")
 c.key(KEY_ENTER)
 c.screen("play")
 c.check(app.sim.land.townsfolk.size()==14,"all 14 guests")
 await step(7)
 await look()
 app.closing=true
 app.mix.finish()
 if is_instance_valid(app.editor):app._drop_editor()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(c.tmp):DirAccess.remove_absolute(c.tmp.path_join(item))
 DirAccess.remove_absolute(c.tmp)
 print("MARKET TOUR ",c.passed," checks ",c.failed," failures")
 quit(int(c.failed>0))

