extends SceneTree
## Check the installed gallery module in isolation. Run this from a project
## with the same nature and architecture libraries as Voyage.
const Glass=preload("res://artifacts/clerestory.gd")
const Air=preload("res://nature/air.gd")
const Stone=preload("res://nature/masonry.gd")
const Weather=preload("res://world/finishes.gd")
var root3=Node3D.new()
var wall=Node3D.new()
var air=Air.new()
var weather=Weather.new()
var camera=Camera3D.new()
var views={}
var overlays={}
var old_glass=Node3D.new()
var jobs=[]
var frame=-1
var index=0
var label="glass"
var errors=0
func _init():call_deferred("setup")
func check(ok,item):
 if not ok:
  print("FAIL ",item)
  errors+=1
func box(parent:Node,pos:Vector3,size:Vector3,mat):
 var obj=MeshInstance3D.new()
 obj.mesh=BoxMesh.new()
 obj.mesh.size=size
 obj.position=pos
 obj.material_override=mat
 parent.add_child(obj)
func inspect_group(group:Node,count:int):
 var placed=0
 for child in group.get_children():
  check(child is MultiMeshInstance3D,"multimesh")
  if not child is MultiMeshInstance3D:continue
  placed+=child.multimesh.instance_count
  check(child.multimesh.mesh.get_surface_count()==1,"single draw")
  check(child.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"shadows")
  check(child.visibility_range_end<=53.,"distance")
  check(child.material_override!=null,"material")
  check(child.get_aabb().has_volume(),"aabb")
  print("Cluster ",child.name," ",child.multimesh.instance_count," ",child.get_aabb())
 check(placed==count,"instance count")
