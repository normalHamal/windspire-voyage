## Run from an imported Voyage with --headless --script <absolute-path>.
## Optional -- --mounts <path> [--mounts-only] exports a DCC contact table.
## No saves, controller polling, physics or real user settings are touched.
extends SceneTree
const Journey=preload("res://core/journey.gd")
const F=preload("res://core/fighter.gd")
const A=preload("res://core/arsenal.gd")
const B=preload("res://core/book.gd")
const Puppet=preload("res://world/puppet.gd")
const Brush=preload("res://world/brush.gd")
const Courier=preload("res://world/courier.gd")
const Viewer=preload("res://folio/viewer.gd")
const Portrait=preload("res://world/portrait.gd")
const Chamber=preload("res://photo/chamber.gd")
const Layout=preload("res://quiver/layout.gd")
var count:=0
var errors:={}
var output:={}
var clock:=.0
var poses:=0
var scenes:=0
var shots:=0
var mount_count:=0
var max_turn:=.0
var max_dist:=.0
var rows:Array[Puppet]=[]
class Field:
 extends RefCounted
 var views:=[]
 var bodies:={}
 var people:={}
 func guest_layers(id:String,layer:int):
  people[id].layer=layer
class Preview:
 extends Node3D
 var seat:=0
 var sim:Journey
 var field:=Field.new()
func _initialize():
 call_deferred("_begin")
func _check(condition:bool,id:String):
 count+=1
 if not condition:
  if not errors.has(id):
   errors[id]=0
   printerr("FAILED ",id)
  errors[id]+=1
func _matrix(m:Transform3D)->Array:
 var flat:=[]
 for i in 3:
  for v in [m.basis.x,m.basis.y,m.basis.z,m.origin]:
   flat.append(roundf(v[i]*1.e7)*1.e-7)
 flat.append_array([0,0,0,1])
 return flat
func _mounts(path:String):
 var p:=F.new()
 p.setup(0,Vector3.ZERO,.0)
 p.weapon="bow"
 var c:=Courier.new()
 root.add_child(c)
 c.setup(p,1,true,0)
 var id:int=c.joints.scabbard
 var sk:=c.skeleton
 var q:=c.quiver
 q.advance(c)
 var fits:=true
 for level in [0,2]:
  q.detail(level)
  var box:=q.slots.mesh.get_aabb()
  for index in 24:
   var layout:Transform3D=Layout.FIT[index]
   fits=fits and q.slots.custom_aabb.encloses(layout*box)
   q._arrow(index,.073,-.0038)
   fits=fits and q.slots.custom_aabb.encloses(q.placement(index)*box)
  q._clear()
 q.detail(0)
 _check(fits,"live feather outside the instance bounds")
 var data:={"name":"White Feather","socket":"scabbard","capacity":24,"fps":30,
  "axes":"glTF, +Y up, +Z forward","units":"metres","matrix":"row major, column vectors",
  "layout":"Slots.json","bodyInSocket":_matrix(sk.get_bone_global_rest(id).affine_inverse()*Layout.MOUNT),
  "notes":"Use samples[tick].bodyInSocket as the local transform, including compression. Render slots 0 to carried - 1. slotOverrides replace individual local matrices in Slots.json. The rig owns the hand arrow.",
  "clips":{}}
 _check(A.clips.size()==47,"source catalogue must contain 47 actions")
 for clip:String in A.clips:
  _check(c.player.has_animation(clip),"missing clip "+clip)
  var frames:=int(A.clips[clip].ticks)
  var track:=[]
  p.cue("idle")
  p.bag["arrow"]=24
  c.player.play(clip,0.)
  c.player.advance(.0)
  var previous:=Transform3D.IDENTITY
  for i in frames+1:
   c.shot=clip
   c.tick=i
   p.connected=clip=="Bow_Loose" and i>=2
   p.bag.arrow=23 if p.connected else 24
   c.player.seek(float(i)/30.,true)
   sk.force_update_all_bone_transforms()
   q.advance(c)
   var mount:Transform3D=(sk.global_transform*sk.get_bone_global_pose(id)).affine_inverse()*q.body.global_transform
   _check(mount.basis.determinant()>.55 and absf(mount.basis.y.length()-1.)<.00001,"invalid axial scale")
   if i>0:
    var angle:=mount.basis.orthonormalized().get_rotation_quaternion().angle_to(previous.basis.orthonormalized().get_rotation_quaternion())
    max_turn=maxf(max_turn,angle)
    max_dist=maxf(max_dist,mount.origin.distance_to(previous.origin))
    _check(angle<.183,"abrupt socket turn "+clip)
    _check(mount.origin.distance_to(previous.origin)<.087,"abrupt socket shift "+clip)
   previous=mount
   var poses_now:={}
   for j in q.carried:
    var m:=q.placement(j)
    if not m.is_equal_approx(Layout.FIT[j]):poses_now[str(j)]=_matrix(m)
   var sample={"tick":i,"bodyInSocket":_matrix(mount),"carried":q.carried,"reserved":q.reserved}
   if not poses_now.is_empty():sample.slotOverrides=poses_now
   track.append(sample)
   mount_count+=1
  data.clips[clip]={"ticks":frames,"samples":track}
 for n in 16:
  _check(absf(data.clips.Fall.samples[-1].bodyInSocket[n]-data.clips.Rise.samples[0].bodyInSocket[n])<.000002,"fall / rise discontinuity")
 _check(not data.clips.Idle.samples[0].has("slotOverrides"),"unsolicited arrow motion")
 _check(data.clips.Bow_Draw.samples[5].get("slotOverrides",{}).has("23"),"missing extraction")
 c.free()
 var dst:=FileAccess.open(path,FileAccess.WRITE)
 if not dst:
  _check(false,"cannot write mounts")
  return
 dst.store_string(JSON.stringify(data,"",false,false)+"\n")
 dst.close()
 var back:Dictionary=JSON.parse_string(FileAccess.get_file_as_string(path))
 _check(back.clips.size()==A.clips.size(),"mounts unreadable")
 print("Quiver sockets ",mount_count," poses, max turn ",snappedf(rad_to_deg(max_turn),.01)," deg, max lateral motion ",snappedf(max_dist*100.,.01)," cm")

