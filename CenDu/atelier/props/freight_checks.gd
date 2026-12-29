## Compare a previous expedition and a new one without touching the player's
## save slots. Run with -- capture PATH on old project, then -- compare PATH.
extends SceneTree
const J=preload("res://core/journey.gd")
const A=J.Atlas
const D=preload("res://core/draft.gd")
const B=J.B
const OLD=Vector2(-8.1,4.)
const NEW=Vector2(-8.96,3.043)
const LOCATIONS=[Vector2(-10.15,4.),Vector2(-8.96,5.18),Vector2(-8.96,1.88),Vector2(-9.13,3.043)]
const TABLES=["props","walls","markers","boxes","townsfolk","enemies","fixtures","hazards","machines","overheads","castles"]
var checks=0
var errors=0

func check(ok,note):
 checks+=1
 if not ok:
  if errors<15:print("FAIL ",note)
  errors+=1

func construction():
 # The 4 rotations must retain the user's floor, crate ID, chest content
 # and the same scene after reopening a saved island or edited adventure.
 var history=[]
 for free in [false,true]:
  for angle in 4:
   var d=D.new(A.blank(free),Vector2(-10.,4.))
   d.lift=1
   d.tool=d.tab().find("stone")
   check(d.paint(),"paint floor")
   d.angle=angle
   d.page=1
   d.tool=d.tab().find("crate")
   check(d.paint(),"crate on raised floor")
   d.set_cursor(Vector2(-10.,2.))
   d.tool=d.tab().find("chest")
   check(d.paint(),"chest beside crate")
   var level=J.new(4,d.plan)
   var c=level.land.boxes.back()
   level.opened[c.id]=true
   var snap=level.serialize()
   var reopen=J.new(4,{},snap)
   check(reopen.land.plans==d.plan,"preserved plan")
   check(reopen.opened.has(c.id) and reopen.land.boxes.back()==c,"opened chest")
   var finalbox=reopen.land.props.back()
   check(finalbox.k=="crate" and B.flat(finalbox.pos)==Vector2(-10.,4.),"fixed user origin")
   check(is_equal_approx(finalbox.angle,angle*PI*.5),"yaw")
   check(is_equal_approx(finalbox.pos.y,d.plan.parts[0].h),"floor")
   history.append([d.plan,c,finalbox,reopen.opened])
 return history

