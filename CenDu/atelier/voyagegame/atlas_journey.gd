## Exercise the actual main + menu + viewport stack with four distinct input
## device IDs. The helper opens a dedicated temporary vault and title screen.
extends SceneTree
const App=preload("res://main.gd")
const SelfCheck=preload("res://core/self_check.gd")
const B=App.B
const P=App.Ports
var app:=App.new()
var probe:=SelfCheck.new()
var ids:=[0,2,4,7]
var shots:=false
var folder:=""
func _initialize():
 folder=OS.get_environment("ATLAS_REVIEW")
 shots=folder!="" and DisplayServer.get_name()!="headless"
 if shots:DirAccess.make_dir_recursive_absolute(folder)
 probe.install(app)
 run.call_deferred()

func require(b:bool,message:String):probe.check(b,message)
func button(k:JoyButton,which:=2):probe.pad(k,ids[which])
func key(k:Key):probe.key(k)
func go(id:String):probe.go(id)
func screen(k:String):probe.screen(k)
func save_frame(tag:String):
 app.menu.tick(.02)
 for n in (4 if shots else 1):await process_frame
 if shots:
  RenderingServer.force_draw(false)
  var image=root.get_texture().get_image()
  require(image.save_png(folder.path_join(tag+".png"))==OK,"write image "+tag)
 print("ROUTE_VIEW ",tag," ",app.screen," P",app.seat+1)
func drag(start:Vector2,finish:Vector2):
 probe.at(start,MOUSE_BUTTON_LEFT,true)
 var move:=InputEventMouseMotion.new()
 move.button_mask=MOUSE_BUTTON_MASK_LEFT
 move.position=finish
 move.relative=finish-start
 app._input(move)
 probe.at(finish,MOUSE_BUTTON_LEFT,false)