func _options():
 var args=OS.get_cmdline_user_args()
 for i in args.size():
  var key:String=args[i]
  if key.begins_with("--"):
   output[key]=args[i+1] if i+1<args.size() and not args[i+1].begins_with("--") else true
func _begin():
 A.load_clips()
 _options()
 if output.has("--mounts"):_mounts(output["--mounts"])
 if not output.has("--mounts-only"):_exercise()
 if not errors.is_empty():printerr("Quiver issues ",errors)
 print("QUIVER_QA ",count," checks, ",errors.size()," failures")
 await process_frame
 quit(int(not errors.is_empty()))

func _bind(sim:Journey,level:int):
 var owners:={}
 for p:F in sim.players:
  var rig:=Puppet.new()
  root.add_child(rig)
  rig.build(Brush.new(),p,false,level)
  rig.floor_at=sim.land
  rows.append(rig)
  var c=rig.courier
  var q=c.quiver
  _check(q.visible==(p.weapon=="bow") and q.carried==(mini(24,p.count("arrow")) if p.weapon=="bow" else 0),"new traveller inherited stock")
  _check(q.body.layers==rig.layer and q.rack.layers==rig.layer and rig.layer==1<<(5+p.index),"seat mask")
  _check(not owners.has(q.slots.get_instance_id()),"shared live arrows")
  owners[q.slots.get_instance_id()]=true
  scenes+=1

func _remove():
 for rig in rows:
  var q=weakref(rig.courier.quiver)
  rig.free()
  _check(q.get_ref()==null,"case retained after unloading")
 rows.clear()

func _verify(c:Courier):
 var q=c.quiver
 var p=c.p
 _check(q.visible==(p.weapon=="bow"),"quiver visible on wrong weapon")
 if not q.visible:
  _check(q.carried==0 and not q.reserved and q._active.is_empty() and not q.rack.visible,"stale shooting state")
  return
 var expect=p.count("arrow")
 var nocking=c.shot=="Bow_Draw" and c.tick>5.
 var held=c.shot=="Bow_Aim" or (c.shot=="Bow_Loose" and not p.connected)
 var take_one=expect>0 and (held or nocking)
 var visible_now=maxi(0,mini(24,expect)-int(take_one))
 _check(q.reserved==take_one,"reservation disagreement")
 _check(q.carried==visible_now and q.slots.visible_instance_count==visible_now,"stock disagreement")
 _check(not c.gear.sheath.visible,"sheath and quiver both equipped")
 _check(q.body.mesh.get_surface_count()==1 and q.slots.mesh.get_surface_count()==1,"extra surfaces")
 _check(q.body.mesh.surface_get_material(0)==q.slots.mesh.surface_get_material(0),"finish not shared")
 _check(q.body.transform==q.rack.transform,"arrows detached")
 _check(q.body.transform.is_finite() and q.body.transform.basis.determinant()>.426,"invalid case transform")
 _check((q.body.mesh.resource_name=="Case_low")==(c.budget.current>=2),"poor LOD fit")
 for k in q._active:
  _check(k>=0 and k<q.carried,"moved out-of-range shaft")
  _check(q.placement(k).origin.distance_to(Layout.FIT[k].origin)<=.07301,"overpull")
  if DisplayServer.get_name()!="headless":
   _check(q.placement(k).is_equal_approx(q.slots.get_instance_transform(k)),"GPU placement mismatch")
 if c.shot in ["Bow_Aim","Bow_Draw","Bow_Loose"]:
  var arrow=c.gear.slots.Arrow
  _check(arrow.visible==(nocking or c.shot=="Bow_Aim" or (c.shot=="Bow_Loose" and c.tick<=2.)),"hand timing")
  if arrow.visible:
   _check(absf(c.gear.arrow_nock.distance_to(c.gear.arrow_point)-.784)<.00002,"shaft length")
   _check(arrow.transform.origin.distance_to(c.gear.arrow_nock)<.00002,"nock drift")
   for line:MeshInstance3D in c.gear.strings:
    var end=line.transform*Vector3(0.,.5,0.)
    _check(end.distance_to(c.gear.arrow_nock)<.00002,"detached string")
 _check(q.rack.visible==(q.carried>0),"hidden or stale fletching")

