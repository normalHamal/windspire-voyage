## Render real UI text at the requested display resolution. The companion
## Python runner also records text boxes in its own isolated project clone.
## Running this script directly never alters the project or the user's saves.
extends SceneTree
const App=preload("res://main.gd")
const Check=preload("res://core/self_check.gd")
const J=App.Journey
const Story=J.Chronicle
const Vault=App.Vault
const Crew=App.Ports
const B=App.B
var c:=Check.new()
var app:=App.new()
var folder:=""
var flags:=[]
var current:=""
var lines:={}
var taps:={}
var pages:=0
var frames:=0
var output:FileAccess
var report:=false
var wanted:=[]
var screen_size:Vector2i
var source:={}
func _initialize():
 flags=Array(OS.get_cmdline_user_args())
 for option in flags:
  if option.begins_with("pages="):wanted=Array(option.trim_prefix("pages=").split(",",false))
 report="--trace" in flags
 folder=OS.get_environment("ATLAS_REVIEW")
 if folder.is_empty():folder=OS.get_cache_dir().path_join("Voyage_Types")
 DirAccess.make_dir_recursive_absolute(folder)
 c.install(app)
 if report:
  output=FileAccess.open(folder.path_join("labels.jsonl"),FileAccess.WRITE)
  set_meta("voyage_types",measure)
  set_meta("voyage_targets",hitbox)
 run.call_deferred()
func hitbox(which:String,hit:Rect2):
 if current=="":return
 var data=[hit.position.x,hit.position.y,hit.size.x,hit.size.y]
 if not taps.has(which):taps[which]=[]
 if not taps[which].has(data):taps[which].append(data)
func measure(owner:Control,text:String,box:Rect2,pt:int,bound:float,alignment:float):
 if current=="" or text.strip_edges()=="":return
 var id=owner.get_instance_id()
 if not source.has(id):source[id]=String(owner.get_script().resource_path).get_file().get_basename()
 var tag=source[id]
 var view=owner.get_viewport_rect().size
 var factor=1.
 var offset=Vector2.ZERO
 if tag in ["menu","folio","shutter"]:
  factor=owner.factor;offset=owner.origin
 elif tag in ["editor","hud","dials"]:
  var transform=owner.get_global_transform_with_canvas()
  factor=transform.get_scale().x
  offset=transform.origin
 var l=box.position*factor+offset
 var viewport=[]
 if tag in ["dials","hud"]:
  var frame=owner.get_parent() if tag=="dials" else owner
  var area=frame.get_global_rect()
  viewport=[area.position.x,area.position.y,area.end.x,area.end.y]
 var item=[tag,text,l.x,l.y,box.size.x*factor,box.size.y*factor,pt,bound*factor,alignment,viewport]
 var code=hash(item)
 lines[code]=item
func take(tag:String,keep:=false,pad:=false):
 var menu=app.menu
 current=tag
 lines.clear()
 taps.clear()
 app.ports.last=2 if pad else Crew.KB
 if pad and app.screen=="lobby" and not app.lobby.is_empty() and app.lobby.back()>=0:app.ports.last=app.lobby.back()
 if app.screen=="builder":
  app.editor.pad=pad
  app.editor.tick(.02)
 elif app.screen=="photo":
  app.photo.pad=pad
  app.photo.tick(.016)
  app.photo.queue_redraw()
 elif app.screen=="folio":
  app.folio.using_pad=pad
  app.folio.tick(.034)
 else:
  menu.age=.571
  menu.pulse=.48
  menu.tick(.044)
  menu.queue_redraw()
 for n in 2:await process_frame
 var store=keep if wanted.is_empty() else tag in wanted
 if store and "--brief" not in flags and DisplayServer.get_name()!="headless":
  RenderingServer.force_draw(false,1./60.)
  var surface=root.get_texture().get_image()
  c.check(surface.get_size()==screen_size,tag+" exact native resolution")
  c.check(surface.save_png(folder.path_join(tag+".png"))==OK,"capture "+tag)
  frames+=1
 if report:
  var data={"label":tag,"pixels":[screen_size.x,screen_size.y],"canvas":[root.get_visible_rect().size.x,root.get_visible_rect().size.y],"view":app.screen,"rows":lines.values(),"targets":taps}
  output.store_line(JSON.stringify(data))
  if pages%11==0:output.flush()
  c.check(not lines.is_empty(),tag+" measured labels")
  if tag.begins_with("mail_"):
   var body=""
   var printed=0
   for entry in lines.values():
    if entry[0]!="menu" or entry[6]!=23:continue
    c.check(entry[1].length()>=8,tag+" no stranded word in letter")
    printed+=1
    body+=entry[1]
   var letter=Story.LETTERS[Story.ORDER[menu.focus]]
   c.check(printed>=3 and printed<=4,tag+" letter fits above the seal")
   c.check(body==(letter[2]+letter[3]).replace("\n",""),tag+" complete original letter")
 pages+=1
 if pages%25==0:print("PROOF ",pages," ",tag)
 current=""
