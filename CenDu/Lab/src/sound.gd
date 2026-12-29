extends Node
var pool=[]
var clips={}
var muted=false
var next=0
# Original effects have different pre-roll. Cue them from the breath before impact.
const LEAD={"stone1":.044,"stone2":.05,"gear":.083,"swing":.241,"swipe":.068,"swish":.032,"clank":.013,"thud":.022,"woodhit":.017,"bump":.015,"click":.035}
func _ready():
 for key in ["stone1","stone2","gear","swing","swipe","swish","heavy","impact","woodhit","fall","page","charge","click","wind","thud","bump","clank","draw"]:
  clips[key]=load("res://fx/"+key+".ogg")
 for i in 12:
  var node=AudioStreamPlayer.new()
  add_child(node);pool.append(node)
func play(id:String,volume=-11.,pitch=1.):
 if muted or not id in clips:return
 var node=pool[next];next=(next+1)%pool.size()
 node.stream=clips[id];node.volume_db=volume;node.pitch_scale=pitch
 node.play(LEAD.get(id,0.))
func mute(v):
 muted=v
 if v:
  for sound in pool:sound.stop()
func event(id,clip,rate):
 var pitch=clampf(sqrt(rate),.724,1.2)
 match id:
  "Foot_L","Foot_R":
   play("stone1" if id=="Foot_L" else "stone2",-17. if clip!="Crouch_Walk" else -23.,pitch*(1.13 if clip=="Run" else 1.))
  "Toe_Off":play("gear",-15.,pitch)
  "Contact_L":play("thud",-11.,pitch)
  "Knee_R":play("clank",-16.,.84*pitch)
  "Edge_1_On":play("swing",-8.,pitch)
  "Edge_2_On":play("swipe",-7.,pitch*1.081)
  "Edge_3_On":play("swish",-6.,pitch*.875)
  "Contact":
   if clip=="Hit_Light":play("bump",-13.,1.19*pitch)
   elif clip=="Hit_Medium":play("impact",-11.,pitch)
   else:play("heavy",-10.,pitch*.907)
  "Apex":
   if clip.begins_with("Sword"):play("gear",-16.,.883)

