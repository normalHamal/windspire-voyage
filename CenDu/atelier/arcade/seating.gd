## Differential test for the rebuilt mechanisms and hall.
## Pass capture on a clean project clone and compare on the staged version.
extends SceneTree
const Journey=preload("res://core/journey.gd")
const A=Journey.Atlas
const B=Journey.B
const Art=preload("res://world/brush.gd")
const Garden=preload("res://world/garden.gd")
const Fort=preload("res://world/citadel.gd")
var values={}
var checks=0
var errors=0
var capture=false
var largest=.0
var pointer=.0
var matched=0

func verify(ok,note):
 checks+=1
 if not ok:
  errors+=1
  if errors<13:print("FAIL ",note)

func register(label:String,value):
 if capture:values[label]=value
 else:verify(values.has(label) and values[label]==value,label)

func _initialize():start.call_deferred()

func start():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or not args[0] in ["capture","compare"]:
  quit(2)
  return
 capture=args[0]=="capture"
 if not capture:
  var file=FileAccess.open(args[1],FileAccess.READ)
  values=file.get_var()
  file.close()
 var game=Journey.new(4)
 compare_map(game)
 traps(game,false)
 traps(Journey.new(2,A.blank(true)),true)
 hall(game,0)
 hall(game,2)
 if capture:
  var file=FileAccess.open(args[1],FileAccess.WRITE)
  file.store_var(values)
  file.close()
 if not capture:verify(matched==1440,"two discs tracked over twelve seconds")
 print("Saved entries ",values.size()," checks ",checks," failures ",errors," peak head deviation ",largest," m, direction error ",pointer)
 quit(1 if errors else 0)

func compare_map(game):
 var a=game.land
 for key in ["props","walls","fixtures","spans","townsfolk","hazards","machines","overheads","castles"]:
  register(key,a.get(key))
 # Reproduce some high/low camera booms around the two residents, the
 # bridge abutments and the narrow sides of each great pier.
 for x in range(-20,21):
  var sample=[]
  for z in range(-95,-19):
   var p=Vector2(x*.487,z*.5)
   var h=a.height(p)
   var q=B.v3(p,h+1.51)
   sample.append([h,a.material(p),a.passable(p,h,.334,true),a.blocked(p,h,.334)])
   for i in 4:
    var d=Vector3(2.911,1.923*(i-1),1.098).rotated(Vector3.UP,1.572*i)
    sample.append(a.camera_fraction(q,q+d))
  register("aisle"+str(x),sample)

func traps(game,custom):
 var prefix="editor" if custom else "story"
 var model=Garden.new()
 root.add_child(model)
 model.sim=game
 model.land=game.land
 model.brush=Art.new()
 model.group=Art.group(model,"Control")
 model.add_child(model.woods)
 model.woods.add_child(model.woods.grove)
 var fixtures=game.land.hazards.duplicate(true)
 # The player can place both arms at arbitrary yaw, including over a void.
 for i in 4:
  fixtures.append({"k":"hammer" if i%2 else "axe","angle":.0 if i<2 else 1.57*i,
    "pos":Vector3(.0,1.984,-15.35) if i==0 else Vector3(i,1.45,-1.87*i),
    "shift":.637*i,"id":"b:test"+str(i)})
 for d in fixtures:
  model._trap(model.group,d)
  var arm=model.traps[d.id].obj
  var frame:MeshInstance3D=arm.get_parent().get_child(0)
  var new_arm=not capture and not custom and d.id in ["swing0","swing1"]
  verify(arm.has_node("Arcade_ratchet")==new_arm,"escapement allocation "+d.id)
  verify((String(frame.name)=="Arcade_truss")==new_arm,"beam allocation "+d.id)
  verify(arm.position==Vector3.UP*5.13,"same pivot")
  if not d.id in ["swing0","swing1"]:
   register(prefix+"_frame"+d.id,[frame.transform,frame.mesh.surface_get_arrays(0)])
  if new_arm:
   var insert=arm.get_node("Arcade_ratchet")
   verify(frame.mesh.get_surface_count()==1 and insert.mesh.get_surface_count()==1,"surface budget")
   verify(insert.transform==Transform3D.IDENTITY and frame.transform==Transform3D.IDENTITY,"asset pivots")
   verify(frame.material_override==insert.material_override,"shared finish")
   verify(frame.get_aabb().position.z>.77,"shaft clearance")
 var frames=[]
 for i in range(720):
  var t=i/60.
  game.gears.time=t
  game.gears.brake=clampf((t-3.)*.687,.0,1.) if t<8. else .0
  model.tick(t,1./60.)
  var pose=[]
  for d in fixtures:
   var device=model.traps[d.id]
   var arm:Node3D=device.obj
   var head:Vector3=arm.to_global(Vector3.DOWN*4.15)
   var target=game.gears.head(d) if d.has("room") else A.head_at(d,t)
   largest=maxf(largest,head.distance_to(target))
   verify(head.distance_to(target)<.000021,"weapon head drift "+d.id)
   if arm.has_node("Arcade_ratchet"):
    var drive=arm.get_node("Arcade_ratchet")
    var centre=drive.to_global(Vector3.BACK*1.744)
    var dial=drive.to_global(Vector3(.0,-.593,1.744))
    var aim=arm.global_position.direction_to(head)
    pointer=maxf(pointer,centre.direction_to(dial).distance_to(aim))
    verify(centre.direction_to(dial).distance_to(aim)<.000015,"index alignment")
    verify(arm.to_global(Vector3.BACK*1.23).distance_to(d.pos+Vector3(0.,5.13,1.23))<.000002,"journal seating")
    matched+=1
   pose.append([arm.global_transform,device.shade.position,device.shade.visible,device.warn.scale,device.last])
  if capture:frames.append(pose)
  else:verify(values[prefix+"_movement"][i]==pose,"pendulum trajectories "+prefix+str(i))
 if capture:register(prefix+"_movement",frames)
 print(prefix,"  mechanisms ",fixtures.size()," frames ",720)
 model.free()

func hall(game,quality):
 var building=Fort.new()
 root.add_child(building)
 building.build(Art.new(),game,quality)
 var first="hall"+str(quality)
 register(first+"_lights",building.beacons)
 register(first+"_rng",building.rng.state)
 register(first+"_land",game.land.overheads)
 register(first+"_glass",building.glass._groups)
 var glints=[]
 for obj in building.get_children():
  if obj is Sprite3D:glints.append(obj.transform)
 register(first+"_glints",glints)
 if not capture:
  for k in ["tablets","respond"]:
   var o=building.get_node("Arcade_"+k)
   verify(o.multimesh.mesh.get_surface_count()==1,"one assembly "+k)
   verify(o.multimesh.instance_count==2,"both room sides "+k)
   verify(o.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no gallery shadow passes")
  for k in ["ribs","vigil"]:
   var o=building.get_node("Arcade_"+k)
   verify(o.position==Vector3(.0,3.1,-38.),"vault centred")
   verify(o.get_aabb().position.y>=6.8,"headroom "+k)
   verify(o.mesh.get_surface_count()==1 and o.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"vault pass budget")
 print("chamber ",quality," submitted lamps ",building.beacons.size())
 building.free()
