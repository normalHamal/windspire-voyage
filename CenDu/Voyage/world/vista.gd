## The title camera shares the expedition rig, lighting and clock.
## A cedar-covered cliff and the distant archive frame the courier's portrait.
extends Node3D
const Art=preload("res://world/brush.gd")
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
const Puppet=preload("res://world/puppet.gd")
const Grove=preload("res://nature/grove.gd")
const Temple=preload("res://nature/architecture.gd")
const CENTER=Vector3(-3.7,24.28,11.31)
var brush:Art
var actor:=F.new()
var hero:=Puppet.new()
var wood=Grove.new()
var archive=Temple.new()
var rng=RandomNumberGenerator.new()
var pollen=[]
var leaves=[]
var previous=-1.
var camera_mark:=CENTER+Vector3(0.,1.654,1.49)
var watcher:=preload("res://visage/watcher.gd").new()
var warm=DirectionalLight3D.new()
var cool=OmniLight3D.new()
var ring=OmniLight3D.new()
func r(a:float,b:float)->float:return rng.randf_range(a,b)
func initialize_light(light:DirectionalLight3D,dir:Vector3,color:Color,strength:float):
 add_child(light)
 light.light_color=color
 light.light_energy=strength
 light.rotation_degrees=dir
 light.light_cull_mask=32
func build(art:Art):
 brush=art
 rng.seed=32859
 actor.setup(0,CENTER,PI+.38)
 actor.anim_seed=1.49
 add_child(hero)
 hero.layer=32
 hero.build(brush,actor,true)
 hero.courier.portrait=true
 watcher.setup(hero)
 initialize_light(warm,Vector3(-32.,-42.,.0),Color("ffdbb5"),.502)
 add_child(cool)
 cool.position=CENTER+Vector3(.916,1.914,1.189)
 cool.light_cull_mask=32
 cool.light_color=Color("a2d2ef")
 cool.light_energy=.603
 cool.omni_attenuation=1.292
 cool.omni_range=2.327
 add_child(ring)
 ring.position=CENTER+Vector3(.58,2.136,-.941)
 ring.light_cull_mask=32
 ring.light_color=Color("ffd6a2")
 ring.light_energy=.759
 ring.omni_attenuation=1.289
 ring.omni_range=1.738
 add_child(wood)
 wood.initialize(11691)
 wood.cell_size=31.
 wood.reach=1.16
 add_child(archive)
 _terrace()
 _cloister()
 _drift()
 wood.build()
 archive.build()
func _blur():
 var plane:=QuadMesh.new()
 plane.size=Vector2(2,2)
 var finish=ShaderMaterial.new()
 finish.shader=preload("res://shaders/portrait.gdshader")
 finish.render_priority=-109
 var v=Art.mesh(self,plane,finish,CENTER,false)
 v.extra_cull_margin=32.
func _terrace():
 _blur()
 var floor=PlaneMesh.new()
 floor.size=Vector2(17.17,8.58)
 Art.mesh(self,floor,brush.grounds.grass,CENTER+Vector3(-2.,-.086,2.58))
 var b:=Art.Batch.new()
 b.prism(CENTER+Vector3.DOWN*.33,CENTER,1.523,1.36,Color.WHITE,18)
 Art.mesh(self,b.form(),brush.weather.material("ashlar"))
 for f in [[-5.89,-.11,-1.38,7.92],[-2.92,-1.28,-5.22,7.97],[4.81,-2.7,-5.16,9.19],[-4.72,-.22,-6.36,8.64]]:
  wood.ash(CENTER+Vector3(f[0],f[1],f[2]),f[3],r(-PI,PI))
 for j in 36:
  var q:=CENTER+Vector3(r(-6.,4.),-.081,r(-1.68,.1))
  if absf(q.x-CENTER.x)<1.178:continue
  if j%7==0:wood.rock(q,r(.546,1.37),r(-PI,PI))
  else:wood.fern(q,r(.88,1.37),r(-PI,PI))
 archive.fixture("ruin",CENTER+Vector3(-5.6,-.56,-1.6),PI-.537,.883)
 archive.fixture("lamp",CENTER+Vector3(1.928,-.125,-3.67),PI+.27,.977)
 var point=CENTER+Vector3(1.93,1.274,-3.58)
 brush.light(self,point,1.027,Color(1.,.449,.161,.596))
 brush.light(self,point,.183,Color(1.,.886,.632,.921))
