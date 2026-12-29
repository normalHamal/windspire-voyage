## Shared bridge fittings, gate lattices, hearths and foundry chimneys.
## All coordinates are metres. No RNG or gameplay/physics state is owned here.
extends RefCounted
const Art=preload("res://world/brush.gd")
static var _forms:Dictionary={}

static func mesh(key:String,part:="body")->Mesh:
 var id:=key+"_"+part
 if not _forms.has(id):
  var root:Node=load("res://carvings/"+key+".glb").instantiate()
  if root is MeshInstance3D:_forms[id]=root.mesh
  else:
   for child in root.get_children():
    if child is MeshInstance3D:_forms[String(child.name)]=child.mesh
  root.free()
 return _forms[id]

## Both sides, even with four seats, use the same geometry and a single batch.
## The split between roads is intentional. The eastern fortress is built to
## another pattern and retains its original deck and uprights.
static func rails(art:Art,parent:Node3D,d:Dictionary)->bool:
 var key:=""
 if d.k=="stone" and d.id in ["haven","keep"]:key=d.id
 if d.k=="wood" and d.id in ["fen","kiln"] and is_equal_approx(absf(d.a.x),15.):key="quay"
 if d.k=="wood" and d.id=="bridge":key="peril"
 if key.is_empty():return false
 var axis:=Vector3(d.axis.x,.0,d.axis.y)
 var east:=Vector3(-axis.z,.0,axis.x)
 var frame:=Basis(axis,Vector3.UP,east)
 var poses:=[]
 for side in [-1.,1.]:
  if d.rail==0 or (d.rail==1 and side>0.):continue
  poses.append(Transform3D(frame,d.a+east*(side*(d.w*.5-.088))))
 if poses.is_empty():return false
 var material:=Art.Wares.freight() if d.k=="wood" else Art.Wares.postroad()
 var run:=art.multimesh(parent,mesh(key),material,poses,true)
 run.name="Rail_"+d.id
 run.lod_bias=.762
 run.visibility_range_end=74.
 return true

static var _lens_mesh:Mesh
static var _lenses:Dictionary={}
static func lens(attuned:bool)->ShaderMaterial:
 if _lenses.has(attuned):return _lenses[attuned]
 var gem:=ShaderMaterial.new()
 gem.shader=preload("res://carvings/eye.gdshader")
 gem.set_shader_parameter("attuned",attuned)
 gem.set_shader_parameter("signal_color",Art.MINT if attuned else Art.RED)
 _lenses[attuned]=gem
 return gem

static func optic()->Mesh:
 if _lens_mesh:return _lens_mesh
 var cut:=Art.Batch.new()
 var points:=[Vector3(.157,0.,0.),Vector3(.0,.174,0.),Vector3(-.157,0.,0.),Vector3(.0,-.174,0.)]
 var deep:=Vector3.FORWARD*.089
 var lip:=Vector3.FORWARD*.043
 var apex:=Vector3.BACK*.0165
 for i in 4:
  var a:Vector3=points[i]
  var b:Vector3=points[(i+1)%4]
  var c:Vector3=(a+b)*.348+Vector3.BACK*.002
  cut.quad(deep+a,deep+b,b+lip,a+lip,Color.WHITE,(a+b).normalized())
  cut.face(a+lip,b+lip,c,Color.WHITE)
  cut.face(c,b+lip,apex,Color.WHITE)
  cut.face(a+lip,c,apex,Color.WHITE)
 _lens_mesh=cut.form()
 return _lens_mesh

## Status lenses are independent from the common rigid lattice. The moving
## root, inset offset, vertical travel and visibility remain owned by Garden.
static func grille(parent:Node3D,key:String,half_width:float)->Array:
 var body:=Art.mesh(parent,mesh(key),Art.Wares.surface())
 body.name="Grille_"+key
 var width:=half_width/(2.95 if key=="seal" else 3.46)
 body.scale.x=width
 body.lod_bias=.97
 var glows:=[]
 for i in (2 if key=="seal" else 1):
  var x:float=(i-.5)*.52*width if key=="seal" else .0
  var glow:=Art.mesh(parent,optic(),lens(false),Vector3(x,2.34,.453),false)
  glow.name="Signal"+str(i)
  glows.append(glow)
 return glows

## Two lamps over the broken lip use a cantilever. Socket heights and real
## flame anchors are identical on both mountings. No light is added here.
static func lamps(art:Art,parent:Node3D,seats:Array):
 var rooms:Dictionary={}
 for p in seats:
  var key:="sconce" if is_equal_approx(p.z,-27.31) else ("crown" if p.z< -54. else ("cross" if p.z< -28. else "porch"))
  if not rooms.has(key):rooms[key]=[]
  rooms[key].append(Transform3D(Basis.IDENTITY,p))
 for key in rooms:
  var shape:="sconce" if key=="sconce" else "brazier"
  var run:=art.multimesh(parent,mesh(shape),Art.Wares.surface(),rooms[key],true)
  run.name="Hearth_"+key
  run.lod_bias=.802
  run.visibility_range_end=66.

static var _fired:ShaderMaterial
static func fired_clay()->ShaderMaterial:
 if _fired:return _fired
 _fired=ShaderMaterial.new()
 _fired.shader=preload("res://carvings/kiln.gdshader")
 var copper:=Art.Wares.surface()
 for k in ["scale_iron","scale_relief","scale_arm","granite","granite_relief"]:
  _fired.set_shader_parameter(k,copper.get_shader_parameter(k))
 return _fired

static func kiln(root:Node,p:Vector3,scale_factor:float,yaw:float)->Node3D:
 var hold:=Art.group(root,"stack",p)
 hold.scale=Vector3.ONE*scale_factor
 hold.rotation.y=yaw
 var body:=Art.mesh(hold,mesh("stack"),fired_clay())
 body.name="body"
 body.lod_bias=.947
 return hold
