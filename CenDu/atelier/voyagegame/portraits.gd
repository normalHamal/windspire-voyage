## Render transparent codex portraits directly from the live dialogue rig.
## No textures from the prototype are used, and all eye movement remains active.
extends SceneTree
const Portrait=preload("res://world/portrait.gd")
const Budget=preload("res://world/rig_budget.gd")
const Cast=preload("res://world/locals.gd")
var p=Portrait.new()
var out=ProjectSettings.globalize_path("res://../.work/shots")
var preview=true
var full=false
var queue=[]
var failed=0
func _initialize():
 for a in OS.get_cmdline_user_args():
  match a:
   "-icons":preview=false
   "-full":full=true
   "-coiffures":
    for k in ["hero","hero_2","hero_3","hero_4"]:
     queue.append(k)
     queue.append(k+"_guyan")
   "-team":
    queue.append_array(["hero","hero_2","hero_3","hero_4"])
   "-all":
    queue.append("hero")
    queue.append_array(Cast.TRAITS.keys())
   _:queue.append(a)
 if queue.is_empty():queue=["hero"]
 var folder=OS.get_environment("PORTRAIT_REVIEW")
 if folder!="":out=folder
 DirAccess.make_dir_recursive_absolute(out)
 root.add_child.call_deferred(p)
 capture.call_deferred()
func capture():
 p.setup(844)
 for id in queue:
  Budget.style=1 if id.ends_with("_guyan") else 0
  var seat=["hero","hero_2","hero_3","hero_4"].find(id.trim_suffix("_guyan"))
  if seat<0 and not ResourceLoader.exists("res://residents/"+id+".glb"):
   printerr("Missing performer ",id)
   failed+=1
   continue
  if seat>=0:
   p.show_actor("hero",not full,Portrait.F.new().setup(seat,Vector3.ZERO,PI))
  else:
   p.show_actor(id,not full)
  if seat<0:
   if not p.actor.local_ready:
    printerr("Unrigged portrait ",id)
    failed+=1
    continue
   # Select an open-eye fixation on this actor's personal blink cycle.
   var local=p.actor.local_actor
   var period=3.786+sin(local.offset)*.59
   p.time=(period*(1+floor(local.offset/period))+.882-local.offset)/sqrt(local.pace)
  else:p.time=[1.043,1.09,1.218,1.289][seat]
  p.advance(0.,false)
  # Same close camera as the codex. The party looks slightly outwards
  # while the armour, cloth colours, face and hair use the game rig.
  if seat>0:p.actor.rotation.y=[-.305,-.138,.102,.269][seat]
  for j in 4:
   await process_frame
   RenderingServer.force_draw(false)
  var frame=p.get_texture().get_image()
  if frame.is_empty() or frame.get_pixel(0,0).a>.02 or frame.get_used_rect().size.y<p.size.y*.64:
   printerr("Portrait alpha or framing failed ",id)
   failed+=1
   continue
  if seat>0:frame.resize(384,384,Image.INTERPOLATE_LANCZOS)
  var target=out.path_join("voyage_face_"+id+".png")
  var rv=frame.save_png(target)
  if not preview and rv==OK:rv=frame.save_png(ProjectSettings.globalize_path("res://art/icons/face_"+id+".png"))
  print(id," ",frame.get_used_rect()," ",rv)
  if rv!=OK:failed+=1
 p.release()
 p.queue_free()
 await process_frame
 quit(1 if failed else 0)

