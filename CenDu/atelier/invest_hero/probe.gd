## Read-only audit of the presented skin and all arbitrary frame seeks.
extends SceneTree
const Bearer=preload("res://invest_hero/bearer.gd")
const Seals=preload("res://signets/seals.gd")
var base:=""
var chain:Array=[]
var names:Array=[]
var links:Array=[]
var actor:Bearer
var s:Skeleton3D
var offset:=0
func _init():
 call_deferred("run")

func vector(v:Vector3)->Array:return [v.x,v.y,v.z]
func frame(t:Transform3D)->Array:
 return [t.basis.x.x,t.basis.x.y,t.basis.x.z,t.basis.y.x,t.basis.y.y,t.basis.y.z,t.basis.z.x,t.basis.z.y,t.basis.z.z,t.origin.x,t.origin.y,t.origin.z]

func chunk(file:FileAccess,a:PackedByteArray)->Array:
 var start:=file.get_position()
 file.store_buffer(a)
 return [start,a.size()]

func descriptor(ob:MeshInstance3D,q:int,raw:FileAccess)->Dictionary:
 var m:Mesh=ob.mesh
 var surf:=m.surface_get_arrays(q)
 var mat:=m.surface_get_material(q)
 var src:=mat.resource_name if mat else ""
 var title:=String(ob.name)
 var d:={"name":title,"mesh":m.resource_name,"surface":q,"material":src}
 d.vertices=chunk(raw,surf[Mesh.ARRAY_VERTEX].to_byte_array())
 if surf[Mesh.ARRAY_INDEX]!=null:d.triangles=chunk(raw,surf[Mesh.ARRAY_INDEX].to_byte_array())
 else:d.triangles=[0,0]
 if ob.skin and surf[Mesh.ARRAY_BONES]!=null:
  d.bones=chunk(raw,surf[Mesh.ARRAY_BONES].to_byte_array())
  d.weights=chunk(raw,surf[Mesh.ARRAY_WEIGHTS].to_byte_array())
  d.bind=[]
  for i in ob.skin.get_bind_count():
   var id:=ob.skin.get_bind_bone(i)
   if id<0:id=s.find_bone(ob.skin.get_bind_name(i))
   assert(id>=0)
   d.bind.append([id,frame(ob.skin.get_bind_pose(i))])
 else:
  if not ob in links:links.append(ob)
  d.rigid=s.get_bone_count()+links.find(ob)
 return d

func inventory(raw:FileAccess)->Array:
 var out=[]
 for ob in actor.find_children("*","MeshInstance3D",true,false):
  if not ob.is_visible_in_tree():continue
  for i in ob.mesh.get_surface_count():
   out.append(descriptor(ob,i,raw))
 return out

func points()->PackedFloat32Array:
 var result:=PackedFloat32Array()
 var g:=s.global_transform
 for i in s.get_bone_count():
  result.append_array(PackedFloat32Array(frame(g*s.get_bone_global_pose(i))))
 for obj in links:result.append_array(PackedFloat32Array(frame(obj.global_transform)))
 result.append_array(PackedFloat32Array(frame(actor.die())))
 return result

