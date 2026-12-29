## Convert the delivered GLBs to optional native, marked Godot scenes.
## Run only in the isolated import mirror with atelier/enemies/run-drill engine.
extends SceneTree

const EQUIPMENT := {
 "guard":["item_sabre","item_tower"],
 "elite":["item_greatsword","item_rime"],
 "boss":["item_sunaxe","item_aegis"],
 "scout":["item_sickle"],
 "archer":["item_bow"]
}
const PALM := Vector3(.0,-.065,.022)
const HANDLE := Vector3(.0,.0,-.058)
const SHIELDS := ["item_tower","item_rime","item_aegis"]

var failures := PackedStringArray()
var report := {}

func _initialize():
 _convert.call_deferred()

func _check(ok: bool, message: String):
 if not ok and not failures.has(message):
  failures.append(message)

func _convert():
 var args := OS.get_cmdline_user_args()
 if args.size()!=2 or ProjectSettings.get_setting("application/config/name","")!="Citadel Drill Offline":
  push_error("Expected isolated project, asset path and destination")
  quit(2)
  return
 var manifest: Dictionary=JSON.parse_string(FileAccess.get_file_as_string(args[0]+"/Drill.json"))
 var kinds:=OS.get_environment("KINDS").split(",") if OS.has_environment("KINDS") else PackedStringArray(EQUIPMENT.keys())
 for kind in kinds:
  var asset: Dictionary=manifest.actors[kind]
  var scene:=_load_scene(kind,args[0]+"/"+kind+".glb",asset)
  if not scene:continue
  var path:=args[1]+"/"+kind+".scn"
  var pack:=PackedScene.new()
  var flags:=ResourceSaver.FLAG_COMPRESS|ResourceSaver.FLAG_BUNDLE_RESOURCES
  _check(pack.pack(scene)==OK,"Cannot pack "+kind)
  _check(ResourceSaver.save(pack,path,flags)==OK,"Cannot save "+kind)
  scene.free()
  var saved: PackedScene=ResourceLoader.load(path,"PackedScene",ResourceLoader.CACHE_MODE_IGNORE)
  _check(ResourceLoader.get_dependencies(path).is_empty(),"External dependency in "+kind)
  if saved:
   var rig:Node3D=saved.instantiate()
   root.add_child(rig)
   _verify(kind,rig,asset)
   rig.free()
  else:
   failures.append("Cannot reload "+kind)
 var out:=FileAccess.open(args[1]+"/Engine.json",FileAccess.WRITE)
 out.store_string(JSON.stringify(report," ",false,true)+"\n")
 out.close()
 if not failures.is_empty():
  push_error("Drill import "+str(failures))
  quit(1)
  return
 print("CD Drill engine verified")
 quit()

func _values(data:Dictionary,buffer:PackedByteArray,id:int)->PackedFloat32Array:
 var accessor:Dictionary=data.accessors[id]
 var view:Dictionary=data.bufferViews[accessor.bufferView]
 var size:int=1 if accessor.type=="SCALAR" else (3 if accessor.type=="VEC3" else 4)
 assert(accessor.componentType==5126 and not view.has("byteStride"))
 var start:int=view.get("byteOffset",0)+accessor.get("byteOffset",0)
 return buffer.slice(start,start+int(accessor.count)*size*4).to_float32_array()

func _keys(path:String,rig:Node3D,player:AnimationPlayer):
 # Preserve event subframes and stepped visibility without converting them
 # to uniformly spaced samples. All original meshes come from GLTFDocument.
 var f:=FileAccess.open(path,FileAccess.READ)
 f.seek(12)
 var size:=f.get_32()
 f.get_32()
 var data:Dictionary=JSON.parse_string(f.get_buffer(size).get_string_from_utf8())
 size=f.get_32()
 f.get_32()
 var buffer:=f.get_buffer(size)
 f.close()
 var anchor:=player.get_node(player.root_node)
 var paths:=[]
 for entry in data.nodes:
  var child:Node=rig if rig.name==entry.name else rig.find_child(entry.name,true,false)
  if not child:
   failures.append("Lost node "+entry.name)
   return
  paths.append(anchor.get_path_to(child))
 var library:=player.get_animation_library("")
 for source in data.animations:
  var name0:String=source.name
  var clip:=Animation.new()
  clip.resource_name=name0
  clip.step=1./30.
  var last:=.0
  for channel in source.channels:
   var target:Dictionary=channel.target
   var sampler:Dictionary=source.samplers[channel.sampler]
   var t:=_values(data,buffer,sampler.input)
   var v:=_values(data,buffer,sampler.output)
   var rotation:bool=target.path=="rotation"
   var position:bool=target.path=="translation"
   var id:=clip.add_track(Animation.TYPE_ROTATION_3D if rotation else (Animation.TYPE_POSITION_3D if position else Animation.TYPE_SCALE_3D))
   clip.track_set_path(id,paths[target.node])
   clip.track_set_interpolation_loop_wrap(id,false)
   clip.track_set_interpolation_type(id,Animation.INTERPOLATION_NEAREST if sampler.interpolation=="STEP" else Animation.INTERPOLATION_LINEAR)
   for j in t.size():
    if rotation:
     var q:=Quaternion(v[4*j],v[4*j+1],v[4*j+2],v[4*j+3])
     clip.rotation_track_insert_key(id,t[j],q.normalized())
    else:
     var point:=Vector3(v[3*j],v[3*j+1],v[3*j+2])
     if position:clip.position_track_insert_key(id,t[j],point)
     else:clip.scale_track_insert_key(id,t[j],point)
   last=maxf(last,t[-1])
  clip.length=last
  if library.has_animation(name0):library.remove_animation(name0)
  library.add_animation(name0,clip)

