## Structural, camera, timing and endpoint tests for the two codas.
## The game, save manager and main scene are never instantiated.
extends SceneTree
const Stage=preload("res://coda/ending.gd")
const CITY=preload("res://harbor/wharf.gd")
var report={}
var issues=[]
var checks:=0
func _initialize():
 run.call_deferred()
func verify(q:bool,msg:String):
 checks+=1
 if not q:
  issues.append(msg)
  if issues.size()<=6:print("FAIL ",msg)
func triple(p:Vector3)->Array:
 return [p.x,p.y,p.z]
func matrix(t:Transform3D)->Array:
 return [triple(t.basis.x),triple(t.basis.y),triple(t.basis.z),triple(t.origin)]
func record(view:Stage)->Dictionary:
 var d=view.state
 var data={"clock":view.clock,"eye":triple(d.eye),"target":triple(d.focus),"fov":view.lens.fov,
 "camera":matrix(view.lens.global_transform),"sun":triple(d.sun),"shot":view.shot,
 "wave":d.wave,"tide":d.tide,"island":d.landing,"lift":d.lift,"wheel":d.wheel,"lit":CITY.lit(d.wave)}
 if view.kind=="voices":
  data["ropes"]=matrix(view.props.cord.global_transform)
  data["cargo"]=matrix(view.props.tray.global_transform)
 else:
  data["table"]=matrix(view.props.board.global_transform)
 return data
func visual(view:Stage)->Dictionary:
 var p:Vector3
 var positions:Array
 var cam=view.lens
 var d=view.state
 var kind=view.kind
 if kind=="moor":
  if view.shot==0:
   positions=[Vector3(3.647,.078,28.529),Vector3(3.71,d.landing+.38,29.846)]
  elif view.shot==1:
   positions=[Vector3(-13.,4.,-7.),Vector3(.0,4.,.0),Vector3(16.775,32.,-23.)]
  else:
   positions=[]
   for m in [Vector2(.0,.0),Vector2(-.474,-.041),Vector2(-.267,-.339),Vector2(.38,-.204),Vector2(.389,.111),Vector2(-.026,.337)]:
    positions.append(view.props.board.global_position+Vector3(m.x,.003,m.y))
 else:
  if view.shot==0:
   positions=[view.props.car.global_position+Vector3(.0,.656,.0),view.props.car.global_position+Vector3(.0,2.321,1.003)]
  elif view.shot==1:
   positions=[Vector3(16.775,35.2,-23.),Vector3(-32.8,30.,-29.),Vector3(30.87,3.,-.629),Vector3(.0,d.lift+1.,32.)]
  else:
   positions=[Vector3(.155,.516,.116),Vector3(-.178,.71,-.023),Vector3(-.223,.763,.0),Vector3(.0,.379,.091)]
   for j in positions.size():positions[j]+=view.props.car.global_position
 var points=[]
 for sample in positions:
  p=sample
  var xy=cam.unproject_position(p)/Vector2(view.size)
  var behind=cam.is_position_behind(p)
  points.append([snappedf(xy.x,.0001),snappedf(xy.y,.0001)])
  verify(not behind and xy.is_finite(),"screen point "+kind)
 return {"time":view.clock,"shot":view.shot,"points":points}
func separation(view:Stage):
 var haze=view.weather
 var near=haze.backdrop!=null and haze.soft and view.kind=="voices" and view.shot==2
 var mirror_on=haze.reflections and view.shot!=2 and (view.kind=="moor" or view.shot==1)
 verify(view.lens.cull_mask==(12 if near else 7),"main camera mask")
 verify(haze.horizontal.visible==(view.kind=="voices" or view.shot!=2),"water mask")
 if haze.backdrop:
  verify(haze.backdrop.visible==near,"focus plate")
  if near:
   verify((haze.reflection.cull_mask & haze.backdrop.layers)==0,"no focus feedback")
   verify((haze.reflection.cull_mask & 4)==0,"paper excluded")
   verify(haze.reflection.global_transform.is_equal_approx(view.lens.global_transform),"town projection")
   verify(haze.ocean.get_shader_parameter("harbour")==null,"no port feedback")
 if mirror_on:
  verify((haze.reflection.cull_mask & haze.horizontal.layers)==0,"no self-reflection")
  verify(absf(haze.reflection.global_position.y+view.lens.global_position.y-2.*view.state.tide)<.00002,"mirror height")
 for v in view.props.vapour:
  verify((view.lens.cull_mask & v.layers)!=0,"foreground steam")
