## The same high rig, shader and light as the live catalogue. Emit a transparent
## avatar directly from the viewport. Also produce the two field-guide plates.
extends SceneTree
const Stage=preload("res://folio/viewer.gd")
var space:=Stage.new()
var folder:=""
var errors:=0
func _initialize():
 call_deferred("run")
func picture(tag:String,dim:Vector2i,v:int,time:float,span:float,swivel:float,tilt:float,clip:int):
 space.size=dim
 space.frame(v,true)
 var a=space.flight
 a.mixer.play(a.CLIPS[clip],.0)
 a.mixer.seek(time,true)
 a.tick(.0)
 space._aim=a.subject() if v==2 else a.still_axes()
 if v==2:
  space._aim+=Vector3(-.002,.006,.017)
  if tag=="face_windfalcon":
   space._aim+=Vector3(0.,-.005,.003)
 elif tag=="deliver":
  space._aim.y+=.034
 space._angle=deg_to_rad(swivel)
 space._pitch=deg_to_rad(tilt)
 space._default_span=span
 space.advance(.0)
 for i in 3:
  await process_frame
  RenderingServer.force_draw(false,1./30.)
 var im:=space.get_texture().get_image()
 var box:=im.get_used_rect()
 if im.save_png(folder+"/"+tag+".png")!=OK:errors+=1
 print(tag," ",im.get_size()," nontransparent ",box)
 if box.size.x<dim.x*.35 or box.size.y<dim.y*.19:errors+=1
 if v!=2 and (box.position.x<12 or box.position.y<12 or box.end.x>dim.x-12 or box.end.y>dim.y-12):errors+=1
func run():
 folder=OS.get_cmdline_user_args()[0]
 root.add_child(space)
 space.setup(Vector2i(512,512))
 space.clean=true
 space.transparent_bg=true
 space.select("windfalcon",0)
 space.studio.backdrop.hide()
 space.studio.env.background_mode=Environment.BG_COLOR
 space.studio.env.background_color=Color(.0,.0,.0,.0)
 await picture("face_windfalcon",Vector2i(576,576),2,.214,.186,-43.,6.,0)
 await picture("sentinel",Vector2i(1650,950),0,.206,1.047,-31.,31.,0)
 await picture("deliver",Vector2i(1440,1016),0,1.728,1.38,-26.,-13.,3)
 space.wipe()
 space.free()
 await process_frame
 print("Windfalcon portrait errors ",errors)
 quit(1 if errors else 0)

