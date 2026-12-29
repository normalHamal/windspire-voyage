## Compare every imported transform and equipment switch with the recorded
## game frames in random access order. No authoring project or cached import.
extends SceneTree
var count:=0
var drift:=.0
var seen:=0
var errors:=0
var reason:=""
var arrows:=0
var framecheck:=0
func matrix4(row:Array)->Transform3D:
 return Transform3D(Vector3(row[0],row[4],row[8]),Vector3(row[1],row[5],row[9]),Vector3(row[2],row[6],row[10]),Vector3(row[3],row[7],row[11]))
func quiver_transform(a:Transform3D,b:Transform3D,label:String):
 var diff=maxf(a.origin.distance_to(b.origin),maxf((a.basis.x-b.basis.x).length(),maxf((a.basis.y-b.basis.y).length(),(a.basis.z-b.basis.z).length())))
 count+=1
 if diff>drift:reason=label;drift=diff
func _initialize():call_deferred("inspect")
func guard(test:bool,why:String):
 if not test:
  if errors<7:printerr("FAIL ",why)
  errors+=1
func check_pose(a:Transform3D,row:PackedFloat32Array,n:int,label:String,scaled:=false):
 var loc:=Vector3(row[n],row[n+1],row[n+2])
 var q:=Quaternion(row[n+3],row[n+4],row[n+5],row[n+6]).normalized()
 var r=a.basis.orthonormalized().get_rotation_quaternion()
 var dist=maxf(loc.distance_to(a.origin),sqrt(minf((r+q).length_squared(),(r-q).length_squared())))
 if scaled:
  var scale0=Vector3(row[n+7],row[n+8],row[n+9])
  dist=maxf(dist,scale0.distance_to(a.basis.get_scale()))
 count+=1
 if dist>drift:reason=label;drift=dist
