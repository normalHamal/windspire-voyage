## Longwind relay at first light. A cutscene reuses the live sky,
## hill meshes, field shaders and courier rig without loading a save slot.
extends Node3D
const Art=preload("res://world/brush.gd")
const Land=preload("res://world/strata.gd")
const Fir=preload("res://nature/grove.gd")
const Town=preload("res://nature/architecture.gd")
const Mail=preload("res://postbag/postbag.gd")
const Courier=preload("res://world/puppet.gd")
const Act=preload("res://dispatch/dispatch.gd")
const Flight=preload("res://prologue/airmail.gd")
const PLACE=Vector3(-3.7,24.28,11.31)
const HERO=Vector3(-.041,0.,-.737)
const LAMP=Vector3(-.616,1.003,-.085)
const NEEDLE=Vector3(.601,.8858,.13)
const DESK=preload("res://waystation/Waystation.glb")
const Station=preload("res://pier/quay.gd")
var brush:Art
var field
var dice:=RandomNumberGenerator.new()
var pier
var table:Node3D
var needle:Node3D
var lamp:=ShaderMaterial.new()
var lens:=ShaderMaterial.new()
var halo:MeshInstance3D
var glow:=OmniLight3D.new()
var key:=DirectionalLight3D.new()
var fill:=OmniLight3D.new()
var iris:=OmniLight3D.new()
var hero:=Courier.new()
var reader:=Act.new()
var letter:Node3D
var page_dyes:=[]
var mail:=Mail.new()
var choreo:=Flight.new()
var haze:MultiMeshInstance3D
var motes:=[]
var water:=ShaderMaterial.new()
var rig_quality:=2
var installed:=false
var actor_anchor:=Node3D.new()
var grade:=0.

func rnd(a:float,b:float)->float:return dice.randf_range(a,b)
func setup(playfield,detail:int):
 field=playfield
 brush=field.art
 rig_quality=detail
 position=PLACE
 dice.seed=409712
 _horizon()
 _table()
 _mail()
 _lights()
 _air()
 _reader()
 _lens()
 installed=true

func _horizon():
 var woods:=Fir.new()
 var temple:=Town.new()
 var stone:=Land.new()
 add_child(woods)
 add_child(temple)
 woods.initialize(409721)
 woods.reach=1.83
 woods.cell_size=34.
 var packet:=[[Vector3(-12.9,-7.7,-26.81),8.27,.817,.18],
    [Vector3(16.912,-11.71,-36.72),11.27,.916,-.62],
    [Vector3(6.101,-7.61,31.517),7.617,.809,2.73],
    [Vector3(-13.54,-11.02,37.413),10.035,.716,-2.96],
    [Vector3(-22.751,-7.73,4.91),7.419,.734,-1.78],
    [Vector3(7.135,-5.67,-18.346),3.26,.0,0.]]
 for k in packet.size():
  var item=packet[k]
  var top:Vector3=item[0]
  var radius:float=item[1]
  var scale0:float=item[2]
  var face0:float=item[3]
  var pts:=PackedVector2Array()
  var age:=PackedFloat32Array()
  for i in 11:
   pts.append(Vector2.from_angle(i*TAU/11.)*radius*rnd(.924,1.146))
   age.append(rnd(.864,1.071))
  stone.island(top,radius,pts,Vector2.from_angle(k*.71)*(.291*radius),age)
  for i in 8:
   var a:=rnd(0.,TAU)
   var offset:Vector3=Vector3(cos(a),.0,sin(a))*radius*rnd(.617,.881)
   woods.cedar(top+offset,rnd(3.511,8.12)*minf(1.,radius*.136),rnd(0.,TAU))
  if scale0>.0:
   var front:=Basis(Vector3.UP,face0)
   temple.tower(top,face0,scale0,false,true)
   temple.gate(top+front*Vector3(-.651,-.77,radius*.476),face0,scale0*.806)
   temple.fixture("wall",top+front*Vector3(.522*radius,-1.042,.278*radius),face0+.632,scale0*.933,false)
   var fall:=Vector2(-top.x,-top.z).normalized()
   var flow:=PackedFloat32Array()
   for i in 8:flow.append(rnd(.88,1.105))
   stone.cascade(top+Vector3(fall.x*radius*.869,.06,fall.y*radius*.869),fall,radius*.256,flow)
 woods.build()
 temple.build()
 water.shader=preload("res://shaders/cascade.gdshader")
 Art.mesh(self,stone.cliff.form(),stone.shale(),Vector3.ZERO,false)
 Art.mesh(self,stone.river.form(),water,Vector3.ZERO,false)
 pier=Station.new()
 add_child(pier)
 pier.setup()
 pier.after_rain(.92,1.)

