## Exercise both native and pre-visitor V2 files. All progress is isolated.
extends SceneTree
const Draft=preload("res://core/draft.gd")
const V=preload("res://core/vault.gd")
const J=preload("res://core/journey.gd")
const C=J.Chronicle
const B=J.B
const A=J.Atlas
const Trial=preload("res://core/trial.gd")
const Rig=preload("res://world/third_person.gd")
var passed:=0
var failed:=0
var tmp:=""
var disk:V
var legacy
func expect(v:bool,label:String):
 if v:passed+=1
 else:
  printerr("FAIL ",label)
  failed+=1
func _initialize():
 tmp=OS.get_cache_dir().path_join("Voyage_Company_"+str(OS.get_process_id())+"_"+str(Time.get_ticks_usec()))
 disk=V.new(tmp)
 for arg in OS.get_cmdline_user_args():
  if arg.begins_with("old-vault="):legacy=load(arg.trim_prefix("old-vault=")).new(tmp)
 run.call_deferred()
func run():
 expect(B.TOOLS.size()==7 and B.TOOLS[4][1]==B.KEEP and B.TOOLS[5][1]==B.Visitors.ORDER and B.TOOLS[6][1]==B.FAIR,"existing six categories keep their IDs, market appended")
 var roster=[]
 for area in C.ORDER:roster.append_array(C.AREAS[area].folk)
 expect(B.Visitors.ORDER==roster and roster.size()==14,"same people as the campaign")
 for role in roster:expect(B.Visitors.WORDS[role].size()==2,role+" has two individual replies")
 var plain=J.new(4)
 check_old(plain)
 var d=Draft.new(A.blank(true),Vector2.ZERO)
 edits(d)
 extension()
 for plan in [A.blank(true),A.blank(false),Trial.courtyard(),Trial.make()]:
  var built=populate(plan)
  slots(built)
  conversations(built)
  if built.mode=="story":cameras(built)
 print("VISITORS ",passed," checks passed, ",failed," failures")
 for file in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(file))
 DirAccess.remove_absolute(tmp)
 quit(int(failed>0))
func check_old(s:J):
 var old=s.serialize()
 old.chronicle.erase("route")
 old.chronicle.tracked="ke"
 var prior=disk if legacy==null else legacy
 expect(prior.write("slot",0,old),"pre-visitor V2 slot")
 var recovered=disk.read("slot",0)
 var rebuilt=J.new(4,{},recovered)
 expect(rebuilt.land.townsfolk.size()==14 and rebuilt.story.tracked=="ke","load an earlier slot")
 expect(prior.write("scene",0,{"plan":Trial.courtyard()}),"prior blueprints")
 expect(disk.read("scene",0).plan.parts.size()==Trial.courtyard().parts.size(),"prior castle")
func edits(d:Draft):
 d.page=5
 d.set_cursor(Vector2(-4.,2.))
 expect(d.paint(),"first visitor")
 var id=d.guests.ling.id
 expect(not d.paint(),"idempotent stamp")
 d.set_cursor(Vector2(-2.,2.))
 expect(d.paint() and d.plan.parts.size()==1 and d.guests.ling.x==-2.,"move by re-stamping")
 d.undo()
 expect(d.guests.ling.id==id and d.guests.ling.x==-4.,"undo move")
 d.undo(true)
 expect(d.guests.ling.x==-2.,"redo move")
 d.turn()
 expect(d.paint() and d.guests.ling.rot==1,"turn in place")
 d.tool=1
 expect(not d.paint(),"prevent replacing another guest")
 d.page=0
 for key in ["lava","spike","poison"]:
  d.tool=d.tab().find(key)
  expect(not d.paint(),"reject unsafe floor "+key)
 d.tool=d.tab().find("stone")
 d.lift=2
 expect(d.paint(),"raise the floor under a guest")
 var instance=J.new(1,d.plan)
 var m=instance.land.townsfolk[0]
 expect(is_equal_approx(m.pos.y,.75) and is_equal_approx(m.angle,PI*.5),"guest follows floor and facing")
 expect(d.paint(true) and d.guests.is_empty() and d.y_at(d.cursor)==.75,"remove person before floor")
 d.undo()
 expect(d.guests.size()==1,"undo removal")
 d.page=5
 d.set_cursor(Vector2(32.,0.))
 expect(not d.paint(),"no floating guests")
 d.set_cursor(d.spawn_point())
 expect(not d.paint(),"protect spawn")
