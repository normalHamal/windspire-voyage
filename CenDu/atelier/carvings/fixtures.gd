## Compare geometry and simulation, including the whole 6 m gate travel,
## ember sockets and the eastern fort. Never opens a player save slot.
## Requires a rendering device. The headless dummy renderer returns identity
## for every MultiMesh transform even when the submitted poses differ.
extends SceneTree
const J=preload("res://core/journey.gd")
const A=J.Atlas
const Garden=preload("res://world/garden.gd")
const Fort=preload("res://world/citadel.gd")
const Art=preload("res://world/brush.gd")
var checks=0
var errors=0
var old=false
var game=J.new(4)
var art=Art.new()
var model=Garden.new()
var logbook={}

func check(ok,note):
 checks+=1
 if not ok:
  if errors<14:print("FAIL ",note)
  errors+=1

func record(key,value):
 if old:logbook[key]=value
 else:check(logbook[key]==value,key)

func _initialize():measure.call_deferred()
func measure():
 var args=OS.get_cmdline_user_args()
 if args.size()!=2 or not args[0] in ["capture","compare"]:
  quit(2)
  return
 old=args[0]=="capture"
 if not old:
  var f=FileAccess.open(args[1],FileAccess.READ)
  logbook=f.get_var()
  f.close()
 root.add_child(model)
 model.add_child(model.woods)
 model.woods.add_child(model.woods.grove)
 model.brush=art
 model.sim=game
 model.land=game.land
 model.group=Art.group(model,"Fixture")
 model.rng.seed=2347169
 road()
 stacks()
 locks()
 courts(0)
 courts(2)
 if old:
  var f=FileAccess.open(args[1],FileAccess.WRITE)
  f.store_var(logbook)
  f.close()
 print("Fixture tables ",logbook.size()," tests ",checks," failures ",errors)
 model.free()
 quit(1 if errors else 0)

func road():
 var a=game.land
 for t in ["props","spans","walls","hazards","fixtures","machines","overheads","barrier","townsfolk","castles"]:
  record(t,a.get(t).duplicate(true))
 var runs=0
 var count=0
 var index=0
 for d in a.spans:
  model.planks=Art.Batch.new()
  model.slabs=Art.Batch.new()
  model.rough={"stone":Art.Batch.new()}
  model._crossing(d)
  var name="deck"+str(index)
  var wood=d.k=="wood"
  var deck=model.planks if wood else model.slabs
  if not model.rough.stone.verts.is_empty():deck=model.rough.stone
  var n=ceili(d.length/(.375 if wood else .536))
  # One slab has 24 corners. Wooden planks also include two triangular
  # scratches and the two six-sided nails before any upright is added.
  var verts=n*(150 if wood else 24)
  var inds=n*(186 if wood else 36)
  check(deck.verts.size()>=verts,name+" surface length")
  record(name+"_vertices",deck.verts.slice(0,verts))
  record(name+"_normals",deck.normals.slice(0,verts))
  record(name+"_colors",deck.colors.slice(0,verts))
  record(name+"_faces",deck.indices.slice(0,inds))
  record(name+"_uv",deck.uvs.slice(0,verts))
  record(name+"_noise",model.rng.state)
  # Retain the complete east-side rails that feed the DCC fort archive.
  if index>=5:
   record(name+"_grip",[model.planks.verts,model.planks.indices,model.planks.colors])
  elif not old:
   var rail=model.group.get_node("Rail_"+d.id)
   var mm:MultiMesh=rail.multimesh
   check(mm.instance_count==d.rail,"rail side count "+d.id)
   check(mm.mesh.get_surface_count()==1,"one hardware batch")
   runs+=1
   for j in mm.instance_count:
    var q=mm.get_instance_transform(j)
    var side=-1. if j==0 else 1.
    var right=J.B.v3(Vector2(-d.axis.y,d.axis.x))*side
    var expected=d.a+right*(d.w*.5-.088)
    check(q.origin.is_equal_approx(expected),"upright origin")
    check(q.basis.x.is_equal_approx(J.B.v3(d.axis)),"run direction")
    check(q.basis.y==Vector3.UP,"post vertical")
    check(q.basis.determinant()>.9999,"handedness")
    var box=mm.mesh.get_aabb()
    var bound=.303 if not wood else .131
    check(box.position.z>=-bound and box.end.z<=bound,"lateral envelope")
    check(box.end.y-(d.b.y-d.a.y)<=(1.061 if wood else 1.341),"tip clearance")
    count+=1
  var contact=[]
  for i in 101:
   var foot=d.a.lerp(d.b,i*.01)
   for j in range(-12,13):
    var p=J.B.flat(foot)+Vector2(-d.axis.y,d.axis.x)*d.w*(j*.05)
    var h=a.height(p)
    contact.append([h,a.material(p),a.passable(p,foot.y,.33,true),a.blocked(p,foot.y,.33),a.blocked(p,foot.y+.64,.125,true)])
  if not old:
   var sample=logbook[name+"_contact"]
   for j in contact.size():check(contact[j]==sample[j],name+" passability "+str(j))
  else:record(name+"_contact",contact)
  index+=1
 if not old:check(runs==5 and count==9,"five spans, nine sides")
 print("Inspected ",index," decks and ",count," new sides")