func _table():
 table=DESK.instantiate()
 add_child(table)
 needle=table.find_child("Northwind",true,false)
 lamp.shader=preload("res://prologue/lantern.gdshader")
 var shell:MeshInstance3D=table.find_child("Lamplight",true,false)
 shell.material_override=lamp
 for child in table.find_children("*","MeshInstance3D",true,false):child.layers=512
 for p in [[-.616,-.085,.119,.132,.492],[.601,.13,.115,.116,.668],
           [-.072,.011,.221,.122,.531],[-.418,-.09,.102,.24,.373],
           [.622,-.121,.096,.079,.46],[.441,-.126,.041,.045,.46]]:
  var shade=brush.light(self,Vector3(p[0],.86061,p[1]),1.,Color(.028,.042,.038,p[4]),.76,0.,false)
  shade.scale=Vector3(p[2],1.,p[3])
 var beads:Array=[]
 for i in 66:
  var a:=rnd(0.,TAU)
  var u:=rnd(.963,1.28)
  var p:=Vector3(-.072+.192*cos(a)*u,.8601,.011+.115*sin(a)*u)
  var r:=.00077+pow(rnd(.0,1.),3.)*.00354
  var stretch:=rnd(.8,1.48)
  beads.append(Transform3D(Basis(Vector3.UP,rnd(.0,TAU)).scaled_local(Vector3(r*stretch,.53*r,r)),p))
 var dew:=SphereMesh.new()
 dew.radius=1.
 dew.height=2.
 dew.radial_segments=9
 dew.rings=4
 var raindrop:=ShaderMaterial.new()
 raindrop.shader=preload("res://prologue/wet.gdshader")
 raindrop.render_priority=-105
 brush.multimesh(self,dew,raindrop,beads,false)

func _mail():
 add_child(mail)
 mail.setup(rig_quality==0)
 var shadow=brush.light(self,Vector3.ZERO,1.,Color(.041,.026,.024,.5),.98,0.,false)
 choreo.setup(self,mail,shadow)
 for child in mail.find_children("*","MeshInstance3D",true,false):child.layers=512

func _reader():
 add_child(actor_anchor)
 actor_anchor.position=HERO
 actor_anchor.add_child(hero)
 hero.layer=32
 var f=Courier.F.new().setup(0,Vector3.ZERO,PI)
 f.anim_seed=1.49
 hero.build(brush,f,true,0)
 hero.shade.hide()
 actor_anchor.add_child(reader)
 letter=load("res://postbag/Main"+("_small" if rig_quality==0 else "")+".glb").instantiate()
 actor_anchor.add_child(letter)
 for child in letter.find_children("*","MeshInstance3D",true,false):
  child.layers=512
  for i in child.mesh.get_surface_count():
   var dye=child.mesh.surface_get_material(i)
   if dye is StandardMaterial3D and dye.metallic<.11:
    var sample=dye.duplicate()
    sample.metallic_specular=.26
    page_dyes.append([sample,sample.albedo_color])
    child.set_surface_override_material(i,sample)
 reader.setup(hero,letter)
 actor_anchor.hide()

