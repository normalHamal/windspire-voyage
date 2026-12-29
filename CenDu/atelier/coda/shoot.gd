## Captures the actual SubViewport in both branches without the game's menu.
## -- OUT [WIDTH [QUALITY [moor|voices] [seconds ...] [proof] [reflect]
##                      [flip] [nomirror] [nomist] [fast] [video]].
## Proof takes an intervening sample, then tests a return to this time.
## Add 'strict' to fail even if a single 8-bit colour channel differs by one.
extends SceneTree
const Stage=preload("res://coda/ending.gd")
const TIME=[.12,2.08,4.22,5.37,7.795,8.884,10.791,13.824]
var out:String
var args:Array
var grade:=2
var width:=1280
var items:=[]
var count:=0
var issues:=0
var sample:=[]
var fast:=false
var sequence:=false
var independent:=false

func _initialize():
 run.call_deferred()

func draw(v:Stage,seconds:float,twice:=false)->Image:
 v.seek(seconds)
 v.lens.force_update_transform()
 v.lens.reset_physics_interpolation()
 RenderingServer.force_draw(false,1./60.)
 if twice:
  v.seek(seconds)
  RenderingServer.force_draw(false,1./60.)
 var image:=v.get_texture().get_image()
 if not image:
  issues+=1
  printerr("No image for ",v.kind, " at ",seconds)
  return null
 image.convert(Image.FORMAT_RGB8)
 return image

func discrepancy(a:Image,b:Image)->Array:
 var initial=a.get_data()
 var current=b.get_data()
 if initial==current:return [0,0]
 if initial.size()!=current.size():return [initial.size(),255]
 var changed:=0
 var peak:=0
 for j in initial.size():
  var d=absi(initial[j]-current[j])
  if d>0:
   changed+=1
   peak=maxi(peak,d)
 return [changed,peak]
func probe(v:Stage,t:float,id:int):
 var file="%s_%04d"%[v.kind,id]
 var image=draw(v,t,not fast)
 if not image:return
 var path=out.path_join(file+".png")
 if image.save_png(path)!=OK:
  issues+=1
  printerr("Cannot save ",path)
  return
 if v.weather.mirror and "reflect" in args and v.weather.horizontal.visible:
  var texture=v.weather.mirror.get_texture()
  if texture:
   var reflected=texture.get_image()
   if reflected:
    reflected.convert(Image.FORMAT_RGB8)
    reflected.save_png(out.path_join("reflect_"+file+".png"))
 var original=[0,0]
 var residual=[0,0]
 if independent:
  v.seek(fposmod(6.211+t,14.))
  RenderingServer.force_draw(false,1./60.)
  var again=draw(v,t)
  if again and image.get_data()!=again.get_data():
   original=discrepancy(image,again)
   var repeat=draw(v,t)
   if repeat and image.get_data()!=repeat.get_data():
    residual=discrepancy(image,repeat)
    repeat.save_png(out.path_join("checked_"+file+".png"))
   again.save_png(out.path_join("repeat_"+file+".png"))
   # Allow at most five 8-bit channels per 100,000 to differ by a
   # maximum of two code values. Always report/save non-identical images.
   var tolerance=maxi(3,floori(float(v.size.x*v.size.y*3)/20000.))
   var reject="strict" in args or maxi(original[1],residual[1])>2 or maxi(original[0],residual[0])>tolerance
   if reject:issues+=1
   print("Pixel comparison ",v.kind," ",t," [channels,peak] ",original," retest ",residual," reject=",reject)
 var item={"key":v.kind,"time":t,"shot":v.shot,"size":[image.get_width(),image.get_height()],
 "draw_calls":v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME),
 "primitives":v.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME),
 "node_count":get_node_count(),"resident":OS.get_static_memory_usage(),
 "gpu":RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED),
 "mismatch":original,"residual":residual}
 items.append(item)
 count+=1
 if not sequence or count%60==0:
  print(file," ",item.draw_calls," draws, ",item.primitives," triangles, ",roundi(item.resident/1048576.)," MB cpu, ",roundi(item.gpu/1048576.)," MB gpu")

func branch(view:Stage,key:String):
 var started=Time.get_ticks_msec()
 if not view.setup(key,Vector2i(width,roundi(width*9./16.)),grade):
  issues+=1
  printerr("Setup failed ",key)
  return
 view.weather.vertical=not "flip" in args
 view.weather.reflections=not "nomirror" in args
 view.weather.mist=not "nomist" in args
 view.weather.soft=not "sharp" in args
 for arg in args:
  if arg.begins_with("aperture="):view.weather.aperture=float(arg.trim_prefix("aperture="))
  if arg.begins_with("falloff="):view.weather.falloff=float(arg.trim_prefix("falloff="))
 if "nofog" in args:view.weather.weather.fog_enabled=false
 if "noshadows" in args:view.weather.key.shadow_enabled=false
 if "port" in args:view.props.visible=false
 if "noview" in args:view.port.visible=false
 for i in 3:
  view.seek(.0)
  await process_frame
  RenderingServer.force_draw(false,1./60.)
 if sequence:
  var begin:=0
  var end:=420
  if sample.size()>=2:
   begin=roundi(sample[0]*30.)
   end=roundi(sample[1]*30.)
  for j in range(begin,end):
   probe(view,j/30.,j)
   if j%8==0:await process_frame
 else:
  for time in sample:
   probe(view,time,roundi(time*100.))
   await process_frame
 print(key," elapsed ",Time.get_ticks_msec()-started," ms")

func run():
 args=Array(OS.get_cmdline_user_args())
 if args.size()==0:
  printerr("Usage: -- OUT [WIDTH] [QUALITY] [moor|voices] [seconds ...] [proof]")
  quit(2)
  return
 out=args.pop_front()
 if DirAccess.make_dir_recursive_absolute(out)!=OK:
  printerr("Cannot create ",out)
  quit(2)
  return
 if args.size()>0 and args[0].is_valid_int():width=int(args.pop_front())
 if args.size()>0 and args[0].is_valid_int():grade=int(args.pop_front())
 independent="proof" in args
 sequence="video" in args
 fast="fast" in args or sequence
 for arg in args:
  if arg.is_valid_float():sample.append(clampf(float(arg),.0,14.))
 if sample.is_empty() and not sequence:sample=TIME
 var view=Stage.new()
 root.add_child(view)
 for key in ["moor","voices"]:
  if "moor" in args and key!="moor":continue
  if "voices" in args and key!="voices":continue
  await branch(view,key)
 view.reset()
 view.free()
 await process_frame
 var record=FileAccess.open(out.path_join("frames.json"),FileAccess.WRITE)
 if record:
  record.store_string(JSON.stringify(items,"\t",true,true))
  record.close()
 print("Coda graphics ",count," frames, ",issues," issues")
 quit(1 if issues else 0)

