## Optical metrology in running installations of Lab and Voyage.
## Read the iris triangle directly from the imported ArrayMesh. For authored
## looks, compare it with the cue. For interactive looks, also recover the
## comfortable fixation mark. The rig and every expression remain live.
extends SceneTree
const ORDERS=["haven","court","fen","kiln","bell","keep","spire"]
const EYES=["eye_l","eye_r"]
const COUNT=331
var sets:Dictionary={}
var bases={}
var folder:String
var checks=0
var fails=0
var scene_filter:PackedStringArray
var act=""
var verbose=false
func _initialize():call_deferred("run")
func check(ok:bool,problem:String):
 checks+=1
 if not ok:
  fails+=1
  if fails<9:push_error(act+": "+problem)
func want(tag:String)->bool:
 act=tag
 return scene_filter.is_empty() or scene_filter.has(tag)
func run():
 var args=OS.get_cmdline_user_args()
 folder=args[0]
 DirAccess.make_dir_recursive_absolute(folder)
 scene_filter=args.slice(2)
 verbose=OS.has_environment("SIGHT_LOG")
 if ResourceLoader.exists("res://src/lab.gd"):
  if want("lab"):lab()
 else:
  if want("gallery"):gallery()
  if want("photo"):photo()
  if want("title"):title()
  if want("letter"):letter()
  if want("seal"):seal()
 var payload={"checks":checks,"failures":fails,"basis":bases,"tracks":sets}
 var log0=FileAccess.open(folder.path_join("optics.json"),FileAccess.WRITE)
 log0.store_string(JSON.stringify(payload))
 log0.close()
 for key in sets:print("Trial ",key," ",sets[key].size()," looks")
 print("RAYS ",checks," tests, ",fails," failed.")
 quit(0 if fails==0 and sets.size()>0 else 1)
func xyz(v:Vector3)->Array:return [v.x,v.y,v.z]
func report(rig:Skeleton3D,pupil,role:String)->Array:
 check(pupil.glasses.size()==1,"One pair of fitted eyes")
 var frame:Array=pupil.glasses[0]
 var shade:ShaderMaterial=frame[4]
 var fresh=shade.shader.resource_path.ends_with("/sumi.gdshader")
 var offset=Vector2(1.306,.303) if fresh else Vector2.ZERO
 var lock=shade.get_shader_parameter("settle_mm")
 if lock is Vector2:offset+=lock
 var mesh:Mesh=frame[1]
 var data=mesh.surface_get_arrays(frame[2])
 var xyzs:PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var uv:PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
 var tris:PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var target=Vector2(.5,.5)+offset/32.84
 var result=[]
 var summary={"place":xyz(Vector3(offset.x,offset.y,0.)),"mesh":mesh.resource_name,"tris":tris.size()/3,"shader":shade.shader.resource_path}
 for side in EYES:
  var rest=rig.get_bone_global_rest(rig.find_bone(side))
  var point=Vector3.ZERO
  var best=0.
  var tile=-1
  var weight=Vector3.ZERO
  for j in range(0,tris.size(),3):
   var a=tris[j]
   var b=tris[j+1]
   var c=tris[j+2]
   if (xyzs[a].x>0.)!=(side=="eye_l"):continue
   var ab=uv[b]-uv[a]
   var ac=uv[c]-uv[a]
   var area=ab.cross(ac)
   if absf(area)<1.e-11:continue
   var d=target-uv[a]
   var w=Vector3(.0,d.cross(ac)/area,ab.cross(d)/area)
   w.x=1.-w.y-w.z
   if minf(w.x,minf(w.y,w.z))<-.000001:continue
   var p=xyzs[a]*w.x+xyzs[b]*w.y+xyzs[c]*w.z
   if p.z-rest.origin.z<=best:continue
   best=p.z-rest.origin.z
   point=p
   tile=j/3
   weight=w
  var dh=(point-rest.origin)*1000.
  check(tile>=0 and dh.length()>17. and dh.length()<19.,"Pupil pole on cornea "+side+" "+str(dh))
  result.append(dh)
  summary[side]={"tri":tile,"weight":xyz(weight),"p_mm":xyz(1000.*point),"delta":xyz(dh),"ray":xyz(dh.normalized())}
 bases[role]=summary
 return result
