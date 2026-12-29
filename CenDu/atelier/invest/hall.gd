## Floor, head room, doorway, contacts, camera sweep, visitor safety, sound
## and read/edit/write round trips. Uses only a fresh temporary directory.
extends SceneTree
const J=preload("res://core/journey.gd")
const Atlas=J.Atlas
const B=J.B
const H=B.Hall
const Vault=preload("res://core/vault.gd")
const Draft=preload("res://core/draft.gd")
var passed:=0
var failed:=0
var tmp:=""
var vault:Vault
func test(result:bool,note:String):
 if result:passed+=1
 else:
  failed+=1
  if failed<25:printerr("FAIL ",note)
func put(d:Draft,k:String,p:Vector2,r:int=0,ok:bool=true):
 d.set_cursor(p)
 for i in B.TOOLS.size():
  if not k in B.TOOLS[i][1]:continue
  d.page=i
  d.tool=d.tab().find(k)
  d.angle=r
  var result:=d.paint()
  test(result==ok,"stamp "+k+" at "+str(p)+" "+str(r)+" "+str(ok)+" "+d.message)
  return
 test(false,"no catalogue entry "+k)
func deck(p:Vector2,i:int)->Vector2:return p*float(i)
func boundaries():
 var d:=Draft.new(Atlas.blank(true),Vector2.ZERO)
 put(d,H.KEY,Vector2(0,12),0,false)
 put(d,H.KEY,Vector2(18,0),0,false)
 put(d,H.KEY,Vector2(46,0),0,false)
 put(d,"ice",Vector2(-4,4))
 put(d,"mud",Vector2.ZERO)
 put(d,"lava",Vector2(2,4))
 put(d,H.KEY,Vector2.ZERO,0,false)
 d.lift=1
 put(d,"stone",Vector2(2,4))
 put(d,H.KEY,Vector2.ZERO,0,false)
 d.lift=0
 put(d,"stone",Vector2(2,4))
 put(d,H.KEY,Vector2.ZERO)
 put(d,H.KEY,Vector2.ZERO,0,false)
 var before:String=d.halls[0].id
 d.extra(1)
 put(d,H.KEY,Vector2.ZERO,0,true)
 test(d.halls.size()==1 and d.halls[0].guild=="court","new trading guild")
 test(d.undo() and d.halls[0].id==before,"undo guild")
 test(d.undo(true) and d.halls[0].guild=="court","redo guild")
 for p in [Vector2(4,0),Vector2(-4.,0),Vector2(2.,0),Vector2(-2.,-4),Vector2(4,4),Vector2.ZERO]:
  put(d,"scout",p,0,false)
  put(d,"bridge",p,0,false)
  put(d,"lava",p,0,false)
 put(d,"hammer",Vector2(6,0),0,false)
 put(d,"gatehouse",Vector2(0,6),1,false)
 put(d,"fair_oath",Vector2(-2,0),0,false)
 put(d,H.KEY,Vector2(-6,0),0,false)
 put(d,H.KEY,Vector2(-8,0),0,true)
 test(d.halls.size()==2,"separated eaves")
 d.set_cursor(Vector2(-4.,4.))
 test(not d.paint(true) and d.surface(d.cursor)=="ice","unbroken ground")
 d.set_cursor(Vector2.ZERO)
 test(d.paint(true) and d.halls.size()==1 and d.surface(d.cursor)=="mud","removing hall exposes intact tile")
 var plain:=Atlas.new(d.plan)
 test(plain.material(Vector2.ZERO)=="mud" and plain.flooring(Vector2.ZERO)==Atlas.VOID,"restore natural sound")
 test(d.undo() and d.halls.size()==2,"undo demolition")