func _tick(rig:Puppet,dt:float):
 var p=rig.actor
 var snapshot=hash(p.snapshot())
 var state=[p.action_serial,p.action,p.elapsed,p.duration,p.connected,p.charge,p.start_hit,p.move,p.yaw,p.nock()]
 clock+=dt
 rig.tick(dt,clock)
 _check(snapshot==hash(p.snapshot()),"inventory changed")
 _check(state==[p.action_serial,p.action,p.elapsed,p.duration,p.connected,p.charge,p.start_hit,p.move,p.yaw,p.nock()],"simulation changed")
 _verify(rig.courier)
 poses+=1

func _loose(sim:Journey,rig:Puppet,quick:bool):
 var p=rig.actor
 var c=rig.courier
 var q=c.quiver
 var before=p.count("arrow")
 p.cue("draw")
 if quick:p.loose_after=F.PULL_TIME*F.QUICK_LOOSE
 for t in [.0,1.,3.45,4.95,5.1,6.2,8.3,11.,17.,24.,29.,30.99]:
  p.elapsed=t*(F.QUICK_LOOSE if quick else 1.)/30.
  p.charge=minf(1.,t/31.)
  _tick(rig,1./60.)
  _check(before==p.count("arrow"),"draw used ammo early")
  if t==4.95:
   var j=q.carried-1
   _check(q.placement(j).origin.distance_to(Layout.FIT[j].origin)>.068,"failed extraction")
 if not quick:
  p.elapsed=1.48
  _tick(rig,1./60.)
  _check(q.carried==mini(before,24)-1,"incorrect full draw")
 p.attack("release")
 var start:=sim.arrows.size()
 for left in [.0,.62,1.93,2.,2.05,2.69,3.3,4.,5.,6.,7.,8.,9.,10.,12.,14.]:
  var dt:=1./120.
  p.elapsed=left/30.
  sim._action(p,dt)
  _tick(rig,dt)
  _check(p.count("arrow")==before-int(left>=2.),"bad real arrow count")
  _check(sim.arrows.size()==start+int(left>=2.),"incorrect shot count")
  if left==2.:
   var missile:Dictionary=sim.arrows[-1]
   _check(missile.pos.distance_to(p.nock())<.00001,"ballistic origin changed")
   _check(missile.v.normalized().distance_to(p.facing())<.00002,"ballistic direction changed")
 p.cue("idle")
 _tick(rig,.0)
 _check(q.carried==mini(before-1,24) and not q.reserved,"wrong after shot")
 shots+=1

func _stock(sim:Journey):
 for rig in rows:
  var p=rig.actor
  p.weapon="bow"
  p.bag.arrow=[24,4,1,39][p.index]
  p.slots["护符"]="jade" if p.index%2==0 else "cinder"
  p.slots["足具"]="cleats"
  p.slots["腕具"]="ward"
  _tick(rig,.0)
 var copy:={}
 for rig in rows:
  var p=rig.actor
  var q=rig.courier.quiver
  var before=p.count("arrow")
  for other in rows:copy[other.actor.index]=other.courier.quiver.carried
  for t in [.059,.166,.23,1.21]:
   p.cue("draw")
   p.elapsed=t
   _tick(rig,1./60.)
   var held=q.carried
   var grip=rig.courier.gear.arrow_nock
   var still=q.body.transform
   # Game pause freezes the mixer. Resampling the rack must not advance it.
   for j in 3:
    q.advance(rig.courier)
    _verify(rig.courier)
    _check(held==q.carried and q.body.transform.is_equal_approx(still),"pause drift")
    _check(grip==rig.courier.gear.arrow_nock,"stopped nock moved")
   p.cue("hurt",.71)
   _tick(rig,1./60.)
   _check(q.carried==mini(24,before),"draw cancelled without returning arrow")
   for weapon in ["sword","spear","stick","bow"]:
    p.weapon=weapon
    _tick(rig,1./60.)
   _check(before==p.count("arrow"),"cancel consumed stock")
  while p.count("arrow")>0 and p.count("arrow")<=24:
   var n=p.count("arrow")
   _loose(sim,rig,n%2==0)
   if p.count("arrow")>=n:break
  if p.count("arrow")>24:_loose(sim,rig,true)
  for other in rows:
   if other!=rig:_check(copy[other.actor.index]==other.courier.quiver.carried,"seat contamination")
  p.bag.arrow=[21,3,0,64][p.index]
  _tick(rig,.0)

