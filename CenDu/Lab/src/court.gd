extends Node3D
const TARGETS=[Vector3(0,0,-1.375),Vector3(5.18,0,1.43),Vector3(-4.238,0,4.68),Vector3(-5.25,0,-3.88),Vector3(1.81,0,6.11)]
const UP=Vector3.UP
var rng=RandomNumberGenerator.new()
var materials={}
var gongs=[]
var leafset
var leaves=[]
var seeds=[]
var fallen:=PackedVector3Array()
var angles:=PackedFloat32Array()
var sizes:=PackedFloat32Array()
var flutter={}
var last_foot=Vector3.ZERO
const AIR_COUNT=103
const GROUND_COUNT=287
var spark_mat=StandardMaterial3D.new()
func paint(ink,metal=.0,rough=.699):
 var id=[ink,metal,rough]
 if not materials.has(id):
  var m=StandardMaterial3D.new()
  m.albedo_color=Color(ink)
  m.metallic=metal;m.roughness=rough
  materials[id]=m
 return materials[id]
func mount(parent,geo,pos,mat=null):
 var obj=MeshInstance3D.new()
 obj.mesh=geo;obj.position=pos
 if mat:obj.material_override=mat
 parent.add_child(obj)
 return obj
func block(size):
 var g=BoxMesh.new();g.size=size
 return g
func instances(mesh:Mesh,mat,n):
 var mm=MultiMesh.new()
 mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=mesh;mm.instance_count=n
 var node=MultiMeshInstance3D.new();node.multimesh=mm
 if mat:node.material_override=mat
 add_child(node)
 return mm
const Masonry=preload("res://nature/masonry.gd")
const Grove=preload("res://nature/grove.gd")
const Architecture=preload("res://nature/architecture.gd")
const Highlands=preload("res://nature/highlands.gd")
const MountainAir=preload("res://nature/air.gd")
const Beacons=preload("res://nature/beacons.gd")
const Sunbeams=preload("res://nature/sunbeams.gd")
const GATE=.149
const RAIL=9.92
var grove=Grove.new()
var temple=Architecture.new()
var air=MountainAir.new()
var lights=Beacons.new()
var horizon=Highlands.new()
var beams=Sunbeams.new()
func out(a):
 return Vector3(sin(a),0.,cos(a))
func side(a):
 return Vector3(cos(a),0.,-sin(a))
func dice(lo,hi):
 return rng.randf_range(lo,hi)
func plaza():
 var m=ShaderMaterial.new()
 m.shader=preload("res://nature/court_floor.gdshader")
 var sockets=PackedVector2Array()
 for pos in TARGETS:sockets.append(Vector2(pos.x,pos.z))
 m.set_shader_parameter("sockets",sockets)
 var paving="res://nature/monastery_stone_floor/monastery_stone_floor_"
 for suffix in ["diff","arm","nor","height"]:
  var id="nor_gl" if suffix=="nor" else "disp" if suffix=="height" else suffix
  m.set_shader_parameter("paving_"+suffix,load(paving+id+"_2k.jpg"))
 Masonry.maps(m,"mossy_cobblestone","cobble")
 Masonry.maps(m,"forest_ground_04","ground")
 var floor0=PlaneMesh.new();floor0.size=Vector2(52.,52.)
 floor0.subdivide_width=87;floor0.subdivide_depth=87
 var obj=mount(self,floor0,Vector3.ZERO,m)
 obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 obj.extra_cull_margin=6.
func marker(slot,a,r,y=.0,size=1.,yaw=.0):
 var p=out(a)*r+UP*y
 temple.fixture(slot,p,a+yaw,size)
 # Attach each root to its actual coping so a moved wall carries its foliage.
 if slot=="wall":
  var x=sin(8.371*a)*1.292
  var scale0=1.267+.224*sin(a*4.41)
  var ledge=p+(UP*3.491+side(a+yaw)*x-out(a+yaw)*1.038)*size
  grove.vine(ledge,scale0*size,a+yaw,0)
  grove.vine(ledge+side(a+yaw)*.937,scale0*.792*size,a+yaw,1)
 if slot=="ruin":
  for mark in [Vector2(-2.061,1.79),Vector2(.214,1.086)]:
   var ledge=p+(UP*mark.y+side(a+yaw)*mark.x-out(a+yaw)*.64)*size
   grove.vine(ledge,.836*size,a+yaw,1)
 if slot=="lamp":lights.flare(p+UP*1.371*size,1.83*size)
 if slot=="brazier":
  lights.flare(p+UP*1.624*size,2.471*size,true)
  lights.firelight(p+UP*1.421*size,.833,2.872*size)
