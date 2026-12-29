## Traverse each approach from the public entrance on the actual movement
## solver. The search only chooses inputs. It cannot open or ignore a gate.
extends SceneTree
const J=preload("res://core/journey.gd")
const D=preload("res://core/draft.gd")
const G=preload("res://core/guesthouse.gd")
const A=J.Atlas
const B=J.B
var ok:=0
var failed:=0
func check(b:bool,msg:String):
 if b:ok+=1
 else:
  failed+=1
  if failed<=19:printerr("FAILED ",msg)
func replay(plan:Dictionary):
 var d:=D.new(A.blank(true),Vector2.ZERO)
 for part in plan.parts:
  var known:=false
  for i in B.TOOLS.size():
   if not part.k in B.TOOLS[i][1]:continue
   d.page=i
   d.tool=d.tab().find(part.k)
   d.angle=part.rot
   d.set_cursor(Vector2(part.x,part.z))
   d.lift=roundi(part.get("h",0.)/.375)
   if d.is_hall():d.guild=B.Hall.DISTRICTS.find(part.guild)
   if part.k=="chest":d.loot=B.LOOT.find(part.loot)
   known=true
   break
  check(known,"ordinary tool "+part.k)
  var reason:=d.allowed(d.cursor)
  check(d.paint(),str(d.cursor)+" "+part.k+" "+reason)
 check(d.halls.size()==7 and d.guests.size()==7 and d.plan.parts.size()==plan.parts.size(),"replay length")
 var steps=JSON.parse_string(JSON.stringify(d.plan.parts))
 check(steps==JSON.parse_string(JSON.stringify(plan.parts)),"replay retains every ingredient")
func explore(m)->Dictionary:
 var p0:=B.flat(m.spawn)
 var queue:=[p0]
 var head:=0
 var prev={p0:p0}
 while head<queue.size():
  var u:Vector2=queue[head]
  head+=1
  var h:float=m.height(u)
  for dir in [Vector2.RIGHT,Vector2.UP,Vector2.LEFT,Vector2.DOWN]:
   var v:Vector2=u+dir*.5
   if prev.has(v):continue
   if not m.passable(v,h,.354,true):continue
   var x:float=m.height(v)
   if absf(x-h)>.426:continue
   if m.blocked((v+u)*.5,maxf(x,h),.36):continue
   prev[v]=u
   queue.append(v)
 return prev
func path(s,p,prev:Dictionary,goal:Dictionary)->int:
 var h=s.land
 var t:=B.flat(goal.pos)
 var spots:=[]
 for x in range(-4,5):
  for z in range(-4,5):
   if x*x+z*z>16 or x*x+z*z<4:continue
   var v:=t+.5*Vector2(x,z)
   if not prev.has(v):continue
   var above:float=h.height(v)
   if absf(above-goal.pos.y)>.4:continue
   if not h.clear(B.v3(v,above+1.437),goal.pos+B.v3((v-t).normalized()*.65,1.347)):continue
   p.pos=B.v3(v,above)
   p.yaw=B.bearing(t-v)
   var near=s.nearby(p)
   if not near.is_empty() and near.obj.id==goal.id:spots.append(v)
 check(spots.size()>=3,"sight lines "+str(goal.id)+" "+str(spots.size()))
 if spots.is_empty():return 0
 var spot:Vector2=spots[spots.size()/2]
 var trail:=[spot]
 while prev[spot]!=spot:
  spot=prev[spot]
  trail.push_front(spot)
 p.pos=h.spawn
 p.velocity=Vector2.ZERO
 p.grounded=true
 p.knock=Vector2.ZERO
 for i in range(1,trail.size()):
  var v:Vector2=trail[i]-p.xy()
  p.velocity=v*7.5
  for q in 8:s._travel(p,1./60.)
  if p.xy().distance_to(trail[i])>.036:
   check(false,"path "+goal.id+" at "+str(p.xy())+" to "+str(trail[i]))
   return 0
 p.yaw=B.bearing(t-p.xy())
 var reached=s.nearby(p)
 check(not reached.is_empty() and reached.obj.id==goal.id,"selected "+goal.id)
 if goal.has("prize"):
  s.interact(p)
  check(s.opened.has(goal.id) and not s.use_chest(p,goal),"one-shot "+goal.id)
 elif goal.has("role"):
  s.interact(p)
  check(s.story.speaking==goal.role and s.story.visit!="" and s.story.line()!="","talk to "+goal.role)
  s.story.finish(s)
 return trail.size()-1
func _initialize():
 var plan=G.make()
 replay(plan)
 var game=J.new(4,plan)
 var h=game.land
 var prev:=explore(h)
 for p in game.players:
  check(not h.blocked(p.xy(),p.pos.y,.38),"free arrival "+str(p.index))
  check(prev.has(p.xy().snapped(Vector2(.5,.5))),"accessible arrival")
 var walking:=0
 for who in h.townsfolk+h.boxes+h.markers:walking+=path(game,game.players[0],prev,who)
 check(game.opened.size()==7 and not game.story.seals,"keep rewards separate")
 print("ROUTE ",ok," checks, ",failed," failures, ",plan.nonce," pieces, ",prev.size()," reachable nodes, ",walking*.5," m, ",game.opened.size()," treasures")
 quit(int(failed>0))
