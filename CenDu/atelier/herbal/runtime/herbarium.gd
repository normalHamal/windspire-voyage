## Standalone specimens. Each study owns a separate clock and a single draw.
extends RefCounted
const Notes=preload("res://herbal/register.gd")
const Specimen=preload("res://herbal/specimen.gd")
const ORDER=Notes.ORDER
static func entry(id:String)->Array:
 return Notes.OBJECTS.get(id,[]).duplicate()
static func view(id:String)->Vector2:
 return Notes.VIEWS.get(id,Vector2(.0,.223))
static func focus(id:String,seconds:float=INF)->Vector3:
 var p:Vector3=Notes.FOCUS.get(id,Vector3.ZERO)
 if is_inf(seconds) or p==Vector3.ZERO:return p
 var w:=clampf(pow(maxf(.0,p.y-.011),1.343)*1.071,.0,1.)*Specimen.SOFTNESS
 var t:=fposmod(seconds,8.)*TAU/8.
 var a:=sin(t+p.dot(Vector3(.674,.791,.377)))
 var b:=sin(2.*t+p.dot(Vector3(-.493,1.34,.705)))
 var c:=sin(5.*t+p.dot(Vector3(1.021,4.892,-1.418)))
 return p+Vector3(.064*a-.008*b+.009*c,.007*b+.002*c,.021*a+.014*b-.003*c)*w
static func craft(id:String)->Node3D:
 if not id in ORDER:return null
 var study:=Specimen.new()
 if study.setup(id):return study
 study.free()
 return null

