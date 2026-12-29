## In-memory regression of the actual campaign, clocks, save and render rigs.
## No editor, vault or user files. Optional JSON path is an explicit output.
extends SceneTree
const Journey=preload("res://core/journey.gd")
const Atlas=preload("res://core/atlas.gd")
const Clock=preload("res://core/clockwork.gd")
const Fort=preload("res://world/citadel.gd")
const Brush=preload("res://world/brush.gd")
const Arc=preload("res://arcade/joinery.gd")
const Works=preload("res://bellworks/works.gd")
const BODY=["carriage","headworks","ballast","sheave","link","smallink",
            "press","brake","unlock","sluice","handle","wheel","footplate",
            "rack","keeper","westchain","eastchain"]
var tests:=0
var failures:=0
var sample_count:=0
var entries:Array=[]
var instance_access:=false
var maximum_gap:=0.0
var camera_free:=0
var actors:=0
var simulation_steps:=0
var bolts:=0
var counter_passes:=0
var stamp_save:=0
var long_run:=false
var body:Dictionary={}
var fixtures_seen:=0
var routes:=0

func _initialize():
 boot.call_deferred()

func check(ok:bool,title:String):
 tests+=1
 if not ok:
  failures+=1
  if failures<=12:printerr("FAILED ",title)

func almost(a:float,b:float,fuzz:=.00014)->bool:
 return absf(a-b)<fuzz

func boot():
 var flags=OS.get_cmdline_user_args()
 long_run=flags.has("long")
 for key in BODY:
  var m:Mesh=Works.shape(key)
  check(m==Works.shape(key) and m.get_surface_count()==1,"single cached surface "+key)
  body[m]=key
 var finish=Arc.patina()
 for name in ["wood_diff","wood_nor_gl","wood_arm","salt_diff","salt_nor_gl","salt_arm","granite","granite_relief"]:
  check(finish.get_shader_parameter(name) is Texture2D,"shared surface map "+name)
 for q in [[1,2],[2,1],[3,1],[4,2],[4,0]]:
  await exercise(q[0],q[1])
 var report={"cases":entries,"shared_meshes":body.size(),"rider_steps":actors,"steps":simulation_steps,
   "restores":stamp_save,"render_instance_reads":instance_access,"chains":sample_count,
   "max_joint_error_m":maximum_gap,"actuated_stops":counter_passes,"clear_doors":camera_free,
   "clock_arrows":bolts,"inspections":routes,"shared_finishes":fixtures_seen,"checks":tests,"failures":failures}
 print("FOUNDRY ",JSON.stringify(report))
 if flags.size() and flags[0].ends_with(".json"):
  var f=FileAccess.open(flags[0],FileAccess.WRITE)
  f.store_string(JSON.stringify(report,"  ",true,true)+"\n")
  f.close()
 quit(1 if failures else 0)

func traverse(f:Fort)->Dictionary:
 var mat=f.works.aperture.material
 check(mat.shader==Works.Aperture.Finish,"one compiled shader")
 for m in Works.Aperture.MAPS:
  check(mat.get_shader_parameter(m)==Arc.patina().get_shader_parameter(m),"one texture "+m)
 f.works.aperture.watch([])
 check(mat.get_shader_parameter("witnesses")==0,"visible to unobstructed camera")
 fixtures_seen+=1
 var counts={}
 var shadows=0
 var n=0
 for item in f.find_children("*","GeometryInstance3D",true,false):
  var m:Mesh
  if item is MeshInstance3D:m=item.mesh
  elif item is MultiMeshInstance3D:m=item.multimesh.mesh
  if not body.has(m):continue
  var name=body[m]
  if name in ["westchain","eastchain"]:
   var west=name=="westchain"
   var at=f.sim.land.landmarks["rope" if west else "sewer_gate"].pos
   if west:at.z+=1.029
   check(item.global_position.distance_to(at)<.00001,"drain projection")
   check(item.global_basis.z.distance_to(Vector3.BACK.rotated(Vector3.UP,PI/12.) if west else Vector3.FORWARD)<.00001,"approach bearing")
  counts[name]=1+int(counts.get(name,0))
  check(item.material_override==f.works.aperture.material,"weathered material "+name)
  check(item.visibility_range_end>=30.0,"usable draw range "+name)
  check(absf(item.global_basis.determinant()-1.)<.001,"rigid local pivot "+name)
  if item.cast_shadow:shadows+=1
  n+=1
 check(n==24,"total shared hardware objects")
 check(shadows==(0 if f.works.economical else 13),"bounded shadows")
 check(counts.get("press",0)==2 and counts.get("handle",0)==2,"reused controls")
 for name in ["footplate","rack","keeper"]:check(counts.get(name,0)==3,"linked batteries "+name)
 for name in ["westchain","eastchain","sluice","brake","wheel","unlock","sheave","headworks","carriage","ballast"]:
  check(counts.get(name,0)==1,"one "+name)
 check(counts.get("smallink" if f.works.economical else "link",0)==1,"economy links")
 check(f.works.pulleys.instance_count==2 and f.works.slings.instance_count==190,"instanced hoist")
 return {"nodes":n,"shadow_draws":shadows}