func eye_midpoint(rig:Skeleton3D)->Vector3:
 var m=Vector3.ZERO
 for name0 in EYES:m+=rig.get_bone_global_pose(rig.find_bone(name0)).origin*.5
 return rig.to_global(m)
func measure(tag:String,id:float,rig:Skeleton3D,pupil,offsets:Array,target:Vector3,camera:Vector3,live:bool,control:float,scan:=Vector2.ZERO,angle:=0.,tilt:=0.,zoom:=0.):
 rig.force_update_all_bone_transforms()
 var h=rig.find_bone("head")
 var skull:Basis=rig.global_basis*rig.get_bone_global_pose(h).basis*rig.get_bone_global_rest(h).basis.inverse()
 skull=skull.orthonormalized()
 var centre=eye_midpoint(rig)
 var actual=target
 var aim=target-centre
 if live and aim.length()<1.:actual=centre+aim.normalized()
 var expected=centre.direction_to(actual)
 var axes=Vector3.ZERO
 var painted=Vector3.ZERO
 var peak=0.
 var slips=0.
 var estimate=0.
 var gap=0.
 var want_gap=0.
 var orig=Vector3.ZERO
 var errors=[]
 var heads=[]
 var coat:ShaderMaterial=pupil.glasses[0][4]
 var stale=0.
 for q in 2:
  var side=EYES[q]
  var index=rig.find_bone(side)
  var pose=rig.get_bone_global_pose(index)
  var rest=rig.get_bone_global_rest(index)
  var basis=(pose.basis*rest.basis.inverse()).orthonormalized()
  var paint=coat.get_shader_parameter("left_globe" if q==0 else "right_globe")
  if paint is Basis:
   for item in 3:stale=maxf(stale,basis[item].distance_to(paint[item]))
  var axis=(rig.global_basis*basis).orthonormalized()
  var pivot=rig.to_global(pose.origin)
  var vector:Vector3=offsets[q]
  var ray=axis*vector.normalized()
  var towards=pivot.direction_to(actual)
  var v=skull.inverse()*towards
  var u=skull.inverse()*ray
  gap+=(-1. if q==0 else 1.)*atan2(u.x,u.z)
  want_gap+=(-1. if q==0 else 1.)*atan2(v.x,v.z)
  peak=maxf(peak,ray.angle_to(towards))
  slips=maxf(slips,axis.z.angle_to(ray))
  # Shallow under-glass refraction estimate at the optical centre. This is
  # viewpoint dependent and separate from the rig's fixed ray.
  var back=(axis.inverse()*(pivot.direction_to(camera)))*.804
  var refract=axis*(vector+Vector3(back.x*1.102,back.y*1.102,.0)).normalized()
  painted+=refract
  axes+=ray
  orig+=axis.z
  errors.append(rad_to_deg(ray.angle_to(towards)))
  heads.append([rad_to_deg(atan2(v.x,v.z)),rad_to_deg(-asin(clampf(v.y,-1.,1.)))])
 var bisector=axes.angle_to(expected)
 var wide=skull.inverse()*expected
 var off=Vector2(atan2(wide.x,wide.z),-asin(clampf(wide.y,-1.,1.)))
 var front=absf(off.x)<.204 and absf(off.y)<.098
 check(axes.is_finite() and not axes.is_zero_approx() and target.is_finite(),"Non-finite ray")
 check(stale<.000015,"Globe pose uniform drift "+str(stale))
 check(centre.distance_to(target)>.06,"Near pole")
 var result=[id,angle,tilt,zoom,control,centre.distance_to(target),rad_to_deg(off.x),rad_to_deg(off.y),rad_to_deg(scan.x),rad_to_deg(scan.y),rad_to_deg(bisector),rad_to_deg(peak),rad_to_deg(slips),rad_to_deg(orig.angle_to(expected)),rad_to_deg(gap),rad_to_deg(want_gap),rad_to_deg(painted.angle_to(expected)),stale]
 if verbose:result.append_array([xyz(centre),xyz(target),xyz(axes.normalized()),errors,heads])
 if not sets.has(tag):sets[tag]=[]
 sets[tag].append(result)
func add_cam()->Camera3D:
 var camera=Camera3D.new()
 root.add_child(camera)
 return camera
