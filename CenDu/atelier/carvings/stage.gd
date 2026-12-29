## Detail views of actual imported meshes through the game renderer.
## Run from a project clone, with a sibling folder called shots.
extends SceneTree
const Art=preload("res://world/brush.gd")
const Shapes=preload("res://carvings/blocks.gd")
const Light=preload("res://nature/air.gd")
const Paving=preload("res://nature/masonry.gd")
const VIEWS={
 "kiln":[
   ["foundry","stack",Vector3(4.414,3.793,10.003),Vector3(.0,3.614,.0),42.4],
   ["loading","stack",Vector3(.744,1.085,3.65),Vector3(.0,.787,.62),46.3],
   ["wheel","stack",Vector3(3.012,.816,1.019),Vector3(1.338,.63,.0),41.8],
   ["gauge","stack",Vector3(-.832,2.253,1.682),Vector3(-.199,2.109,.692),44.2],
   ["work","stack",Vector3(.088,3.373,3.15),Vector3(.0,3.045,.51),48.8],
   ["ice","stack",Vector3(1.581,8.492,1.711),Vector3(.0,7.18,.0),46.9],
   ["twin","stack",Vector3(-5.892,3.397,-9.041),Vector3(.0,3.671,.0),44.1]],
 "rope":[
   ["post","quay",Vector3(-.911,.979,1.712),Vector3(.052,.537,.0),36.7],
   ["whip","quay",Vector3(.548,.948,.432),Vector3(.084,.746,.0),39.1],
   ["tie","quay",Vector3(2.391,.724,.694),Vector3(2.,.575,.0),46.8],
   ["bay","quay",Vector3(-.341,.981,2.168),Vector3(.884,.53,.0),35.3],
   ["rise","peril",Vector3(-1.794,1.571,2.087),Vector3(1.162,.764,.0),33.7]],
 "lamps":[
   ["cup","brazier",Vector3(.766,.165,1.133),Vector3(.0,-.131,.0),37.7],
   ["coals","brazier",Vector3(-.261,1.24,.441),Vector3(.0,-.054,.0),43.1],
   ["light","brazier",Vector3(-1.07,-.662,2.993),Vector3(.0,-.936,.0),43.7],
   ["mount","sconce",Vector3(3.494,-1.611,2.221),Vector3(.0,-1.582,-.368),49.7]],
 "grille":[
   ["gate","seal",Vector3(-1.993,2.892,7.573),Vector3(.0,2.516,.0),39.6],
   ["lock","seal",Vector3(.156,2.574,2.686),Vector3(.0,2.411,.256),44.7],
   ["edge","seal",Vector3(1.363,2.427,1.177),Vector3(.394,2.361,.274),46.2],
   ["talon","seal",Vector3(-1.058,.667,1.439),Vector3(-.71,.647,.06),47.9],
   ["bars","seal",Vector3(-.476,3.884,1.943),Vector3(.241,3.883,.0),44.1],
   ["boss","knight",Vector3(1.04,2.846,3.514),Vector3(.0,2.456,.056),45.3],
   ["back","knight",Vector3(2.793,3.316,-4.217),Vector3(.0,2.531,.0),47.8]],
 "rails":[
   ["post","haven",Vector3(-1.39,1.215,1.652),Vector3(.017,.668,.017),41.3],
   ["roof","haven",Vector3(-.662,1.427,.674),Vector3(.0,1.04,.016),42.7],
   ["band","haven",Vector3(1.727,1.286,1.293),Vector3(1.039,.873,.0),44.1],
   ["span","haven",Vector3(-1.435,2.259,4.529),Vector3(1.618,1.24,.0),36.1],
   ["corbel","keep",Vector3(3.062,.501,1.007),Vector3(3.742,1.533,.0),48.6],
   ["sky","keep",Vector3(9.073,4.339,5.671),Vector3(5.44,2.378,.0),42.3]]
}
var frame:=SubViewport.new()
var scene:=Node3D.new()
var air:=Light.new()
var camera:=Camera3D.new()
var art:=Art.new()
var items:={}
var rows=[]
var index=-1
var step=0
var path=""
var errors=0

func _initialize():start.call_deferred()
func add_stand(name):
 var stand=Node3D.new()
 stand.name=name
 scene.add_child(stand)
 var k="street" if name in ["haven","keep"] else "patina"
 var display
 if name in ["seal","knight"]:
  var eyes=Shapes.grille(stand,name,2.95 if name=="seal" else 3.46)
  if name=="seal":eyes[0].material_override=Shapes.lens(true)
  display=stand.get_node("Grille_"+name)
 else:
  var mat=Art.Wares.postroad() if k=="street" else Art.Wares.surface()
  if name in ["quay","peril"]:mat=Art.Wares.freight()
  if name=="stack":mat=Shapes.fired_clay()
  display=Art.mesh(stand,Shapes.mesh(name),mat)
 var y=.0
 var slope=.0
 var start=.0
 var base=BoxMesh.new()
 base.size=Vector3(56.,.24,14.)
 if name in ["haven","keep","quay","peril"]:
  stand.position.z=14. if name=="haven" else -48.
  slope={"haven":.35,"keep":.29,"quay":.0,"peril":1.7/18.}[name]
  var deck=Art.mesh(stand,base,Paving.ashlar(2.16,Color(.58,.564,.591),.194))
  deck.rotation.z=atan(slope)
  deck.position=Vector3(.0,-.127,-6.781)
  y=-12.
  start=8.
 else:
  y=-2.071 if name=="brazier" else (-3.631 if name=="sconce" else -.003)
 var floor=Art.mesh(stand,base,Paving.ashlar(2.16,Color(.594,.562,.59),.19),Vector3(0.,y-.121,start))
 var stats=display.mesh.surface_get_arrays(0)
 print("Stand ",name,"  ",stats[Mesh.ARRAY_INDEX].size()/3," triangles  ",display.mesh.get_aabb())
 items[name]=stand

func start():
 var args=OS.get_cmdline_user_args()
 path=ProjectSettings.globalize_path("res://../shots/")+args[0]
 for key in args.slice(1):
  for source in VIEWS[key]:
   var record=source.duplicate()
   if args.size()>2:record[0]=key+"_"+source[0]
   rows.append(record)
 frame.size=Vector2i(1200,800)
 frame.msaa_3d=Viewport.MSAA_4X
 frame.own_world_3d=true
 frame.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 root.add_child(frame)
 frame.add_child(scene)
 scene.add_child(camera)
 scene.add_child(air)
 air.morning()
 camera.environment=air.view
 air.view.fog_depth_begin=8.3
 air.view.fog_depth_end=34.
 camera.current=true
 camera.near=.015
 camera.far=56.
 for row in rows:
  if not items.has(row[1]):add_stand(row[1])
 index=0
func _process(_dt):
 if index<0:return false
 if index>=rows.size():
  print("Stands ",rows.size()," captures ",errors," failures")
  index=-1
  quit(1 if errors else 0)
  return false
 var row=rows[index]
 if step==0:
  for key in items:items[key].visible=key==row[1]
  var anchor=items[row[1]].position
  camera.position=anchor+row[2]
  camera.look_at(anchor+row[3])
  camera.fov=row[4]
 RenderingServer.force_draw(false,1./60.)
 if step==2:
  var image=frame.get_texture().get_image()
  if image.save_png(path+"_"+row[0]+".png")!=OK:errors+=1
  print("Shot ",row[0])
  step=-1
  index+=1
 step+=1
 return false
