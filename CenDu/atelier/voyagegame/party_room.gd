## Native party screen capture. The lobby receives synthetic input events from
## four Godot joypad IDs. Pressing B swaps the crew to keyboard + controllers.
## Uses a private vault and never reads or writes player saves.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const Crew=App.Ports
const Ink=preload("res://ui/ink.gd")
var app:=App.new()
var checks:=Check.new()
var folder:=""
var frames:=0

func _initialize():
 folder=OS.get_environment("ATLAS_REVIEW")
 if folder.is_empty():folder=OS.get_cache_dir().path_join("Voyage_Atlas")
 DirAccess.make_dir_recursive_absolute(folder)
 if "--fullhd" in OS.get_cmdline_user_args():
  root.content_scale_size=Vector2i(1920,1080)
  root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 checks.install(app)
 run.call_deferred()

func take(tag:String,expected:Array):
 checks.screen("lobby")
 checks.check(app.lobby==expected,"seat assignments for "+tag)
 checks.check(app.menu.selected()=="coop","ready to play")
 for j in 4:
  var id="face_hero"+("_"+str(j+1) if j>0 else "")
  checks.check(ResourceLoader.exists("res://art/icons/"+id+".png"),"portrait of P"+str(j+1))
  checks.check(app.menu.portrait_icon(id)==id+("_guyan" if app.opts.hair==1 else ""),"hair matches party settings P"+str(j+1))
  await process_frame
 if DisplayServer.get_name()!="headless":
  RenderingServer.force_draw(false)
  var canvas=root.get_texture().get_image()
  if "--fullhd" in OS.get_cmdline_user_args():checks.check(canvas.get_size()==Vector2i(1920,1080),"HD viewport")
  checks.check(canvas.save_png(folder.path_join(tag+".png"))==OK,"save capture")
  frames+=1
  print("PARTY ",tag," ",canvas.get_size()," ",app.lobby)
func inspect_cards():
 checks.key(KEY_ESCAPE)
 checks.screen("title")
 checks.key(KEY_F1)
 checks.screen("guide")
 checks.key(KEY_RIGHT)
 checks.check(app.menu.selected()=="guide1","combat page")
 await card("handbook",["hero","guard","elite","boss"])
 checks.key(KEY_RIGHT)
 checks.key(KEY_RIGHT)
 checks.check(app.menu.selected()=="guide3","construction page")
 await card("tools",["scout","hero"])
 checks.key(KEY_ESCAPE)
 checks.screen("title")
 checks.go("workshop")
 checks.go("courtyard")
 checks.screen("builder")
 checks.key(KEY_4)
 checks.key(KEY_E)
 checks.key(KEY_E)
 checks.check(app.draft.page==3 and app.draft.tool==2,"guard selected")
 checks.check(app.draft.tab().slice(0,5)==["scout","archer","guard","elite","boss"],"five enemy stamps")
 await card("guards",["scout","archer","guard","elite","boss"])
 app._drop_editor()

func card(tag:String,expect:Array):
 for tick in 5:await process_frame
 if DisplayServer.get_name()=="headless":return
 RenderingServer.force_draw(false)
 for key in expect:
  checks.check(Ink.icons.has(key),"loaded "+key)
  if Ink.icons.has(key):
   var art=Ink.icons[key]
   checks.check(art.get_size()==Vector2(256.,256.),"size of "+key)
 var image=root.get_texture().get_image()
 checks.check(image.save_png(folder.path_join(tag+".png"))==OK,"save "+tag)
 print("GUIDE ",tag," ",image.get_size())
 frames+=1

func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=2
 app._configure("quality")
 await process_frame
 checks.go("lobby")
 for i in 4:checks.pad(JOY_BUTTON_A,i)
 await take("party_pads",[0,1,2,3])
 for i in range(3,-1,-1):checks.pad(JOY_BUTTON_B,i)
 checks.key(KEY_SPACE)
 checks.key(KEY_ENTER)
 await take("party_keys",[Crew.KB,Crew.KEYS])
 checks.pad(JOY_BUTTON_A,0)
 checks.pad(JOY_BUTTON_A,1)
 await take("party_mixed",[Crew.KB,Crew.KEYS,0,1])
 if "--cards" in OS.get_cmdline_user_args():await inspect_cards()
 app.closing=true
 app.set_process(false)
 await app.mix.shutdown()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(checks.tmp):DirAccess.remove_absolute(checks.tmp.path_join(item))
 DirAccess.remove_absolute(checks.tmp)
 print("PARTY_SCREEN ",checks.passed," checks passed, ",checks.failed," failures, ",frames," images")
 quit(int(checks.failed>0))
