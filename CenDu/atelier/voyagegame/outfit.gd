## Check wear, removal, slot conflict, save/restore and portrait refresh in one process.
extends SceneTree

const J=preload("res://core/journey.gd")
const B=preload("res://core/book.gd")
const Portrait=preload("res://world/portrait.gd")
const Kit=["reed","cleats","jade","cinder","ward"]
var total:=0
var fails:=0

func check(ok:bool,why:String):
 total+=1
 if not ok:
  fails+=1
  push_error(why)

func _initialize():run.call_deferred()
func run():
 var g:=J.new(2)
 var p=g.players[0]
 var q=g.players[1]
 var origin=p.weapon
 for k in Kit:
  var slot=B.ITEMS[k][1]
  check(not g.equip(p,k),"unearned "+k)
  p.give(k)
  if not p.has(k):
   check(g.equip(p,k),"wear "+k)
   p.cue("idle")
  check(p.slots[slot]==k and p.has(k),"slot "+k)
  check(g.equip(p,k),"remove "+k)
  check(p.count(k)==1 and not p.has(k) and p.slots[slot]=="","ownership "+k)
  check(not g.equip(p,k) and p.action=="swap" and not p.has(k),"recover "+k)
  p.cue("idle")
  check(g.equip(p,k) and p.has(k) and p.count(k)==1,"restore "+k)
  p.cue("idle")
  check(not q.has(k) and q.count(k)==0 and q.weapon==origin,"seat isolation "+k)
  check(p.weapon==origin and p.has("buckler") and p.can_guard(),"guard "+k)
 check(p.has("ward") and p.has("cinder") and p.has("cleats") and not p.has("jade") and not p.has("reed"),"exclusive garments")
 check(g.equip(p,"buckler") and p.has("buckler"),"shield retained")
 p.cue("idle")
 check(g.equip(p,"bow") and not p.can_guard(),"bow mode")
 p.cue("idle")
 p.give("mirror")
 check(g.equip(p,"mirror") and p.weapon=="spear" and p.can_guard() and not p.has("buckler") and p.has("mirror"),"shield swap")
 p.cue("idle")
 check(g.equip(p,"mirror") and p.has("mirror"),"mirror retained")
 p.cue("idle")
 check(g.equip(p,"sword") and p.weapon=="sword","weapon retained")
 p.cue("idle")
 var restored:=J.new(2,{},JSON.parse_string(JSON.stringify(g.serialize())))
 check(restored.players[0].slots==p.slots and restored.players[0].bag.size()==p.bag.size() and restored.players[0].weapon==p.weapon,"save/reload")
 for k in p.bag:check(restored.players[0].count(k)==p.count(k),"stored count "+k)
 check(restored.players[1].slots==q.slots,"save first player isolation")

 var portrait:=Portrait.new()
 root.add_child(portrait)
 portrait.setup(512)
 portrait.show_actor("hero",false,p)
 var first=portrait.actor
 check(first.actor.index==p.index and first.actor.slots==p.slots and first.actor.weapon==p.weapon,"portrait state")
 var available:=ResourceLoader.exists("res://outfit/outfit.gd")
 check((first.courier.outfit!=null)==available,"portrait visual attachment")
 if "--require-models" in OS.get_cmdline_user_args():check(available,"missing wearables")
 var old=first.actor.slots.duplicate()
 check(g.equip(p,"jade"),"change amulet")
 p.cue("idle")
 check(g.equip(p,"spear"),"change weapon")
 p.cue("idle")
 check(first.actor.slots==old and p.slots!=old,"snapshot isolation")
 portrait.show_actor("hero",false,p)
 check(first==portrait.actor and first.actor.slots==p.slots and first.actor.weapon==p.weapon,"refresh same hero")
 check(g.equip(p,"jade"),"remove amulet")
 p.cue("idle")
 portrait.show_actor("hero",false,p)
 check(first==portrait.actor and first.actor.slots==p.slots and not first.actor.has("jade"),"clear portrait slot")
 var empty:=J.new(2,{},JSON.parse_string(JSON.stringify(g.serialize())))
 check(empty.players[0].slots==p.slots and not empty.players[0].has("jade") and empty.players[0].count("jade")==1,"removed slot persists")
 portrait.show_actor("hero",false,q)
 check(first!=portrait.actor and portrait.actor.actor.index==q.index and portrait.actor.actor.slots==q.slots,"turn page to new seat")
 portrait.show_actor("hero",false,p)
 check(portrait.actor.actor.index==p.index and portrait.actor.actor.slots==p.slots and portrait.actor.actor.weapon==p.weapon,"return to previous seat")
 if available:
  var c=portrait.actor.courier
  for level in [0,2,1]:
   c.budget.install(level)
   for boots in ["","reed","cleats"]:
    for charm in ["","jade","cinder"]:
     for wrist in ["","ward"]:
      p.slots["足具"]=boots
      p.slots["护符"]=charm
      p.slots["腕具"]=wrist
      portrait.show_actor("hero",false,p)
      var look=c.outfit
      var style=0
      for k in [boots,charm,wrist]:style+=look.PARTS.get(k,0)
      if level==2 and style>0:style+=32
      check(look.worn==style,"wardrobe "+str([boots,charm,wrist,level]))
      check(look.visible==bool(style),"visible pieces")
      if style:
       check(look.mesh and look.mesh.get_surface_count()==1 and look.layers==portrait.actor.layer,"assembled outfit")
       var indices=look.mesh.surface_get_array_index_len(0)
       check(indices>0 and indices<=(11900 if level==2 else 47000),"geometry budget")
       check(look.get_node(look.skeleton)==c.skeleton,"same skeleton")
      else:check(not look.mesh,"no hidden mesh after undressing")
 portrait.release()
 portrait.queue_free()
 await process_frame
 print("Outfits ",total," checks, installed visual kit=",available,", failures=",fails)
 quit(1 if fails else 0)
