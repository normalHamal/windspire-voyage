## End-to-end portrait entrance including a returning player's settings.
extends SceneTree
const Main=preload("res://main.gd")
const Wardrobe=preload("res://world/rig_budget.gd")
var game:=Main.new()
var failures=[]
var total:=0
var out:String
var visible:=true
func check(ok,label):
 total+=1
 if not ok:
  printerr("FAILED ",label)
  failures.append(label)
func _initialize():call_deferred("begin")
func step(frames:int):
 for j in frames:game._process(1./30.)
func plate(name0:String):
 if not visible:return
 for j in 3:
  await process_frame
  RenderingServer.force_draw(false,1./30.)
 var i:=root.get_texture().get_image()
 check(i.save_png(out.path_join(name0+".png"))==OK,"image")
 print("Salon ",name0," ",i.get_size())
func tap(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 game._input(e)
 e.pressed=false
 game._input(e)
func begin():
 out=OS.get_cmdline_user_args()[0]
 visible=DisplayServer.get_name()!="headless"
 var tmp=out.path_join("witness")
 game.vault=Main.Vault.new(tmp)
 var prefs:Dictionary=game.vault.settings()
 prefs.hair=1
 check(game.vault.write("settings",0,prefs),"seed")
 root.add_child(game)
 game.set_process(false)
 game.set_physics_process(false)
 game.testing=true
 check(game.screen=="folio","quick start")
 if game.screen!="folio":quit(1);return
 var f=game.folio
 var v=f.exhibit
 step(10)
 check(v.code=="hero" and v.mode==2 and Wardrobe.style==0,"face")
 await plate("First")
 tap(KEY_K)
 check(Wardrobe.style==1,"return")
 step(3)
 await plate("Second")
 tap(KEY_K)
 tap(KEY_Y)
 step(28)
 check(v.acting.speaking() and v.acting.line()=="把信给我吧。","line A")
 await plate("Letter")
 tap(KEY_SPACE)
 var t=v.acting.line_time()
 step(52)
 check(is_equal_approx(t,v.acting.line_time()),"paused")
 tap(KEY_SPACE);step(80)
 check(v.acting.line()=="风一来，咱们就出发。","line B")
 await plate("Wind")
 tap(KEY_Y)
 step(3)
 check(v.acting.line_time()<.11,"repeat")
 tap(KEY_C)
 check(not v.acting.speaking() and v.acting.state==0,"cycle")
 tap(KEY_C)
 step(21)
 tap(KEY_V)
 step(21)
 await plate("Iris")
 tap(KEY_V)
 step(21)
 await plate("Tail")
 tap(KEY_ESCAPE)
 step(6)
 check(game.screen=="title","leave gallery")
 check(Wardrobe.style==1 and game.opts.hair==1 and game.vault.settings().hair==1,"prior style")
 game.open_menu("folio")
 check(game.folio.exhibit.mode==1 and not game.folio.fitting,"normal gallery entry")
 step(14)
 await plate("Waist")
 game.folio.perform("body")
 step(23)
 check(game.folio.exhibit.mode==0,"full length")
 await plate("Body")
 tap(KEY_K)
 tap(KEY_ESCAPE)
 step(4)
 check(game.opts.hair==0 and game.vault.settings().hair==0,"K retains selection in regular gallery")
 game.free()
 await process_frame
 print("Salon checks ",total," issues ",failures)
 quit(0 if failures.is_empty() else 1)