func monastery():
 var gate_size=.949
 var gate_pos=out(GATE)*15.53
 temple.gate(gate_pos,GATE,gate_size)
 for signum in [-1.,1.]:
  var s=side(GATE)*signum
  for light in [Vector3(1.587,4.331,-1.861),Vector3(3.487,4.172,-1.662)]:
   var p=gate_pos+(light.x*s+UP*light.y+out(GATE)*light.z)*gate_size
   lights.flare(p,2.461)
   if light.x<2.:lights.firelight(p-out(GATE)*.04,.731,2.48)
  marker("brazier",GATE+.268*signum,13.259,.911,.82)
  marker("banner",GATE+.524*signum,13.502,-.04,1.,signum*.22)
  marker("lamp",GATE+.499*signum,11.496,.0,.893,signum*-.264)
 var gallery=1.197
 var g=out(gallery)*18.681-UP*.097
 temple.passage(g,gallery,1.03)
 for x in [-5.173,-2.486,2.486,5.173]:
  lights.flare(g+side(gallery)*x+UP*3.716-out(gallery)*1.421,2.177)
 # The visible pass is behind the trees and the broken eastern wall.
 temple.tower(out(1.087)*40.28-UP*2.371,1.357,.561,false,true)
 temple.tower(out(-2.419)*34.36-UP*4.56,-2.794,.889,false,true)
 for j in 20:
  var a=GATE+j*TAU/20.
  if j in [3,8,12,13,17]:
   for k in 6:
    var s=dice(.481,.818)
    var pos=out(a+float(k-3)*.047)*dice(10.646,11.148)-UP*dice(.07,.236)
    grove.rock(pos,Vector3(s,dice(.59,1.18),s),dice(.0,TAU))
  else:marker("barrier" if j==0 else "rail",a,RAIL)
 # An intact parapet by the gate. Slipped masonry leads up to an old prayer altar.
 for q in [[.716,17.78,-.44,1.],[-.422,17.91,-.34,1.],[-.744,17.71,-.544,1.],[-1.09,17.161,-1.027,.979],
   [-1.435,16.917,-.52,.977],[-1.771,17.063,-.197,1.076],[-2.105,17.364,-.661,1.],
   [2.194,18.251,-.831,1.],[2.503,18.461,-.321,1.],[2.831,18.261,-.739,1.]]:
  marker("wall",q[0],q[1],q[2],q[3])
 for a in [1.894,3.124,-2.41,-2.757]:
  marker("ruin",a,17.623,-.126,1.,dice(-.136,.151))
 for i in 3:
  var a=-1.526+(i-1)*.138
  marker("stela",a,14.408,.0,1.448 if i==1 else .971)
 for a in [-1.281,-1.826]:
  marker("brazier",a,12.726,-.047)
  marker("banner",a+(.084 if a> -1.5 else -.091),15.627,-.114,.936)
 for a in [1.746,2.807,-2.634]:
  marker("banner",a,13.216,-.061,dice(.88,1.04),dice(-.42,.44))
 for a in [.907,1.647,2.427,3.061,-2.924,-2.24,-1.036,-.581]:
  marker("lamp",a,12.743,-.011,dice(.869,1.08))
 temple.build();lights.build()
func creepers():
 var gate_pos=out(GATE)*15.53
 for x in [-7.207,-6.631,-4.747,5.341,7.418]:
  var tip=gate_pos+side(GATE)*x+UP*4.367-out(GATE)*1.547
  grove.vine(tip,Vector3(1.14,.817 if x<.0 else 1.21,.86),GATE,0 if x<.0 else 1)
 for j in [1,2,4,5,7,10,11,14,15,16,18,19]:
  var a=GATE+j*TAU/20.+.063
  grove.vine(out(a)*(RAIL-.143)+UP*.807,.484,a,j%2)