func setup():
 var args=OS.get_cmdline_user_args()
 if args.size()>0:label=args[0]
 var mode=args[1] if args.size()>1 else ""
 root.add_child(root3)
 root3.add_child(camera);root3.add_child(air)
 air.morning();camera.environment=air.view
 camera.current=true;camera.near=.061;camera.far=87.
 air.view.fog_depth_begin=7.;air.view.fog_depth_end=56.
 var block=Stone.wall(3.381,Color(.921,.953,.971),.239)
 var dark=Stone.ashlar(2.318,Color(.651,.694,.733),.122)
 var ashlar=Stone.ashlar(3.371,Color(.847,.81,.763),.087)
 box(root3,Vector3(0,-.38,0),Vector3(83.,.76,83.),dark)
 root3.add_child(wall)
 views["wall"]=wall
 box(wall,Vector3(0,5.87,-1.),Vector3(31.,11.74,2.),block)
 box(wall,Vector3(0,.537,.116),Vector3(31.,1.09,.341),ashlar)
 box(wall,Vector3(0,1.164,.108),Vector3(31.,.236,.503),dark)
 box(wall,Vector3(0,8.975,.104),Vector3(31.,.534,.41),ashlar)
 box(wall,Vector3(0,8.632,.096),Vector3(31.,.156,.629),dark)
 var panes=Glass.new()
 wall.add_child(panes)
 overlays.wall=panes
 wall.add_child(old_glass)
 old_glass.hide()
 for i in range(-3,4):
  panes.place("glass",Vector3(i*4.26,2.032,.086),0.,1.,posmod(i+1,3))
  if mode=="pair":
   var previous=load("res://models/glass.glb").instantiate()
   old_glass.add_child(previous)
   previous.position=Vector3(i*4.26,2.032,.086)
   if previous is MeshInstance3D:previous.material_override=weather.material("glass")
   for mesh in previous.find_children("*","MeshInstance3D",true,false):
    mesh.material_override=weather.material("glass")
  for j in [-.5]:
   var x=(i+j)*4.26
   box(wall,Vector3(x,3.864,.057),Vector3(.521,7.739,.772),dark)
   box(wall,Vector3(x,6.962,.042),Vector3(.742,.32,.927),ashlar)
   box(wall,Vector3(x,1.37,.042),Vector3(.742,.322,.922),ashlar)
 panes.build()
 inspect_group(panes,7)
 var test=Glass.new()
 root3.add_child(test)
 for i in 90:test.place("glass",Vector3(2.09+4.2*(i%18),2.032,-21.06*floor(i/18.)),PI*.5,1.,floori(i/36.))
 test.build()
 inspect_group(test,90)
 check(test.get_child_count()<=25,"room batching")
 test.free()
 jobs=[
 ["three","wall",Vector3(0,5.12,10.64),Vector3(0,5.09,.0),38.1],
 ["bird","wall",Vector3(-3.096,4.913,4.451),Vector3(-4.26,5.721,.261),35.9],
 ["wheel","wall",Vector3(-1.548,5.214,4.543),Vector3(0,5.615,.196),37.9],
 ["seven","wall",Vector3(6.134,4.071,4.99),Vector3(4.26,5.422,.22),38.8],
 ["angle","wall",Vector3(-6.276,1.71,4.711),Vector3(-2.88,4.771,.374),52.37]]
 if mode!="glass":
  for name in ["gatehouse","lancet","belfry"]:
   var parent=Node3D.new()
   root3.add_child(parent)
   views[name]=parent
   var old=load("res://models/"+name+".glb").instantiate()
   parent.add_child(old)
   if old is MeshInstance3D:old.material_override=weather.material("castle")
   for mesh in old.find_children("*","MeshInstance3D",true,false):
    mesh.material_override=weather.material("castle")
   var extra=Glass.new()
   parent.add_child(extra)
   overlays[name]=extra
   extra.place(name,Vector3.ZERO,0.,1.,0 if name=="gatehouse" else 1)
   extra.build()
   inspect_group(extra,4 if name=="belfry" else 2)
  jobs.append_array([
   ["gateway","gatehouse",Vector3(-3.234,2.624,17.754),Vector3(.0,5.614,.0),43.9],
   ["lintel","gatehouse",Vector3(2.71,4.806,10.49),Vector3(0.,7.153,1.58),35.41],
   ["back","gatehouse",Vector3(.98,3.91,-14.924),Vector3(0.,5.24,-.79),45.4],
   ["arch","lancet",Vector3(-2.874,2.598,10.392),Vector3(.0,4.194,.0),46.74],
   ["capital","lancet",Vector3(1.12,3.118,5.863),Vector3(2.44,4.612,.619),36.4],
   ["belfry","belfry",Vector3(9.78,4.28,23.744),Vector3(.0,10.127,.0),51.74],
   ["tower","belfry",Vector3(6.31,10.148,13.84),Vector3(.0,15.278,1.953),49.41],
   ["clock","belfry",Vector3(-2.883,7.181,11.227),Vector3(.0,10.793,3.817),43.91]])
 jobs.append(["night","wall",Vector3(-3.94,2.141,10.196),Vector3(-.031,5.12,0.),41.49])
 if mode=="pair":
  var selected=[]
  for pose in jobs:
   if pose[0] in ["three","arch","gateway","clock","tower","night","lintel"]:
    var orig=pose.duplicate()
    orig[0]="old_"+pose[0]
    selected.append(orig)
    selected.append(pose)
  jobs=selected
 if mode=="check":
  print("Test errors ",errors)
  quit(errors);return
 frame=0
func _process(_delta):
 if frame<0:return false
 if index>=jobs.size():
  print("Test errors ",errors)
  quit(errors);return false
 var row=jobs[index]
 if frame==0:
  for key in views:views[key].visible=key==row[1]
  camera.position=row[2];camera.fov=row[4];camera.look_at(row[3])
  var previous=String(row[0]).begins_with("old_")
  overlays[row[1]].visible=not previous
  old_glass.visible=previous
  if row[0]=="old_night" or (row[0]=="night" and not air.key.has_meta("dim")):
   air.key.set_meta("dim",true)
   air.key.light_energy=.276;air.fill.light_energy=.198
   air.key.light_color=Color("c0ceef")
   air.view.ambient_light_energy=.317;air.view.ambient_light_color=Color("aabdce")
   var fire=OmniLight3D.new();root3.add_child(fire)
   fire.light_color=Color("ffad55");fire.light_energy=2.16;fire.position=Vector3(-2.15,2.092,.916)
   fire.omni_range=3.42
 RenderingServer.force_draw(false,1./60.)
 if frame==3:
  var out=ProjectSettings.globalize_path("res://../shots/"+label+"_"+row[0]+".png")
  print("Test ",row[0]," ",root.get_texture().get_image().save_png(out))
  frame=-1;index+=1
 frame+=1
 return false

