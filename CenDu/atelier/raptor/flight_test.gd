## Deterministic flight checks and clearance samples from the running engine.
extends SceneTree
const Art=preload("res://world/brush.gd")
const Horizon=preload("res://world/range.gd")
class Field extends Node:
 var game={"land":preload("res://core/atlas.gd").new(),"combat":0}
 var paused=false
 var views:Array=[]
 var editing=false
var stage=Field.new()
var sky=Horizon.new()
var fleet=sky.flock
var checks=0
var failures=0
var route=[]
func _initialize():start.call_deferred()
func check(ok,note:String):
 checks+=1
 if not ok:
  if failures<8:print("FAIL ",note)
  failures+=1
func trajectory(f,i:int):
 var count=ceili(60.*f.period)
 var slow=INF
 var fast=0.
 var peak=0.
 var angular=0.
 var last=f.station(0.)
 var basis=f.attitude(0.,last)
 var samples=[]
 for n in count+1:
  var t=f.period*n/count
  var p:Vector3=f.station(t)
  var a:Basis=f.attitude(t,p)
  check(p.is_finite() and a.is_finite(),"finite path")
  check(absf(a.determinant()-1.)<.00001,"orthonormal basis")
  check(a.y.y>.612,"moderate bank")
  if n:
   var d=p-last
   var v=d.length()*count/f.period
   fast=maxf(fast,v)
   slow=minf(slow,v)
   check(d.normalized().dot(a.z)>.943,"velocity follows beak")
   var omega=a.get_rotation_quaternion().angle_to(basis.get_rotation_quaternion())*count/f.period
   angular=maxf(angular,omega)
  peak=maxf(peak,absf(a.x.y))
  last=p
  basis=a
  samples.append([p.x,p.y,p.z])
 check(last.distance_to(f.station(0.))<.001,"closed route")
 check(basis.get_rotation_quaternion().angle_to(f.attitude(0.,last).get_rotation_quaternion())<.002,"closed attitude")
 check(fast<9.6 and slow>2.45,"speed range")
 check(rad_to_deg(angular)<99.,"no sudden roll")
 print("Lane %02d  %.2fs  speed %.2f–%.2f  peak tilt %.1f  peak turn %.1f" % [i,f.period,slow,fast,rad_to_deg(asin(peak)),rad_to_deg(angular)])
 route.append(samples)
func test_views(count:int):
 sky.quality_level(1,count)
 for d in stage.views:d.cam.free()
 stage.views.clear()
 for j in count:
  var c=Camera3D.new()
  stage.add_child(c)
  c.position=[Vector3(0.,1.,30.),Vector3(-32.,1.,3.),Vector3(0.,6.,-41.),Vector3(0.,3.,2.)][j]
  c.rotation=Vector3(.294,j*1.876,0.)
  stage.views.append({"cam":c})
 var list=sky.find_children("*","AnimationPlayer",true,false)
 check(list.size()==13,"one flock for all views")
 var begin=Time.get_ticks_usec()
 for j in 1440:fleet.tick(j/60.,stage)
 print("Tick ",count," views ",(Time.get_ticks_usec()-begin)/1440.," microseconds")
 for f in fleet.birds:
  var now=f.anim.current_animation_position
  var pos=f.node.position
  fleet.tick(1439./60.,stage)
  check(now==f.anim.current_animation_position and f.node.position==pos,"frozen clock")
func start():
 root.add_child(stage)
 stage.add_child(sky)
 sky.build(Art.new(),2)
 check(sky.rng.state==6918660452490695046,"unmodified legacy scenery RNG")
 check(fleet.birds.size()==13,"thirteen windfalcons")
 sky.concord("title")
 sky.tick(4.211)
 for f in fleet.birds:check(not f.node.visible,"hidden on title")
 sky.concord("")
 sky.tick(4.351)
 for i in fleet.birds.size():
  var f=fleet.birds[i]
  check(f.node.visible,"visible outdoors")
  check(f.skin.mesh.get_surface_count()==1,"one batch per bird")
  check(f.skin.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"no shadow maps")
  check(f.anim.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,"manual animation")
  check(f.anim.current_animation=="Passage","correct loop")
  trajectory(f,i)
 var f0=fleet.birds[0]
 var file=FileAccess.open(ProjectSettings.globalize_path("res://../routes.json"),FileAccess.WRITE)
 file.store_string(JSON.stringify(route))
 file.close()
 var shares={}
 for f in fleet.birds:
  shares[f.skin.mesh.get_instance_id()]=true
  check(f.skin.material_override==f0.skin.material_override,"shared finish")
 print("Distinct meshes ",shares.size())
 check(shares.size()==2,"shared LOD meshes")
 stage.game.combat=1
 sky.tick(7.)
 for f in fleet.birds:check(not f.path or not f.node.visible,"no low flyby during combat")
 stage.game.combat=0
 stage.editing=true
 sky.tick(7.012)
 for f in fleet.birds:check(not f.node.visible,"no editor occlusion")
 stage.editing=false
 stage.game.land.custom=true
 sky.tick(7.2)
 for f in fleet.birds:check(not f.node.visible,"no custom occlusion")
 stage.game.land.custom=false
 stage.paused=true
 sky.tick(7.2)
 for f in fleet.birds:check(not f.node.visible,"menu occlusion")
 stage.paused=false
 var old=stage.game.land
 stage.game.land=preload("res://core/atlas.gd").new({"mode":"story","parts":[{"k":"belfry","x":0.,"z":22.,"type":"object","rot":1.,"id":"b:proof"}]})
 sky.tick(7.29)
 check(f0.closed and not f0.node.visible,"new tower closes the affected pass")
 check(not fleet.birds[1].closed,"western pass stays open")
 stage.game.land=old
 sky.tick(7.31)
 check(not f0.closed and f0.node.visible,"reset on scene change")
 for n in range(1,5):test_views(n)
 stage.views[0].cam.position=f0.station(3.)
 sky.tick(3.)
 check(not f0.node.visible,"respect near camera")
 print("Complete ",checks," checks ",failures," failures")
 quit(1 if failures else 0)

