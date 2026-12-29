## Drive the same pose mixer used by gameplay and keep post-IK skeleton poses.
## User argument 0 is the output stem. No saved game, desktop or controller.
extends SceneTree
const Puppet=preload("res://world/puppet.gd")
const J=preload("res://core/journey.gd")
const B=preload("res://core/book.gd")
const Brush=preload("res://world/brush.gd")
var g:=J.new()
var p=g.players[0]
var hero=Puppet.new()
var labels:=[]
var file:FileAccess
var order:=[]
var rig:Skeleton3D
var hz:=60
var group:=""
var omega:=.0
var clock:=.0
var sweep:=false
func _initialize():call_deferred("go")
func write():
 if sweep and (p.action!="rise" or p.elapsed>.173):return
 var spatial:=PackedFloat32Array()
 for j in order:
  var m:=rig.get_bone_global_pose(j)
  for a in [m.basis.x,m.basis.y,m.basis.z,m.origin]:
   spatial.append(a.x)
   spatial.append(a.y)
   spatial.append(a.z)
 file.store_buffer(spatial.to_byte_array())
 var model=hero.courier
 labels.append([group,hz,model.shot,snappedf(model.tick,.0001),snappedf(p.elapsed,.0001),snappedf(model.drape.silk.x,.0001)])
func pose(state:String,duration:float,n:float=-1.,force:=0,move:=.0):
 p.force=force
 p.cue(state,duration)
 for j in ceili((duration if n<.0 else n)*hz):
  var dt:=1./hz
  clock+=dt
  p.expire(dt)
  p.velocity=(B.front(p.body_yaw) if omega==0. else B.front(p.body_yaw).orthogonal())*move
  if state=="idle" and move>0.:
   p.foot_phase+=dt*1.817
   p.body_yaw=wrapf(p.body_yaw+omega*dt,-PI,PI)
  hero.tick(dt,clock)
  write()
func settle(tag:String):
 group=tag
 omega=.0
 p.body_yaw=.0
 p.velocity=Vector2.ZERO
 p.cue("idle")
 hero.tick(.241,clock)
 for j in 7:
  p.expire(1./hz)
  hero.tick(1./hz,clock)
func go():
 var args=OS.get_cmdline_user_args()
 var dest=args[0]
 var source=JSON.parse_string(FileAccess.get_file_as_string(dest.get_base_dir().path_join("seats.json")))
 file=FileAccess.open(dest+".bin",FileAccess.WRITE)
 root.add_child(hero)
 hero.build(Brush.new(),p,false)
 hero.floor_at=g.land
 p.grounded=true
 p.pos=g.land.position(8.5,8.5)
 p.yaw=.0
 p.pitch=-.122
 rig=hero.courier.skeleton
 for bn in source.names.skin:
  var j:=rig.find_bone(bn)
  assert(j>=0)
  order.append(j)
 sweep="sweep" in args
 for freq in ([120] if sweep else [30,60,120]):
  hz=freq
  settle("run-roll")
  pose("idle",.0,.277,0,4.91)
  pose("roll",.535,-1.,0,5.04)
  pose("idle",.0,.215,0,4.24)
  pose("roll",.535)
  pose("idle",.0,.196)
  settle("hit")
  for j in 3:
   pose("guard",.0,.36)
   pose("block",B.IMPULSE[j][1],-1.,j)
   pose("guard",.0,.248)
   if j!=2:
    pose("hurt",B.IMPULSE[j][0],-1.,j)
    pose("idle",.0,.19)
  pose("parry",.345)
  pose("stagger",1.33)
  pose("idle",.0,.175)
  for s in [-1.,1.]:
   settle("turn"+str(s))
   omega=s*4.2
   pose("idle",.0,.47,0,5.8)
   pose("roll",.535,-1.,0,5.1)
   pose("idle",.0,.216)
  var offsets:=[.18,.273,.36,.454,.53,.666,.871,1.12]
  if sweep:offsets=range(22,135).map(func(v):return v/120.)
  for offset in offsets:
   settle("rise@"+str(offset))
   pose("down",1.12,offset,2)
   pose("rise",.212 if offset<1.119 else 22./30.)
   pose("idle",.0,.182)
  settle("death")
  pose("guard",.0,.31)
  pose("dead",2.42)
 file.close()
 var header:=FileAccess.open(dest+".json",FileAccess.WRITE)
 header.store_string(JSON.stringify(labels))
 header.close()
 print("Sampled ",labels.size()," poses on ",order.size()," joints")
 hero.queue_free()
 await process_frame
 quit()
