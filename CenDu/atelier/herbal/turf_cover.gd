## Query a copy of the real planted grass. No collision is installed in game.
## Each tuft gets a small, temporary triangle tree only if a sightline crosses it.
extends SceneTree
const Art=preload("res://world/brush.gd")
const Garden=preload("res://world/garden.gd")
const Third=preload("res://world/third_person.gd")
const B=preload("res://core/book.gd")
const J=preload("res://core/journey.gd")
const GRASS=preload("res://nature/grass.gdshader")
const ANGLES=[-.221,.063,.176,.242,.29,.316,.339,.398,.459]
var sim=J.new(1)
var actor=sim.players[0]
var scene=Garden.new()
var camera=Camera3D.new()
var boom=Third.new()
var frames:=0
var tests:=0
var faults:=0
var sids={}
var bins={}
var mesh_cache={}
var table={}
var before_after={}
var raw=[]
func placed(key,mesh,poses):
 if not key.begins_with("grass_"):return
 # The headless dummy server does not store per-instance GPU transforms.
 raw.append([mesh,poses.duplicate()])
var time=3.92
var num=0
func cell(p):return Vector2i(floori(p.x*.5),floori(p.z*.5))
func guard(value,reason):
 tests+=1
 if not value:
  if faults<8:printerr("FAIL ",reason)
  faults+=1
func setup():
 root.add_child(scene)
 root.add_child(boom)
 root.add_child(camera)
 scene.woods.grove.placed.connect(placed)
 scene.build(Art.new(),sim,2)
 boom.build(null,actor,camera,sim)
 boom.amplitude=.0
 boom.bob_enabled=false
 var n=0
 for batch in raw:
  var mesh=batch[0]
  n+=1
  if not mesh_cache.has(mesh):
   var src=mesh.surface_get_arrays(0)
   mesh_cache[mesh]=[src[Mesh.ARRAY_VERTEX],src[Mesh.ARRAY_INDEX],src[Mesh.ARRAY_COLOR]]
  for tr in batch[1]:
   var high=(tr*mesh.get_aabb()).end.y
   var scale=tr.basis.y.length()
   var collider=(tr*mesh.get_aabb()).grow(.08)
   var sample={"tr":tr,"inv":tr.affine_inverse(),"bound":collider,"scale":scale,"mesh":mesh,"tri":null,"p":tr.origin,"height":high-tr.origin.y}
   var bin=cell(tr.origin)
   if not bins.has(bin):bins[bin]=[]
   bins[bin].append(sample)
   num+=1
   if sample.height>=.345:
    if not sids.has(bin) or sids[bin].height<sample.height:sids[bin]=sample
 print(n," batches, ",num," tufts in ",bins.size()," bins, ",sids.size()," representative tall Tufts")
 guard(num>100 and bins.size()>100,"grass captured")
 guard(mesh_cache.size()==3,"three variants")
func bake(g):
 if g.tri!=null:return g.tri
 var arrays=mesh_cache[g.mesh]
 var v:PackedVector3Array=arrays[0].duplicate()
 var i:PackedInt32Array=arrays[1]
 var c:PackedColorArray=arrays[2]
 for j in v.size():
  var p=g.tr*v[j]
  var phase=sin(.48*p.x+.846*p.z+.271*p.y+time*1.912)
  var wind=.037*c[j].b*c[j].b*(phase+.24*sin(time*3.01+p.z*3.192+p.x))
  v[j]+=Vector3(.64,.159,-.64)*wind
 var m=TriangleMesh.new()
 var faces=PackedVector3Array()
 faces.resize(i.size())
 for k in i.size():faces[k]=v[i[k]]
 m.create_from_faces(faces)
 g.tri=m
 return m
func lower(g):
 var tilt=-camera.basis.z.y
 if tilt<=.097:return 1.
 var eye=camera.position-g.p
 var range2=eye.x*eye.x+eye.z*eye.z
 if range2>=3.4969 or eye.y>=1.074:return 1.
 var size=g.scale
 var dist=sqrt(range2)
 var along=maxf(0.,dist-.332*size)
 var room=maxf(.073,eye.y-.061+.214*along)
 var ratio=clampf(room/maxf(.074,.646*size),.113,1.)
 var across=absf(eye.dot(camera.basis.x))
 var aisle=1.-smoothstep(.193*size+.127,.416*size+.261,across)
 var fade=(1.-smoothstep(.864,1.87,dist))*(1.-smoothstep(.861,1.074,eye.y))
 return lerpf(1.,ratio,aisle*fade*smoothstep(.097,.242,tilt))
