## Pose-only regression. No character movement, hit windows or saves are advanced.
## Pass --dump /absolute/path to export the actual joint transforms for the
## full-resolution, independent contact sweep in slope_sweep.py.
extends SceneTree
const J=preload("res://core/journey.gd")
const B=J.B
const Puppet=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
const TAKES={"down":33,"rise":22,"roll":20,"dead":52}
var tested:=0
var errors:=0
var poses:=0
var worst:=INF
var peak:=.0
var raw:FileAccess
var active_joints:PackedInt32Array
var battle:=false
var long_pass:=false
var original:=false
func check(ok:bool,message:String):
 tested+=1
 if not ok:
  errors+=1
  if errors<8:printerr("FAIL ",message)

func _initialize():run.call_deferred()

func dump(p,s:Skeleton3D,r,at:float,move:int,idx:int,azimuth:float,ramps:int,l1:float,l2:float):
 var directional:=s.global_basis.inverse()*B.v3(r.axis)
 var yoffset:float=p.pos.y-r.a.y
 var m:=PackedFloat32Array([float(ramps),r.length,(r.b.y-r.a.y)/r.length,at,yoffset,float(move),float(idx),azimuth,l1,l2])
 var n:=m.size()
 m.resize(n+8*active_joints.size())
 for k in active_joints:
  var t:=s.get_bone_global_pose(k)
  var d:=t.basis.transposed()*directional
  m[n]=d.x
  m[n+1]=d.y
  m[n+2]=d.z
  m[n+3]=t.origin.dot(directional)
  m[n+4]=t.basis.x.y
  m[n+5]=t.basis.y.y
  m[n+6]=t.basis.z.y
  m[n+7]=t.origin.y
  n+=8
 raw.store_buffer(m.to_byte_array())

func coating(map,point:Vector2)->float:
 var top:=.0
 for ix in map.zones.size():
  var z=map.zones[ix]
  if map.in_rect(point,z):top=.019+minf(.022,ix*.0011) if z.k in ["stone","wood","grass","ice"] else .0
 return top

