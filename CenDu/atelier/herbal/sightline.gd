## Sweep actual camera low angles across the stems. Only queries test copies.
extends SceneTree
const Border=preload("res://herbal/border.gd")
const Notes=preload("res://herbal/register.gd")
const J=preload("res://core/journey.gd")
const Third=preload("res://world/third_person.gd")
const Book=preload("res://core/book.gd")
const SIGNS=[.066,.217,.421,.681,.994,1.328,1.477,1.72,2.013]
const STANCES=[-.17,.139,.217,.299,.347,.48]
var field=Border.new()
var game=J.new(1)
var brush=Third.new()
var actor=game.players[0]
var camera=Camera3D.new()
var touches=0
var count=0
var sample_count:=0
var marks={}
var best={}
var stems=[]
var lens=false
var shift_wind=-1.
var faults=0
var rotatable=12
func bent(sample:Mesh,tr:Transform3D):
 # Read the same quantised wind weights as the field shader. Build test
 # acceleration geometry only in this harness, never attach any colliders.
 var arrays=sample.surface_get_arrays(0)
 var verts:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var coeff:PackedColorArray=arrays[Mesh.ARRAY_COLOR]
 var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
 var t=shift_wind+tr.origin.x*.743+tr.origin.z*.361
 for j in verts.size():
  var v=verts[j]
  var a=sin(t+v.dot(Vector3(.674,.791,.377)))
  var b=sin(2.*t+v.dot(Vector3(-.493,1.34,.705)))
  var c=sin(5.*t+v.dot(Vector3(1.021,4.892,-1.418)))
  verts[j]=v+Vector3(.064*a-.008*b+.009*c,.007*b+.002*c,.021*a+.014*b-.003*c)*(.931*coeff[j].a)
 var corners=PackedVector3Array()
 corners.resize(indices.size())
 for j in indices.size():corners[j]=verts[indices[j]]
 var m=TriangleMesh.new()
 m.create_from_faces(corners)
 return m
func prepare():
 root.add_child(field)
 field.setup(game.land,2,1)
 field.reserve([])
 root.add_child(brush)
 root.add_child(camera)
 brush.build(null,actor,camera,game)
 brush.amplitude=0.
 brush.bob_enabled=false
 var meshes={}
 for bed in field.rows:
  if not meshes.has(bed.kind):
   var sample=bed.layers[0].multimesh.mesh
   var mm=TriangleMesh.new()
   mm.create_from_faces(sample.get_faces())
   meshes[bed.kind]=mm
  var profile=Notes.BOUNDS[bed.kind]
  for i in bed.stems.size():
   var stem=bed.stems[i]
   var tr=stem.pose
   var high=tr.basis.y.length()*profile.y
   var width=maxf(tr.basis.x.length(),tr.basis.z.length())*profile.x
   var bounds=AABB(tr.origin-Vector3(width+.065,.071,width+.065),Vector3(2.*width+.13,high+.131,2.*width+.13))
   var tested=meshes[bed.kind] if shift_wind<.0 else bent(bed.layers[0].multimesh.mesh,tr)
   stems.append({"id":bed.id+"."+str(i),"kind":bed.kind,"mesh":tested,"tr":tr,"p":stem.p,"bounds":bounds,"high":high})
func lower(tr,eye):
 if not lens:return tr
 var space=eye-tr.origin
 var size=tr.basis.y.length()
 var cap=1.087*size
 var rise=smoothstep(.039,.167,-camera.basis.z.y)
 var distance=Vector2(space.x,space.z).length()
 var advance=maxf(0.,distance-.41*size)
 var low=maxf(.055,space.y-.047)
 var horizon=lerpf(low,.974,smoothstep(.0,4.07,advance))
 var middle=absf(camera.basis.x.dot(space))
 var band=1.-smoothstep(.289*size+.117,.701*size+.23,middle)
 var tuck=smoothstep(.0,.117,cap-horizon)
 var shift=(1.-smoothstep(1.245,2.24,distance))*rise*band*tuck*clampf(1.-horizon/cap,.0,.948)
 return Transform3D(tr.basis.scaled(Vector3.ONE*(1.-shift)),tr.origin)