func joints(f:Fort,h:float):
 if not instance_access:return
 var works=f.works
 var stroke=(h-Clock.DOWN)/Works.RADIUS
 for s in 2:
  var sign0=-1.0 if s==0 else 1.0
  var pivot=works.pulleys.get_instance_transform(s)
  check(pivot.origin.distance_to(Vector3(0.,Works.HUB,sign0*Works.AXIS))<.00001,"sheave pivot")
  check(pivot.basis.y.distance_to(Vector3.UP.rotated(Vector3.RIGHT,sign0*stroke))<.00001,"no-slip sheave")
  var previous:=Vector3.ZERO
  for i in Works.LINKS:
   var t:Transform3D=works.slings.get_instance_transform(s*Works.LINKS+i)
   check(absf(t.basis.determinant()-1.0)<.00001,"no chain stretch")
   var joint=t.origin-t.basis.y*.08
   if i==0:
    check(t.origin.distance_to(Vector3(0.,h+Works.CAP,Works.INLET*sign0))<.00001,"lower shackle")
   else:
    var gap=previous.distance_to(joint)
    maximum_gap=maxf(maximum_gap,gap)
    check(gap<.000671,"closed joint")
   previous=t.origin+t.basis.y*.08
   if i==Works.LINKS-1:
    check(t.origin.distance_to(Vector3(0.,Works.SUM-h+Works.EYE,Works.OUTLET*sign0))<.00001,"weight shackle")
  sample_count+=1

func hardware(f:Fort,sim:Journey,progress:int):
 var h:float=sim.land.lift.h
 var w=f.works
 var p=Vector3(45.5,h,-8.)
 check(f.cage.position.distance_to(p)<.00001,"platform on floor")
 check(w.hoist.position.distance_to(Vector3(45.5,0.,-8.))<.00001,"independent fixed frame")
 check(almost(w.counter.position.y+h,Works.SUM,.000012),"inverse stroke")
 check(almost(w.last_level,h,.000012),"one world level")
 if progress%13==0:
  joints(f,h)
  var seen=w.aperture.count
  check(seen==sim.players.size() and seen==w.aperture.material.get_shader_parameter("witnesses"),"one observer per rider")
  for k in seen:
   var focus:Vector4=w.aperture.values[k]
   check(Vector3(focus.x,focus.y,focus.z).distance_to(sim.players[k].pos+Vector3.UP*1.12)<.00001,"observer tracks player")

 for player in sim.players:
  check(absf(player.pos.y-h)<.00009,"rider stays aboard")
  actors+=1
 simulation_steps+=1

