## The actual game field and camera rig, isolated subviewports, no profile writes.
extends SceneTree
const Play=preload("res://world/playfield.gd")
const Settings=preload("res://core/vault.gd")
const J=Play.J
const B=Play.B
const Port=Play.Ports
const Mixer=Play.Sound
const Notes=preload("res://herbal/register.gd")
const Beds=preload("res://herbal/beds.gd")
const STATIONS=[
 ["start",.0,28.,.0,-.189],
 ["post",-.854,27.78,-.278,-.361],
 ["moor",1.439,24.537,.233,-.347],
 ["court",-1.433,7.764,-.436,-.353],
 ["contract",-2.532,6.161,.343,-.233],
 ["fen",-20.364,.379,-1.137,-.339],
 ["bank",-35.621,-.764,-.526,-.271],
 ["kiln",23.136,-5.71,1.104,-.291],
 ["frost",25.146,5.623,1.979,-.319],
 ["bell",23.536,25.617,2.053,-.397],
 ["ke",23.743,24.946,.783,-.264],
 ["keep",.966,-31.444,.411,-.269],
 ["watch",-.788,-34.824,-.186,-.146],
 ["spire",.673,-58.71,.477,-.316],
 ["lamp",3.683,-62.269,1.718,-.291],
 ["high",54.021,-12.543,-1.367,-.341]]
const FEATURES=[
 ["foam",0,.198,.298,1.51,41.1],
 ["mooring",0,.38,.193,1.381,43.8],
 ["market",0,-.123,.244,1.633,41.9],
 ["terrace",2,-.326,.243,1.455,42.3],
 ["reed",0,-.791,.228,1.547,41.7],
 ["barge",0,.757,.226,1.457,43.2],
 ["sleet",0,.128,.547,1.291,41.6],
 ["frost",1,.121,.608,1.279,42.1],
 ["ember",0,-.377,.539,1.399,40.4],
 ["nave",0,.153,.122,1.682,45.8],
 ["belfry",2,.054,.126,1.513,42.9],
 ["vault",0,.086,.116,1.681,43.8],
 ["watch",0,.123,.253,1.648,42.2],
 ["ablution",0,.307,.293,1.511,42.1],
 ["library",0,-.508,.221,1.582,41.3],
 ["chart",0,.27,.421,1.59,42.7]]
var board=SubViewport.new()
var game
var field=Play.new()
var controls=Port.new()
var audio=Mixer.new()
var out=""
var mode="tour"
var words=[]
var verify_only=true
var suite=""
var clicks=0
var fail=0
var checks=0
var caption=""
var record=[]
var px=1152
var seats=1
var quality=2
var wind=1.13
var plants
var rows={}
var vantages=[]
var sky
var bases={}
var alt={}
var timer
func _initialize():run.call_deferred()
func check(v,n):
 checks+=1
 if not v:
  fail+=1
  printerr("FAIL ",n)
func startup():
 board.size=Vector2i(px,px*9/16)
 board.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 board.world_3d=World3D.new()
 board.handle_input_locally=false
 root.add_child(board)
 board.add_child(field)
 board.add_child(audio)
 var opts:=Settings.DEFAULTS.duplicate(true)
 opts.quality=quality
 opts.bob=false
 opts.hints=false
 opts.shake=.0
 var inputs=[Port.KB,Port.KEYS,Port.NONE,Port.NONE]
 controls.setup(inputs.slice(0,seats),opts)
 field.setup(opts,controls,audio)
 game=J.new(seats)
 game.help=false
 game.events.clear()
 field.start(game)
 field.set_screen("play")
 plants=field.stage.wild
 sky=field.sky
 check(plants!=null,"garden")
 check(game.limit==seats,"seat count")
 check(field.views.size()==seats,"camera count")
 for v in field.views:
  v.hud.hide()
  v.vp.size=Vector2i(v.rect.size)
  check(v.vp.world_3d==board.world_3d and v.vp.world_3d==plants.get_world_3d(),"one world")
 for row in plants.rows:rows[row.id]=row
 if mode in ["proof","compare"] and ResourceLoader.exists("res://labgrade/road.glb"):
  var donor=load("res://labgrade/road.glb").instantiate()
  for mesh in donor.find_children("*","MeshInstance3D",true,false):alt[str(mesh.name)]=mesh.mesh
  donor.free()
  for row in plants.rows:
   for item in row.layers:
    var name0=row.kind if str(item.name).ends_with("flower") else row.kind.replace("herb_","thin_")
    bases[name0]=item.multimesh.mesh
 for group in Beds.BEDS:
  check(rows.has(group[1]),"coverage")
 check(plants.get_child_count()<=30,"max beds")
 print("Simultaneous ",field.views.size()," viewports, ",board.size," quality ",quality," monitor ",root.size)
 print("State ",field.stage.rng.state," ",field.stage.woods.rng.state," ",field.stage.woods.grove.get_child_count()," ",game.land.walls.size()," ",game.land.townsfolk.size())
