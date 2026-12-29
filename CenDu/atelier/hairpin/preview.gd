## Same-lens comparison from the actual gallery with 91 joints and live eyes.
extends SceneTree
const Budget=preload("res://world/rig_budget.gd")
const Gallery=preload("res://folio/viewer.gd")
const Hair=preload("res://hairpin/mount.gd")
var studio:=Gallery.new()
var local=ProjectSettings.globalize_path("res://").get_base_dir()
var store:String
var labels=[
 ["ReturnLeft",-31.,.018,.418,-.009,0,.064],
 ["ReturnFront",1.,.018,.418,-.009,0,.064],
 ["ReturnRight",31.,.018,.418,-.009,0,.064],
 ["Front",2.,.014,.447,-.002,0,.061],
 ["Turn",-36.,.05,.451,-.003,0,.081],
 ["Side",81.,.046,.517,-.009,0,.149],
 ["Rear",-166.,.103,.546,-.012,0,.163],
 ["Glance",17.,.047,.365,-.003,1,.06],
 ["SideB",-81.,.036,.512,-.011,3,.148],
 ["Back",175.,.099,.573,-.022,3,.162],
 ["Bright",5.,-.01,.471,-.013,3,.063],
 ["Knot",137.,.174,.207,.109,0,.194],
 ["Crown",19.,.214,.218,.089,0,.078],
 ["Temple",-43.,.10,.253,.051,0,.1],
 ["Lantern",29.,-.021,.469,-.006,1,.086],
 ["Rain",-22.,.035,.457,-.002,2,.087],
 ["Blade",37.,.03,.629,-.023,0,.093],
 ["Room",2.,.009,.374,-.008,0,.061],
 ["Jade",-32.,.038,.379,-.026,3,.062],
 ["Fit",41.,.003,.376,-.027,0,.059]]
func _initialize():
 call_deferred("stage")
func stage():
 local=ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
 var args:=OS.get_cmdline_user_args()
 store=local.path_join(args[0])
 DirAccess.make_dir_recursive_absolute(store)
 var size_x=int(OS.get_environment("GROOM_W")) if OS.get_environment("GROOM_W").is_valid_int() else 520
 var size_y=roundi(float(size_x)*1.068)
 root.add_child(studio)
 studio.setup(Vector2i(size_x,size_y))
 studio.clean=true
 studio.select("hero",0)
 studio.atmosphere(0)
 studio.clock=0.
 if args.has("jade"):
  studio.fighter.slots["护符"]="jade"
  studio.fighter.bag["jade"]=1
 for i in 4:studio.advance(1./30.)
 studio.advance(.0)
 var target:MeshInstance3D
 for item in studio.actor.courier.budget.parts:
  if "Hair and earstuds" in String(item.name):target=item
 if not target:
  print("No visible bound mesh")
  quit(3)
  return
 var budget=studio.actor.courier.budget
 var choices=["Bound"] if not args.has("only") else []
 if not args.has("low") or not args.has("only"):choices.append("Guyan")
 if args.has("low"):choices.append("Guyan_low")
 if args.has("stream"):choices.append("Guyan_split")
 await process_frame
 var shots=[]
 for row in labels:
  if args.has(row[0]) or (args.size()==1 and shots.size()<4):shots.append(row)
 if shots.size()==0:shots=labels.slice(0,4)
 var montage=Image.create(size_x*shots.size(),size_y*choices.size(),false,Image.FORMAT_RGBA8)
 var j=0
 for row in shots:
  studio._angle=deg_to_rad(row[1])
  studio._pitch=row[2]
  studio.atmosphere(row[5])
  studio._default_span=row[3]
  studio._aim=studio._eye_position+Vector3(.0,row[4],-row[6])
  studio._span=studio._default_span
  studio._target=studio._aim
  studio._zoom=1.
  studio.advance(.0)
  var k=0
  for costume in choices:
   var level=2 if costume=="Guyan_split" else (1 if costume=="Guyan_low" else 0)
   Budget.style=int(costume!="Bound")
   budget.install(level)
   budget.stream.upload()
   var sample=budget.parts[target]
   var raw=Hair.mount(sample,level) if costume!="Bound" else sample
   if costume!="Bound":assert(raw!=sample and raw.get_meta("groom","")=="Guyan")
   print("Applied ",costume," ",target.mesh.get_surface_count()," active surfaces, ",budget.fittings.jewellery.mesh.get_surface_count()," solid, streaming=",budget.stream.active)
   for i in 2:
    RenderingServer.force_draw(false,1./60.)
    await process_frame
   var im:=studio.get_texture().get_image()
   im.convert(Image.FORMAT_RGBA8)
   var path=store.path_join(costume+"_"+row[0]+".png")
   assert(im.save_png(path)==OK)
   montage.blit_rect(im,Rect2i(0,0,size_x,size_y),Vector2i(j*size_x,k*size_y))
   print("SAVED ",path," ",im.get_size())
   k+=1
  j+=1
 assert(montage.save_png(store.path_join("Panel.png"))==OK)
 studio.wipe()
 studio.free()
 await process_frame
 quit(0)