func lab():
 var scene=load("res://src/lab.gd").new()
 root.add_child(scene)
 scene.set_process(false)
 scene.sound.mute(true)
 var rig:Skeleton3D=scene.skeleton
 var pupil=scene.pupil
 var offset=report(rig,pupil,"lab")
 scene.paused=true
 scene.lens_gaze=true
 scene.position_clip(15.)
 for kind in [0,1]:
  scene.expression_enabled=kind==1
  var count=0
  for zoom in [.147,.278,.56,1.08,2.11,4.86]:
   for turn in range(-66,67,3):
    for pitch in [-5.,.0,6.]:
     scene.azimuth=turn
     scene.elevation=pitch
     scene.height=zoom
     scene.release_gaze()
     scene.center=eye_midpoint(rig)
     scene.update_camera()
     scene.fixate(.0)
     pupil.contour()
     var lens=scene.camera.global_position
     measure("labFace" if kind else "labClip",count,rig,pupil,offset,lens,lens,true,scene._attention,scene.acting.offset if kind else Vector2.ZERO,turn,pitch,zoom)
     count+=1
 scene.position_clip(7.)
 for expr in scene.acting.POSES.size():
  scene.acting.next(expr-scene.acting.state,true)
  for mode in 4:
   scene.reset_lens(mode)
   scene.fixate(.0)
   pupil.contour()
   var lens=scene.camera.global_position
   measure("labReal",expr,rig,pupil,offset,lens,lens,true,scene._attention,scene.acting.offset,scene.azimuth,scene.elevation,scene.height)
 scene.release_gaze()
 pupil.clear()
 scene.free()
func gallery():
 var view=load("res://folio/viewer.gd").new()
 root.add_child(view)
 view.setup(Vector2i(912,627))
 view.clean=true
 view.select("hero",0)
 view.gaze=true
 var rig:Skeleton3D=view.eyes
 var offsets=report(rig,view.pupil,"gallery")
 view.frozen=true
 var id=0
 for radius in [.071,.128,.302,.763,1.46,1.983]:
  for angle in range(-66,67,3):
   for pitch in [-.086,.0,.116]:
    view._angle=deg_to_rad(angle)
    view._pitch=pitch
    view._default_span=radius
    view._span=radius
    view._aim=view._eye_position-Vector3(.0,.0,.024 if radius<.215 else .058)
    view._target=view._aim
    view._zoom=1.
    view.advance(.0)
    var at:Vector3=view.lens.global_position+view.lens.global_basis.x*view.lens.h_offset+view.lens.global_basis.y*view.lens.v_offset
    measure("gallery",id,rig,view.pupil,offsets,at,at,true,view._attention,view.acting.offset,angle,rad_to_deg(pitch),radius)
    id+=1
 view.wipe();view.free()

# F3 has its own camera, actor, FOV and still-pose restore logic. Isolate only
# collision queries, replacing the surrounding map by clear controls.
class EmptySpace:
 var townsfolk=[]
 func camera_fraction(_a:Vector3,_b:Vector3):return 1.
func photo():
 var view=load("res://folio/viewer.gd").new()
 root.add_child(view)
 view.setup(Vector2i(1024,576))
 view.clean=true
 view.select("hero",0)
 view.advance(.0)
 var body=view.actor
 var cam=add_cam()
 cam.environment=Environment.new()
 var chamber=load("res://photo/chamber.gd").new()
 view.add_child(chamber)
 chamber.size=Vector2i(1024,576)
 var hero=view.fighter
 var field={"views":[{"cam":cam}],"bodies":{hero.id:body}}
 var space={"players":[hero],"limit":1,"land":EmptySpace.new()}
 chamber.host={"field":field,"sim":space,"seat":0}
 chamber.own_world_3d=false
 chamber.add_child(chamber.cam)
 chamber.cam.add_child(chamber.key)
 chamber.cam.add_child(chamber.edge)
 chamber.cam.add_child(chamber.filter)
 chamber.iris.shader=chamber.Aperture
 chamber.cam.near=.021
 chamber.select(0)
 chamber.track=true
 var rig=chamber.eyes
 var pupil=chamber.pupil
 var offsets=report(rig,pupil,"photo")
 var id=0
 for mode in [4,3,2]:
  chamber.frame_id=mode
  chamber.reset()
  for zoom in [.88,1.48]:
   for turn in range(-66,67,3):
    for pitch in [-5.,.0,6.]:
     chamber.angle=deg_to_rad(turn)
     chamber.tilt=deg_to_rad(pitch)
     chamber.zoom=zoom
     chamber.expression=0
     chamber.update_image()
     var at=chamber.cam.global_position
     measure("photo",id,rig,pupil,offsets,at,at,true,1.,chamber.brush.offset,turn,pitch,chamber.span)
     id+=1
 for expr in range(-1,chamber.brush.POSES.size()):
  chamber.expression=expr
  if expr>=0:chamber.brush.next(expr-chamber.brush.state,true)
  for plan in 6:
   chamber.frame_id=plan
   chamber.reset()
   var at=chamber.cam.global_position
   measure("photoReal",expr,rig,pupil,offsets,at,at,true,1.,chamber.brush.offset,rad_to_deg(chamber.angle),rad_to_deg(chamber.tilt),plan)
 chamber.finish()
 chamber.free()
 cam.free()
 view.wipe()
 view.free()