func set_player(index,row):
 var actor=game.players[index]
 var v=field.views[index]
 var point=Vector2(row[1],row[2])
 actor.pos=B.v3(point,game.land.height(point))
 actor.yaw=row[3]
 actor.body_yaw=row[3]
 v.cam.near=.048
 actor.pitch=row[4]
 actor.region=game.land.region(point)
 actor.ground=game.land.material(point)
 actor.grounded=true
 actor.velocity=Vector2.ZERO
 actor.lock=""
 v.rig.reset()
 v.air.prior=Vector3.INF
 game.events.clear()
 if game.land.blocked(point,actor.pos.y,.321):
  check(false,"station "+row[0]+" "+str(point)+" blocked")
 for k in field.bodies:
  var node=field.bodies[k]
  if node.actor.hero:node.show()
func tick0(age:float):
 game.local_time=age
 field.draw_frame(.013,.013)
 check(is_equal_approx(plants.leaf.get_shader_parameter("cycle"),fposmod(age,8.)*TAU/8.),"absolute time")
func flush_poses():
 for ob in board.find_children("*","Node3D",true,false):ob.force_update_transform()
func changed():
 if verify_only:return
 flush_poses()
 RenderingServer.force_draw(false,.011)
 RenderingServer.force_draw(false,.011)
func draw(tag:String):
 var cam=field.views[0].cam
 var place=[tag,snapshot(cam.position),snapshot(-cam.global_basis.z),snappedf(cam.fov,.001)]
 vantages.append(place)
 if verify_only:return
 changed()
 var im=board.get_texture().get_image()
 check(im.get_size()==board.size,"output size")
 if clicks==0:
  var side=field.views[0].vp.get_texture().get_image()
  side.save_png(out+"/"+suite+"_inset.png")
  check(im.get_pixel(px/2,px/4)!=im.get_pixel(px/4,px/9),"canvas drawn")
 var result=im.save_png(out+"/"+suite+"_"+tag+".png")
 check(result==OK,"capture "+tag)
 clicks+=1
 var n=0
 var tris=0
 for v in field.views:
  n+=v.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
  tris+=v.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
 record.append([tag,n,tris])
 print(tag,"  ",n," calls  ",tris," prims")
func snapshot(p:Vector3):return [snappedf(p.x,.0001),snappedf(p.y,.0001),snappedf(p.z,.0001)]
func drive(record0,idx):
 for i in seats:set_player(i,STATIONS[(idx+i*4)%STATIONS.size()])
 for step in 3:tick0(wind+step*.013)
func roads():
 for i in STATIONS.size():
  var id=STATIONS[i][0]
  if not words.is_empty() and not id in words:continue
  drive(STATIONS[i],i)
  draw("road_"+id)
  if id in ["start","court","bell","keep","spire"]:
   plants.hide();draw("bare_"+id);plants.show()
func clear_angle(from,to):
 var eye=Vector2(from.x,from.z)
 if game.land.blocked(eye,from.y-.093,.228,true):return false
 if game.land.camera_fraction(to,from)<.914:return false
 return game.land.clear(from,to)
func around():
 for frame in FEATURES:
  if not words.is_empty() and not frame[0] in words:continue
  for j in range(5):
   var a=frame.duplicate()
   a[2]+=(-1.483+.734*j)
   feature(a,true,false)
   draw("axis_"+frame[0]+"_"+str(j))
