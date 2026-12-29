## The editor, dialogue menu and four-camera culling share the same playable
## World3D. All OS inputs are simulated and the save root is private.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const Rig=preload("res://world/third_person.gd")
const Crew=App.Ports
const V=App.B.Visitors
var app:=App.new()
var c:=Check.new()
var folder:=""
var art:=false
var pictures:=0

func _initialize():
 folder=OS.get_environment("ATLAS_REVIEW")
 art=DisplayServer.get_name()!="headless" and not folder.is_empty()
 if art:
  DirAccess.make_dir_recursive_absolute(folder)
  if "--fullhd" in OS.get_cmdline_user_args():
   root.content_scale_size=Vector2i(1920,1080)
   root.content_scale_mode=Window.CONTENT_SCALE_MODE_VIEWPORT
   root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 c.install(app)
 run.call_deferred()

func take(tag:String):
 for frame in 5:await process_frame
 if not art:return
 RenderingServer.force_draw(false,1./60.)
 var canvas=root.get_texture().get_image()
 c.check(canvas.save_png(folder.path_join(tag+".png"))==OK,"save "+tag)
 pictures+=1
 print("COMPANY ",tag," ",canvas.get_size())

func blueprint():
 c.go("workshop")
 c.go("island")
 c.screen("builder")
 c.key(KEY_6)
 var d=app.draft
 c.check(d.page==5 and d.key()==V.ORDER[0],"numeric sixth tab")
 c.pad(JOY_BUTTON_RIGHT_SHOULDER)
 c.check(d.page==6 and d.key()==App.B.FAIR[0],"visitors to market")
 c.pad(JOY_BUTTON_RIGHT_SHOULDER)
 c.check(d.page==0 and d.key()==App.B.TOOLS[0][1][0],"market wraps to terrain")
 c.pad(JOY_BUTTON_LEFT_SHOULDER)
 c.check(d.page==6 and d.key()==App.B.FAIR[0],"terrain wraps to market")
 c.pad(JOY_BUTTON_LEFT_SHOULDER)
 c.check(d.page==5 and d.key()==V.ORDER[0],"market back to visitors")
 for z in range(-2,15,2):
  for x in range(-2,3,2):c.place(x,z,"stone")
 c.place(0,-4,"gatehouse")
 for dir in [-1,1]:
  c.place(dir*10,-4,"belfry")
  c.place(dir*6,0,"maple")
  c.place(dir*12,6,"maple")
  c.place(dir*4,8,"lantern")
  c.place(dir*8,10,"shrub")
  c.place(dir*8,14,"fir")
  c.place(dir*12,12,"rock")
  c.place(dir*4,14,"flag")
 c.key(KEY_6)
 d.set_cursor(Vector2(0,10))
 c.key(KEY_SPACE)
 c.check(d.guests.has("ling"),"place a guest with space")
 c.key(KEY_R)
 c.key(KEY_SPACE)
 c.check(d.guests.ling.rot==1,"turn in place")
 c.key(KEY_Z,true)
 c.check(d.guests.ling.rot==0,"undo turn")
 c.key(KEY_Y,true)
 c.check(d.guests.ling.rot==1,"redo turn")
 c.key(KEY_Z,true)
 var points=[Vector2(0,10),Vector2(4,6),Vector2(-2,2),Vector2(2,2),Vector2(-6,10),Vector2(6,10),Vector2(-4,4),Vector2(4,4),Vector2(-8,6),Vector2(8,6),Vector2(-10,2),Vector2(10,2),Vector2(-6,14),Vector2(6,14)]
 for i in range(1,V.ORDER.size()):
  d.angle=1 if points[i].x<0 else 3
  c.place(points[i].x,points[i].y,V.ORDER[i])
 d.angle=0
 app.editor.sync()
 c.check(d.guests.size()==14 and app.editor.actor_nodes.size()==14,"all guest stamps")
 c.key(KEY_6)
 c.key(KEY_F)
 c.check(d.focus==points[0] and d.cursor==points[0],"F locates current guest")
 c.pad(JOY_BUTTON_DPAD_RIGHT)
 c.pad(JOY_BUTTON_LEFT_STICK)
 c.check(d.focus==points[1] and d.cursor==points[1],"pad locates second guest")
 c.key(KEY_6)
 d.set_cursor(points[0])
 d.size=27.
 d.focus=Vector2(0,6)
 d.life=0.
 app.editor.mouse=Vector2(25,55)
 app.editor.chase()
 await take("visitors")
 if art:
  c.check(app.editor.targets.has("tool13"),"last guest button")
  for id in app.editor.targets:
   var hit:Rect2=app.editor.targets[id]
   c.check(app.editor.hot_at(hit.get_center())==id,"button hit "+id)
 c.key(KEY_F5)
 c.screen("plans")
 c.go("slot0")
 c.screen("builder")
 c.check(not d.changed and app.vault.read("scene",0).plan.parts==JSON.parse_string(JSON.stringify(d.plan.parts)),"blueprint saved unchanged")
 c.key(KEY_ENTER)
 c.screen("play")
 c.check(app.sim.land.townsfolk.size()==14 and app.field.people.size()==14,"fourteen people on the custom island")