func hit(stem,eta):
 if not stem.bounds.intersects_segment(camera.position,eta):return false
 var inv:Transform3D=lower(stem.tr,camera.position).affine_inverse()
 var from=inv*camera.position
 var toward=inv*eta
 sample_count+=1
 return not stem.mesh.intersect_segment(from.lerp(toward,.017),toward).is_empty()
func sweep(stem,pitch):
 var yaw=actor.yaw
 var point=actor.pos
 var r=Vector3(cos(yaw),0,sin(yaw))
 actor.pitch=pitch
 brush.reset()
 brush.tick(.016,31.745,1.778)
 var lens0:Vector3=camera.position
 if lens0.distance_squared_to(point)<3.89:return
 if lens0.distance_squared_to(stem.tr.origin)>10.:return
 count+=1
 var sum=0
 var upper=0
 var face=0
 var n=15
 for h in [1.02,1.184,1.349,1.483,1.627]:
  for d in [-.173,.0,.173]:
   var target=point+Vector3.UP*h+r*d
   if hit(stem,target):
    upper+=1 if h>=1.169 else 0
    face+=1 if h>=1.46 else 0
    sum+=1
 if not marks.has(str(pitch)):marks[str(pitch)]=[0,0,0,0,0,0,0]
 var stats=marks[str(pitch)]
 stats[0]+=1
 stats[1]+=1 if sum>0 else 0
 stats[2]+=sum
 stats[3]+=upper
 stats[4]+=face
 stats[5]+=int(sum>=5)
 stats[6]+=int(sum==n)
 if sum>0:touches+=1
 if not best.has(stem.kind) or best[stem.kind][0]<sum:
  best[stem.kind]=[sum,face,stem.id,str(lens0),[point.x,point.z,yaw,pitch]]
func inspect(stem,yaw,offset):
 var alg=Vector2(sin(yaw),-cos(yaw))
 var right=Vector2(cos(yaw),sin(yaw))
 var at=stem.p-right*(.433*(1.-offset/3.419))+alg*(3.318-offset)
 var h=game.land.height(at)
 if h<0. or absf(h-stem.tr.origin.y)>=.14:return
 if game.land.blocked(at,h,.331) or not Book.safe(game.land.material(at)):return
 actor.pos=Book.v3(at,h)
 actor.pitch=.0
 actor.yaw=yaw
 actor.body_yaw=yaw
 actor.stance=.0
 actor.grounded=true
 actor.lock=""
 actor.velocity=Vector2.ZERO
 for p in STANCES:sweep(stem,p)
func _initialize():run.call_deferred()
func run():
 var args=OS.get_cmdline_user_args()
 var out=args[0]+"/QA/"
 var tag="sight" if args.size()<2 else args[1]
 lens=args.size()>2 and args[2]=="lens"
 if args.size()>3:shift_wind=float(args[3])
 prepare()
 for stem in stems:
  for i in rotatable:
   var yaw=(i+.1623)*TAU/rotatable
   for distance in SIGNS:inspect(stem,yaw,distance)
 for key in best:print(key," ",best[key])
 print("Computed ",count," player angles ",sample_count," rays ",marks," folds ",touches)
 if lens:
  if marks["-0.17"][2]!=0:faults+=1
  for p in marks:
   if marks[p][6]>0:faults+=1
 var file=FileAccess.open(out+tag+".json",FileAccess.WRITE)
 file.store_string(JSON.stringify({"visits":marks,"worst":best,"wind":shift_wind,"lens":lens,"casts":sample_count,"count":count,"touches":touches}," "))
 file.close()
 field.free()
 brush.free()
 camera.free()
 quit(faults)