func _lights():
 add_child(glow)
 glow.light_color=Color("ffac52")
 glow.position=LAMP+Vector3(.034,.003,.034)
 glow.omni_range=1.421
 glow.omni_attenuation=1.299
 glow.light_energy=1.06
 glow.light_cull_mask=1|32|512
 glow.light_size=.082
 glow.light_specular=.296
 halo=brush.light(self,LAMP,.199,Color(1.,.521,.131,.237),.981)
 add_child(key)
 key.rotation_degrees=Vector3(-28.,-34.,.0)
 key.light_color=Color("ffe1bf")
 key.light_cull_mask=32|512
 key.light_energy=.539
 add_child(fill)
 fill.light_color=Color("9bcfea")
 fill.position=HERO+Vector3(.992,1.879,.861)
 fill.light_energy=.514
 fill.light_cull_mask=32
 fill.omni_range=2.61
 fill.omni_attenuation=1.426
 add_child(iris)
 iris.light_color=Color("ffebbc")
 iris.light_cull_mask=32
 iris.position=HERO+Vector3(.412,1.957,1.416)
 iris.light_energy=.491
 iris.omni_range=1.871
 iris.omni_attenuation=1.53
 iris.light_size=.082
 iris.light_specular=1.417

func _lens():
 var gate:=QuadMesh.new()
 gate.size=Vector2(2,2)
 lens.shader=preload("res://prologue/porthole.gdshader")
 lens.render_priority=-115
 lens.set_shader_parameter("quality",rig_quality)
 var screen=Art.mesh(self,gate,lens,Vector3.ZERO,false)
 screen.extra_cull_margin=152.

func _air():
 var flake:=SphereMesh.new()
 flake.radius=1.
 flake.height=2.
 flake.radial_segments=5
 flake.rings=2
 var dust:=StandardMaterial3D.new()
 dust.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 dust.albedo_color=Color(1.,.891,.592,.543)
 dust.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 var tf:Array=[]
 for i in (116 if rig_quality>=1 else 48):
  var q:=Vector3(rnd(-3.1,3.23),rnd(.0,3.621),rnd(-3.813,1.012))
  var r:=rnd(.00043,.0038)
  motes.append([q,r,rnd(-PI,PI),rnd(.171,.571)])
  tf.append(Transform3D.IDENTITY)
 haze=brush.multimesh(self,flake,dust,tf,false)

func step(t:float):
 if not installed:return
 if pier:pier.pose(t)
 water.set_shader_parameter("clock",t)
 var paper:=Flight.arc(t,Flight.READ_AT,19.86,22.81,23.97)
 # In the over-the-shoulder shot, use softer reflected light on the
 # envelope, which the setting sun otherwise catches at grazing incidence.
 for surface in page_dyes:
  var tone:Color=surface[1]*lerpf(1.,.722,paper)
  tone.a=surface[1].a
  surface[0].albedo_color=tone
 var glint:=.57*sin(12.651*t)+.301*sin(7.71*t+1.67)+.121*sin(2.11*t+.369)
 lamp.set_shader_parameter("clock",t)
 glow.light_energy=.979+.208*glint
 halo.scale=Vector3.ONE*(.214+.0182*glint)
 glow.position=LAMP+Vector3(.016*sin(t*7.047),.007*sin(t*4.73),.009*cos(t*4.263))
 var u:=clampf(t-5.21,.0,21.)
 # Damped oscillation around the filed-out eighth bearing.
 needle.rotation.y=-.34-(1.973+.078*sin(8.13*t)*Flight.arc(t,4.26,4.75,5.02,5.21))*exp(-1.825*u)*(cos(12.17*u)+.14996*sin(12.17*u))
 for i in motes.size():
  var q=motes[i]
  var a:float=q[2]+t*q[3]
  var p:Vector3=q[0]+Vector3(.551*sin(a),.193*sin(a*1.49),.423*cos(a))
  var r:float=q[1]*(.673+.319*sin(a*3.62))
  haze.multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY.scaled(Vector3(r,r*1.39,r)),p))
 choreo.sample(t)
 actor_anchor.visible=t>=Flight.READ_AT
 if actor_anchor.visible:
  var local_t=clampf(t-Flight.READ_AT,0.,11.)
  var mark:=Vector3(2.892,2.473,3.831)
  reader.pose(local_t,to_global(mark))

func finish():
 installed=false
 hide()
 field=null
 queue_free()