func feature(values,frontal=true,correct=true):
 var group="nave" if values[0]=="belfry" else values[0]
 var row=rows[group]
 var stem:Dictionary=row.stems[mini(values[1],row.stems.size()-1)]
 var tr:Transform3D=stem.pose
 var organic:Vector2=Notes.BOUNDS[row.kind]
 var focus:=tr*Vector3(.0,organic.y*.497,.0)
 var yaw=values[2]
 var pitch=values[3]
 var side=Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))
 var front=tr.basis*side*values[4]
 if not frontal:front=front.rotated(Vector3.UP,2.137)
 var eye:Vector3=focus+front
 if correct and not clear_angle(eye,focus):
  for angle in [.317,-.23,-.412,.534,.872,-.731,1.157,-1.284,1.727,-1.68,2.161,-2.192,2.79,PI]:
   var test=focus+front.rotated(Vector3.UP,angle)
   if clear_angle(test,focus):
    eye=test
    break
 var p=tr.origin
 set_player(0,[group,p.x,p.z,.0,-.263])
 tick0(wind)
 var cam=field.views[0].cam
 cam.fov=values[5]
 cam.near=.019
 cam.cull_mask=Play.Rig.ALL_TRAVELLERS&~(1<<5)
 cam.look_at_from_position(eye,focus,Vector3.UP)
 check(cam.is_position_in_frustum(focus),"study in frame")
func portraits():
 for frame in FEATURES:
  if not words.is_empty() and not frame[0] in words:continue
  feature(frame)
  draw("bed_"+frame[0])
  if frame[0] in ["foam","market","nave","watch","ember","library","reed"]:
   feature(frame,false)
   draw("back_"+frame[0])
func low_reference(small):
 for row in plants.rows:
  if row.layers.size()!=2:continue
  var close=row.layers[0]
  var thin=row.layers[1]
  if not thin.has_meta("turn"):thin.set_meta("turn",thin.visibility_range_begin)
  close.visible=not small
  thin.visibility_range_begin=.0 if small else thin.get_meta("turn")
func timings(legacy=false):
 var table=[]
 for cycle in 4:
  drive(STATIONS[cycle],cycle)
  flush_poses()
  for active in [true,false,false,true]:
   if legacy:low_reference(not active)
   else:plants.visible=active
   var times=[]
   for pass0 in 14:
    var before=Time.get_ticks_usec()
    RenderingServer.force_draw(false,.016)
    var img=board.get_texture().get_image()
    if pass0>=3:times.append((Time.get_ticks_usec()-before)*.001)
    check(img.get_width()==board.size.x,"frame fence")
   times.sort()
   var draws=0
   var tris=0
   for v in field.views:
    draws+=v.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
    tris+=v.vp.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
   table.append([cycle,active,times[5],times[10],draws,tris])
   print(seats,"-seat ",("detail" if legacy else "field")," ",cycle," ",active," med ",snappedf(times[5],.01)," hi ",snappedf(times[10],.01)," draws ",draws," primitives ",tris)
 return table
func warm(active):
 var from=alt if active else bases
 check(not from.is_empty(),"alternate profile")
 for row in plants.rows:
  for item in row.layers:
   var key=row.kind if str(item.name).ends_with("flower") else row.kind.replace("herb_","thin_")
   item.multimesh.mesh=from[key]
func compare():
 for frame in FEATURES:
  if not words.is_empty() and not frame[0] in words:continue
  feature(frame)
  warm(false)
  draw("raw_"+frame[0])
  warm(true)
  draw("sat_"+frame[0])
 for j in [0,1,3,5,7,10,11,13]:
  var id=STATIONS[j][0]
  if not words.is_empty() and not id in words:continue
  drive(STATIONS[j],j)
  warm(false)
  draw("land_"+id)
  warm(true)
  draw("road_"+id)
func seasons():
 for sky0 in ["voices","moor",""]:
  game.story.ending=sky0
  field.sky.concord(sky0)
  for frame in FEATURES:
   if not frame[0] in ["foam","reed","frost","nave","library"]:continue
   feature(frame)
   draw("sky_"+sky0+"_"+frame[0])
const UNDER=[["bell",26.201708,25.847057,0.608579,0.299],
 ["court",-3.863086,3.355692,0.08498,0.347],
 ["fen",-20.595465,-0.122178,2.702974,0.299],
 ["haven",-2.818086,23.136692,0.08498,0.217],
 ["keep",-0.083229,-31.171152,4.797369,0.48],
 ["kiln",22.303913,-10.338307,0.08498,0.347],
 ["spire",4.520914,-64.108307,0.08498,0.217]]