func _cloister():
 var land:=Art.Batch.new()
 for datum in [[-10.61,-9.664,-32.831,10.4],[-2.3,-11.89,-28.42,6.7],[13.36,-7.58,-30.47,8.672],[-22.47,-8.623,-28.19,7.22]]:
  var top:=CENTER+Vector3(datum[0],datum[1],datum[2])
  var radius:float=datum[3]
  land.prism(top+Vector3.DOWN*34.,top,radius*.63,radius,Color.WHITE,19)
  for j in 13:
   var point0:=top+B.v3(Vector2.from_angle(TAU*j/13.)*radius*r(.798,1.),r(-.47,.18))
   land.prism(point0+Vector3.DOWN*r(16.,29.),point0,radius*.137,radius*r(.094,.237),Color.WHITE,8)
   if j%2==0:wood.cedar(point0,r(4.74,8.61),r(-PI,PI))
  if datum[0]==-10.61:
   archive.tower(top+Vector3(1.6,.0,1.1),PI-.316,.844)
   archive.gate(top+Vector3(2.25,-.46,4.18),PI-.315,.684)
  elif datum[0]==13.36:
   archive.tower(top+Vector3(-1.4,0.,-.7),PI+.181,.817)
  else:archive.fixture("wall",top,PI+.17,1.248,false)
 Art.mesh(self,land.form(),brush.weather.material("cliff"),Vector3.ZERO,false)
func _drift():
 var shape:=Art.Batch.new()
 var size:=.036
 var c:=Color("c25523")
 for i in 6:
  var a:=i*TAU/6.
  var b:=(i+1)*TAU/6.
  var p:=Vector3(cos(a),.18,sin(a)*.52)*size
  var q:=Vector3(cos(b),.18,sin(b)*.52)*size
  shape.face(p,q,Vector3.ZERO,c,Vector3.UP,null,Color("fb9639"))
 var mesh0:=shape.form()
 for i in 11:
  var leaf:=Art.mesh(self,mesh0,brush.paint,Vector3.ZERO,false)
  leaves.append([leaf,CENTER+Vector3(r(-3.14,1.94),.0,r(-4.13,-1.06)),r(.204,.446),r(-PI,PI)])
 for i in 29:
  var q:=CENTER+Vector3(r(-2.141,1.47),r(.476,2.826),r(-5.41,-.386))
  var radius:=r(.014,.044)
  var spark:=brush.light(self,q,radius,Color(1.,.712,.418,.598))
  pollen.append([spark,q,r(.28,.869),radius])
func aim(cam:Camera3D,t:float):
 cam.cull_mask=1|32
 cam.near=.042
 cam.far=269.
 cam.fov=27.48
 var d:=1.492+.069*(.5-.5*cos(t*.145))
 var orbit:=.042+.042*sin(t*.137)
 cam.position=CENTER+Vector3(orbit,1.648+.021*sin(t*.151),d)
 cam.rotation=Vector3(-.006+.006*sin(t*.19),.169+atan2(orbit,d),.0)
 camera_mark=cam.global_position
func tick(t:float):
 var dt:=clampf(t-previous,.0,.05) if previous>=0. else .0
 previous=t
 watcher.before_pose()
 hero.courier.budget.install(0)
 hero.tick(dt,t)
 # Pick up a sound in the harbour, meet the viewer's gaze and relax.
 var phase:=fposmod(t,19.43)
 var passing:=watcher.score.fleck(phase,4.816,7.317,.356)
 var to_ship:=watcher.score.fleck(phase,13.612,17.091,.477)
 var below:=watcher.score.fleck(phase,10.314,11.041,.266)
 var place:=camera_mark+Vector3(-.62*passing-.341*to_ship,.045+.177*passing-.233*below+.074*to_ship,.0)
 var feeling:=2 if passing>.01 else (1 if (phase>=.989 and phase<3.688) or phase>=11.177 and phase<12.354 else (3 if to_ship>.01 else 0))
 watcher.look(place,dt,feeling,.975)
 for leaf in leaves:
  var a:float=t*leaf[2]+leaf[3]
  leaf[0].position=leaf[1]+Vector3(.461*cos(a*.59),fposmod(-a,3.771)-.613,.22*sin(a*.45))
  leaf[0].rotation=Vector3(a*3.2,sin(a*2.),a*2.)
 for j in pollen.size():
  var q:Array=pollen[j]
  var a:float=t*q[2]+j*.57
  q[0].position=q[1]+Vector3(.31*sin(a),.245*sin(a*.79),.25*cos(a))
  q[0].scale=Vector3.ONE*q[3]*(.597+.397*sin(a*2.71))