func forest():
 # Anchors frame the gate and open mountain views. Keep branch roots and all
 # tall objects clear of the playable disk and the shoulder-camera corridor.
 for t in [[.816,12.911,10.846,2.437],[1.573,13.184,13.84,.792],
  [2.391,14.256,10.381,2.957],[-2.945,13.581,12.147,5.389],
  [-2.019,13.503,9.831,5.316],[-.684,12.801,11.172,1.893]]:
  grove.ash(out(t[0])*t[1]-UP*.052,t[2],t[3])
  for j in 3:
   var angle=t[0]+dice(-.479,.477)
   var pos=out(angle)*dice(7.5,9.06)+UP*.004
   grove.leaves(pos,1.84,rng.randi_range(4,8),dice(.774,1.237),true)
 for t in [[.719,14.761,13.411],[1.395,14.144,14.377],[1.879,13.971,10.639],[1.927,14.747,14.58],
  [2.744,13.201,14.91],[3.175,13.163,11.82],[-2.572,14.323,12.714],[-2.338,12.94,14.296],
  [-1.158,13.961,14.58],[-.797,14.164,12.719],[-.426,13.551,12.427]]:
  grove.pine(out(t[0])*t[1]-UP*.071,t[2],dice(.0,TAU))
 grove.cast=false
 for j in 38:
  var a=(j+dice(-.49,.51))*TAU/38.
  if absf(angle_difference(a,1.148))<.293:continue
  if absf(angle_difference(a,-2.442))<.191:continue
  if absf(angle_difference(a,GATE))<.256:continue
  var r=dice(18.97,28.397)
  var y=-.376-smoothstep(17.,25.,r)*6.348
  var p=out(a)*r+UP*y
  var h=dice(9.864,17.873)
  var yaw=dice(.0,TAU)
  if j%6==0:grove.ash(p,h*.827,yaw)
  elif j%3==1:grove.cedar(p,h,yaw)
  else:grove.pine(p,h,yaw)
 grove.cast=true
 for j in 66:
  var a=(j+dice(-.421,.409))*TAU/66.
  if absf(angle_difference(a,GATE))<.434 or absf(angle_difference(a,1.177))<.124:continue
  var r=dice(12.63,17.621)
  var size=dice(.726,2.165)
  if absf(angle_difference(a,-1.538))<.31:r=16.084
  var p=out(a)*r
  grove.rock(p-UP*dice(.1,.361),Vector3(size,dice(.54,2.143),size*.884),dice(.0,TAU))
  if j%6==2:grove.stump(out(a)*dice(11.538,12.484)-UP*.034,dice(.81,1.381),a)
 for j in 99:
  var a=(j+rng.randf())*TAU/99.
  if absf(angle_difference(a,GATE))<.394:continue
  var p=out(a)*dice(10.157,11.968)
  if j%3==1:grove.rock(p+out(a)*.429-UP*.06,dice(.281,.733),a)
  if j%2:grove.fern(p-UP*.021,dice(1.439,2.635),a)
  grove.grass(p,.722,7,dice(1.14,1.638))
  if j%4==0:grove.fern(out(a+.031)*9.541,dice(.73,1.189),a)
 for j in 61:
  var a=(j+rng.randf())*TAU/61.
  var p=out(a)*dice(9.123,9.641)
  grove.grass(p,.411,3,dice(.418,.844))
  grove.leaves(p+UP*.006,.68,3,dice(.84,1.231),true)
 for j in 20:
  var p=out(dice(.0,TAU))*dice(6.926,8.683)
  grove.grass(p,.31,3,dice(.18,.392))
 for where in TARGETS:
  var corner=where+Vector3(.239,.005,.126)
  grove.leaves(corner,.577,4,.988,false)
  grove.leaves(corner,.876,2,.886,false)
 for j in 71:
  var a=dice(.0,TAU)
  var p=out(a)*sqrt(rng.randf())*9.11
  grove.leaves(p+UP*.006,.73,3,dice(.63,1.091),false)
 creepers()
 grove.build()
func landscape():
 add_child(air);air.morning()
 add_child(grove);grove.initialize(125174);grove.cell_size=31.
 add_child(temple)
 add_child(lights)
 add_child(horizon);horizon.valley()
 plaza();monastery();forest()
 add_child(beams)
 beams.initialize(air.SOLAR)
 beams.bundle(Vector3(1.538,.0,1.947),10.49,.897)
 beams.bundle(Vector3(-4.412,.0,4.07),13.48,.716)
 beams.bundle(Vector3(5.709,.0,-3.236),8.71,.74)
 beams.bundle(Vector3(-1.512,.0,-6.177),10.33,.591)
 beams.bundle(Vector3(8.413,.0,4.218),8.811,.436)
 beams.build(.165)