func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=0
 app._configure("quality")
 await process_frame
 go("lobby")
 for i in 4:button(JOY_BUTTON_A,i)
 require(app.lobby==ids,"independent controller registration")
 await save_frame("party")
 button(JOY_BUTTON_START)
 screen("play")
 if app.screen!="play":
  await finish()
  return
 require(app.ports.layout==ids and app.sim.limit==4,"four controllers and travellers")
 require(app.field.views.size()==4,"four live cameras")
 for i in 4:
  probe.stick(ids[i],JOY_AXIS_RIGHT_X,(-1. if i%2 else 1.)*(.41+i*.13))
 probe.step(9)
 for i in 4:
  var p=app.sim.players[i]
  require(p.yaw*(-1. if i%2 else 1.)>.037,"camera rotation "+str(i))
  probe.stick(ids[i],JOY_AXIS_RIGHT_X,.0)
 await save_frame("four")
 button(JOY_BUTTON_START)
 screen("pause")
 go("map")
 screen("map")
 var menu=app.menu
 require(app.seat==2 and menu.items.size()==8,"P3 and seven lamp records")
 require(menu.items[3][1]!=menu.items[4][1],"different north and south gate names")
 await save_frame("travel")
 if shots:
  for lamp in app.sim.land.markers:require(menu.targets.has("port:"+lamp.id),"all seven lamps on a single page")
 button(JOY_BUTTON_RIGHT_SHOULDER)
 require(app.seat==3,"map owner with RB")
 button(JOY_BUTTON_LEFT_SHOULDER)
 require(app.seat==2,"map owner with LB")
 button(JOY_BUTTON_DPAD_DOWN)
 require(menu.selected()=="port:base","first lamp")
 button(JOY_BUTTON_A)
 require(app.screen=="map" and menu.map_zoom and menu.msg_time>0. and app.sim.lamps.is_empty(),"unlit lamp only shows its location")
 await save_frame("unlit")
 probe.stick(ids[2],JOY_AXIS_RIGHT_X,.915)
 menu.tick(.054)
 probe.stick(ids[2],JOY_AXIS_RIGHT_X,.0)
 require(menu.pan_at.is_finite() and menu.pan_at.x>menu.paper_origin.x,"right stick pans east")
 require(menu.selected()=="back","moving the map cannot launch a warp")
 var point=menu.pan_at
 probe.press(KEY_A,true)
 menu.tick(.051)
 probe.press(KEY_A,false)
 require(menu.pan_at.x<point.x,"keyboard pans west")
 var middle:Vector2=menu.origin+App.Menu.PAPER_RECT.get_center()*menu.factor
 point=menu.pan_at
 drag(middle,middle+Vector2(-81.,29.))
 require(menu.pan_at.x>point.x and menu.pan_at.y<point.y,"pointer drag direction")
 require(not menu.drag_point.is_finite(),"pointer release")
 probe.at(middle,MOUSE_BUTTON_WHEEL_DOWN,true)
 require(not menu.map_zoom and not menu.pan_at.is_finite(),"wheel resets map")
 await save_frame("full")
 probe.at(middle,MOUSE_BUTTON_WHEEL_UP,true)
 require(menu.map_zoom and menu.pan_at.is_finite(),"pointer-centred zoom")
 key(KEY_X)
 require(not menu.map_zoom,"keyboard zoom")
 button(JOY_BUTTON_X)
 require(menu.map_zoom,"controller zoom")
 button(JOY_BUTTON_X)
 button(JOY_BUTTON_B)
 screen("pause")
 button(JOY_BUTTON_B)
 screen("play")
 key(KEY_M)
 require(app.screen=="map" and app.seat==0,"all-controller keyboard map fallback")
 key(KEY_E)
 require(app.seat==1 and app.screen=="map","map traveller next")
 key(KEY_Q)
 require(app.seat==0,"map traveller previous")
 key(KEY_M)
 screen("play")
 var p=app.sim.players[0]
 p.pos=app.sim.land.landmarks.base.pos+Vector3.RIGHT*1.15
 app.sim.light(app.sim.land.landmarks.base,p)
 probe.step()
 var saved_p1:=p.pos as Vector3
 var saved_p2:=app.sim.players[1].pos as Vector3
 var saved_p4:=app.sim.players[3].pos as Vector3
 var old:=app.sim.players[2].pos as Vector3
 button(JOY_BUTTON_START)
 go("map")
 button(JOY_BUTTON_DPAD_DOWN)
 button(JOY_BUTTON_A)
 screen("play")
 require(app.sim.players[2].pos!=old and app.sim.players[2].checkpoint=="base","warp only P3")
 require(p.pos==saved_p1 and app.sim.players[1].pos==saved_p2 and app.sim.players[3].pos==saved_p4,"other positions stay intact")
 button(JOY_BUTTON_START)
 go("map")
 button(JOY_BUTTON_Y)
 screen("book")
 menu.select_id("region/court")
 button(JOY_BUTTON_A)
 screen("play")
 require(app.sim.story.tracked=="s0" and app.sim.story.route=="court","track court with A")
 probe.step()
 var index=app.vault.read("slot",app.active_slot)
 require(index.chronicle.get("route")=="court" and index.chronicle.tracked=="s0","persist region and marker")
 var first=app.sim.all.s0
 app.sim._damage(first,10000.,"sword",p)
 probe.step()
 require(app.sim.story.route=="court" and app.sim.story.tracked=="s1","move to second guard on kill")
 key(KEY_F2)
 screen("book")
 menu.select_id("region/court")
 await save_frame("follow")
 key(KEY_TAB)
 require(menu.page==1,"read letters")
 button(JOY_BUTTON_BACK)
 require(menu.page==0,"close letter")
 button(JOY_BUTTON_A)
 require(app.sim.story.route=="" and app.sim.story.tracked=="","cancel ongoing route")
 button(JOY_BUTTON_START)
 go("map")
 app._on_pad(ids[1],false)
 require(app.disconnected.has(ids[1]),"note pad loss while the chart is open")
 button(JOY_BUTTON_B)
 button(JOY_BUTTON_B)
 screen("unplug")
 app._on_pad(ids[1],true)
 screen("play")
 button(JOY_BUTTON_START)
 go("rebind")
 for j in 4:button(JOY_BUTTON_X)
 key(KEY_ENTER)
 require(app.lobby==[P.KEYS],"keep just the arrow keys")
 go("coop")
 screen("play")
 key(KEY_ESCAPE)
 key(KEY_ESCAPE)
 var from:=app.sim.players[0].pos as Vector3
 probe.press(KEY_UP,true)
 probe.step(16)
 probe.press(KEY_UP,false)
 require(app.ports.device_for(0)==P.KEYS and from.distance_to(app.sim.players[0].pos)>.1,"arrow keys reclaim focus after pause")
 key(KEY_ESCAPE)
 go("rebind")
 go("remove")
 for i in 4:button(JOY_BUTTON_A,i)
 button(JOY_BUTTON_START)
 require(app.ports.layout==ids and app.sim.limit==4,"four controllers return")
 await save_frame("restored")
 await finish()
func finish():
 app.closing=true
 await app.mix.shutdown()
 app.field.clear()
 var count=probe.passed
 var errors=probe.failed
 var dir=probe.tmp
 app.queue_free()
 await process_frame
 for filename in DirAccess.get_files_at(dir):DirAccess.remove_absolute(dir.path_join(filename))
 DirAccess.remove_absolute(dir)
 print("ROUTE_UI ",count," checks passed, ",errors," failures")
 quit(1 if errors else 0)