func corners(f:Fort,sim:Journey):
 for key in ["counter","clutch","diverter"]:
  var gear=f.gears[key]
  var d=sim.land.landmarks[key]
  var p:Vector3=d.pos+Vector3.UP*1.025
  var done=sim.gears.solved.has(key)
  var axis:=Basis(Vector3.UP,d.angle)
  var q=axis*Basis(Vector3.RIGHT,.646 if done else -.627)
  check(gear[0].position.distance_to(p)<.00001,"fixed control spindle")
  check(gear[0].basis.x.distance_to(axis.x)<.00001 and gear[0].basis.y.distance_to(q.y)<.00001,"spindle angle")
  check(gear[2].visible!=done and gear[3].visible==done,"live action cues")
  check(gear[2].global_position.distance_to(p+q.y*.767)<.00001,"knob marker")
  check(gear[3].global_position.distance_to(p)<.00001,"release marker")

func volley(f:Fort,j:Journey):
 var g=j.gears
 var p=j.players[0]
 var dt=1./60.
 for d in j.land.machines:
  if d.k!="plate":continue
  var r=f.detectors[d.id]
  var tile=r[0]
  var keeper=r[4]
  var case0=keeper.get_parent()
  var count=0
  var high=0.0
  check(case0.position.distance_to(d.start)<.00001 and case0.basis.z.distance_to(d.dir)<.00001,"barrel alignment")
  check(r[3].position.distance_to(d.start+d.dir*.426)<.00001,"flash alignment")
  check(r[2].position.distance_to(d.pos+Vector3.UP*.143)<.00001,"plate marker")
  g.delay.clear()
  g.darts.clear()
  p.pos=d.pos
  p.grounded=true
  p.invincible=4.
  var last_serial=g.serial
  for i in 156:
   g.tick(j,dt)
   f.tick(g.time)
   var v:float=g.delay.get(d.id,0.)
   check(almost(tile.position.y,d.pos.y-(.057 if v>1.72 else .0),.00001),"plate travel")
   check(r[2].visible==(v>1.983) and r[3].visible==(v>1.773),"warning window")
   check(almost(keeper.position.y,Works.tension(v),.00001),"trigger position")
   check(keeper.position.y<=.098001 and keeper.position.y>=-.000001,"travel limit")
   high=maxf(high,keeper.position.y)
   if i==0:p.pos=Vector3(45.5,j.land.lift.h,-8.)
   if g.serial>last_serial:
    for dart in g.darts:
     if dart.id<=last_serial:continue
     var born:Vector3=dart.p-dart.v*25.2*dt
     var at:Vector3=case0.to_local(born)
     check(absf(at.y)<.00001 and almost(at.z,.397,.00002),"shot release plane")
     check(almost(at.x,.584*(1-count),.00002),"three actual bores")
     check(f.dart_nodes.has(dart.id),"one visual per bolt")
     count+=1
     bolts+=1
    last_serial=g.serial
  check(count==3,"fired three "+str(d.id))
  check(high>.097 and keeper.position.y==0.,"catch wound and sprung")
  check(f.dart_nodes.is_empty(),"retired bolts")
 g.delay.clear()

func boarding(j:Journey):
 var n=0
 for p in j.players:
  p.pos=Vector3(45.5+(.42 if n%2 else -.42),j.land.lift.h,-8.+(.49 if n>1 else -.49))
  p.grounded=true
  p.velocity=Vector2.ZERO
  n+=1

func door(j:Journey):
 var top=almost(j.land.lift.h,Clock.UP)
 for x in range(24):
  # The outer corner belongs to the round island, not the rectangular
  # landing. Probe the full central opening and 3 columns of approach.
  for z in ([-.87,.0,.87] if top or x<=18 else [-.1,.0,.87]):
   var here:=Vector2(45.5+(1.0 if top else -1.0)*(.135*x),-8.0+z)
   check(j.land.passable(here,j.land.lift.h,.33,true),"unobstructed landing "+str(here)+" "+j.land.material(here)+" "+str(j.land.height(here))+" "+str(j.land.lift.h))
   camera_free+=1