func branch(view:Stage,key:String):
 var ok=view.setup(key,Vector2i(1280,720),2)
 verify(ok and not view.failed,key+" setup")
 if not ok:return
 verify(view.marks.size()==3 and view.marks[0][0]==.0 and view.duration==14.,key+" timing")
 verify(view.own_world_3d and view.world_3d!=root.world_3d,key+" isolated")
 verify(view.weather.mirror.find_world_3d()==view.find_world_3d(),key+" shared world reflection")
 verify(view.weather.reflection.cull_mask & view.weather.horizontal.layers==0,key+" ocean culling")
 var data=[]
 var framing=[]
 var previous=Vector3.ZERO
 var old_shot=-1
 var w:=.0
 var high=.0
 var max_step=.0
 for j in 421:
  var t=float(j)/30.
  view.seek(t)
  var d=view.state
  var row=record(view)
  separation(view)
  data.append(row)
  verify(view.lens.global_transform.is_finite(),key+" matrix")
  verify(abs(view.lens.basis.determinant()-1.)<.000001,key+" scale")
  verify(abs(view.clock-t)<.0000001,key+" time")
  verify(view.port.elapsed==fposmod(t,14.),key+" town")
  verify(d.wave>=w-.000002,key+" sequence")
  verify(d.shot>=old_shot and d.shot<=old_shot+1,key+" continuity")
  var position:Vector3=d.eye
  if d.shot==old_shot:
   var spacing:float=position.distance_to(previous)
   max_step=maxf(max_step,spacing)
   verify(spacing<.4,key+" camera "+str(t))
  previous=position
  old_shot=d.shot
  w=d.wave
  if key=="voices":
   verify(abs(view.props.car.global_position.y-d.lift)<.000006,key+" lift")
   verify(abs(view.props.cord.position.y+view.props.cord.scale.y-Stage.Rail.AXLE)<.00001,key+" cable")
   verify(abs(d.wheel*Stage.Rail.GROOVE-d.lift+3.18)<.000001,key+" wheel")
   verify(view.props.cord.scale.y>1.,key+" upper clearance")
   high=maxf(high,d.lift)
  else:
   verify(abs(view.props.board.global_position.y-(Stage.Rail.CLOTH+d.landing))<.000003,key+" board")
   verify(view.props.board.global_position.y>1.3,key+" meal clearance")
  if j%26==0 or j in [410,420,1,136,137,254,131,274,275]:framing.append(visual(view))
 for j in range(420,-1,-7):
  view.seek(float(j)/30.)
  verify(record(view)==data[j],key+" restore "+str(j))
  separation(view)
 view.seek(14.)
 verify(view.shot==2 and view.clock==14.,key+" last shot")
 if key=="voices":
  verify(view.port.level==1. and CITY.lit(view.port.level)==813,key+" 813 lamps")
  verify(absf(view.props.car.position.y-Stage.Rail.RISE)<.00001 and high<14.22,key+" stopped")
 view.tick(.017)
 verify(abs(view.clock-.017)<.000001 and view.shot==0,key+" restart")
 view.resize(Vector2i(1920,1080))
 verify(view.size==Vector2i(1920,1080) and view.weather.mirror.size.x<=646,key+" size")
 report[key]={"track":data,"samples":framing,"max_step":max_step,"marks":view.marks}
 print(key," frames ",data.size()," tests ",checks," peak step ",max_step," lamps ",CITY.lit(w))
func run():
 var args=OS.get_cmdline_user_args()
 var scene=Stage.new()
 root.add_child(scene)
 for key in ["moor","voices"]:branch(scene,key)
 for quality in [0,1]:
  for key in ["moor","voices"]:
   verify(scene.setup(key,Vector2i(1280,720),quality),"quality setup")
   verify(scene.weather.mirror==null,"no mirror")
   for t in [.0,2.4,5.41,9.841,11.2,14.]:
    scene.seek(t)
    verify(scene.state.eye.is_finite(),"finite eye")
 verify(not scene.setup("missing",Vector2i(1280,720),2) and scene.failed,"bad ending")
 scene.seek(8.5)
 verify(scene.lens==null and scene.get_child_count()==0,"bad ending has no view")
 verify(scene.setup("voices",Vector2i(1136,639),2) and not scene.failed,"reuse")
 for t in [13.5,2.,8.8,10.9,4.35,1.81,9.15]:
  scene.seek(t)
  separation(scene)
 scene.weather.soft=false
 scene.seek(12.4)
 separation(scene)
 scene.reset()
 verify(scene.get_child_count()==0,"reset")
 scene.free()
 await process_frame
 report["checks"]=checks
 report["issues"]=issues.size()
 if not args.is_empty():
  var file=FileAccess.open(args[0],FileAccess.WRITE)
  file.store_string(JSON.stringify(report,"",true,true))
  file.close()
 print("CODA ",checks," checks, ",issues.size()," issues")
 quit(1 if issues.size()>0 else 0)