func _load_scene(kind:String,path:String,asset:Dictionary)->Node3D:
 var document:=GLTFDocument.new()
 var data:=GLTFState.new()
 if document.append_from_file(path,data)!=OK:
  failures.append("Cannot read "+kind)
  return null
 var rig:Node3D=document.generate_scene(data,120.,false,false)
 if not rig or not rig.has_node("AnimationPlayer"):
  failures.append("Missing player in "+kind)
  if rig:rig.free()
  return null
 var player:AnimationPlayer=rig.get_node("AnimationPlayer")
 _keys(path,rig,player)
 for label:String in asset.clips:
  var clip:Dictionary=asset.clips[label]
  if not player.has_animation(label):
   failures.append("Lost clip "+kind+"/"+label)
   continue
  var action:Animation=player.get_animation(label)
  action.loop_mode=Animation.LOOP_LINEAR if clip.loop else Animation.LOOP_NONE
  action.set_meta("source",clip)
  var cues:={}
  for cue in clip.markers:
   var time:float=minf(action.length,cue.tick/30.)
   if cues.has(time):cues[time]+=" / "+cue.label
   else:cues[time]=cue.label
  var index:=0
  for time in cues:
   index+=1
   var id:="%02d %s" % [index,cues[time]]
   action.add_marker(id,time)
  action.set_meta("marker_times",cues.size())
 rig.set_meta("nominal_height",asset.height_m)
 rig.set_meta("character",kind)
 return rig

func _verify(kind:String,rig:Node3D,asset:Dictionary):
 var player:AnimationPlayer=rig.get_node("AnimationPlayer")
 var tracks:=player.get_animation_list()
 _check(tracks.size()==asset.clips.size()+1 and player.has_animation("Poses"),"Action count "+kind)
 var palm_l:Node3D=rig.find_child("handL",true,false)
 var palm_r:Node3D=rig.find_child("handR",true,false)
 if not palm_l or not palm_r:
  failures.append("Cannot find both wrists "+kind)
  return
 var arrow:Node3D
 var lower:Node3D
 var upper:Node3D
 if kind=="archer":
  arrow=rig.find_child("item_arrow",true,false)
  lower=rig.find_child("bow_line1",true,false)
  upper=rig.find_child("bow_line2",true,false)
 var weapons := {}
 for key:String in EQUIPMENT[kind]:
  weapons[key]=rig.find_child(key,true,false)
  _check(weapons[key]!=null,"Attachment "+key)
 var count:=0
 var maximum:=.0
 var thread:=.0
 var nock:=.0
 var events:=0
 var timing:=.0
 var wrong:=0
 var hidden:=0
 var seat_keys:=0
 for label:String in asset.clips:
  if not player.has_animation(label):continue
  var clip:Dictionary=asset.clips[label]
  var action:Animation=player.get_animation(label)
  var secs:float=clip.ticks/30.
  timing=maxf(timing,absf(action.length-secs))
  _check(action.get_marker_names().size()==int(action.get_meta("marker_times")),"Marker count "+kind+"/"+label)
  _check(action.get_meta("source").markers.size()==clip.markers.size(),"Event count "+kind+"/"+label)
  _check((action.loop_mode==Animation.LOOP_LINEAR)==clip.loop,"Loop "+kind+"/"+label)
  events+=clip.markers.size()
  player.play(label)
  player.advance(.0)
  var density:=8 if kind=="archer" and label=="Attack" else 2
  for i in int(clip.ticks*density)+1:
   var tick:=float(i)/density
   player.seek(tick/30.,true)
   count+=1
   for key:String in weapons:
    var item:Node3D=weapons[key]
    if not item:continue
    var shield:bool=key in SHIELDS
    var hand:Node3D=palm_l if shield or key=="item_bow" else palm_r
    var zoom:=item.global_basis.x.length()/float(asset.scale)
    if not item.global_transform.is_finite():
     failures.append("Nonfinite "+key)
     return
    if zoom<.001:
     hidden+=1
     continue
    if zoom<.999:wrong+=1
    var grip:=item.to_global(HANDLE if shield else Vector3.ZERO)
    maximum=maxf(maximum,grip.distance_to(hand.to_global(PALM)))
    if key=="item_bow":
     var a:=arrow.global_position
     thread=maxf(thread,maxf(a.distance_to(lower.to_global(Vector3.UP)),a.distance_to(upper.to_global(Vector3.UP))))
     if arrow.global_basis.x.length()>.5:
      seat_keys+=1
      nock=maxf(nock,a.distance_to(palm_r.to_global(PALM)))
 report[kind]={"clips":tracks.size(),"markers":events,"samples":count,"timing_sec":timing,
    "grip_mm":maximum*1000.,"string_mm":thread*1000.,"nock_mm":nock*1000.,
    "seated":seat_keys,"hidden":hidden,"partial":wrong}
 print("CD Scene ",kind," ",report[kind])
 _check(timing<.0001,"Animation timing "+kind)
 _check(maximum<.00003,"Socket drift "+kind)
 _check(thread<.00055 and nock<.0003,"String drift "+kind)
 _check(hidden>0 and wrong==0,"Visibility "+kind)
 if kind=="archer":_check(seat_keys>0,"No arrow samples")