func exercise(seats:int,quality:int):
 var j:=Journey.new(seats)
 var f:=Fort.new()
 var original=hash([j.land.walls,j.land.zones,j.land.machines,j.land.fixtures,j.land.landmarks])
 var art:=Brush.new()
 root.add_child(f)
 f.build(art,j,quality)
 var g=j.gears
 check(hash([j.land.walls,j.land.zones,j.land.machines,j.land.fixtures,j.land.landmarks])==original,"unchanged adventure")
 check(f.works.economical==(quality==0 or seats>2),"quality LOD")
 if f.works.pulleys.get_instance_transform(0).origin.length()>1.:instance_access=true
 var stats=traverse(f)
 stats["seats"]=seats
 stats["quality"]=quality
 check(f.gears.size()==3 and f.detectors.size()==3,"actuator count")
 corners(f,j)
 volley(f,j)
 await process_frame
 var num=all_children(f)
 var p=j.players[0]
 var mark=j.land.landmarks
 for sample in [["rope",36.808,20.627,.06],["rope",36.698,19.934,.062],["sewer_gate",55.397,28.941,-3.039],["sewer_gate",55.414,30.297,-3.025]]:
  var id=sample[0]
  p.pos=j.land.position(sample[1],sample[2])
  p.yaw=sample[3]
  check(j.land.passable(p.xy(),p.pos.y,p.radius,true),"walkable inspection approach")
  check(j.nearby(p).get("obj")==mark[id],"live prompt "+id)
  j.interact(p)
  routes+=1
  check(p.pos.y>1.0 and p.pos.y<3.21 and not j.land.blocked(p.xy(),p.pos.y,p.radius),"inspection route")
 boarding(j)
 g.use(j,p,mark.cage)
 check(g.lift_goal==Clock.UP,"not unlocked early")
 g.use(j,p,mark.clutch)
 g.use(j,p,mark.diverter)
 check(not g.solved.has("diverter"),"marshal gate")
 j.fallen["marshal"]=true
 g.use(j,p,mark.diverter)
 g.use(j,p,mark.counter)
 f.tick(g.time)
 corners(f,j)
 var samples=0
 var elapsed=0
 var repeats=40 if long_run else 4
 for trip in repeats:
  door(j)
  if trip%3==2:g.use(j,p,mark.lower_call if trip%2==0 else mark.upper_call)
  else:g.use(j,p,mark.cage)
  var dt=1./[30.,60.,90.,120.][trip%4]
  var step=0
  while not almost(g.lift_goal,j.land.lift.h,.000001) and step<512:
   g.tick(j,dt)
   for player in j.players:j._travel(player,dt)
   var start=Time.get_ticks_usec()
   f.tick(g.time)
   elapsed+=Time.get_ticks_usec()-start
   samples+=1
   hardware(f,j,step)
   var h=j.land.lift.h
   f.tick(g.time)
   check(j.land.lift.h==h and f.works.last_level==h,"repeat tick remains deterministic")
   if step==37 and trip<4:
    var cloned=Journey.new(seats,{},j.serialize())
    check(cloned.gears.save(cloned.land)==g.save(j.land),"mid-flight save state")
    check(cloned.land.landmarks.cage.pos.distance_to(f.cage.position)<.00001,"restored anchor")
    stamp_save+=1
   step+=1
  check(step>60 and step<512 and almost(j.land.lift.h,Clock.DOWN if trip%2==0 else Clock.UP),"complete lift stroke")
  counter_passes+=1
  check(num==all_children(f),"no orphaned movers")
 var idle=Time.get_ticks_usec()
 for i in 256:f.works.follow(j.land.lift.h)
 stats["rest_256_usec"]=Time.get_ticks_usec()-idle
 stats["mean_tower_tick_usec"]=float(elapsed)/samples
 stats["samples"]=samples
 check(f.works.hoist.get_child_count()==4 and all_children(f)==num,"stable branch")
 entries.append(stats)
 var ref=weakref(f.works)
 var look=weakref(f.works.aperture)
 var paint=weakref(f.works.aperture.material)
 f.free()
 check(ref.get_ref()==null,"render controller released")
 check(look.get_ref()==null,"viewport watch released")
 await process_frame
 check(paint.get_ref()==null,"world material released")

func all_children(n:Node)->int:
 var sum=1
 for child in n.get_children():
  sum+=all_children(child)
 return sum
