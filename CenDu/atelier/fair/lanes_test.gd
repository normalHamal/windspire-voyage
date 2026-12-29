extends SceneTree
const Draft=preload("res://core/draft.gd")
const J=preload("res://core/journey.gd")
const L=preload("res://fair/lanes.gd")
const B=J.B
const A=J.Atlas
const V=preload("res://core/vault.gd")
var ok:=0
var bad:=0
func test(result:bool,what:String):
 if result:ok+=1
 else:bad+=1;printerr("FAIL ",what)
func _initialize():
 var p=L.make()
 test(p==L.make(),"deterministic")
 test(p.nonce==p.parts.size() and p.nonce<600,"count")
 var draft=Draft.new(A.blank(true),Vector2.ZERO)
 var objects:={}
 var seq:=0
 var markets:=[]
 var tiles:=0
 var guests:=[]
 for q in p.parts:
  seq+=1
  test(q.id=="b:"+str(seq),"contiguous IDs")
  var found=false
  for i in B.TOOLS.size():
   if not q.k in B.TOOLS[i][1]:continue
   draft.page=i
   draft.tool=draft.tab().find(q.k)
   draft.angle=q.rot
   draft.set_cursor(Vector2(q.x,q.z))
   draft.lift=int(q.get("h",0.)/.375)
   if q.k=="chest":draft.loot=B.LOOT.find(q.loot)
   found=true
   break
  test(found,"editable "+q.k)
  var reason=draft.allowed(draft.cursor)
  test(draft.paint(),"place "+q.k+" "+str(draft.cursor)+" "+reason)
  if q.type=="object":
   if q.k in B.FAIR:markets.append(q.k)
   objects[q.k]=int(objects.get(q.k,0))+1
  elif q.type=="guest":guests.append(q.k)
  else:tiles+=1
 test(draft.plan.parts.size()==p.parts.size(),"no overlaps")
 test(markets.size()==8 and guests.size()==14,"eight traders and all fourteen guests")
 for k in B.FAIR:test(markets.count(k)==1,k+" unique")
 for k in B.Visitors.ORDER:test(guests.count(k)==1,k+" unique")
 var s:=J.new(4,p)
 test(s.land.custom and s.land.townsfolk.size()==14 and s.land.enemies.is_empty(),"all guest bodies")
 test(s.land.boxes.size()==1 and s.land.markers.size()==1,"services")
 for f in s.players:test(not s.land.blocked(f.xy(),f.pos.y,f.radius),"spawn clear")
 var grid=walk(s.land)
 var original=s.players[0].pos
 for target in s.land.markers+s.land.townsfolk+s.land.boxes:
  var loc=B.flat(target.pos)
  var available=0
  for i in 8:
   var u=Vector2(cos(TAU*i/8.),sin(TAU*i/8.))
   var pos=(loc+u*1.5).snapped(Vector2(.5,.5))
   if not grid.has(pos):continue
   var h=s.land.height(pos)
   if absf(h-target.pos.y)>.4:continue
   # Stop the sightline at the face of the lamp, which is itself solid.
   if not s.land.clear(B.v3(pos,h+1.5),target.pos+B.v3(u*.688,1.21)):continue
   var lead=s.players[0]
   lead.pos=B.v3(pos,h)
   lead.yaw=B.bearing(loc-pos)
   lead.body_yaw=lead.yaw
   var choice=s.nearby(lead)
   if not choice.is_empty() and choice.obj.id==target.id:available+=1
  test(available>=3,"reach "+target.id+" / "+str(available))
 s.players[0].pos=original
 var revise=Draft.new(p,Vector2.ZERO)
 for entry in p.parts:
  if entry.k not in B.FAIR:continue
  revise.page=6
  revise.tool=B.FAIR.find(entry.k)
  revise.angle=entry.rot
  revise.set_cursor(Vector2(entry.x,entry.z))
  test(revise.paint(true),"can remove "+entry.k)
  test(revise.paint(),"can restore "+entry.k)
  test(revise.undo() and revise.undo() and revise.plan.parts==p.parts,"can undo "+entry.k)
 var tmp=OS.get_cache_dir().path_join("Lane_"+str(Time.get_ticks_usec()))
 var disk=V.new(tmp)
 test(disk.write("scene",0,{"plan":p}),"save")
 var d=disk.read("scene",0)
 test(d.has("plan") and d.plan.parts.size()==p.parts.size(),"reload")
 test(disk.write("slot",0,s.serialize()),"game save")
 var restored=J.new(4,{},disk.read("slot",0))
 test(restored.land.townsfolk.size()==14 and restored.land.boxes.size()==1,"party reload")
 for f in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(f))
 DirAccess.remove_absolute(tmp)
 print("Lanes objects ",JSON.stringify(objects))
 print("LANES ",ok," checks, ",bad," failures, ",p.parts.size()," pieces, ",tiles," paving, ",grid.size()," reachable nodes")
 quit(int(bad>0))
func walk(land):
 var start:=B.flat(land.spawn)
 var area={start:true}
 var queue=[start]
 while queue.size():
  var p:Vector2=queue.pop_back()
  var h:float=land.height(p)
  for v in [Vector2.UP,Vector2.LEFT,Vector2.RIGHT,Vector2.DOWN]:
   var q:Vector2=p+v*.5
   if area.has(q) or absf(land.height(q)-h)>.4:continue
   if not land.passable(q,h,.36,true):continue
   queue.append(q)
   area[q]=true
 return area