func screensaver():
 var base=Shader.new()
 var src=plants.leaf.shader.code
 check("if(roadside){ // low lens" in src,"camera-aware field material")
 base.code=src.replace("if(roadside){ // low lens","if(false){")
 var before=ShaderMaterial.new()
 before.shader=base
 for p in ["roadside","strength"]:before.set_shader_parameter(p,plants.leaf.get_shader_parameter(p))
 for j in UNDER.size():
  var row=UNDER[j]
  if not words.is_empty() and not row[0] in words:continue
  for i in seats:set_player(i,UNDER[(j+2*i)%UNDER.size()])
  for i in 3:tick0(wind+i*.013)
  before.set_shader_parameter("cycle",plants.leaf.get_shader_parameter("cycle"))
  for live in [false,true]:
   for bed in plants.rows:
    for part in bed.layers:part.material_override=plants.leaf if live else before
   draw(("duck_" if live else "lost_")+row[0])
func approach():
 # Track the camera from the hem of the plant to the upper boundary.
 var sample=rows["foam"].stems[0]
 var p=sample.p
 var yaw=.08498
 var side=Vector2(cos(yaw),sin(yaw))
 var axis=Vector2(sin(yaw),-cos(yaw))
 for q in range(27):
  var amount=float(q)/26.
  var delta=lerpf(-.25,2.94,amount)
  var focus=p-side*(.433*(1.-delta/3.334))+axis*(3.341-delta)
  set_player(0,["push",focus.x,focus.y,yaw,.345])
  tick0(wind+.036*q)
  draw("rise_%02d"%q)
func groundshots():
 var copy=load(get_script().resource_path.get_base_dir()+"/turf_pair.gd")
 var source=copy.Turf.code
 var before=copy.locked(copy.prior(source),1.923)
 var after=copy.locked(source,1.923)
 var blades=[]
 for g in field.stage.woods.grove.get_children():
  if not g is MultiMeshInstance3D:continue
  var mat=g.material_override
  if mat is ShaderMaterial and mat.shader==copy.Turf:blades.append(g)
 var original=field.stage.woods.grove.surfaces.grass
 check(blades.size()>3,"living verge")
 for edge in copy.CASES:
  var label=edge[0]
  for slope in [false,true]:
   var row=edge.duplicate()
   if not slope:row[4]=-.187
   set_player(0,row)
   for i in 3:tick0(wind+i*.01)
   for live in [false,true]:
    for blade in blades:blade.material_override=after if live else before
    draw(("path_" if live else "blades_")+("up_" if slope else "day_")+label)
 for blade in blades:blade.material_override=original
func split_test():
 # Same site and shared material, different cameras and elevations.
 var copy=load(get_script().resource_path.get_base_dir()+"/turf_pair.gd")
 var targets=[copy.CASES[0],STATIONS[1],copy.CASES[2],STATIONS[3]]
 for j in 2:
  for i in seats:set_player(i,targets[(i+2*j)%targets.size()])
  for i in 4:tick0(wind+.016*i)
  draw("slope_"+str(j))
func run():
 var args=OS.get_cmdline_user_args()
 out=args[0]+"/screens"
 DirAccess.make_dir_recursive_absolute(out)
 suite=args[1]
 px=int(args[2])
 mode=args[3]
 quality=int(args[4])
 seats=int(args[5])
 if args.size()>6:words=Array(args.slice(6))
 verify_only=DisplayServer.get_name()=="headless"
 startup()
 await process_frame
 await process_frame
 var stats=[]
 var closeup=[]
 if mode=="turf":groundshots()
 if mode=="pass":
  roads()
  portraits()
  seasons()
  groundshots()
  screensaver()
 if mode=="low":
  roads()
  portraits()
  if not verify_only:closeup=timings(true)
 if mode=="bench":
  roads()
  split_test()
  if not verify_only:
   stats=timings()
   closeup=timings(true)
 if mode=="proof":
  compare()
  warm(false)
  screensaver()
  approach()
 if mode=="rehearse":
  roads()
  portraits()
  seasons()
 if mode=="around":around()
 if mode=="lens":screensaver()
 if mode=="rise":approach()
 if mode=="compare":compare()
 if mode=="seasons":seasons()
 if mode in ["tour","roads"]:roads()
 if mode in ["tour","plants"]:portraits()
 if mode=="timing" and not verify_only:stats=timings()
 var file=FileAccess.open(out+"/"+suite+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"cameras":vantages,"frames":record,"bench":stats,"near":closeup}," ",true))
 file.close()
 print("Herbarium field ",checks," checks ",clicks," stills ",fail," faults")
 board.free()
 quit(fail)