func title():
 var vista=load("res://world/vista.gd").new()
 var art=load("res://world/brush.gd").new()
 root.add_child(vista)
 # Use Vista's real 19.43 second time loop. The hillside is left out.
 vista.actor.setup(0,vista.CENTER,PI+.38)
 vista.actor.anim_seed=1.49
 vista.add_child(vista.hero)
 vista.hero.layer=32
 vista.hero.build(art,vista.actor,true)
 vista.hero.courier.portrait=true
 var watcher=vista.watcher
 watcher.setup(vista.hero)
 var cam=add_cam()
 var offsets=report(watcher.rig,watcher.light,"title")
 for j in 584:
  var t=j/30.
  vista.aim(cam,t)
  vista.tick(t)
  var passing=watcher.score.fleck(t,4.816,7.317,.356)
  var ship=watcher.score.fleck(t,13.612,17.091,.477)
  var below=watcher.score.fleck(t,10.314,11.041,.266)
  var mark=vista.camera_mark+Vector3(-.62*passing-.341*ship,.045+.177*passing-.233*below+.074*ship,.0)
  measure("title",j,watcher.rig,watcher.light,offsets,mark,cam.global_position,true,.975,watcher.score.offset,passing,ship,below)
 watcher.light.clear()
 vista.wood.free();vista.archive.free();vista.warm.free();vista.cool.free();vista.ring.free()
 vista.free()
 cam.free()
class Clock:
 func tick(_clock:float):pass
func letter():
 var stage=load("res://prologue/waystation.gd").new()
 var coverage=load("res://prologue/coverage.gd").new()
 var marks=load("res://prologue/airmail.gd")
 var skip=Clock.new()
 stage.field={"sky":skip,"art":skip}
 root.add_child(stage)
 var cam=add_cam()
 stage.brush=load("res://world/brush.gd").new()
 stage.rig_quality=2
 stage.needle=Node3D.new()
 stage.halo=MeshInstance3D.new()
 for piece in [stage.needle,stage.halo,stage.glow,stage.fill,stage.iris,stage.key]:
  stage.add_child(piece)
 stage._mail();stage._reader()
 stage.installed=true
 coverage.setup(stage,cam)
 var lead=stage.reader
 var offsets=report(lead.rig,lead.pupil,"letter")
 var last=roundi((marks.MARKS[9][0]-marks.READ_AT)*30.)-1
 for f in COUNT:
  var t=marks.READ_AT+float(f)/30.
  if f<=last:coverage.move(t)
  else:stage.step(t)
  measure("letter",f+1,lead.rig,lead.pupil,offsets,lead.eye_focus,cam.global_position,false,1.-lead.closure,Vector2.ZERO,coverage.shot)
 stage.free()
 cam.free()
func seal():
 var bearer=load("res://invest_hero/bearer.gd").new()
 root.add_child(bearer)
 for key in ORDERS:
  bearer.setup(key,ORDERS.find(key)%2)
  var offsets=report(bearer.rig,bearer.pupil,key)
  for f in COUNT:
   bearer.seek(f/30.)
   measure(key,f+1,bearer.rig,bearer.pupil,offsets,bearer.aiming,bearer.aiming,false,1.-bearer.closure)
 bearer.free()

