## Paired game rig with secondary motion on and off. Compare the moving tips,
## roots, weapon sockets, and treatment of total hit stop at five rates.
extends SceneTree
const Puppet=preload("res://world/puppet.gd")
const J=preload("res://core/journey.gd")
const A=preload("res://world/brush.gd")
var game:=J.new()
var wearer=game.players[0]
var model=Puppet.new()
var base=Puppet.new()
var checks:=0
var errors:=0
var hand_error:=.0
var gap:=Vector2.ZERO
func ok(pass0:bool,what:String):
 checks+=1
 if pass0:return
 errors+=1
 if errors<8:printerr("FAIL ",what)
func point(model:Puppet,joint:String)->Vector3:
 var actor=model.courier
 return actor.skeleton.get_bone_global_pose(actor.joints[joint]).origin
func _initialize():go.call_deferred()
func go():
 root.add_child(model)
 root.add_child(base)
 var art=A.new()
 model.build(art,wearer,false)
 base.build(art,wearer,true)
 for hz in [17,24,30,60,120]:
  var highest:=Vector2.ZERO
  var dt:=1./float(hz)
  for i in hz*5:
   var t:=float(i)*dt
   wearer.body_yaw=wrapf(t*5.826,-PI,PI) if t<1.86 else wrapf(1.86*5.826,-PI,PI)
   if i==0:wearer.cue("idle")
   if i==ceilf(hz*.63):wearer.attack("tide")
   if i==ceilf(hz*1.33):wearer.cue("roll",.667)
   if i==ceilf(hz*2.02):wearer.cue("idle")
   if i==ceilf(hz*2.29):wearer.cue("draw")
   if i==ceilf(hz*2.85):wearer.cue("idle")
   wearer.expire(dt)
   for rig in [model,base]:rig.tick(dt,t)
   var drape=model.courier.drape
   var limits=[drape.braid,drape.braid_tip,drape.silk,drape.silk_tip]
   for v in limits:ok(v.is_finite() and absf(v.x)<.392,"angle "+str(v))
   ok(drape.amount>=.0 and drape.amount<=1.,"fall fade")
   for joint in ["head","hair_01","hair_02","wind_01","wind_02","hand_l","hand_r","sword_r","blade_tip","foot_l","foot_r"]:
    var err:=point(model,joint).distance_to(point(base,joint))
    hand_error=maxf(hand_error,err)
    ok(err<.00001,joint+" displaced "+str(err))
   var tips=Vector2(point(model,"hair_04").distance_to(point(base,"hair_04")),point(model,"wind_05").distance_to(point(base,"wind_05")))
   highest=highest.max(tips)
   ok(tips.x<.054 and tips.y<.162,"tip limits "+str(tips))
   if i==roundi(hz*.47):
    ok((point(model,"hair_04")-point(base,"hair_04")).x<-.009,"braid turns behind the head")
    ok((point(model,"wind_05")-point(base,"wind_05")).x<-.029,"silk turns behind shoulders")
    var prior=point(model,"wind_05")
    model.tick(0.,t)
    ok(prior.distance_to(point(model,"wind_05"))<.00001,"frozen pose")
   if t>1.57 and t<1.91:ok(tips.length()<.00001,"tumble clearance")
   if t>4.5:ok(tips.length()<.00001,"rest")
  gap=gap.max(highest)
  print("Rate ",hz," tip motion in millimetres ",highest*1000.)
  await process_frame
 print("Drape ",checks," checks / ",errors," failures, largest tip offsets (mm) ",gap*1000.,". Unaffected joints (mm) ",hand_error*1000.)
 quit(1 if errors else 0)
