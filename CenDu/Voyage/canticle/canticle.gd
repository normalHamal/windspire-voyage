## Seven bells on the north wall. Each seal reveals its original colour.
## Everything stays at roof level. No physics, lights or audio are added.
extends Node3D
const J=preload("res://core/journey.gd")
const Axles=preload("res://canticle/axles.gd")
const BRONZE=preload("res://canticle/bronze.gdshader")
const ARMS=[1.327,.469,.534,.626,.534,.469,1.327]
const ORIGIN=Vector3(0,22.,-82.)
# Identical centres keep the near/far swap continuous in every viewport.
const COVER=AABB(Vector3(-9.801,-2.561,-6.881),Vector3(19.602,7.232,7.881))
const PATINA=preload("res://nature/lichen_rock/lichen_rock_diff_1k.jpg")
var pigment:=ShaderMaterial.new()
var voices:=PackedVector4Array()
var onset:=PackedFloat32Array()
var gain:=PackedFloat32Array()
var recorded:=-1
var chapter:=""
var founded:=false
var last:=-1.
var rotor:=.0
var lit:=.0
var unity:=.0

func _mesh(path:String,start:float,stop:float)->bool:
 if not ResourceLoader.exists(path):return false
 var bare:=load(path) as PackedScene
 if not bare:return false
 var sample:=bare.instantiate()
 var leaf:=sample as MeshInstance3D
 if not leaf:
  var children:=sample.find_children("*","MeshInstance3D",true,false)
  if not children.is_empty():leaf=children[0] as MeshInstance3D
 if not leaf or not leaf.mesh:
  sample.free()
  return false
 var body:=MeshInstance3D.new()
 body.name=leaf.name
 body.mesh=leaf.mesh
 body.material_override=pigment
 body.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 body.visibility_range_begin=start
 body.visibility_range_end=stop
 body.custom_aabb=COVER
 add_child(body)
 sample.free()
 return true

func build(fort:Node,sim:J,quality:int):
 var originals:Array=[]
 for member in fort.bells:
  var pt:Vector3=member.global_position
  if absf(pt.z+86.04)<.02 and absf(absf(pt.x)-7.032)<.02:originals.append(member)
 if originals.size()!=2:return
 name="Seven voices"
 position=ORIGIN
 var distant:=quality<=0 or sim.limit>=3
 pigment.shader=BRONZE
 pigment.set_shader_parameter("patina",PATINA)
 pigment.set_shader_parameter("detail",not distant)
 var edge:=.0 if distant else (39. if quality>1 and sim.limit==1 else 28.)
 if edge>.0 and not _mesh("res://canticle/Rood.glb",0.,edge):return
 if not _mesh("res://canticle/RoodDistance.glb",edge,96.):
  hide()
  return
 for old in originals:old.hide()
 voices.resize(8)
 onset.resize(8)
 onset.fill(-66.)
 gain.resize(8)
 founded=true
 tick(0.,sim)

func tick(t:float,sim:J):
 if not founded:return
 var first:=last<0.
 if not first:
  var distance2:=INF
  for p in sim.players:
   distance2=minf(distance2,p.pos.distance_squared_to(ORIGIN))
  if distance2>104.*104.:return
  if distance2>48.*48. and t>=last and t-last<.062:return
 var seals:Dictionary=sim.story.seals
 var ending:String=sim.story.ending
 var flags:=128 if sim.victory else 0
 for i in 7:
  if seals.has(J.Chronicle.ORDER[i]):flags|=1<<i
 var reunion:=sim.victory or ending!=""
 if flags==recorded and chapter==ending and t==last:return
 if flags!=recorded or chapter!=ending:
  var flare:=not first and (ending!=chapter or (flags&128)!=(recorded&128))
  for i in 7:
   if flare:onset[i+1]=t+.142*i
   elif not first and ((flags^recorded)&(1<<i))!=0:onset[i+1]=t
  recorded=flags
  chapter=ending
 var dt:=.0 if first else clampf(t-last,.0,.116)
 var response:=1. if first else 1.-exp(-dt*2.391)
 last=t
 lit=lerpf(lit,1. if reunion else .0,response)
 unity=lerpf(unity,1. if ending=="moor" else .0,response)
 # In the harbour ending the last travelling impact dies away, then
 # the wheel stands still. The other reply leaves the seven voices in motion.
 if unity>.998:unity=1.
 var drive:=1.-smoothstep(.0,1.,unity)
 rotor=fposmod(rotor+dt*(.034+.198*lit)*drive,TAU)
 var crown:Vector2=Axles.AXES[0]
 voices[0]=Vector4(crown.x,crown.y,rotor,lit*.4)
 for i in 7:
  var joint:Vector2=Axles.AXES[i+1]
  var owned:bool=(flags&(1<<i))!=0
  var target:=.36 if owned else 0.
  if reunion:target+=.26
  if ending=="voices":target+=.296+.172*sin(t*1.83-.921*i)
  if ending=="moor":target+=.047
  gain[i+1]=lerpf(gain[i+1],target,response)
  var since:=t-onset[i+1]
  var wave:=.0
  if since>.0 and since<4.:wave=sin(minf(since*3.21,PI*.5))*exp(-1.291*since)*(1.-smoothstep(2.78,3.97,since))
  var speed:=sqrt(9.81/(ARMS[i]*1.64))
  var air:=(.013+lit*.016)*drive
  var swing:=sin(speed*t+.829*i)*air
  if wave>.0:swing+=.058*wave*sin(since*speed+.673)
  voices[i+1]=Vector4(joint.x,joint.y,swing,gain[i+1]+wave*.715)
 pigment.set_shader_parameter("joints",voices)
 pigment.set_shader_parameter("unity",unity)

