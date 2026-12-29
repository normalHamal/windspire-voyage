## Shared blade trajectories for gameplay, trails and pose sampling.
## Positions are in metres, right at the hand and tip of the finished model.
extends RefCounted

const CLIP = {
 "tide":"Sword_01", "crescent":"Sword_02", "bellfall":"Sword_03", "sunder":"Sword_Heavy",
 "sweep":"Club_01", "return":"Club_02", "crush":"Club_03", "heavy":"Club_Heavy",
 "jab":"Spear_Jab", "riposte":"Spear_High", "lance":"Spear_Lunge", "thrust":"Spear_Charge",
 "wind":"Cast_Wind", "release":"Bow_Loose",
 "back1":"Recover_01", "back2":"Recover_02"
}
const CHAINS = {
 "sword":["tide","crescent","bellfall"],
 "stick":["sweep","return","crush"],
 "spear":["jab","riposte","lance"]
}
const HEAVY = {"sword":"sunder", "stick":"heavy", "spear":"thrust"}
const LINKS = {"tide":"crescent", "crescent":"bellfall", "sweep":"return", "return":"crush", "jab":"riposte", "riposte":"lance"}
const RECOVER = {"tide":"back1", "crescent":"back2"}
const HEIGHT = 1.859
static var clips:Dictionary = {}
static var edges:Dictionary = {}

static func load_clips():
 if not clips.is_empty():return
 var raw:=FileAccess.get_file_as_string("res://assets/actions.json")
 var doc:Dictionary=JSON.parse_string(raw)
 clips=doc.clips
 for id in CLIP:
  var item:Dictionary=clips.get(CLIP[id],{})
  if not item.has("blade") or item.get("damage_windows",[]).is_empty():continue
  var hand:=PackedVector3Array()
  var tip:=PackedVector3Array()
  for point in item.blade:
   hand.append(Vector3(point[0][0],point[0][1],point[0][2]))
   tip.append(Vector3(point[1][0],point[1][1],point[1][2]))
  var window:Dictionary=item.damage_windows[0]
  edges[id]={"hand":hand,"tip":tip,"start":float(window.on),"end":float(window.off),"frames":float(item.ticks)}
static func timing(move:String,fallback:Array)->Array:
 var edge:Dictionary=edges.get(move,{})
 if not edge.is_empty():return [edge.start/30.,(edge.end-edge.start)/30.,(edge.frames-edge.end)/30.]
 return fallback
static func sample(track:PackedVector3Array,f:float)->Vector3:
 var n:=track.size()-1
 var i:=clampi(floori(f),0,n)
 return track[i].cubic_interpolate(track[mini(n,i+1)],track[maxi(0,i-1)],track[mini(n,i+2)],clampf(f-i,0.,1.))
static func contact(a,b,previous:float)->Vector3:
 # Sweep interval [previous frame, current frame] against the target's vertical capsule.
 # The first 15% of the blade is the noncutting ricasso, inside the guard.
 var e:Dictionary=edges[a.move]
 var first:=maxf(previous*30.,e.start)
 var last:=minf(a.elapsed*30.,e.end-.00001)
 if last<first:return Vector3.INF
 var steps:=maxi(1,ceili((last-first)*6.))
 var axis:=Basis(Vector3.UP,PI-a.body_yaw).scaled(Vector3.ONE*(a.tall/HEIGHT))
 var radius:float=b.radius+(.105 if a.weapon=="spear" else .148)
 var toe:Vector3=b.pos+Vector3.UP*minf(b.radius,b.tall*.22)
 var top:Vector3=b.pos+Vector3.UP*(b.tall-minf(b.radius,b.tall*.21))
 for j in steps+1:
  var at:=lerpf(first,last,float(j)/steps)
  var start:Vector3=a.pos+axis*sample(e.hand,at)
  var end:Vector3=a.pos+axis*sample(e.tip,at)
  var line:=Geometry3D.get_closest_points_between_segments(start.lerp(end,.147),end,toe,top)
  if line[0].distance_squared_to(line[1])<=radius*radius:return line[0]
 return Vector3.INF