func extension():
 var d=Draft.new(A.blank(true),Vector2.ZERO)
 d.page=5
 d.set_cursor(Vector2(4,6))
 expect(d.paint(),"prepare one visitor")
 var stored=B.Visitors.archived({"plan":d.plan})
 expect(stored.plan.visitors.size()==1 and d.plan.parts.size()==1,"encoding retains original draft")
 for k in ["shrub","lava","poison","spike"]:
  var real=stored.duplicate(true)
  var occupant={"id":"b:2","k":k,"type":"object" if k=="shrub" else "floor","x":4.,"z":6.,"rot":0}
  if k!="shrub":occupant.h=0.
  real.plan.parts.append(occupant)
  real.plan.nonce=2
  expect(B.Visitors.expand(real) and real.plan.parts.size()==1 and real.plan.parts[0].k==k,"older edit takes priority "+k)
 var bad=stored.duplicate(true)
 bad.plan.visitors[0][0]="bad"
 expect(not B.Visitors.expand(bad),"reject malformed insertion index")
 bad=stored.duplicate(true)
 bad.plan.visitors[0][1].x="bad"
 expect(not B.Visitors.expand(bad),"reject malformed guest coordinate")
 bad=stored.duplicate(true)
 bad.plan.parts=[{"type":"object","x":[],"z":4}]
 expect(not B.Visitors.expand(bad),"reject malformed host coordinate")
 bad=stored.duplicate(true)
 bad.plan.visitors[0][0]=900
 expect(B.Visitors.expand(bad) and bad.plan.parts.size()==1,"older removal does not lose late entry")
 bad=stored.duplicate(true)
 bad.plan.visitors[0][1].rot=1.75
 expect(B.Visitors.expand(bad) and not disk.write("scene",2,bad),"reject non-cardinal orientation")
 var encoded=B.Visitors.archived({"plan":A.blank(true)})
 expect(not encoded.plan.has("visitors"),"guest-free plans stay untouched")
func populate(plan:Dictionary)->Dictionary:
 var d=Draft.new(plan,Vector2.ZERO)
 d.page=5
 for i in 14:
  d.tool=i
  d.angle=i%4
  var placed:=false
  for z in range(-6,33,2):
   for x in range(-10,11,2):
    var point=Vector2(x,z)
    if d.y_at(point)<=A.VOID:continue
    d.set_cursor(point)
    if d.allowed(point)!="":continue
    if d.paint():
     placed=true
     break
   if placed:break
  expect(placed,"place "+d.key())
 expect(d.guests.size()==14,"all guests coexist")
 return d.plan
func slots(plan:Dictionary):
 var sim=J.new(4,plan)
 var snapshot=sim.serialize()
 for i in V.COUNT:
  for kind in ["scene","slot"]:
   var payload={"plan":plan,"when":Time.get_unix_time_from_system()} if kind=="scene" else snapshot
   expect(disk.write(kind,i,payload),"store "+kind+str(i))
   var envelope=JSON.parse_string(FileAccess.get_file_as_string(disk.path(kind,i)))
   var encoded=JSON.parse_string(envelope.payload)
   expect(encoded.plan.visitors.size()==14,"explicit visitor extension")
   expect(encoded.plan.parts.size()==plan.parts.size()-14,"only original V2 object types")
   if legacy!=null:
    var older=legacy.read(kind,i)
    expect(not older.is_empty() and older.plan.parts.size()==plan.parts.size()-14,"legacy reads new file")
    expect(legacy.write(kind,i,older),"legacy saves again")
   var recovered=disk.read(kind,i)
   expect(recovered.plan.parts.size()==plan.parts.size(),"new game restores all people")
   var same:=true
   for j in plan.parts.size():
    var a=plan.parts[j]
    var b=recovered.plan.parts[j]
    if a.id!=b.id or a.k!=b.k or a.type!=b.type:same=false
   expect(same,"preserve IDs and ordering")
   var rebuilt=J.new(1,recovered.plan) if kind=="scene" else J.new(4,{},recovered)
   expect(rebuilt.land.townsfolk.size()==(14 if sim.land.custom else 28),"visible guest count")
 var corrupted=plan.duplicate(true)
 for part in corrupted.parts:
  if part.type=="guest":
   part.k="unknown"
   break
 expect(not disk.write("scene",2,{"plan":corrupted}),"reject invalid visitor")
 expect(disk.read("scene",2).plan.parts.size()==plan.parts.size(),"failure left old slot untouched")