func _stamp(sim:Journey)->int:
 var state=sim.serialize()
 state.erase("when")
 return hash(state)

func _photo(sim:Journey):
 var app:=Preview.new()
 app.sim=sim
 for g in sim.land.townsfolk:app.field.people[g.id]={"layer":2}
 root.add_child(app)
 var camera:=Camera3D.new()
 app.add_child(camera)
 camera.environment=Environment.new()
 for rig in rows:
  var p=rig.actor
  p.cue("draw" if p.count("arrow")>0 else "idle")
  p.elapsed=[.15,1.34,.013,.331][p.index]
  _tick(rig,.0)
  app.field.views.append({"cam":camera})
  app.field.bodies[p.id]=rig
 var raw:=_stamp(sim)
 var level=rows[0].courier.budget.current
 var camera_view:=Chamber.new()
 app.add_child(camera_view)
 camera_view.size=Vector2i(96,92)
 camera_view.setup(app)
 for rig in rows:
  var c=rig.courier
  var q=c.quiver
  var stock=q.carried
  var pose=q.body.transform
  var nock=c.gear.arrow_nock
  camera_view.select(rig.actor.index)
  for j in 6:
   camera_view.cycle(1)
   _verify(c)
   _check((camera_view.cam.cull_mask&rig.layer)!=0 and q.body.layers==rig.layer and q.rack.layers==rig.layer,"photo mask")
   _check(c.budget.current==0 and q.body.mesh.resource_name=="Case","photo budget")
   _check(pose==q.body.transform and stock==q.carried and nock==c.gear.arrow_nock,"photo changed pose")
 camera_view.finish()
 for rig in rows:
  _verify(rig.courier)
  _check(rig.courier.budget.current==level,"photo did not restore budget")
 _check(raw==_stamp(sim),"photo changed save")
 app.free()

func _portrait():
 var view:=Portrait.new()
 root.add_child(view)
 view.setup(96)
 for rig in rows:
  var p=rig.actor
  var prior=p.count("arrow")
  var n=rig.courier.quiver.carried
  for qty in [prior,7,1,0,24,52]:
   p.bag.arrow=qty
   view.show_actor("hero",false,p)
   view.advance(.017)
   _verify(view.actor.courier)
   _check(view.actor.courier.quiver.carried==mini(24,qty),"portrait stock")
   _check(rig.courier.quiver.carried==n,"portrait changed actual rack")
  p.bag.arrow=prior
 view.release()
 view.free()

func _wardrobe():
 var view:=Viewer.new()
 root.add_child(view)
 view.setup(Vector2i(132,96))
 for key in ["bow","arrow","sword","cinder","bow"]:
  view.select(key,2,true)
  _check(view.wearing and not view.failed,"preview missing")
  var preview=view.actor.courier
  _verify(preview)
  if key in ["bow","arrow"]:_check(preview.quiver.carried==23,"preview drawn stock")
  view.trigger()
  for i in range(59):
   view.frozen=i in [7,8,39,40]
   view.advance(.042)
   _verify(preview)
   _check(preview.p.count("arrow")==24,"preview spent live inventory")
 view.wipe()
 view.free()

func _exercise():
 var sim:=Journey.new(4)
 _bind(sim,2)
 _stock(sim)
 _photo(sim)
 _portrait()
 var snap=sim.serialize().duplicate(true)
 _remove()
 for pair in [[4,2],[2,1],[1,0]]:
  var loaded:=Journey.new(pair[0],{},snap)
  _bind(loaded,pair[1])
  for rig in rows:
   _tick(rig,.0)
   _check(rig.courier.quiver.carried==mini(24,rig.actor.count("arrow")),"stale after load")
  _remove()
  var fresh:=Journey.new(pair[0])
  _bind(fresh,pair[1])
  for rig in rows:
   rig.actor.weapon="bow"
   _tick(rig,.0)
   _check(rig.courier.quiver.carried==24,"stale after restart")
  _remove()
 _wardrobe()
 print("Quiver activity ",scenes," actors, ",poses," poses, ",shots," shots")