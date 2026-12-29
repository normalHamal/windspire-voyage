## Smoke the actual title, simulated buttons and mouse hit boxes in a separate vault.
extends SceneTree
const Main=preload("res://main.gd")
var app=Main.new()
var session=preload("res://core/self_check.gd").new()
var art=false
var base="shelf"
var full=false
func _initialize():
 call_deferred("begin")
func verify(test:bool,label:String):session.check(test,label)
func still(tag:String):
 await process_frame
 await process_frame
 if not art:return
 for i in 3:
  RenderingServer.force_draw(false,1./60.)
  await process_frame
 var im=root.get_texture().get_image()
 var output=ProjectSettings.globalize_path("res://../.work/shots") if ProjectSettings.globalize_path("res://").trim_suffix("/").get_file()=="Voyage" else ProjectSettings.globalize_path("res://../shots")
 DirAccess.make_dir_recursive_absolute(output)
 var out=output+"/"+base+"_"+tag+".png"
 verify(im.save_png(out)==OK,"Writing "+tag)
 print("Study ",tag," ",im.get_size())
func press(k:int):
 for down in [true,false]:
  var jb=InputEventJoypadButton.new()
  jb.device=3;jb.button_index=k;jb.pressed=down;app._input(jb)
func click(node:String):
 var view=app.folio
 var area:Rect2=view.hit.get(node,Rect2())
 verify(area.has_area(),node+" geometry")
 var pos=view.origin+area.get_center()*view.factor
 for down in [true,false]:
  var q=InputEventMouseButton.new()
  q.button_index=MOUSE_BUTTON_LEFT;q.pressed=down;q.position=pos
  app._input(q)
func begin():
 var args=OS.get_cmdline_user_args()
 if args.size():base=args[0]
 full="full" in args
 session.install(app)
 art=DisplayServer.get_name()!="headless"
 root.add_child(app)
 for i in 7:await process_frame
 app.menu.select_id("folio")
 verify(app.menu.selected()=="folio","title entry")
 await still("title")
 session.key(KEY_ENTER)
 session.screen("folio")
 if app.screen!="folio":
  quit(2);return
 var album=app.folio
 var lens=album.exhibit
 verify(album.shelves[0].size()==16 and album.shelves[1].size()==5 and album.shelves[2].size()==21 and album.shelves[3].size()==25 and album.shelves[4].size()==11 and album.shelves[5].size()==12 and album.shelves[6].size()==7,"inventory")
 session.key(KEY_7)
 for j in 27:album.tick(1./60.)
 verify(lens.chapter==6,"numeric seventh page")
 for index in 7:
  album.change(6,index)
  verify(lens.botany!=null,"model")
  for size0 in 3:
   lens.frame(size0,true)
   for j in 24:album.tick(1./60.)
   await still(lens.code+str(size0))
 session.key(KEY_ESCAPE)
 session.screen("title")
 verify(app.menu.selected()=="folio" and app.menu.visible,"title focus")
 await process_frame
 verify(not is_instance_valid(album),"teardown")
 verify(app.vault.latest()==-1,"no save touched")
 session.key(KEY_ENTER)
 session.screen("folio")
 await process_frame
 press(JOY_BUTTON_B)
 session.screen("title")
 await process_frame
 print("Shelf checks ",session.passed," failed ",session.failed)
 app.set_process(false)
 app.mix.finish()
 # The audio driver drains buffers on wall time, even with --fixed-fps.
 var drain=Time.get_ticks_msec()+380
 while Time.get_ticks_msec()<drain:
  await process_frame
  OS.delay_usec(6000)
 session.app=null
 app.queue_free()
 for j in 3:await process_frame
 await create_timer(.397).timeout
 await process_frame
 await process_frame
 DirAccess.remove_absolute(session.tmp)
 quit(1 if session.failed>0 else 0)

