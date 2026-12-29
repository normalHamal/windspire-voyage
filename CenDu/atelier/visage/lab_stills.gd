extends SceneTree
const Scene=preload("res://Lab.tscn")
var g=Scene.instantiate()
var path:=""
func _initialize():call_deferred("start")
func snap(which):
 g.hud.queue_redraw()
 for j in 4:
  RenderingServer.force_draw(false)
  await process_frame
 var picture=root.get_texture().get_image()
 print(which," ",picture.get_size())
 assert(picture.save_png(path+"/"+which+".png")==OK)
func start():
 path=OS.get_cmdline_user_args()[0]
 root.add_child(g)
 g.set_process(false)
 g.sound.mute(true)
 await process_frame
 g.choose("Idle")
 g.position_clip(18.)
 g.paused=true
 g.frame_studio()
 await snap("set")
 g.toggle_gaze()
 for idx in g.acting.options():
  g.cycle_expression()
  if g.acting.speaking():g.acting.speech_at=3.847
  g.frame_studio()
  g.fixate(0.)
  await snap(g.acting.caption())
  g.acting.speech_at=-1.
 g.manual()
 await snap("manual")
 g.manual()
 g.cycle_expression()
 assert(not g.expression_enabled)
 g.turn=false
 g.reset_lens(2)
 g.azimuth=15.
 g.frame_studio()
 g.fixate(.0)
 g.hud.hide()
 await snap("gazehigh")
 g.hud.show()
 g.practice_mode()
 for i in 44:g.trial.simulate(1./60.)
 await snap("trial")
 g.practice_mode()
 g.queue_free()
 for j in 3:await process_frame
 quit()