func menu_rests():
 for d in app.field.views:d.vp.render_target_update_mode=SubViewport.UPDATE_DISABLED
func gallery():
 app.command("folio")
 c.screen("folio")
 var folio=app.folio
 var total=0
 for shelf in folio.shelves.size():
  var n=folio.shelves[shelf].size()
  for i in n:
   if "--all-folio" not in flags and i not in [0,int(n/2),n-1]:continue
   folio.change(shelf,i,true)
   await take("folio%d_%02d"%[shelf,i],i==0,i%2==1)
   total+=1
 print("PROOF folio ",total)
 app.back()
 c.screen("title")
func records():
 c.go("load")
 await take("files_blank",true)
 c.key(KEY_ESCAPE)
 var s=J.new(4)
 var body=s.serialize()
 var draft=App.Draft.new(App.Atlas.blank(true),Vector2.ZERO)
 draft.page=5
 for n in 14:
  draft.tool=n
  draft.set_cursor(Vector2(n%5*2-4,int(n/5)*2-4))
  c.check(draft.paint(),"blueprint guest %d"%n)
 var plans=[App.Trial.courtyard(),App.Trial.make(),App.Atlas.blank(),draft.plan]
 for i in 4:
  body.plan=plans[i]
  body.time=3600*(20+i*157)+139
  body.opened={"a":1,"b":2}
  body.victory=i==2
  body.area=["造境浮岛","风庭试炼场","命轮议庭 · 天轮圣所","初风台"][i]
  c.check(app.vault.write("slot",i,body),"seed journey")
  c.check(app.vault.write("scene",i,{"plan":plans[i],"when":Time.get_unix_time_from_system()}),"seed blueprint")
 app.switch("title","continue")
 await take("title_recent",true)
 c.go("load")
 c.screen("slots")
 await take("files",true)
 c.go("slot4")
 c.screen("play")
 c.key(KEY_ESCAPE)
 c.go("home")
 c.screen("title")
 c.go("new")
 c.screen("slots")
 await take("files_full",true)
 c.key(KEY_ESCAPE)
 c.go("workshop")
 await take("workshop",true)
 c.go("blueprints")
 await take("blueprints",true,true)
 c.key(KEY_ESCAPE)
 c.key(KEY_ESCAPE)
 c.screen("title")
func manual():
 c.key(KEY_F1)
 c.screen("guide")
 for n in app.menu.PAGES.size():
  app.menu.select_id("guide"+str(n))
  await take("guide"+str(n),true,n%2==1)
 c.key(KEY_ESCAPE)
 c.go("settings")
 c.screen("settings")
 for n in app.menu.SETS.size():
  app.menu.focus=n
  await take("settings%02d"%n,n in [0,7,16],n%2==1)
 app.menu.notify("已恢复默认设置")
 await take("settings_reset")
 c.key(KEY_ESCAPE)
 c.screen("title")
func lobby():
 c.go("lobby")
 c.screen("lobby")
 await take("lobby_blank",true)
 c.go("coop")
 c.screen("lobby")
 await take("lobby_empty",true)
 app.menu.msg_time=0.
 c.key(KEY_SPACE)
 c.key(KEY_ENTER)
 c.pad(JOY_BUTTON_A,0)
 c.pad(JOY_BUTTON_A,1)
 c.check(app.lobby.size()==4,"joined four seats")
 await take("lobby_four",true,true)
 c.go("cycle")
 await take("lobby_trial")
 c.go("cycle")
 await take("lobby_court")
 app.coop_slot=2
 app.menu.select_id("cycle")
 await take("lobby_journey",true,true)
 app.coop_slot=Vault.COUNT+3
 await take("lobby_plan",true)
 c.key(KEY_ESCAPE)
 c.screen("title")
