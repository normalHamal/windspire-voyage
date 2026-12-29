## Render the editor's five guards and the traveller with their in-game rigs.
## All six actors share one camera box and the lights used in conversation.
## Render at 3x, resolve to a 256px square with an alpha channel.
extends SceneTree
const Portrait=preload("res://world/portrait.gd")
const Rig=Portrait.Actor
const Actor=Portrait.F
const PREFER={
 "hero":[1.522,.884,-.382,1.043],
 "scout":[1.512,.948,.218,.95],
 "archer":[1.457,.893,-.218,.71],
 "guard":[1.477,.994,.218,.835],
 "elite":[1.542,1.035,-.29,.947],
 "boss":[1.631,1.195,.145,1.152]
}
var stage:=Portrait.new()
var folder:=""
var write:=false
var fail:=0
func _initialize():
 folder=OS.get_environment("PORTRAIT_REVIEW")
 if folder.is_empty():folder=OS.get_cache_dir().path_join("Voyage_Roles")
 DirAccess.make_dir_recursive_absolute(folder)
 write="-icons" in OS.get_cmdline_user_args()
 root.add_child.call_deferred(stage)
 capture.call_deferred()
func need(b:bool,msg:String):
 if not b:
  printerr("FAIL ",msg)
  fail+=1
func capture():
 stage.setup(768)
 stage.camera.fov=21.52
 stage.camera.environment.ambient_light_energy=.526
 var batch={}
 for slot in PREFER:
  var view=PREFER[slot]
  var actor:=Actor.new()
  if slot=="hero":actor.setup(0,Vector3.ZERO,PI)
  else:actor.setup_enemy({"id":slot,"k":slot,"pos":Vector3.ZERO,"angle":PI},1)
  stage.actor=Rig.new()
  stage.add_child(stage.actor)
  stage.active=slot
  stage.actor.build(stage.art,actor,true,0)
  stage.actor.mat.set_shader_parameter("lightness",1.12)
  stage.actor.shade.hide()
  stage.actor.scale=Vector3.ONE/stage.actor.scale_factor
  if slot=="hero":
   need(stage.actor.courier!=null,slot+" missing courier")
   stage.actor.courier.portrait=true
  else:need(stage.actor.enemy_kit!=null,slot+" missing armour")
  var goal=Vector3(0.,view[0],.04)
  var distance=(float(view[1])*.5)/tan(deg_to_rad(stage.camera.fov)*.5)
  stage.camera.position=goal+Vector3(.0,.044,distance)
  stage.camera.look_at(goal)
  stage.overcast.light_energy=.102
  stage.time=view[3]
  stage.advance(0.,false)
  stage.actor.rotation.y=view[2]
  if slot!="hero":
   stage.actor.fire.hide()
   stage.actor.shade.hide()
  # Keep crest and face clear. Long weapons otherwise enter the tile
  # as detached slivers or mask the tips of the sun crown.
  var stowed={"guard":"sabre","scout":"sickle","boss":"sunaxe","elite":"greatsword"}
  if stowed.has(slot):stage.actor.attachments[stowed[slot]].hide()
  stage.render_target_update_mode=SubViewport.UPDATE_ALWAYS
  for j in 4:
   await process_frame
   RenderingServer.force_draw(false)
  var frame=stage.get_texture().get_image()
  var bounds=frame.get_used_rect()
  var cut_top=0
  for x in frame.get_width():
   if frame.get_pixel(x,0).a>.05:cut_top+=1
  print("RAW ",slot," ",bounds," top cut ",cut_top)
  need(not frame.is_empty() and frame.get_pixel(0,0).a<.01,slot+" alpha")
  need(cut_top==0,slot+" crop")
  need(bounds.position.y<.145*frame.get_height() and bounds.size.y>.79*frame.get_height(),slot+" height")
  frame.resize(256,256,Image.INTERPOLATE_LANCZOS)
  need(frame.save_png(folder.path_join(slot+".png"))==OK,slot+" preview")
  batch[slot]=frame
  stage.release()
  await process_frame
 if write and fail==0:
  for slot in batch:
   need(batch[slot].save_png(ProjectSettings.globalize_path("res://art/icons/"+slot+".png"))==OK,slot+" install")
 stage.queue_free()
 await process_frame
 print("EDITOR_ICONS ",PREFER.size()," actors, ",fail," failures")
 quit(int(fail>0))
