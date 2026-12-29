## Rehearse every distinct mouth gesture against the actual game lighting.
extends SceneTree
const Gallery=preload("res://folio/viewer.gd")
var studio:=Gallery.new()
const NOTES=[.681,.883,1.128,1.409,1.644,1.813,1.993,2.176,2.678,3.131,3.307,3.572,3.847,4.49,4.737,4.877,5.168,5.488,5.648,5.86,6.534]
func _initialize():call_deferred("stage")
func stage():
 var args=OS.get_cmdline_user_args()
 var lip=args.has("lip")
 var size=int(OS.get_environment("CEN_FACE"))
 root.add_child(studio)
 studio.setup(Vector2i(size,size if not lip else roundi(size*.58)))
 studio.clean=true
 studio.select("hero",0)
 studio.acting.next(8,true)
 studio._angle=deg_to_rad(-11.)
 studio._pitch=.021
 studio.atmosphere(0)
 studio._default_span=.076 if lip else .441
 studio._aim=studio._eye_position+Vector3(.0,-.07 if lip else -.018,-.045)
 studio._span=studio._default_span
 studio._target=studio._aim
 studio._zoom=1.
 var k=0
 for t in NOTES:
  studio.clock=.0
  studio.acting.speech_at=t
  studio.advance(1./30.)
  studio.advance(.0)
  studio.lens.force_update_transform()
  studio.eyes.force_update_all_bone_transforms()
  for j in 2:
   RenderingServer.force_draw(false,1./60.)
   await process_frame
  var im:=studio.get_texture().get_image()
  assert(im.save_png(args[0]+"/%02d.png"%k)==OK)
  print(k," ",t," ",studio.acting.line())
  k+=1
 studio.wipe()
 studio.free()
 await process_frame
 quit()