func run():
 var args:=OS.get_cmdline_user_args()
 long_pass="--long" in args or "--dump" in args
 battle="--combat" in args
 original="--original" in args
 var game:=J.new()
 var p=game.players[0]
 var figure=Puppet.new()
 root.add_child(figure)
 figure.build(Art.new(),p)
 figure.floor_at=null if original else game.land
 var c=figure.courier
 var s:Skeleton3D=c.skeleton
 if "--dump" in args:
  var path:=args[args.find("--dump")+1]
  raw=FileAccess.open(path,FileAccess.WRITE)
  var info:=FileAccess.open(path+".json",FileAccess.WRITE)
  var names:=[]
  for k in s.get_bone_count():
   var j:=String(s.get_bone_name(k))
   active_joints.append(k)
   names.append(j)
  info.store_string(JSON.stringify(names))
  info.close()
 p.pitch=0.
 var flat=p.pos
 var start=p.action
 figure.tick(.0,.0)
 var initial:=s.get_bone_global_pose(c.joints.head)
 var takes=[]
 if battle:
  for mode in c.A.CLIP:
   var tag:String=c.A.CLIP[mode]
   var armament:="spear" if tag.begins_with("Spear") else ("stick" if tag.begins_with("Club") else ("bow" if tag.begins_with("Bow") else "sword"))
   takes.append(["recover" if tag.begins_with("Recover") else "attack",mode,int(c.A.clips[tag].ticks),armament,0,tag])
  for pair in [["stagger","Repelled"],["sun","Cast_Sun"],["parry","Parry"],["guard","Guard_Raise"],["draw","Bow_Draw"],["drink","Drink"],["eat","Eat"],["idle","Idle"]]:
   takes.append([pair[0],"",int(c.A.clips[pair[1]].ticks),"bow" if pair[0]=="draw" else "sword",0,pair[1]])
  for event in ["block","hurt"]:
   for force in 3:
    var tag:String=("Block_" if event=="block" else "Hit_")+["Light","Medium","Heavy"][force]
    takes.append([event,"",int(c.A.clips[tag].ticks),"sword",force,tag])
  if raw:
   var list:=FileAccess.open(args[args.find("--dump")+1]+".moves.json",FileAccess.WRITE)
   list.store_string(JSON.stringify(takes))
   list.close()
 else:
  for id in TAKES:takes.append([id,"",TAKES[id],"sword",0,id])
 var count:=0
 var angles:=10 if long_pass else 5
 if "--dense" in args:angles=23
 if "--azimuths" in args:angles=int(args[args.find("--azimuths")+1])
 for r in game.land.spans:
  if r.a.y==r.b.y:continue
  if "--steep" in args and r.id!="drain":continue
  var g:float=(r.b.y-r.a.y)/r.length
  var top:=.0955*sqrt(1.+g*g)-.082
  var h0:=coating(game.land,B.flat(r.a)-r.axis*.12)
  var h1:=coating(game.land,B.flat(r.b)+r.axis*.12)
  var steps:=[.0,.33,r.length*.5,r.length-.42,r.length]
  if long_pass:steps=[-.54,-.08,.052,.41,.813,r.length*.5,r.length-.79,r.length-.337,r.length-.023,r.length+.123,r.length+.601]
  if "--middle" in args:steps=[r.length*.5]
  if "--fast" in args:steps=[-.08,.08,r.length*.5,r.length-.08,r.length+.08]
  for at in steps:
   var basis:Vector2=B.flat(r.a)+r.axis*at
   var h=game.land.height(basis)
   var standing:=B.v3(basis,h)
   for i in angles:
    p.yaw=TAU*float(i)/angles
    p.body_yaw=p.yaw
    p.velocity=Vector2.ZERO
    var phase:=0
    for take in takes:
     var move:String=take[0]
     var ticks:int=take[2]
     p.weapon=take[3]
     p.cue(move,ticks/30.,take[1])
     p.force=take[4]
     for frame in ticks+1:
      if not long_pass and frame%4>0 and frame!=ticks:continue
      if "--third" in args and frame%3!=0 and frame!=ticks:continue
      if move=="idle" and frame>0:continue
      p.pos=standing
      p.elapsed=frame/30.
      figure.tick(.0,.0)
      poses+=1
      if raw:dump(p,s,r,at,phase,frame,p.body_yaw,count,h0,h1)
      var head:=s.to_global(s.get_bone_global_pose(c.joints.head).origin)
      var ankle:=s.to_global(s.get_bone_global_pose(c.joints.foot_l).origin)
      var du:=float(r.axis.dot(B.flat(head-r.a)))
      var dv:=float(r.axis.dot(B.flat(ankle-r.a)))
      var major:float=r.a.y+g*clampf(du,.0,r.length)
      var minor:float=r.a.y+g*clampf(dv,.0,r.length)
      var lift:=s.get_bone_pose_position(c.joints.Root).y
      peak=maxf(peak,lift)
      worst=minf(worst,minf(head.y-major,ankle.y-minor))
      check(head.is_finite() and (battle or absf(c.tick-frame)<.002) and p.pos==standing and s.global_position.distance_to(standing)<.00005,"world or clock changed")
      check(original or battle or (head.y>major+.042 and ankle.y>minor+.014 and absf(lift)<.36),"contact %s %s %d at=%s yaw=%s h=%s f=%s rise=%s"%[r.id,move,frame,at,p.yaw,head.y-major,ankle.y-minor,lift])
      if absf(at-r.length*.5)<.01 and move in ["down","dead"] and frame==ticks and not original:
       var up:=B.v3(-r.axis*g,1.).normalized()
       var chord:Vector3=(s.global_basis*s.get_bone_pose(c.joints.Root).basis.z).normalized()
       check(chord.distance_to(up)<.0002 and absf(lift-top)<.018,"supine deck alignment")
     phase+=1
  count+=1
 if raw:raw.close()
 p.pos=flat
 p.weapon="sword"
 p.action=start
 p.elapsed=.0
 p.duration=.0
 p.body_yaw=.0
 p.yaw=.0
 p.action_serial+=1
 figure.tick(.0,.0)
 check(initial.is_equal_approx(s.get_bone_global_pose(c.joints.head)),"flat pose did not restore")
 print("RAMP PLAYBACK ",poses," poses on ",count," ramps. ",tested," checks, ",errors," failures. Lowest joint ",worst,". Peak root ",peak)
 figure.queue_free()
 await process_frame
 quit(1 if errors else 0)