func workshop():
 c.go("workshop")
 c.go("courtyard")
 c.screen("builder")
 for page in B.TOOLS.size():
  app.editor.perform("page"+str(page))
  await take("tools%d"%page,true,page%2==1)
  for n in app.draft.tab().size():
   app.editor.perform("tool"+str(n))
   await take("p%d_%02d"%[page,n],app.draft.key() in ["bridge","chest","axe"],n%2==1)
 c.key(KEY_RIGHT)
 await take("tools_cursor",true)
 c.look(Vector2(1575.,798.),Vector2(11.,18.))
 await take("tools_edge",true)
 app.draft.say("先在安全的地表放置这名访客")
 await take("tools_tip",true)
 c.key(KEY_ESCAPE)
 await take("workshop_pause",true,true)
 c.go("save_plan")
 await take("plans_save",true)
 c.go("slot2")
 await take("plan_replace",true)
 c.key(KEY_ESCAPE)
 c.key(KEY_ESCAPE)
 c.go("discard")
 c.screen("title")
func hud_cases(prefix:="four"):
 # Input is paused. Test four independent clipping rectangles, not just
 # the full window. No combat, health or save state leaves this fixture.
 var snapshots=[]
 var props=["max_hp","mp","toxins","poisoned","ground","grounded","note","note_time","action","tags","interact","pickup","pickup_time","weapon","elapsed","death_reason","skill_time","charge"]
 for d in app.field.views:
  var p=d.hud.p
  var snapshot={}
  for key in props:snapshot[key]=p.get(key)
  snapshot.gaze=d.rig.gaze
  snapshots.append(snapshot)
  p.max_hp=204.
  p.mp=28.
  p.toxins=86.
  p.poisoned=12. if p.index!=3 else 0.
  p.ground=["poison","lava","mud","ice"][p.index]
  p.grounded=true
  p.tags={"cure":4.8,"ember":24.8,"tonic":18.5,"wind":8.9}
  p.action="idle"
  p.skill_time=1.2
  p.interact={"label":"交谈  ·  访客  ·  乔翎","k":"npc","obj":{"id":"b:1"}}
  p.tip("快捷补给  ·  踏云药剂  ×17")
  p.pickup=[["apple",18],["water",7],["jade",1],["mirror",1]]
  p.pickup_time=3.7
  d.hud.tick(.02,1.5)
 await take(prefix+"_status",true)
 for d in app.field.views:
  var p=d.hud.p
  p.interact={}
  p.note_time=0.
  p.pickup=[]
  p.tags={}
  if p.index in [0,3]:
   p.action="draw"
   p.weapon="bow"
   p.charge=.16 if p.index==0 else .91
   d.rig.gaze=d.vp.get_camera_3d().project_position(Vector2(d.vp.size)*Vector2(.992,.524),4.)
  else:
   p.action="dead"
   p.elapsed=2.4
   p.death_reason="失足坠入了云海"
  d.hud.tick(.02,4.)
 await take(prefix+"_aim",true)
 for d in app.field.views:
  var p=d.hud.p
  for key in props:p.set(key,snapshots[p.index][key])
  d.rig.gaze=snapshots[p.index].gaze
  d.hud.tick(.02,4.4)

func split_layouts():
 for layout in [[1,0,"one"],[2,0,"side"],[2,1,"stack"],[3,0,"trio"]]:
  app.opts.split=layout[1]
  app._start(J.new(layout[0]),[Crew.KB,3,4,5].slice(0,layout[0]),1)
  c.step(3)
  app._process(.016)
  await take(layout[2]+"_ready",true)
  await hud_cases(layout[2])
  app._title()
  await process_frame