func gather():
 var here=camera.position
 var central=cell(here)
 var list=[]
 for x in range(-2,3):
  for z in range(-2,3):
   var bin=central+Vector2i(x,z)
   for g in bins.get(bin,[]):
    var d=here.distance_squared_to(g.p)
    if d>11.43:continue
    var ratio=lower(g)
    if -camera.basis.z.y<=.097:
     guard(ratio==1.,"daily lens")
    if d>5.43:guard(ratio==1.,"out of band")
    if ratio!=1.:guard(ratio>.106 and ratio<=1.,"root remains upright")
    if g.bound.end.y<minf(actor.pos.y+.712,here.y)-.022:continue
    # The crosshair is nowhere near a tuft perpendicular to the optical axis.
    if absf((g.p-here).dot(camera.basis.x))>g.bound.size.length()*.5+.77:continue
    list.append([g,ratio])
 return list
func hit(list,from,to):
 var raw=false
 var safe=false
 for pair in list:
  var g=pair[0]
  var v=pair[1]
  if not g.bound.intersects_segment(from,to):continue
  var a=g.inv*from
  var b=g.inv*to
  var tree=bake(g)
  var intersects=not tree.intersect_segment(a,b).is_empty()
  raw=raw or intersects
  if v==1.:safe=safe or intersects
  elif not safe:
   a.y/=v
   b.y/=v
   safe=not tree.intersect_segment(a,b).is_empty()
  if raw and safe:break
 return [int(raw),int(safe)]
func inspect(label,pitch):
 actor.pitch=pitch
 actor.grounded=true
 actor.velocity=Vector2.ZERO
 actor.lock=""
 boom.reset()
 boom.tick(.016,18.234,1.778)
 var eye=camera.position
 if actor.pos.distance_squared_to(eye)<1.223:return
 frames+=1
 var list=gather()
 var tag="daily" if pitch<=.081 else "tilt"
 if not table.has(tag):table[tag]=[0,0,0,0,0,0,0]
 var sums=table[tag]
 sums[0]+=1
 var all0=0
 var all1=0
 for h in [.719,.926,1.12,1.269,1.424,1.584,1.727]:
  for w in [-.164,.0,.164]:
   var head=actor.pos+Vector3.UP*h+camera.basis.x*w
   var row=hit(list,eye.lerp(head,.019),head)
   sums[1]+=row[0]
   sums[2]+=row[1]
   if h>=1.1:
    sums[3]+=row[0]
    sums[4]+=row[1]
   all0+=row[0]
   all1+=row[1]
 sums[5]+=int(all0>=5)
 sums[6]+=int(all1>=5)
 if all0>0 and (not before_after.has(label) or before_after[label][0]<all0):
  before_after[label]=[all0,all1,actor.pos.x,actor.pos.z,actor.yaw,pitch]
func mark(label,stem,yaw,along,poses):
 var right=Vector2(cos(yaw),sin(yaw))
 var axis=Vector2(sin(yaw),-cos(yaw))
 var p=stem-right*(.433*(1.-along/3.334))+axis*(3.341-along)
 var h=sim.land.height(p)
 if h<0. or sim.land.blocked(p,h,.329) or not B.safe(sim.land.material(p)):return
 actor.pos=B.v3(p,h)
 actor.yaw=yaw
 actor.body_yaw=yaw
 for pitch in poses:inspect(label,pitch)
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 if args.size()>2:time=float(args[2])
 setup()
 for j in range(27):mark("rise",Vector2(-2.671,26.413),.08498,lerpf(-.25,2.94,float(j)/26.),[.345])
 var limit=0
 for g in sids.values():
  var a=limit*2.23947+.027
  var label=sim.land.region(B.flat(g.p))
  for d in [.083,.386,.783]:
   mark(label,B.flat(g.p),a,d,ANGLES)
  limit+=1
  if limit>=192:break
 print("Basis ",time," with ",frames," third-person views, ",table," ",before_after)
 guard(table.daily[1]==table.daily[2] and table.daily[5]==table.daily[6],"daily unchanged")
 guard(table.tilt[1]>0,"exposure")
 guard(table.tilt[3]>table.tilt[4]*4,"reduced obstruction")
 guard(table.tilt[5]>table.tilt[6],"broad hits")
 var stats={"paired":table,"cases":before_after,"views":frames,"time":time,"checks":tests}
 var file=FileAccess.open(args[0]+"/QA/"+args[1]+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify(stats," "))
 file.close()
 print("Grass clearance ",tests," checks, ",faults," faults")
 scene.free()
 boom.free()
 camera.free()
 quit(faults)