func simulate(rot:int):
 var d:=Draft.new(Atlas.blank(true),Vector2.ZERO)
 var f:=H.axis(PI*.5*rot)
 var side:=f.orthogonal()
 d.guild=(rot+4)%7
 put(d,H.KEY,Vector2.ZERO,rot)
 put(d,"ling",-f*2.,rot)
 put(d,"scout",side*2.,0)
 put(d,"chest",-side*2.,3)
 put(d,"fair_mail",Vector2(8.,0))
 put(d,H.KEY,Vector2.ZERO,(rot+1)%4,false)
 var game=J.new(4,d.plan)
 var a=game.land
 var hero=game.players[0]
 var deck_y:float=H.RISE
 test(a.custom and game.players.size()==4,"four travellers")
 test(a.townsfolk.size()==1 and a.enemies.size()==1 and a.boxes.size()==1,"visitor guard and treasure")
 for group in [a.townsfolk,a.enemies,a.boxes]:
  if group:test(is_equal_approx(float(group[0].pos.y),deck_y),"local occupant on boards")
 for n in range(-16,17):
  var track:=f*3.384+side*n*.05
  test(not a.blocked(track,deck_y,.293),"open portal "+str(rot)+" "+str(track))
  test(a.blocked(-track,deck_y,.279),"solid back wall")
 for v in [side,-side]:
  test(a.blocked(v*3.225,deck_y,.314),"window frame")
  test(a.blocked(f*3.38+v*1.284,deck_y,.29),"door post")
  test(a.blocked(v*2.773+f*2.67,deck_y,.23),"post cabinet")
 test(a.blocked(Vector2.ZERO,deck_y,.29),"counter")
 test(not a.blocked(f*1.388,deck_y,.29),"walk around")
 test(a.blocked(f*3.425,deck_y+1.3,.293),"transom")
 var at:=B.v3(f*1.301,deck_y+1.457)
 for point in [at+Vector3.UP*5.,B.v3(side*5.4,deck_y+1.658),B.v3(f*5.2,deck_y+3.733)]:
  var distance:float=a.camera_fraction(at,point)
  test(distance>.082 and distance<.963,"camera remains inside")
 test(a.camera_fraction(at,at+B.v3(f*4.12))>.998,"clear view through door")
 hero.pos=B.v3(f*5.334,0.)
 hero.grounded=true
 hero.ground="grass"
 hero.velocity=-f*2.247
 game.events.clear()
 for _k in 198:
  hero.velocity=-f*2.247
  game._travel(hero,1./60.)
 test(hero.xy().dot(f)>.83 and hero.xy().dot(f)<1.225,"counter stops player "+str(hero.xy()))
 test(hero.ground=="wood" and is_equal_approx(hero.pos.y,deck_y),"wood deck height")
 var walked:=[]
 for e in game.events:
  if e.data.has("mat"):walked.append(e.data.mat)
 test("grass" in walked and "wood" in walked,"audible surface transition "+str(walked))
 for dist in [3.536,2.176,-2.65]:
  hero.pos=B.v3(f*dist,deck_y)
  hero.grounded=false
  hero.vy=12.
  hero.velocity=Vector2.ZERO
  var highest:=.0
  for j in 110:
   game._travel(hero,1./60.)
   highest=maxf(highest,hero.pos.y-deck_y+hero.tall)
  var ceiling:float=H.GATE if dist>3. else (H.BEAM if dist<0. else H.INNER)
  test(highest<ceiling and highest>ceiling-.074,"jump stays below beam "+str(highest))
  test(hero.grounded and is_equal_approx(hero.pos.y,deck_y),"lands again")
 var parts:Array=d.plan.parts
 var backup:=parts.duplicate(true)
 for kind in ["scene","slot"]:
  var data:Dictionary={"plan":d.plan} if kind=="scene" else game.serialize()
  test(vault.write(kind,rot,data),"archive "+kind)
  test(parts==backup,"stable IDs")
  var result:=vault.read(kind,rot)
  test(not result.is_empty(),"read "+kind)
  if result:
   var saved:Array=result.plan.parts
   # The JSON reader canonicalizes StringName keys and integer angles.
   # Check every value after the same conversion, preserving array order.
   test(saved==JSON.parse_string(JSON.stringify(backup,"",true,true)),"market, chest, visitor and hall order "+kind+" "+str(rot))
   var reloaded:=Atlas.new(result.plan)
   test(not reloaded.blocked(f*3.4,H.RISE,.3) and reloaded.blocked(-f*3.4,H.RISE,.3),"restored rotation")
 var stale=H.archived({"plan":d.plan.duplicate(true)})
 stale.plan.parts.append({"id":"b:99000","k":"spike","type":"floor","x":0,"z":0,"h":0.,"rot":0})
 test(H.expand(stale) and not stale.plan.parts.any(func(q):return q.k==H.KEY),"newer construction takes priority")
func _initialize():
 tmp=OS.get_cache_dir()+"/Pavilion_"+str(Time.get_ticks_usec())
 vault=Vault.new(tmp)
 boundaries()
 for i in 4:simulate(i)
 for k in H.DISTRICTS:
  test(H.valid({"id":"b:24","k":H.KEY,"type":"object","x":0,"z":2,"guild":k,"rot":1}),"dispatch "+k)
 test(not H.valid({"id":"b:24","k":H.KEY,"type":"object","x":0,"z":2,"guild":"elsewhere","rot":1}),"reject unknown stamp")
 for leaf in DirAccess.get_files_at(tmp):DirAccess.remove_absolute(tmp.path_join(leaf))
 DirAccess.remove_absolute(tmp)
 print("HALL ",passed," checks, ",failed," failures")
 quit(1 if failed else 0)
