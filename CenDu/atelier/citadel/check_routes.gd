## Confirm the arrows in scene 03 using real climb and landing logic.
## The Journey lives in memory. No game save is opened or created here.
extends SceneTree

const J=preload("res://core/journey.gd")
const F=preload("res://core/fighter.gd")

func _initialize():
 var game=J.new()
 var hero:F=game.players[0]
 var routes:={}
 var error:=.0
 var longest:=.0
 for key in ["rope","sewer_gate"]:
  var d:Dictionary=game.land.landmarks[key]
  var target:Vector3=Vector3(32.69,1.20,19.123) if key=="rope" else Vector3(57.391,3.20,30.536)
  hero.pos=d.pos
  game.gears.use(game,hero,d)
  var h:=hero.pos
  error=maxf(error,target.distance_to(h))
  routes[key]={
   "from":[d.pos.x,d.pos.y,d.pos.z],"landing":[h.x,h.y,h.z],
   "zone":game.land.region(hero.xy()),"ground":game.land.material(hero.xy()),
   "actual_label":d.label,"blocked":game.land.blocked(hero.xy(),h.y,hero.radius)
  }
 for j in range(201):
  var point:=Vector2(36.+.1*j,25.25)
  var floor_height:float=game.land.height(point)
  longest=maxf(longest,absf(floor_height-(1.20+.01*j)))
 var status:={"ladders":routes,"landing_max_mm":error*1000.,"bridge_max_mm":longest*1000.,"bridge_samples":201}
 print("ROUTES ",status)
 if maxf(error,longest)>.0001 or routes.rope.blocked or routes.sewer_gate.blocked:
  quit(2)
  return
 var writer:=FileAccess.open(OS.get_cmdline_user_args()[0],FileAccess.WRITE)
 writer.store_string(JSON.stringify(status,"\t"))
 writer.close()
 quit(0)