func _initialize():
 var argv=OS.get_cmdline_user_args()
 if argv.size()!=2 or argv[0] not in ["capture","compare"]:
  quit(2)
  return
 var old=argv[0]=="capture"
 var trials=construction()
 var journey=J.new(4)
 var a=journey.land
 var d=D.new(A.blank(),NEW)
 var stage={}
 for t in TABLES:stage[t]=a.get(t).duplicate(true)
 var permissions={}
 for page in B.TOOLS.size():
  d.page=page
  for tool in d.tab().size():
   d.tool=tool
   for angle in range(4):
    d.angle=angle
    for x in range(-16,1,2):
     for z in range(-4,13,2):
      var cell=Vector2(x,z)
      permissions[[d.key(),angle,x,z]]=d.allowed(cell)
 d.set_cursor(Vector2(-10.,4.))
 d.page=1
 d.tool=d.tab().find("crate")
 d.angle=1
 check(d.paint(),"crate at adjacent cell")
 var plan=d.plan.duplicate(true)
 check(d.undo() and d.plan.parts.is_empty(),"undo")
 check(d.undo(true) and d.plan==plan,"redo")
 var built=J.new(1,plan)
 var bcount=0
 for item in built.land.props:
  if item.k=="crate" and B.flat(item.pos).is_equal_approx(d.cursor):bcount+=1
 check(bcount==1,"one player crate")
 var snapshot=built.serialize()
 check(J.new(1,{},snapshot).land.plans==plan,"edited save retains crate")
 if old:
  journey.opened["start"]=true
  journey.fallen["s0"]=true
  journey.lamps["base"]=true
  journey.stash["sigil"]=1
  for i in 4:
   var p=journey.players[i]
   p.pos=a.position(LOCATIONS[i].x,LOCATIONS[i].y)
   p.last_safe=p.pos
   p.checkpoint="base"
   p.give("apple",i+1)
   check(a.passable(p.xy(),p.pos.y,p.radius,true),"old player %s clear"%i)
  var f=FileAccess.open(argv[1],FileAccess.WRITE)
  f.store_var({"trials":trials,"stage":stage,"permissions":permissions,"save":journey.serialize(),"plan":plan})
  f.close()
  print("Saved four real hero states, ",permissions.size()," decisions")
 else:
  var f=FileAccess.open(argv[1],FileAccess.READ)
  var data=f.get_var()
  f.close()
  check(trials==data.trials,"scene saves and all rotations")
  check(plan==data.plan,"draft content")
  check(A.cell(OLD)==A.cell(NEW),"height cell")
  var changed=[]
  for gate in permissions:
   var before:String=data.permissions[gate]
   var now:String=permissions[gate]
   check(before.is_empty()==now.is_empty(),"availability "+str(gate))
   if before!=now:changed.append([gate,before,now])
  print(changed.size()," of ",permissions.size()," edit reasons changed ",changed.slice(0,10))
  check(changed.size()==1 and changed[0][0]==["gatehouse",1,-8,2],"one blocked gate pier changes reason only")
  for table in TABLES:
   var before=data.stage[table]
   var after=stage[table]
   check(before.size()==after.size(),table+" size")
   var count=0
   for i in mini(before.size(),after.size()):
    var p=before[i]
    var q=after[i]
    if p==q:continue
    count+=1
    if table=="props" and p.k=="crate" and B.flat(p.pos).is_equal_approx(OLD):
     p.pos.x=NEW.x
     p.pos.z=NEW.y
     p.angle=0.
    elif table=="walls" and p.k=="crate" and p.p.is_equal_approx(OLD):
     p.p=NEW
    check(p==q,"%s item %s"%[table,i])
   check(count==(1 if table in ["props","walls"] else 0),table+" delta "+str(count))
  var restore=J.new(4,{},data.save)
  for k in ["opened","fallen","lamps","stash"]:
   check(restore.get(k)==data.save[k],k)
  for i in 4:
   var p=restore.players[i]
   check(a.passable(p.xy(),p.pos.y,p.radius,true),"restored player %s"%i)
   var rescue=a.safe_spawn(p.last_safe)
   check(a.passable(B.flat(rescue),rescue.y,p.radius,true),"fallback after a fall")
   check(p.bag==data.save.heroes[i].bag,"original inventory %s"%i)
   if i==3:
    check(p.pos.is_equal_approx(restore.spawn_for(p)),"relocated to unlocked lamp")
    print("Fourth player ",LOCATIONS[i]," -> ",p.pos," via ",p.checkpoint)
   else:check(p.xy().is_equal_approx(LOCATIONS[i]),"position %s retained"%i)
  for i in 73:
   var t=float(i)/72.
   for p in [Vector2(-9.992,lerpf(1.3,6.1,t)),Vector2(lerpf(-10.1,-7.42,t),5.136),Vector2(lerpf(-10.1,-7.42,t),1.976)]:
    check(a.passable(p,a.height(p),.34,true),"street "+str(p))
  for off in [Vector2(.51,0.),Vector2(-.51,0.),Vector2(0.,.51),Vector2(0.,-.51)]:
   check(a.blocked(NEW+off,a.height(NEW),.0),"inside wall")
   check(not a.blocked(NEW+off*1.08,a.height(NEW),.0),"outside wall")
  for w in a.walls:
   if w.p.distance_to(NEW)<3.:
    print("Neighbour ",w.k," ",w.p," ",w.half)
 print("Freight ",checks," checks ",errors," errors")
 quit(1 if errors else 0)
