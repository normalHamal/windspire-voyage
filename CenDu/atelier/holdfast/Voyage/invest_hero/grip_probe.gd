extends "res://invest_hero/probe.gd"
const Fighter=preload("res://core/fighter.gd")
const Arsenal=preload("res://core/arsenal.gd")
const Courier=preload("res://world/courier.gd")
const Gear=preload("res://Kit/kit.gd")
var c:Courier
var p:Fighter
var g:Gear
var records:Array=[]
var stream:FileAccess
var table:Array=[]
var peak_nock:=.0
var time:=.0
var seq:=""
var take:=0
var live:Array
var test_perspective:=true

func _init():
 call_deferred("run")

func source(ob:MeshInstance3D,tag:String):
 for m in ob.mesh.get_surface_count():
  var a:=descriptor(ob,m,stream)
  a.tag=tag
  if ob.get_blend_shape_count()>0:
   var arr=ob.mesh.surface_get_blend_shape_arrays(m)
   var off:PackedVector3Array=arr[0][Mesh.ARRAY_VERTEX]
   a.blend=chunk(stream,off.to_byte_array())
   a.mode=ob.mesh.blend_shape_mode
  table.append(a)

func show(dt:=.0):
 time+=dt
 c.advance(dt,time)
 var frame0:=g.global_transform.affine_inverse()*s.global_transform
 var left:=frame0*s.get_bone_global_pose(g.left_index)*g.left_anchor
 var right:=frame0*s.get_bone_global_pose(g.right_index)*g.right_anchor
 var top:=Transform3D(Basis.IDENTITY,g.arrow_nock)
 var tip:=Transform3D(Basis.IDENTITY,g.arrow_point)
 var blade:=g.blade.transform*Gear.RIGHT
 var pin:=g.slots.Arrow.transform as Transform3D
 var held:=[]
 for tag in g.slots:
  if g.slots[tag].visible:held.append(tag)
 if g.blade.visible:held.append("Blade")
 var draw:float=g.flex.Bow.get_blend_shape_value(0)
 records.append([records.size(),p.weapon,p.action,c.shot,c.tick,seq,held,draw,p.pitch,c.demo,c.portrait,time])
 var sample:=PackedFloat32Array()
 for j in s.get_bone_count():
  sample.append_array(PackedFloat32Array(frame(s.global_transform*s.get_bone_global_pose(j))))
 for ob in links:sample.append_array(PackedFloat32Array(frame(ob.global_transform)))
 for ob in [left,right,top,tip,blade,pin,g.strings[0].transform,g.strings[1].transform]:
  sample.append_array(PackedFloat32Array(frame(ob)))
 stream.store_buffer(sample.to_byte_array())

func trial(weapon:String,code:String,count:int,den:=1,dt:=.0):
 p.weapon=weapon
 if code in Arsenal.CLIP:p.attack(code)
 elif code=="guard":p.guard()
 elif code.begins_with("hit"):
  p.force=int(code.trim_prefix("hit"))
  p.cue("hurt",[.356,.637,1.12][p.force] if Engine.has_meta("test_clock") else count/30.)
 elif code.begins_with("block"):
  p.force=int(code.trim_prefix("block"))
  p.cue("block",count/30.)
 elif code=="draw":p.cue(code)
 elif code in ["walk","run","crouch","idle"]:
  p.cue("idle")
  p.crouched=code=="crouch"
  p.stance=1. if p.crouched else 0.
  p.velocity=Vector2(.0,1. if code in ["walk","crouch"] else 5. if code=="run" else .0)
 else:p.cue(code,count/30.)
 if code not in ["walk","run","crouch"]:p.velocity=Vector2.ZERO;p.crouched=false;p.stance=0.
 if dt==.0:
  c.shot=""
  c.torso_offset=-p.pitch if code in ["release","draw"] else .0
 seq=weapon+"_"+code+("_blend" if dt>0. else "")
 for j in range(count*den+1):
  var f:=j/float(den)
  p.elapsed=f/30.
  p.foot_phase=f/maxi(1,count)
  c.rest=p.elapsed-dt
  show(dt)

