extends SceneTree
const Stage=preload("res://folio/viewer.gd")
var viewer=Stage.new()
var checks=0
var errors=0
func _initialize():
 run.call_deferred()
func confirm(test:bool,what:String):
 checks+=1
 if not test:
  errors+=1
  print("FAIL ",what)
func run():
 var args=OS.get_cmdline_user_args()
 var catalogue=Stage.Catalog.racks()
 var art=DisplayServer.get_name()!="headless"
 root.add_child(viewer)
 viewer.setup(Vector2i(1040,585))
 confirm(catalogue.size()==7 and catalogue.reduce(func(n,row):return n+row.size(),0)==98,"7 chapters, 98 exhibits")
 for row in catalogue.size():
  for key in catalogue[row]:
   if not ("all" in args or key in args):continue
   print("Inspect ",key)
   var entry=Stage.Catalog.entry(key)
   confirm(entry.size()==6 and not entry[0].is_empty(),key+" card")
   viewer.select(key,row)
   confirm(not viewer.failed,key+" assets")
   if viewer.failed:continue
   for zoom in (4 if key=="atrium" else 5 if key=="hero" else (3 if row<2 or row>=4 else 2)):
    viewer.frame(zoom,true)
    confirm(viewer.lens.global_transform.is_finite(),key+" camera")
    if key=="atrium":
     confirm(viewer.mode==zoom and viewer.can_dye(),"four hall lenses")
     for i in 7:
      viewer.change_dye()
      confirm(viewer.object.district==Stage.Catalog.Story.ORDER[(i+1)%7],"region stamp in hall")
      confirm(viewer.object.bronze.position==viewer.object.SEAT,"rest in gallery")
    if row==6:
     confirm(viewer.mode==zoom,key+" three lenses")
     if zoom==1:confirm(viewer._aim.distance_to(viewer.botany.center())<.00001,key+" initial focus")
    if art:
     for i in 2:
      RenderingServer.force_draw(false,1./60.)
      await process_frame
     var im=viewer.get_texture().get_image()
     var output=ProjectSettings.globalize_path("res://../.work/shots") if ProjectSettings.globalize_path("res://").trim_suffix("/").get_file()=="Voyage" else ProjectSettings.globalize_path("res://../shots")
     DirAccess.make_dir_recursive_absolute(output)
     var dest=output+"/folio_"+key+str(zoom)+".png"
     confirm(im.save_png(dest)==OK,key+" image")
   viewer.trigger()
   for j in 137:
    viewer.advance(1./30.)
    confirm(viewer.lens.global_transform.is_finite(),key+" action")
   if row<2:
    confirm(viewer.beat<0.,key+" recover")
    if viewer.flight:
     var a=viewer.flight
     confirm(a.rig.get_bone_count()>=50,"wing joints")
     for loop in a.CLIPS:
      viewer.trigger()
      var clip=a.mixer.get_animation(a.CLIPS[a.shot])
      confirm(clip.loop_mode==Animation.LOOP_LINEAR,"cycle "+loop)
      viewer.frame(2,true)
      for j in ceili(clip.length*30.):
       viewer.advance(1./30.)
       confirm(viewer._aim.distance_to(a.subject())<.00001,"track bird")
       confirm(viewer._target.distance_to(a.subject())<.078,"head damping")
    elif row==0:
     confirm(viewer.eyes!=null,key+" rig")
     if key=="hero":confirm(viewer.motion_step==3,"three sword strokes")
   viewer.frozen=true
   var now=viewer.clock
   viewer.advance(1./30.)
   confirm(is_equal_approx(now,viewer.clock),key+" pause")
   viewer.frozen=false
   viewer.orbit=false
   viewer.turn(Vector2(541.,37.))
   viewer.advance(.0)
   confirm(viewer._attention<=.001,key+" turn away")
 viewer.wipe()
 viewer.free()
 print("Folio checks ",checks," failures ",errors)
 quit(1 if errors>0 else 0)