func stacks():
 var poses=[]
 for d in game.land.props:
  if d.k!="stack":continue
  var hold=model._prop(model.group,d.k,d.pos,d.angle,d.size,true)
  poses.append(hold.global_transform)
  check(hold.global_position==d.pos,"furnace centre")
  if not old:
   var body:MeshInstance3D=hold.get_node("body")
   var b=body.get_aabb()
   check(hold.get_child_count()==1 and body.mesh.get_surface_count()==1,"single draw furnace")
   check(body.transform.is_equal_approx(Transform3D.IDENTITY),"origin")
   check(b.position.y>=-.9 and b.end.y<=7.62018 and b.size.x<3.649 and b.size.z<2.435,"flue envelope")
   var source=Vector3(34.682,10.13,-10.488) if poses.size()==1 else Vector3(40.544,8.067,5.991)
   var plume=hold.to_local(source)
   check(absf(plume.x)+absf(plume.z)<.001 and absf(plume.y-b.end.y)<.27,"flue connects to smoke")
  print("Flue ",poses.size()," base ",hold.global_position," scale ",hold.scale)
  hold.free()
 check(poses.size()==2,"two furnace bases")
 record("stacks",poses)
 record("stacks_shadow",model.shade_tiles.duplicate(true))

func locks():
 model._gate("seal",-10.1,1.4,2.95)
 model._gate("knight",-48.,3.1,3.46)
 check(model.gates.seal.shards.size()==2 and model.gates.knight.shards.size()==1,"optics")
 var a=game.land
 var frames=[]
 var k=0
 for stage in [[0,false,7],[1,false,11],[2,false,89],[2,true,88],[0,false,87],[2,true,1],[1,false,1]]:
  a.unlocked=stage[0]
  a.elite_done=stage[1]
  for i in stage[2]:
   var dt=0. if stage[2]==1 else 1./60.
   model.tick(k/60.,dt)
   var sample=[]
   for key in ["seal","knight"]:
    var gate=model.gates[key]
    var states=[]
    for j in gate.shards.size():
     var q=gate.shards[j]
     var mat=q.material_override
     var active=mat.albedo_color.is_equal_approx(Art.MINT) if old else mat.get_shader_parameter("attuned")
     check(active==(key=="seal" and a.unlocked>j),"state %s %s %s"%[key,k,j])
     states.append([q.position,active])
    var at=Vector2(0.,-10.14 if key=="seal" else -48.2)
    var stopped=a.blocked(at,gate.y,.33)
    check(stopped==(a.unlocked<2 if key=="seal" else not a.elite_done),"physical gate")
    check(gate.node.visible==(gate.progress<1.),"visibility")
    sample.append([gate.node.position,gate.node.visible,gate.progress,states,stopped])
   if old:frames.append(sample)
   else:check(logbook.motion[k]==sample,"gate pose "+str(k))
   k+=1
 if old:record("motion",frames)
 print("Gate trajectory ",k," steps")
 a.unlocked=0
 a.elite_done=false

func courts(quality):
 var fort=Fort.new()
 root.add_child(fort)
 fort.build(art,game,quality)
 var key="fire"+str(quality)
 record(key+"_beacons",fort.beacons)
 record(key+"_rng",fort.rng.state)
 check(fort.points.size()==(0 if quality==0 else 4),"local point budget")
 var marker_count=0
 if not old:
  var marks=[]
  for obj in fort.get_children():
   if not obj is MultiMeshInstance3D or not String(obj.name).begins_with("Hearth_"):continue
   marker_count+=1
   var mm=obj.multimesh
   check(mm.mesh.get_surface_count()==1,"hearth surface")
   for j in mm.instance_count:marks.append(mm.get_instance_transform(j).origin)
  check(marker_count==4 and marks.size()==16,"lamp groups")
  for mark in marks:check(fort.beacons.has(mark),"actual fire anchor")
 var lamps=[]
 var ticks=0
 for k in range(0,360,5):
  fort.tick(k/60.)
  var frame=[]
  for q in fort.flames:
   check(q[0].position.is_equal_approx(q[3]),"fire anchored")
   frame.append([q[0].transform,q[1].transform,q[2].transform,q[3],q[4]])
  for light in fort.points:frame.append([light.visible,light.position,light.light_color,light.light_energy])
  if old:lamps.append(frame)
  else:check(logbook[key+"_flames"][ticks]==frame,"fire motion "+str(k))
  ticks+=1
 if old:record(key+"_flames",lamps)
 print("Courts ",quality,"  flames ",fort.flames.size()," lamps ",marker_count," samples ",ticks)
 fort.free()