func run():
 var args:=OS.get_cmdline_user_args()
 if not args.size():
  printerr("Specify a folder")
  quit(2)
  return
 base=args[0].simplify_path()
 DirAccess.make_dir_recursive_absolute(base)
 var key:=args[1] if args.size()>1 else "haven"
 var style:=int(args[2]) if args.size()>2 else 0
 var mode:=args[3] if args.size()>3 else "check"
 var full:=mode in ["full","hand","mesh"]
 var frames:Array=[]
 if mode=="smoke":
  frames=[1.,16.,35.,64.,85.,92.,96.,101.,108.,115.,117.,120.,133.,146.,157.,179.,191.,212.,235.,266.,278.,289.,305.,331.]
 else:
  for t in range(1,332):
   if mode=="hand" and (t<75 or t>132):continue
   frames.append(float(t))
   if mode=="native" and t<331:
    for j in range(1,4):frames.append(t+j*.25)
   elif mode in ["full","hand"] and (t>=83 and t<126):
    for j in range(1,8):frames.append(t+j/8.)
   elif mode=="full" and t<331:frames.append(t+.5)
 actor=Bearer.new()
 root.add_child(actor)
 actor.setup(key,style)
 s=actor.rig
 var meshes:=[]
 var filename:=base.path_join(key+"_"+str(style))
 var raw:=FileAccess.open(filename+".bin",FileAccess.WRITE)
 if full:
  meshes=inventory(raw)
  var seal=Seals.create(key)
  assert(seal!=null)
  var part:MeshInstance3D=seal.find_children("*","MeshInstance3D",true,false)[0] if not seal is MeshInstance3D else seal
  var extra:=descriptor(part,0,raw)
  links.erase(part)
  extra.name="Signet"
  extra.rigid=s.get_bone_count()+links.size()
  meshes.append(extra)
  seal.free()
 for i in s.get_bone_count():names.append(String(s.get_bone_name(i)))
 for obj in links:names.append("~"+String(obj.name))
 names.append("~die")
 var info={"names":names,"key":key,"style":style,"surfaces":meshes,"frames":[],"offset":raw.get_position()}
 var present={}
 var worst:=.0
 var twist:=.0
 var flex:=.0
 var wrist:=.0
 var spare:=1000.
 var up:=Time.get_ticks_msec()
 var blocked:=[]
 for t in frames:
  actor.seek((t-1.)/30.)
  var row:=points()
  raw.store_buffer(row.to_byte_array())
  if t in [1.,47.,96.,106.,114.5,157.,288.,331.]:present[t]=row
  var mark:=actor.eyes()
  var target:Vector3=mark[4]
  var err1:float=rad_to_deg(mark[2].angle_to((target-mark[0]).normalized()))
  var err2:float=rad_to_deg(mark[3].angle_to((target-mark[1]).normalized()))
  var gaze:=maxf(err1,err2)
  if actor.closure<.51:worst=maxf(gaze,worst)
  if t>=100.:
   twist=maxf(twist,absf(rad_to_deg(actor.twist)))
   flex=maxf(flex,rad_to_deg(actor.flex))
   wrist=maxf(wrist,actor.wrist_error*1000.)
   spare=minf(spare,actor.clearance*1000.)
  info.frames.append([t,actor.closure,err1,err2,rad_to_deg(actor.twist),rad_to_deg(actor.flex),actor.wrist_error*1000.,actor.clearance*1000.,vector(actor.eye()),vector(target),vector(mark[2]),vector(mark[3]),vector(actor.die().origin)])
  if mode=="smoke":print("POSE ",t," eye=",actor.eye()," lids=",snappedf(actor.closure,.01)," gaze=",snappedf(gaze,.01)," twist=",snappedf(rad_to_deg(actor.twist),.1)," flex=",snappedf(rad_to_deg(actor.flex),.1)," die=",actor.die().origin)
 raw.close()
 var jump:=.0
 var stamps:=present.keys()
 stamps.reverse()
 for t in stamps:
  actor.seek((t-1.)/30.)
  var expected:PackedFloat32Array=present[t]
  var value:=points()
  for h in expected.size():jump=maxf(jump,absf(expected[h]-value[h]))
 info.seek_delta=jump
 var out:=FileAccess.open(filename+".json",FileAccess.WRITE)
 out.store_string(JSON.stringify(info))
 out.close()
 print("BEARER_EXPORTED ",key," style=",style," poses=",frames.size()," seek=",jump," eye_error=",worst," max_twist=",twist," max_flex=",flex," wrist_mm=",wrist," spare_mm=",spare," elapsed_ms=",Time.get_ticks_msec()-up)
 actor.free()
 quit()
