## Isolated story, save/restore, LOD and swing-envelope checks. This never
## opens the save vault. It instantiates the real belfry geometry and Journey.
extends SceneTree
const J=preload("res://core/journey.gd")
const C=J.Chronicle
const Art=preload("res://world/brush.gd")
const Fort=preload("res://world/citadel.gd")
const Set=preload("res://canticle/canticle.gd")
var error:=[]
var elapsed:=.0
var maximum:=.0
var station:=[]
var samples:=0
var loaded:=0
func need(flag:bool,note:String):
 if flag:return
 if note not in error:
  push_error(note)
  error.append(note)
func _initialize():
 run.call_deferred()

func walk(b:Set,s:J,frames:int,step:float):
 for i in frames:
  elapsed+=step
  s.local_time=elapsed
  b.tick(elapsed,s)
  need(b.voices[0].z>=.0 and b.voices[0].z<TAU,"Rotor angle")
  samples+=1
  for j in range(1,8):
   var v:=b.voices[j]
   need(v.is_finite(),"Finite axis")
   need(v.w>=0. and v.w<=1.57,"Saturated enamel")
   need(absf(v.z)<.064,"Clearance arc")
   maximum=maxf(maximum,absf(v.z))

func fit(f:Fort,s:J,q:int)->Set:
 for m in f.bells:m.show()
 var b:=Set.new()
 root.add_child(b)
 b.build(f,s,q)
 need(b.founded,"Missing game model")
 if not b.founded:return b
 var off:=0
 for m in f.bells:
  if not m.visible:
   off+=1
   need(absf(m.global_position.z+86.04)<.01,"Replaced unrelated belfry")
 need(off==2,"Original pair hidden")
 var light:=s.limit>2 or q==0
 need(b.get_child_count()==(1 if light else 2),"Mesh count")
 var last:=.0
 for body in b.get_children():
  need(body is MeshInstance3D,"Unexpected collision, audio or light node")
  need(body.mesh.get_surface_count()==1,"Single surface")
  need(body.material_override==b.pigment,"Shared shader")
  need(body.visibility_range_begin==last,"Gap in visible range")
  need(body.visibility_range_end>last,"Occluded distance band")
  need(body.custom_aabb==Set.COVER,"Different LOD bounds")
  last=body.visibility_range_end
  need(body.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"Shadow pass")
  var a=body.mesh.surface_get_arrays(0)
  var ids:={}
  var tris:int=a[Mesh.ARRAY_INDEX].size()/3
  var far:=body.name=="RoodDistance"
  need(tris==(4072 if far else 21538),"Imported triangle count %s %d"%[body.name,tris])
  for n in a[Mesh.ARRAY_COLOR]:
   var code:=roundi(n.a*255.)
   var lane:=code/32
   ids[Vector2i(lane,code%4)]=true
  for i in range(1,8):
   need(ids.has(Vector2i(i,1)) and ids.has(Vector2i(i,2)),"Hidden axle "+str(i))
  need(ids.has(Vector2i(0,3)),"Open wheel code")
  var path=body.name
  for pt in a[Mesh.ARRAY_VERTEX]:
   need(body.custom_aabb.has_point(pt),"Source outside range "+path)
 need(last==96.,"Unexpected draw distance")
 loaded+=1
 return b

func chapter(f:Fort,s:J,choice:String):
 s.story.speaking="li"
 need(s.story.decide(s,choice),"No choice")
 var b:=fit(f,s,2)
 if not b.founded:return
 need(b.chapter==choice,"Chapter not restored")
 var bright:=choice=="moor"
 need(b.unity==float(bright),"Initial glaze")
 var pre:=b.rotor
 walk(b,s,151,1./60.)
 var speed:=b.rotor-pre
 need(is_zero_approx(speed) if bright else speed>.25 and speed<.7,"Wheel response")
 for j in range(1,8):
  need(is_zero_approx(b.voices[j].z)==bright,"Final weather "+choice)
 var mx:=.0
 for j in range(1,8):mx=maxf(mx,b.gain[j])
 need((mx<.70)==bright,"Chapter colour")
 var snapshot:=s.serialize()
 var replay:=J.new(s.limit,{},snapshot)
 var another:=fit(f,replay,1)
 need(another.recorded==255 and another.chapter==choice,"Lost ending on game restore")
 need(another.unity==b.unity,"Saved glaze")
 walk(another,replay,2,.0167)
 another.free()
 station.append({"ending":choice,"rotation":speed,"light":mx})
 b.free()

func run():
 var s:=J.new()
 var art:=Art.new()
 var f:=Fort.new()
 root.add_child(f)
 f.build(art,s,2)
 var guards:=s.land.walls.size()
 var count:=s.land.castles.size()
 var b:=fit(f,s,2)
 if not b.founded:
  quit(1)
  return
 need(b.recorded==0,"Unowned seals")
 var previous:=b.last
 walk(b,s,30,1./60.)
 need(b.last==previous,"Distant rig ran")
 s.players[0].pos=s.land.position(0.,-62.)
 walk(b,s,32,1./60.)
 s.opened={"start":true,"west":true,"east":true}
 s.gears.solved={"diverter":true}
 s.fallen={"s0":true,"s1":true,"s2":true,"knight":true}
 for i in range(6):
  var r:String=C.ORDER[i]
  need(s.story.learn(s,C.AREAS[r].folk[0]),"Could not learn "+r)
  walk(b,s,37,1./30.)
  need(b.recorded==(1<<(i+1))-1,"Receipt code "+r)
  need(b.voices[i+1].w>.29,"Unlit crest "+r)
  need(b.voices[i+2].w==0.,"Adjacent light leak "+r)
  walk(b,s,109,1./60.)
 need(not s.victory,"Premature victory")
 s._damage(s.all.titan,200000.,"sword",s.players[0])
 need(s.victory and s.fallen.has("titan"),"No victory signal")
 walk(b,s,63,1./60.)
 need(b.recorded==191 and b.lit>.78,"Victory ignored")
 need(s.story.learn(s,C.AREAS.spire.folk[0]),"No spire seal")
 walk(b,s,221,1./90.)
 need(b.recorded==255,"All seven seals not received")
 need(s.story.can_choose(),"Decision not open")
 b.free()
 for choice in ["moor","voices"]:
  chapter(f,J.new(1,{},s.serialize()),choice)
 for n in range(1,5):
  var party:=J.new(n)
  party.players[-1].pos=party.land.position(0.,-72.)
  for q in [0,1,2]:
   var chorus:=fit(f,party,q)
   walk(chorus,party,60,1./30.)
   need(chorus.last==elapsed,"Last player's view asleep")
   chorus.free()
 need(guards==s.land.walls.size() and count==s.land.castles.size(),"Gameplay geometry touched")
 f.free()
 var report:={"scene_loads":loaded,"samples":samples,"max_angle":maximum,"chapters":station,"errors":error}
 var out:=FileAccess.open(OS.get_environment("CANTICLE_WORK")+"/verify.json",FileAccess.WRITE)
 out.store_string(JSON.stringify(report,"  "))
 out.close()
 print("CANTICLE_REGRESSION ",JSON.stringify(report))
 quit(0 if error.is_empty() else 1)

