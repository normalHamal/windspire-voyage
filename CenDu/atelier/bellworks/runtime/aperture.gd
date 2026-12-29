## One shared material for this world. Each viewport opens its own line
## of sight through machinery, leaving the geometry intact for other views.
extends RefCounted
const Arcade=preload("res://arcade/joinery.gd")
const Finish=preload("res://bellworks/tempered.gdshader")
const MAPS=["wood_diff","wood_arm","wood_nor_gl","salt_diff","salt_arm","salt_nor_gl","granite","granite_relief"]
var material:=ShaderMaterial.new()
var values:=PackedVector4Array()
var count:=-1
func _init():
 var original=Arcade.patina()
 material.shader=Finish
 for name in MAPS:material.set_shader_parameter(name,original.get_shader_parameter(name))
 values.resize(4)

func watch(players:Array):
 var n=0
 var changed=false
 for player in players:
  var p:Vector3=player.pos
  if absf(p.x-45.5)>6.6 or absf(p.z+8.)>6.4:continue
  var eye:=Vector4(p.x,p.y+1.12,p.z,1.)
  if values[n]!=eye:
   values[n]=eye
   changed=true
  n+=1
  if n==4:break
 if count!=n:
  count=n
  material.set_shader_parameter("witnesses",n)
 if changed:material.set_shader_parameter("observer",values)