func cameras(plan:Dictionary):
 # A party may open any slot at a different player count. A guest crossing
 # one camera is hidden only from that camera, even for the last of 28 IDs.
 for count in range(1,5):
  var s=J.new(count,plan)
  var guest=s.land.townsfolk.back()
  expect(guest.role==B.Visitors.ORDER.back(),"last independent slot")
  for player in s.players:
   var rig=Rig.new()
   var cam=Camera3D.new()
   rig.build(null,player,cam,s)
   player.pos=guest.pos+Vector3(0.,0.,-1.8)
   rig._visibility(guest.pos+Vector3(0.,1.3,1.6))
   expect(rig.occluded.has(guest.id),"P"+str(player.index+1)+" hides a crossing guest")
   expect((cam.cull_mask&Rig.CROWD_LAYERS)==1<<(player.index+1),"independent camera bit")
   expect((cam.cull_mask&Rig.PHOTO_GUESTS)==0 and (cam.cull_mask&1)==1,"no photo or scenery leak")
   rig._visibility(guest.pos+Vector3(3.,1.3,1.6))
   expect(not rig.occluded.has(guest.id),"guest reappears on sidestep")
   rig.free()
   cam.free()
func conversations(plan:Dictionary):
 var s=J.new(4,plan)
 if not s.land.custom:
  s.story.pin(s,"ling")
  s.story.seals=C.AREAS.duplicate()
  s.story.seals.erase("haven")
  s.opened.start=true
 var initial=s.story.snapshot()
 var prior=s.stash.duplicate(true)
 var bag=s.players[2].bag.duplicate(true)
 s.pending_save=false
 var visits:=0
 for body in s.land.townsfolk:
  if not body.has("role"):continue
  visits+=1
  var id=body.role
  expect(body.id!=id and not s.all.has(body.id),"separate guest ID "+id)
  expect(not s.story.can_give(body.id) and not s.story.can_learn(s,body.id),"no item or task flag")
  s.story.begin(s,s.players[2],body)
  expect(s.story.visit==body.id and s.story.speaking==id and s.story.seat==2,"P3 talking to guest "+id)
  expect(s.story.line()==B.Visitors.WORDS[id][0],"personal greeting")
  var rows=s.story.options(s)
  expect(rows==B.Visitors.ANSWERS,"guest choices")
  s.story.subject="guest_home"
  expect(s.story.line()==C.AREAS[C.homeland(id)].custom,"homeland tradition")
  s.story.subject="guest_day"
  expect(s.story.line()==B.Visitors.WORDS[id][1],"personal anecdote")
  expect(not s.story.learn(s,id) and not s.story.give(s,id) and not s.story.decide(s,"voices"),"quest guard "+id)
  s.story.finish(s)
  expect(s.story.visit=="" and s.story.speaking=="" and not s.story.pending,"leave guest")
 expect(visits==14,"converse with every invited person")
 expect(initial==s.story.snapshot() and not s.pending_save,"no story change, tracking or automatic save")
 expect(s.players[2].bag==bag and s.stash==prior,"no freebies")
 if not s.land.custom:
  s.story.begin(s,s.players[1],s.land.landmarks.ling)
  expect(s.story.visit=="" and s.story.learn(s,"ling"),"the real teacher still works")
  s.story.finish(s)
  s.story.begin(s,s.players[1],s.land.landmarks.li)
  expect(s.story.can_choose() and s.story.decide(s,"voices"),"the real finale still works")
  s.story.finish(s)

