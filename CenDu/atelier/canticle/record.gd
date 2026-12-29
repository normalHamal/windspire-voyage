## Capture the exact angular state used by the runtime shader. Only the
## event spacing changes for this bench demonstration. Wind, damping,
## chapter transitions and all resulting poses come from the actual game.
extends SceneTree
const J=preload("res://core/journey.gd")
const C=J.Chronicle
const Art=preload("res://world/brush.gd")
const Fort=preload("res://world/citadel.gd")
const Set=preload("res://canticle/canticle.gd")
const FPS=30
const LAST=360
const NOTES={
 0:"开场",
 9:"初风台",
 26:"回声庭",
 43:"沉翠沼",
 60:"霜烬台",
 77:"悬钟堡",
 94:"风铸回廊",
 126:"击败缚风王",
 164:"天轮圣所",
 201:"交还回信",
 311:"余音"
}
func _initialize():
 run.call_deferred()
func take(f:Fort,choice:String):
 var s:=J.new()
 var p:=s.players[0] as J.Fighter
 p.pos=s.land.position(.0,-62.)
 s.opened={"start":true,"west":true,"east":true}
 s.gears.solved={"diverter":true}
 s.fallen={"s0":true,"s1":true,"s2":true,"knight":true}
 var b:=Set.new()
 root.add_child(b)
 b.build(f,s,2)
 if not b.founded:return []
 var frames:=[]
 for frame in range(LAST+1):
  var i:=NOTES.keys().find(frame)-1
  if i>=0 and i<6:
   if not s.story.learn(s,C.AREAS[C.ORDER[i]].folk[0]):return []
  elif frame==126:
   s._damage(s.all.titan,200000.,"sword",p)
  elif frame==164:
   if not s.story.learn(s,C.AREAS.spire.folk[0]):return []
  elif frame==201:
   s.story.speaking="li"
   if not s.story.decide(s,choice):return []
  s.local_time=float(frame)/FPS
  b.tick(s.local_time,s)
  var notes:=[]
  for v in b.voices:notes.append([v.z,v.w])
  frames.append([notes,b.unity,b.recorded])
 b.free()
 return frames
func run():
 var arena:=J.new()
 var f:=Fort.new()
 root.add_child(f)
 f.build(Art.new(),arena,2)
 var a=take(f,"voices")
 var b=take(f,"moor")
 f.free()
 if a.size()!=LAST+1 or b.size()!=LAST+1:
  push_error("Incomplete cinematic sample")
  quit(1)
  return
 var rows=[]
 for k in C.ORDER:rows.append(C.AREAS[k].place)
 var doc={
  "events":NOTES,"fps":FPS,"last":LAST,
  "titles":{"voices":C.EPILOGUES.voices.title,"moor":C.EPILOGUES.moor.title},
  "stages":rows,"shots":{"voices":a,"moor":b}}
 var file=FileAccess.open(OS.get_environment("CANTICLE_WORK")+"/poses.json",FileAccess.WRITE)
 file.store_string(JSON.stringify(doc))
 file.close()
 print("CANTICLE_TIMELINE ",a.size()," + ",b.size()," samples ",doc.stages," ",doc.titles)
 quit(0)

