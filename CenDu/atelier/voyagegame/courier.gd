## Voyage integration. Compare actual Godot animation samples to collision geometry.
extends SceneTree
const J=preload("res://core/journey.gd")
const F=J.Fighter
const A=J.A
const B=J.B
const P=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
var errors:=0
var cases:=0
var figure=P.new()
var hero:F=F.new().setup(0,Vector3(3.7,1.1,-18.367),.591)
var c
func _initialize():run.call_deferred()
func expect(ok:bool,message:String):
 cases+=1
 if not ok:
  errors+=1
  if errors<20:printerr("FAIL ",message)
func socket(name0:String)->Vector3:
 return c.to_local(c.skeleton.global_transform*c.skeleton.get_bone_global_pose(c.joints[name0]).origin)
func anatomy():
 expect(c.joints.size()>=91,"at least 91 deform bones")
 expect(A.edges.size()==12,"four motions per main weapon")
 expect(c.lower_tracks.Walk.size()==16 and c.lower_tracks.Crouch_Walk.size()==16,"layered stride tracks")
 for name0 in A.clips:
  var clip=A.clips[name0]
  expect(c.player.has_animation(name0),"included "+name0)
  var raw=c.player.get_animation(name0)
  expect(absf(raw.length-clip.ticks/30.)<.0002,"length "+name0)
 for move in A.edges:
  var e:Dictionary=A.edges[move]
  hero.weapon="sword" if move in ["tide","crescent","bellfall","sunder"] else ("stick" if move in ["sweep","return","crush","heavy"] else "spear")
  hero.cue("idle")
  figure.tick(.0,1.)
  hero.attack(move)
  var max_handle=.0
  var max_edge=.0
  var between=.0
  for step in int(e.frames*2):
   if step>0:hero.expire(1./60.)
   figure.tick(1./60.,hero.elapsed)
   if not hero.hit_ready():continue
   var hand=socket("sword_r")
   var tip=socket("blade_tip")
   if hero.weapon=="spear":tip=hand+hand.direction_to(tip)*1.756
   var at=hero.elapsed*30.
   var dh=hand.distance_to(A.sample(e.hand,at))
   var ds=tip.distance_to(A.sample(e.tip,at))
   if step%2==0:
    max_handle=maxf(max_handle,dh)
    max_edge=maxf(max_edge,ds)
   else:between=maxf(between,ds)
   expect(absf(c.tick-at)<.001,"transport "+move)
   expect(c.shot==A.CLIP[move],"clip "+move)
  print(move," hand ",snappedf(max_handle*1000.,.01),"mm   edge ",snappedf(max_edge*1000.,.01),"mm   sub-frame ",snappedf(between*1000.,.1),"mm")
  expect(max_handle<.002,"matched handle "+move)
  expect(max_edge<.003,"matched weapon edge "+move)
  expect(between<.11,"sub-frame extent "+move)

func trajectories():
 for hz in [17,24,30,60,120]:
  for key in A.CHAINS:
   for move in A.CHAINS[key]+[A.HEAVY[key]]:
    hero.weapon=key
    hero.attack(move)
    var test=F.new().setup(1,hero.pos+B.v3(B.front(hero.body_yaw)*1.54),0.)
    var back=F.new().setup(1,hero.pos-B.v3(B.front(hero.body_yaw)*1.65),0.)
    var high=F.new().setup(1,test.pos+Vector3.UP*3.2,0.)
    var far=F.new().setup(1,hero.pos+B.v3(B.front(hero.body_yaw)*3.78),0.)
    var found=false
    while hero.elapsed<hero.duration:
     hero.expire(1./hz)
     if not hero.hit_ready():continue
     var pt=A.contact(hero,test,hero.previous_time)
     found=found or pt.is_finite()
     for miss in [back,high,far]:expect(not A.contact(hero,miss,hero.previous_time).is_finite(),"spurious contact "+move+" @"+str(hz))
    expect(found,"close centre-line hit "+move+" @"+str(hz))

func chain(weapon:String,pressed:Array,hold:bool)->Array:
 var game=J.new()
 for f in game.foes:f.hp=0.
 var p=game.players[0]
 p.weapon=weapon
 var changes=[]
 var last=""
 for i in 218:
  var controls=J.EMPTY.duplicate(true)
  if i in pressed:controls.tap.attack=true
  if hold and i<100:controls.hold.attack=true
  game.advance(1./60.,[controls])
  if p.move!=last:
   last=p.move
   if last!="":changes.append(last)
 return changes
func transitions():
 for weapon in A.CHAINS:
  expect(chain(weapon,[0,4,9],false)==A.CHAINS[weapon],"three queued attacks "+weapon)
  var links=chain(weapon,[0],true)
  expect(links.slice(0,3)==A.CHAINS[weapon],"hold attacks "+weapon)
 expect(chain("sword",[0],false)==["tide","back1"],"single swing plus return")
 expect(chain("sword",[0,39],false)==["tide","crescent","back2"],"late follow-up and return")
 hero.weapon="sword"
 for j in 3:
  hero.force=j
  hero.cue("hurt",B.IMPULSE[j][0])
  figure.tick(.016,1.)
  expect(c.shot==["Hit_Light","Hit_Medium","Hit_Heavy"][j],"hit "+str(j))
  hero.cue("block",B.IMPULSE[j][1])
  figure.tick(.016,1.)
  expect(c.shot==["Block_Light","Block_Medium","Block_Heavy"][j],"block "+str(j))
 hero.cue("idle")
 hero.crouched=true
 for i in 37:
  hero.expire(1./60.)
  figure.tick(1./60.,2.)
 expect(c.shot=="Crouch_Idle","kneel")
 hero.velocity=Vector2(1.,.22)
 figure.tick(.016,2.)
 expect(c.shot=="Crouch_Walk","kneel walk")
 hero.crouched=false
 hero.guard()
 for i in 39:
  hero.expire(1./60.)
  figure.tick(1./60.,3.)
 expect(c.shot=="Guard" and c.strafe>.99,"moving guard")
 hero.weapon="bow"
 hero.cue("draw")
 for i in 280:
  hero.expire(1./60.)
  hero.pitch=sin(i*.032)
  figure.tick(1./60.,4.)
 expect(c.shot=="Bow_Aim" and c.strafe>.99,"moving draw")
 expect(c.skeleton.get_bone_global_pose(c.joints.spine_03).is_finite(),"finite transforms")
func run():
 root.add_child(figure)
 figure.build(Art.new(),hero,true)
 c=figure.courier
 anatomy()
 trajectories()
 transitions()
 figure.queue_free()
 await process_frame
 print("Courier ",cases," checks / ",errors," failures")
 quit(1 if errors else 0)

