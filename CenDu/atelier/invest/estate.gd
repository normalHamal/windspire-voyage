## Navigate the blueprint and the playable courtyard using ordinary shell input.
## Optional first argument is a scratch image directory, add clean for a full-quality travel plate.
## Saves never use the live vault.
extends SceneTree
const Main=preload("res://main.gd")
const P=Main.Ports
const J=Main.Journey
const B=J.B
const Seats=[P.KB,P.KEYS,3,9]
var game:=Main.new()
var check=preload("res://core/self_check.gd").new()
var capture:=false
var clean:=false
var folder:=""
func _initialize():call_deferred("run")
func test(value:bool,message:String):check.check(value,message)
func span(n:int,physics:=false):
 for j in n:
  if physics:check.step(2)
  game._process(1./30.)
func picture(label:String):
 if not capture:return
 if clean and game.screen=="play" and game.field.views.size()==1:game.field.views[0].hud.hide()
 for n in 2:await process_frame
 await RenderingServer.frame_post_draw
 var result=root.get_texture().get_image()
 test(result!=null and result.save_png(folder.path_join(label+".png"))==OK,"image "+label)
 print("GATE ",label," ",result.get_size())
func jump_to(x:float,z:float,yaw:float,tag:String):
 var hero=game.sim.players[0]
 hero.pos=game.sim.land.position(x,z)
 hero.yaw=yaw
 hero.body_yaw=yaw
 hero.pitch=-.12
 hero.tip("",0.)
 span(17,true)
 await picture(tag)
func run():
 var args:=OS.get_cmdline_user_args()
 capture=DisplayServer.get_name()!="headless" and not args.is_empty()
 if capture:
  folder=args[0]
  DirAccess.make_dir_recursive_absolute(folder)
 check.install(game)
 root.add_child(game)
 for j in 5:await process_frame
 game.set_process(false)
 game.set_physics_process(false)
 clean="clean" in args
 game.opts.quality=2 if clean else 1
 check.go("workshop")
 game.menu.select_id("retreat")
 span(21)
 await picture("plans")
 check.go("retreat")
 check.screen("builder")
 var draft=game.draft
 var edit=game.editor
 var land=game.field.stage
 span(12)
 test(draft.halls.size()==7 and draft.is_hall(),"open sample")
 test(land.galleries.size()==7 and not land.playing,"existing buildings have a section view")
 for h in land.galleries.values():
  var cut:Node=h.find_child("Skirt",true,false)
  test(cut!=null and cut.visible,"roof cut")
 test(edit.actor_nodes.size()==7,"seven residents")
 await picture("plan")
 var snap=draft.plan.duplicate(true)
 edit.keyboard_cursor=true
 edit.pad=true
 draft.set_cursor(Vector2(-12.,12.))
 draft.focus=draft.cursor
 draft.angle=0
 draft.size=21.
 draft.life=.0
 span(3)
 await picture("chamber")
 check.key(KEY_BRACKETRIGHT)
 test(draft.guild==1,"district variants")
 check.key(KEY_SPACE)
 span(3)
 test(draft.halls.size()==7 and draft.cells[Vector2i(-6,6)].object.guild=="court","replace active crest")
 check.key(KEY_Z,true)
 span(2)
 test(draft.plan.parts==snap.parts and draft.halls.size()==7,"undo trim")
 check.key(KEY_BACKSPACE)
 span(2)
 test(draft.halls.size()==6 and draft.guests.has("ling"),"take building away, keep inhabitants")
 await picture("preview")
 check.key(KEY_Z,true)
 span(2)
 test(draft.plan.parts==snap.parts,"restore map")
 check.pad(JOY_BUTTON_Y)
 test(draft.angle==1,"turn with pad")
 check.pad(JOY_BUTTON_DPAD_UP)
 test(draft.guild==2,"textile with pad")
 check.key(KEY_F5)
 check.screen("plans")
 check.go("slot0")
 check.screen("builder")
 test(game.vault.read("scene",0).plan.parts==JSON.parse_string(JSON.stringify(snap.parts)),"saved 7 halls")
 check.key(KEY_ENTER)
 check.screen("play")
 var s=game.sim
 test(s.land.townsfolk.size()==7 and s.land.boxes.size()==7 and s.land.custom,"populated")
 test(game.field.stage.galleries.size()==7 and game.field.stage.playing,"whole roofs")
 span(35,true)
 await picture("door")
 await jump_to(.0,3.13,.0,"stairs")
 if clean:
  await jump_to(.0,2.1,.0,"path")
  await jump_to(.0,-.8,.0,"lamps")
  await jump_to(2.1,-5.6,-.65,"gate")
 await jump_to(-6.47,12.,-PI*.5,"porch")
 await jump_to(-10.124,12.,-PI*.5,"tabernacle")
 await jump_to(-11.634,10.48,-2.099,"visit")
 var nearby=s.nearby(s.players[0])
 print("Near ",nearby.get("name",""))
 check.key(KEY_E)
 check.step(2)
 if game.screen=="talk":
  test(s.story.speaking=="ling" and s.story.visit!="","visitor role")
  span(16)
  await picture("speaker")
  check.go("bye")
 else:test(false,"meet the postmaster")
 check.screen("play")
 game._load(0,Seats.duplicate())
 for j in 3:await process_frame
 test(game.sim.players.size()==4 and game.field.views.size()==4,"four-way play")
 test(game.field.stage.galleries.size()==7,"persistent houses")
 for i in 4:
  var p=game.sim.players[i]
  var row=Main.Guesthouse.ROWS[i]
  var dir:=B.Hall.axis(row[2]*PI*.5)
  var loc:=Vector2(row[0],row[1])+dir*(2.11 if i%2 else 5.86)
  p.pos=B.v3(loc,game.sim.land.height(loc))
  p.yaw=B.bearing(-dir)
  p.body_yaw=p.yaw
  p.pitch=-.133
 span(22,true)
 await picture("party")
 print("ESTATE ",check.passed," checks, ",check.failed," failures")
 game.mix.finish()
 check.app=null
 game.queue_free()
 for j in 7:await process_frame
 for leaf in DirAccess.get_files_at(check.tmp):DirAccess.remove_absolute(check.tmp.path_join(leaf))
 DirAccess.remove_absolute(check.tmp)
 quit(int(check.failed>0))