func journey():
 if "--all-split" in flags:await split_layouts()
 var s=J.new(4)
 var person=s.players[0]
 for key in B.ORDER:person.give(key)
 app._start(s,[Crew.KB,3,4,5],1)
 c.step(3)
 app._process(.016)
 await take("quad",true)
 await hud_cases()
 if "--hud" in flags:return
 c.key(KEY_ESCAPE)
 c.screen("pause")
 menu_rests()
 await take("pause",true)
 app.menu.notify("旅程 02 已保存")
 await take("pause_feedback",true)
 c.go("rebind")
 await take("lobby_change",true,true)
 c.key(KEY_ESCAPE)
 c.go("save")
 await take("saved",true,true)
 c.go("slot0")
 await take("overwrite")
 c.key(KEY_ESCAPE)
 c.key(KEY_ESCAPE)
 c.key(KEY_ESCAPE)
 c.screen("play")
 menu_rests()
 c.key(KEY_I)
 for n in app.menu.items.size():
  app.menu.focus=n
  var k=app.menu.items[n][0]
  await take("stash_"+k,k in ["sword","cinder","tonic"],n%2==1)
 app.menu.select_id("tonic")
 c.key(KEY_X)
 await take("stash_feedback",true)
 s.players[1].bag.erase("tonic")
 c.key(KEY_E)
 app.menu.select_id("tonic")
 await take("stash_out",true)
 c.key(KEY_ESCAPE)
 c.key(KEY_M)
 c.screen("map")
 await take("chart",true)
 app.menu.map_zoom=true
 await take("chart_zoom",true,true)
 c.key(KEY_ESCAPE)
 if "--photo" in flags:
  c.key(KEY_F3)
  c.screen("photo")
  await take("shutter",true)
  c.key(KEY_V)
  await take("shutter_pad",true,true)
  c.key(KEY_ESCAPE)
 c.screen("play")
 c.key(KEY_F2)
 c.screen("book")
 var notes=s.story
 for shown in 2:
  for n in Story.ORDER.size():
   var id=Story.ORDER[n]
   var region=Story.AREAS[id]
   if shown==1:
    notes.seals[id]=true
    for role in region.folk:notes.met[role]=true
   app.menu.focus=n
   app.menu.page=0
   notes.route=id if shown==0 else ""
   notes.tracked=notes.waypoint(s,id) if shown==0 else region.folk[1]
   await take("region_%s_%d"%[id,shown],n in [0,3,6],n%2!=shown)
   app.menu.page=1
   await take("mail_%s_%d"%[id,shown],shown==1,n%2==shown)
 c.key(KEY_ESCAPE)
 c.screen("play")
 for id in Story.CAST:
  notes.begin(s,person,s.land.landmarks[id])
  notes.pending=false
  app.switch("talk")
  menu_rests()
  for subject in ["hello","story","task","after"]:
   notes.subject=subject
   await take("speaker_%s_%s"%[id,subject],id=="ling" and subject=="story",subject=="task")
  for end in ["voices","moor"]:
   notes.ending=end
   await take("return_%s_%s"%[id,end],false,true)
  notes.ending=""
  notes.visit="b:999"
  app.menu.prepare("talk")
  for subject in ["guest_day","guest_home","guest_again"]:
   notes.subject=subject
   await take("guest_%s_%s"%[id,subject],id=="ling" and subject=="guest_day",subject=="guest_home")
  app.switch("play")
  if "--short" in flags:break
 notes.begin(s,person,s.land.landmarks.li)
 notes.pending=false
 app.switch("letter")
 await take("choice",true)
 for key in Story.EPILOGUES:
  notes.ending=key
  app.switch("ending")
  await take("ending_"+key,true)
 app.switch("play")
 app.switch("victory")
 await take("victory",true)
 app.switch("unplug")
 await take("unplug",true,true)
func run():
 root.add_child(app)
 app.set_physics_process(false)
 app.set_process_input(false)
 app.opts.quality=0
 app._configure("quality")
 await process_frame
 await process_frame
 app.set_process(false)
 screen_size=root.size
 print("PROOF native ",screen_size," content ",root.get_visible_rect().size)
 await take("title",true)
 if "--folio" in flags or "--all-folio" in flags:await gallery()
 if "--hud" in flags:await journey()
 elif "--gallery-only" not in flags:
  await manual()
  await records()
  await lobby()
  await workshop()
  await journey()
 app.closing=true
 app.mix.finish()
 if is_instance_valid(app.editor):app._drop_editor()
 app.field.clear()
 app.queue_free()
 await process_frame
 for item in DirAccess.get_files_at(c.tmp):DirAccess.remove_absolute(c.tmp.path_join(item))
 DirAccess.remove_absolute(c.tmp)
 if report:
  output.close()
  remove_meta("voyage_types");remove_meta("voyage_targets")
 print("TYPEPROOF ",pages," pages, ",c.passed," checks, ",c.failed," failures, ",frames," captures")
 quit(int(c.failed>0))