func run():
 var args=OS.get_cmdline_user_args()
 var mode=args[1] if args.size()>1 else "normal"
 var stub:String=args[0]+"/"+mode
 DirAccess.make_dir_recursive_absolute(args[0])
 p=Fighter.new()
 p.setup(0,Vector3.ZERO,PI)
 p.pitch=.0
 if mode=="mirror":p.slots["护盾"]="mirror"
 if mode in ["jade","mirror"]:p.slots["护符"]="jade";p.slots["腕具"]="ward"
 c=Courier.new()
 root.add_child(c)
 c.setup(p,1,mode=="folio",0)
 g=c.gear
 s=c.skeleton
 stream=FileAccess.open(stub+".bin",FileAccess.WRITE)
 c.advance(.0,.0)
 for ob in c.model.find_children("*","MeshInstance3D",true,false):
  if not ob.mesh:continue
  var tag:="Cloth"
  var label:=String(ob.name)
  if "Sleet" in label:
   tag="Blade" if ob==g.blade else "Scabbard"
  elif "Skin" in label:tag="Face"
  elif "Hair" in label:tag="Hair"
  elif not "Clothing" in label:continue
  source(ob,tag)
 if c.outfit.visible:source(c.outfit,"Outfit")
 for tag in ["Spear","Club","Shield","Mirror","Bow","Arrow"]:
  for ob in g.slots[tag].find_children("*","MeshInstance3D",true,false):source(ob,tag)
 for i in s.get_bone_count():names.append(String(s.get_bone_name(i)))
 for ob in links:names.append("~"+String(ob.name))
 for x in ["L","R","Nock","Point","Sword","Arrow","High","Low"]:names.append("$"+x)
 var data={"names":names,"surfaces":table,"offset":stream.get_position(),"key":"hands","style":0}
 if mode in ["normal","mirror","folio"]:
  for w in ["sword","stick","spear","bow"]:
   trial(w,"idle",23)
   trial(w,"walk",24)
   trial(w,"run",24)
   trial(w,"crouch",24)
   trial(w,"hit2",52)
   if w=="bow":continue
   trial(w,"guard",33)
   trial(w,"parry",21)
   for j in 3:trial(w,"block"+str(j),[12,20,29][j])
   for k in Arsenal.CHAINS[w]+[Arsenal.HEAVY[w]]:
    trial(w,k,int(Arsenal.clips[Arsenal.CLIP[k]].ticks))
 if mode in ["normal","jade","folio","mirror"]:
  trial("bow","draw",91,4)
  trial("bow","release",14,8)
  for pitch in [-1.09,1.04]:
   p.pitch=pitch
   trial("bow","draw",41,2)
   trial("bow","release",14,4)
 if mode in ["normal","folio","mirror","jade"]:
  p.pitch=.0
  for w in ["spear","stick","bow","sword"]:
   trial(w,"idle",7,2,1./60.)
   if w=="bow":
    trial(w,"draw",41,2,1./60.)
    trial(w,"release",14,2,1./60.)
   else:
    if w!="sword":
     for k in Arsenal.CHAINS[w]:
      trial(w,k,int(Arsenal.clips[Arsenal.CLIP[k]].ticks),2,1./60.)
    trial(w,"guard",11,2,1./60.)
    trial(w,"block2",23,2,1./60.)
   trial(w,"idle",12,2,1./60.)
 if mode in ["strain","exact","tidal"]:
  var scale:=[1,2,4] if mode=="strain" else [4]
  for den in scale:
   var dt:float=.0 if mode=="exact" else 1./(30.*den)
   p.pitch=.0
   trial("bow","idle",2)
   trial("bow","hit2",52,den,dt)
   trial("bow","idle",4,den,dt)
   for pd in [-1.09,-.86,-.63,-.4,-.22,.0,.475,1.04]:
    p.pitch=pd
    if mode=="tidal":p.slots["腕具"]="ward";p.slots["护符"]="jade"
    trial("bow","idle",2,1,.0)
    trial("bow","draw",33,den,dt)
    trial("bow","release",14,den,dt)
    trial("bow","idle",4,den,dt)
 if mode in ["surge","switch","active"]:
  if mode=="switch":Engine.set_meta("test_clock",true)
  var dens:=[1,2,4] if mode=="switch" else [2]
  for den in dens:
   var dt:float=1./(30.*den)
   p.pitch=.0
   p.weapon="bow"
   trial("bow","idle",5)
   if mode=="active":
    for pd in [-1.09,-.923,-.76,-.581,-.42,-.371,-.28,-.19,-.081,.0,.35,.84]:
     p.pitch=pd
     trial("bow","idle",2)
     trial("bow","draw",9,4,1./120.)
    continue
   for state in ["run","walk","crouch","run","idle","hit0","hit1","stagger","glide","air","land","rest"]:
    if state=="run" or state=="walk" or state=="crouch":trial("bow",state,18,den,dt)
    if state=="idle" or state=="rest":trial("bow","idle",12,den,dt)
    if state in ["hit0","hit1","stagger","glide"]:
     var amount:int={"hit0":11,"hit1":20,"stagger":40,"glide":24}[state] if mode=="switch" else 24
     trial("bow",state,amount,den,dt)
     trial("bow","idle",8,den,dt)
    if state=="air" or state=="land":
     p.cue("idle")
     seq="bow_"+String(state)
     p.grounded=state=="land"
     var n:int=25*den if not p.grounded else 8*den
     for j in n:
      var fraction:=float(j)/n
      p.vy=lerpf(7.3,-7.3,fraction) if not p.grounded else .0
      p.land=.264*(1.-fraction) if p.grounded else .0
      p.elapsed=j*dt
      show(dt)
     p.grounded=true
     p.vy=.0
     p.land=.0
 stream.close()
 data.frames=records
 var out:=FileAccess.open(stub+".json",FileAccess.WRITE)
 out.store_string(JSON.stringify(data))
 out.close()
 print("HELD_COMPLETE ",mode," ",records.size()," probes ",table.size()," surfaces ",names.size()," trackers")
 c.free()
 quit()