func inspect():
 var project:=OS.get_cmdline_user_args()[0]
 var glb:=project+"/model/Stage/CenDu.Stage.glb"
 var src:=project+"/.work/stage/"
 var portrait:=project+"/.work/visage/take/"
 if not FileAccess.file_exists(src+"marks.json"):src=project+"/atelier/stage/samples/"
 if not FileAccess.file_exists(portrait+"timeline.json"):portrait=project+"/atelier/visage/samples/"
 var db=JSON.parse_string(FileAccess.get_file_as_string(src+"marks.json"))
 var frames=JSON.parse_string(FileAccess.get_file_as_string(project+"/model/Stage/CenDu.Stage.json")).clips
 var face=JSON.parse_string(FileAccess.get_file_as_string(portrait+"timeline.json"))
 var faces:=FileAccess.get_file_as_bytes(portrait+"poses.dat").to_float32_array()
 var rows:=FileAccess.get_file_as_bytes(src+"joints.dat").to_float32_array()
 var arms:=FileAccess.get_file_as_bytes(src+"equipment.dat").to_float32_array()
 var rack=JSON.parse_string(FileAccess.get_file_as_string(project+"/model/Kit/Quiver/Mounts.json"))
 var source=JSON.parse_string(FileAccess.get_file_as_string(project+"/model/Kit/Quiver/Slots.json"))
 var fits=[]
 for s in source.slots:fits.append(matrix4(s))
 var cold={"bodyInSocket":rack.bodyInSocket,"carried":24}
 var doc:=GLTFDocument.new()
 var state:=GLTFState.new()
 if doc.append_from_file(glb,state)!=OK:quit(2);return
 var rig:=doc.generate_scene(state,30.,false,false)
 if not rig:quit(2);return
 root.add_child(rig)
 var sk:Skeleton3D=rig.find_children("*","Skeleton3D",true,false)[0]
 var lens:Camera3D=rig.find_children("*","Camera3D",true,false)[0]
 var player:AnimationPlayer=rig.find_children("*","AnimationPlayer",true,false)[0]
 player.callback_mode_process=AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
 var links=rig.find_children("*","BoneAttachment3D",true,false)
 guard(sk.get_bone_count()==91 and player.get_animation_list().size()==56,"rig or clip count")
 var kit={}
 for o in rig.find_children("*","MeshInstance3D",true,false):
  var key=str(o.name)
  if "Blade and hilt" in key:key="Blade"
  if "Scabbard" in key:key="Sheath"
  kit[key]=o
 var back=sk.find_bone("scabbard")
 var flight=[]
 for i in 24:
  var tag="Flight%02d"%(i+1)
  guard(kit.has(tag),tag)
  flight.append(kit[tag])
 guard(back>=0 and kit.has("Quiver"),"quiver binding")
 var slots:Array=db.items+["Blade","Sheath"]
 var ids=[]
 for slot in slots:guard(kit.has(slot),slot)
 for j in db.bones:ids.append(sk.find_bone(j))
 var records=db.clips+face.clips
 var steps=0
 for a in 56:
  var id=(a*31+27)%56
  var take=records[id]
  var f=id>=47
  var key=("Visage_" if f else "")+take.key
  var n=int(take.length if f else take.ticks)
  guard(player.has_animation(key),key)
  var clip=player.get_animation(key)
  guard(clip.get_track_count()==152 and absf(clip.length-n/30.)<.0001,"length and tracks "+key)
  player.play(key)
  for i in n+1:
   var t=n-i if a%2==1 else i
   var reference=int(take.first)+t
   if take.loop and t==n:reference=int(take.first)
   var frame=t/30.
   player.seek(frame,true)
   sk.force_update_all_bone_transforms()
   for o in links:o.on_skeleton_update()
   var base=reference*(91*7+(8 if f else 0))
   for j in 91:
    check_pose(sk.get_bone_pose(ids[j]),faces if f else rows,base+7*j,"%s %d %s"%[key,t,db.bones[j]])
   if f:check_pose(lens.global_transform,faces,base+91*7,key+" camera")
   else:check_pose(lens.global_transform,PackedFloat32Array(frames[key].lens),0,key+" camera")
   for j in 12:
    var item=slots[j]
    var obj=kit[item]
    var offset=reference*122+12*j
    var active=(j>=10) if f else (arms[offset+10 if j<10 else reference*122+120+j-10]>.5)
    var live=obj.global_transform.basis.get_scale().x>.5
    var what="%s %d %s"%[key,t,item]
    guard(live==active,what+" visibility")
    if item in ["Food","Bow"]:
     var flex=arms[offset+11] if not f else .0
     guard(absf(obj.get_blend_shape_value(0)-flex)<.0001,what+" shape key")
    if j<10 and active:
     seen+=1
     if live:check_pose(obj.global_transform,arms,offset,what,true)
    if j>=10 and live:
     var b=sk.find_bone("sword_r" if j==10 else "scabbard")
     var desired=sk.global_transform*sk.get_bone_global_pose(b)
     guard(obj.global_transform.is_equal_approx(desired),what+" Sleet")
   var mount=cold if f else rack.clips[key].samples[t]
   var box=sk.global_transform*sk.get_bone_global_pose(back)*matrix4(mount.bodyInSocket)
   var row=mount.get("slotOverrides",{})
   var label="%s %d "%[key,t]
   quiver_transform(kit.Quiver.global_transform,box,label+"quiver")
   var ammo=int(mount.carried)
   var observed=0
   for pos in 24:
    var o:Node3D=flight[pos]
    var live=o.global_transform.basis.x.length()>.1
    guard(live==(pos<ammo),label+str(pos)+" visible arrow")
    if not live:continue
    var r=matrix4(row[str(pos)]) if row.has(str(pos)) else fits[pos]
    quiver_transform(o.global_transform,box*r,label+"slot"+str(pos))
    arrows+=1;observed+=1
   guard(observed==ammo,label+"capacity")
   var hand=kit.Arrow.global_transform.basis.get_scale().x>.5
   var launched=int(key=="Bow_Loose" and t>=3)
   guard(observed+int(hand)+launched==24,label+"ammunition conservation")
   steps+=1
  player.stop(true)
 rig.free()
 guard(drift<.00003,"excessive drift")
 guard(steps==3158 and seen==963 and arrows==75690,"missing samples")
 print("Quiver ",arrows," visible arrows over ",steps," poses")
 print("Actor GLB ",count," transforms, ",steps," poses, ",seen," live gear placements, max ",drift," at ",reason,", ",errors," failures")
 await process_frame
 quit(1 if errors>0 else 0)