func ring(parent,r,rim,depth,mat):
 var loop=TorusMesh.new()
 loop.inner_radius=r-rim;loop.outer_radius=r+rim
 loop.rings=48;loop.ring_segments=8
 var tor=mount(parent,loop,Vector3(0,0,depth),mat)
 tor.rotation.x=PI/2.
func bell_metal():
 var m=ShaderMaterial.new()
 m.shader=preload("res://nature/bronze.gdshader")
 Masonry.maps(m,"lichen_rock","patina")
 return m
func gong(pos):
 var root=Node3D.new()
 add_child(root)
 root.position=pos
 var pivot=Node3D.new()
 pivot.position=UP*.418;root.add_child(pivot)
 var disc=Node3D.new()
 pivot.add_child(disc);disc.position=UP*.742
 root.rotation.y=PI if pos==TARGETS[0] else atan2(-pos.x,-pos.z)
 var anchors={"base":root,"neck":pivot,"face":disc}
 var metal=bell_metal()
 temple.catalog("gong")
 for label in temple.collections.gong:
  var source=temple.samples[label]
  var host=anchors[label.get_slice("_",0)]
  var surface=metal if source[1]=="bronze" else temple.finish(source[1])
  var part=mount(host,source[0],Vector3.ZERO,surface)
  part.name=label
 var halo=paint("fdcf79",0.,.369).duplicate()
 halo.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 halo.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 halo.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 ring(disc,.509,.012,0.,halo)
 var pulse=disc.get_child(-1)
 pulse.hide()
 gongs.append({"root":root,"pivot":pivot,"disc":disc,"metal":metal,"pulse":pulse,"halo":halo,"time":0.,"scale":1.})

func spark_burst(pos,force):
 var burst=CPUParticles3D.new()
 var obj=block(Vector3(.012,.012,.111))
 obj.material=spark_mat
 burst.mesh=obj
 burst.lifetime=.274*force
 burst.explosiveness=.981
 burst.emission_shape=CPUParticles3D.EMISSION_SHAPE_SPHERE
 burst.emission_sphere_radius=.064
 burst.amount=roundi(27.*force)
 burst.one_shot=true
 burst.randomness=.517
 burst.initial_velocity_min=1.52
 burst.initial_velocity_max=4.23*force
 burst.gravity=Vector3(0,-6.,0)
 burst.spread=167.
 burst.direction=Vector3.UP
 burst.scale_amount_min=.38;burst.scale_amount_max=1.15
 burst.angle_min=0.;burst.angle_max=360.
 burst.angular_velocity_min=-263.;burst.angular_velocity_max=273.
 burst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var gradient=Gradient.new()
 gradient.add_point(.21,Color("fffac2"))
 gradient.colors=PackedColorArray([Color("ffda8a"),Color("fffada"),Color("ed873100")])
 burst.color_ramp=gradient
 add_child(burst)
 burst.global_position=pos
 burst.finished.connect(burst.queue_free)
 burst.emitting=true
func contact(g,where,force):
 g.time=.79
 g.scale=force
 g.metal.set_shader_parameter("strike",3.84*force)
 g.pulse.show()
 spark_burst(where,force)
 gust(g.root.position,Vector3.ZERO,force*.937,.977+force*.336)
func silk():
 # A creased leaf with an authored atlas region. Tilt its two halves into
 # the airflow so their highlights roll over independently as it tumbles.
 var leaf=SurfaceTool.new()
 leaf.begin(Mesh.PRIMITIVE_TRIANGLES)
 var uv=[Vector2(.351,.402),Vector2(.424,.402),Vector2(.5,.402),Vector2(.5,.018),Vector2(.424,.018),Vector2(.351,.018)]
 for index in [0,1,4,0,4,5,1,2,3,1,3,4]:
  var q=uv[index]
  var x=(q.x-.425)*.365
  leaf.set_uv(q)
  leaf.set_normal(Vector3(x*7.,0.,1.).normalized())
  leaf.set_color(Color(1.,.81,.0,1.))
  leaf.add_vertex(Vector3(x,(.21-q.y)*.291,absf(x)*.216))
 leaf.generate_tangents()
 leafset=instances(leaf.commit(),grove.typed("litter"),AIR_COUNT+GROUND_COUNT)
 for i in AIR_COUNT:
  leaves.append(Vector3(rng.randf_range(-12.,12.),rng.randf_range(-1.,10.),rng.randf_range(-12.,12.)))
  seeds.append(rng.randf_range(.542,1.789))
 for i in GROUND_COUNT:
  var p=out(dice(.0,TAU))*sqrt(rng.randf())*9.333
  if i<65:p=TARGETS[i%TARGETS.size()]+out(dice(.0,TAU))*dice(.367,1.146)
  p.y=.012
  fallen.append(p);angles.append(dice(.0,TAU));sizes.append(dice(.47,1.178))
  settle(i)