func converse():
 var s=app.sim
 var player=s.players[0]
 player.pos=Vector3(-1.01,0,12.31)
 player.body_yaw=.217
 player.yaw=.217
 player.pitch=-.11
 player.tip("",.0)
 for i in 68:c.step()
 app._process(.016)
 await take("invited")
 var initial=s.story.snapshot()
 var bag=player.bag.duplicate(true)
 c.key(KEY_E)
 c.step(2)
 c.screen("talk")
 if app.screen!="talk":return
 c.check(s.story.speaking=="ling" and s.story.visit!="","identified the visitor")
 c.check(app.menu.selected()=="guest_day","visitor, not a quest")
 c.go("guest_day")
 c.check(s.story.line()==V.WORDS.ling[1],"a personal anecdote")
 await take("host")
 app.command("learn")
 app.command("give")
 app.command("voices")
 c.screen("talk")
 c.go("guest_home")
 c.check(s.story.line()==App.Journey.Chronicle.AREAS.haven.custom,"regional custom")
 await take("custom")
 c.go("guest_again")
 c.check(s.story.line()==V.WORDS.ling[0],"return to greeting")
 c.go("bye")
 c.screen("play")
 c.check(initial==s.story.snapshot() and bag==player.bag,"no progression or gifts")
 c.check(s.story.visit=="","clear ephemeral visit")
 c.key(KEY_F5)
 c.check(app.vault.read("slot",0).plan.parts==JSON.parse_string(JSON.stringify(s.land.plans.parts)),"save island with every guest")

func full_roster()->Dictionary:
 var d=App.Draft.new(App.Atlas.blank(),Vector2.ZERO)
 d.page=5
 for z in [24,26,22,28,20,18,30,16]:
  for x in [0,-2,2,-4,4,-6,6,-8,8,-10,10]:
   d.set_cursor(Vector2(x,z))
   if d.allowed(d.cursor)!="":continue
   if not d.paint():continue
   d.tool+=1
   if d.tool==14:return d.plan
 c.check(false,"can place fourteen guests in the adventure")
 return d.plan

func masks()->Dictionary:
 var out:={}
 for id in app.field.people:
  var m=app.field.people[id]
  out[id]=m.layer
  var bits:=0
  for i in app.field.views.size():
   var view=app.field.views[i]
   if not view.rig.occluded.has(id):bits|=1<<(i+1)
  c.check(m.layer==bits and m.shade.layers==bits,"seat mask "+id)
  if is_instance_valid(m.distant):c.check(m.distant.layers==bits,"far mesh "+id)
 return out

func crowd():
 var plan=full_roster()
 var s=App.Journey.new(4,plan)
 app._start(s,[Crew.KB,3,4,5],2)
 c.screen("play")
 c.check(app.field.views.size()==4,"four seats")
 c.check(app.field.people.size()==28 and s.land.townsfolk.size()==28,"seven regions and fourteen guests")
 for guest in app.field.invited:
  var original=s.land.landmarks[guest.role]
  c.check(original.id!=guest.id and original.name!=guest.name and guest.name.ends_with(original.name),"distinct guest label "+guest.role)
 c.step(4)
 app._process(.016)
 await take("company_four")
 c.check(app.field.nearby_invited.size()==4,"four additional detailed bodies at maximum")
 var before=masks()
 var actors=app.field.people
 var live=app.field.invited[0]
 var agent=actors[live.id]
 c.check(agent.actor.kind==live.role and actors[live.role].actor.kind==live.role,"same costume with separate IDs")
 c.key(KEY_F3)
 c.screen("photo")
 if app.photo==null:return
 var q=app.photo.still
 for i in 4:
  c.check(q.seat==i,"pose "+str(i+1))
  q.update_image()
  c.check((q.cam.cull_mask&Rig.CROWD_LAYERS)==0 and (q.cam.cull_mask&Rig.PHOTO_GUESTS)!=0,"photo-only crowd layer")
  for id in actors:
   var m=actors[id]
   c.check((m.layer&Rig.CROWD_LAYERS)==before[id],"preserve "+id)
  if i!=3:c.key(KEY_E)
 # Deliberate sight line through a nearby guest. A static photo can hide
 # that guest while the sleeping four live cameras keep their own masks.
 q.cam.position=live.pos+Vector3(0.,1.1,1.)
 q.screen_actors(live.pos+Vector3(0.,1.1,-2.))
 c.check(agent.layer&Rig.PHOTO_GUESTS==0,"occluded photo subject")
 q.screen_actors(live.pos+Vector3(2.,1.1,1.))
 c.check(agent.layer&Rig.PHOTO_GUESTS!=0,"guest returns after panning")
 q.update_image()
 await take("company_photo")
 c.key(KEY_ESCAPE)
 c.screen("play")
 c.check(masks()==before,"restore all 28 masks")
 for view in app.field.views:
  c.check(view.vp.render_target_update_mode==SubViewport.UPDATE_ALWAYS,"live rendering restored")
 c.step(1)
 app._process(.016)
 c.check(app.field.nearby_invited.size()<=4,"post-capture budget")

func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=1 if art else 0
 app._configure("quality")
 await process_frame
 await blueprint()
 if app.screen=="play":await converse()
 if app.screen=="play":await crowd()
 app.closing=true
 app.set_process(false)
 await app.mix.shutdown()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(c.tmp):DirAccess.remove_absolute(c.tmp.path_join(item))
 DirAccess.remove_absolute(c.tmp)
 print("COMPANY ",c.passed," checks passed, ",c.failed," failures, ",pictures," images")
 quit(int(c.failed>0))