func settle(i):
 var orient=Basis(UP,angles[i])*Basis(Vector3.RIGHT,.5*PI)
 leafset.set_instance_transform(AIR_COUNT+i,Transform3D(orient.scaled(Vector3.ONE*sizes[i]),fallen[i]))
func gust(origin:Vector3,wind:Vector3,power:float,radius:float):
 for i in fallen.size():
  var delta=fallen[i]-origin
  if delta.length_squared()>radius*radius or i in flutter:continue
  var scale0=power*(1.-.528*delta.length()/radius)
  var lift=UP*dice(.763,1.527)*scale0
  var drift=wind*.229+(delta.normalized()*dice(.364,.892)+out(angles[i])*.363)*scale0
  flutter[i]=[lift+drift,.0,dice(-8.641,8.716)]
func rustle(dt,time,actor,grounded):
 if time<=.0 or dt>.21:last_foot=actor
 var velocity=(actor-last_foot)/maxf(dt,.001)
 last_foot=actor
 var speed=velocity.length()
 if speed>1.291 and grounded:gust(actor,velocity,clampf(speed*.279,.36,1.366),.361+.061*speed)
 for i in flutter.keys():
  var data=flutter[i]
  var p=fallen[i]
  var v=data[0]
  v*=exp(-2.483*dt)
  v.y-=3.181*dt
  p+=v*dt
  data[0]=v;data[1]+=dt
  if p.y<=.011:
   p.y=.012
   fallen[i]=p
   angles[i]+=data[2]*data[1]
   settle(i)
   flutter.erase(i)
  else:
   fallen[i]=p
   var spin=angles[i]+data[2]*data[1]
   var tilt=.5*PI+sin(data[1]*11.897)*minf(1.,p.y*8.)
   var orient=Basis(UP,spin)*Basis(Vector3.RIGHT,tilt)
   leafset.set_instance_transform(AIR_COUNT+i,Transform3D(orient.scaled(Vector3.ONE*sizes[i]),p))
func setup():
 rng.seed=5308
 spark_mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 spark_mat.vertex_color_use_as_albedo=true
 spark_mat.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 spark_mat.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 landscape()
 for p in TARGETS:gong(p)
 silk()
func update(dt,time,cam,actor,grounded=true):
 lights.advance(time)
 rustle(dt,time,actor,grounded)
 var eye=Vector2(cam.x,cam.z)
 var hero=Vector2(actor.x,actor.z)
 for i in leaves.size():
  var f=seeds[i]
  var q=leaves[i]
  q.x=wrapf(q.x+dt*f*.737,-12.,12.)
  q.y=wrapf(q.y-dt*.427*f,-.6,10.)
  q.z=wrapf(q.z+dt*(.357+f*.193),-12.,12.)
  leaves[i]=q
  var shrink=smoothstep(.729,2.188,q.distance_to(cam))
  var matrix=Basis.from_euler(Vector3(i+time*1.705*f,i+.837*time,i+time*1.571*f)).scaled(Vector3.ONE*sqrt(f)*maxf(.001,shrink))
  leafset.set_instance_transform(i,Transform3D(matrix,q+Vector3(.159*cos(i+time*f),.043*cos(i+time*1.4),.084*sin(time*.917+i))))
 for g in gongs:
  var o=g.root.position
  var cen=Vector2(o.x,o.z)
  var dist=Geometry2D.get_closest_point_to_segment(cen,hero,eye).distance_to(cen)
  var between=(cen-hero).dot(eye-hero)>.03
  var obscure=between and dist<.665
  g.root.visible=not obscure
  if g.time>0.:
   g.time=maxf(.0,g.time-dt)
   var t=.79-g.time
   g.pivot.rotation.x=-sin(29.*t)*.509*g.scale*exp(-6.93*t)
   g.metal.set_shader_parameter("strike",3.84*g.scale*exp(-19.7*t))
   g.pulse.scale=Vector3.ONE*(1.+t*2.29)
   g.halo.albedo_color=Color(1.,.81,.493,maxf(0.,1.-t*2.837))
   if g.time==0.:
    g.pivot.rotation.x=0.;g.metal.set_shader_parameter("strike",.0);g.pulse.hide()

