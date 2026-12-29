## A gallery is assembled from the same dimensions as the underlying fort.
## Edge stains and rubble are deliberately flat and avoid authored floor cells.
extends Node3D
const A=preload("res://world/brush.gd")
const B=preload("res://core/book.gd")
const Atlas=preload("res://core/atlas.gd")
const Motes=preload("res://nature/sunbeams.gd")
const GLOW=preload("res://shaders/rose.gdshader")
const SEAM=preload("res://shaders/seam.gdshader")
const SUN=Vector3(.663,.621,.419)
var windows=[]
var bases=[]
var debris={}
var rng=RandomNumberGenerator.new()
var land:Atlas
var low=false
var brush:A
func fill(stage:Atlas,art:A,woods,level:int):
 low=level<=0
 brush=art
 rng.seed=337819
 land=stage
 for d in land.castles:
  if d.k in ["wall","gallery"]:flank(d,woods)
 if not low:lattice(level)
 for cell in debris:
  var obj=A.mesh(self,debris[cell].form(),brush.weather.material("rock"),Vector3.ZERO,false)
  obj.visibility_range_end=18.6
 debris.clear()
 var plane=PlaneMesh.new()
 plane.size=Vector2.ONE
 var material=ShaderMaterial.new()
 material.shader=SEAM
 material.render_priority=-1
 brush.multimesh(self,plane,material,bases,false)
 bases.clear()
 if not low:
  var light=ShaderMaterial.new()
  light.shader=GLOW
  brush.multimesh(self,plane,light,windows,false)
  windows.clear()

func r(lo:float,hi:float)->float:return rng.randf_range(lo,hi)
func chip(pos:Vector3,magnitude:float):
 var cell=Vector2i(int(pos.x/21.),int(pos.z/18.))
 if not debris.has(cell):debris[cell]=A.Batch.new()
 var dust=debris[cell]
 var base=pos+Vector3.UP*.006
 var up=Vector3(r(-.49,.53),r(.36,.78),r(-.28,.47))*magnitude
 var tilt=Vector3(r(-.172,.39),-.426,r(-.329,.27))*magnitude
 dust.prism(base+tilt,base+up,magnitude*r(.697,1.163),magnitude*r(.147,.664),Color.WHITE,5)
func flank(d,woods):
 var xwall:bool=d.size.x>d.size.z
 var axis:=Vector3.RIGHT if xwall else Vector3.BACK
 var front:=Vector3.BACK if xwall else Vector3.RIGHT
 var width=maxf(d.size.x,d.size.z)
 var depth=minf(d.size.x,d.size.z)
 var count=ceili(width*.815)
 var spread=width/count
 for sign0 in [-1.,1.]:
  var face=front*sign0
  var u=Vector3.UP.cross(face)
  var origin=d.pos+face*(depth*.5+.048)
  for i in count:
   var mid=origin+u*spread*(i+.5-.5*count)
   var sample=B.flat(mid+face*.612)
   var h=land.height(sample)
   if absf(h-d.pos.y)>.58 or land.material(sample) not in ["stone","grass"]:continue
   var inside=true
   for s in [-.5,.5]:
    if absf(land.height(B.flat(mid+face*1.25+u*s*spread))-h)>.24:inside=false;break
   if not inside:continue
   mid.y=h+.012
   bases.append(Transform3D(Basis(u*(spread+1.02),Vector3.UP,face*1.77),mid+face*.748))
   if low:continue
   if i%4==2 and (d.k!="gallery" or sample.y< -48. or sample.x>46.):
    var slope=atan2(-face.x,-face.z)
    var vine=mid+Vector3.UP*(d.pos.y+d.size.y+.151-mid.y)+face*.177
    var size0=r(.925,1.834)
    woods.grove.vine(vine,Vector3(size0,size0*r(1.,1.214),size0),slope,0)
    if d.k!="gallery":woods.grove.vine(vine+u*1.14,size0*.754,slope,1)
   var seedpoint:Vector3=mid+face*r(.22,.724)+u*r(-.461,.496)
   var gcell=Atlas.cell(B.flat(seedpoint))
   if land.floor_cells.has(gcell):continue
   if i%4==0 and d.k=="gallery":
    var lean=r(.17,.497)
    woods.grove.fern(seedpoint,lean,r(-PI,PI))
   elif i%2==0:woods.grove.leaves(seedpoint,.423,4,r(.791,1.119))
   for j in rng.randi_range(3,10):
    var p=seedpoint+u*r(-.341,.413)+face*r(-.103,.367)
    chip(p,r(.018,.083))

func lattice(level:int):
 var shafts=Motes.new()
 add_child(shafts)
 shafts.initialize(SUN,34771)
 # Bundled columns through the tree canopy. Fine dust stays close to the camera.
 for v in [[-3.,.0,21.8,9.47,1.08],[4.17,.02,26.12,8.23,.71],[-7.,.04,28.4,10.,.97],[4.14,1.48,-1.43,11.1,1.31],[-35.81,1.41,6.1,8.31,1.37],[-27.14,1.424,-4.1,10.8,.91],[32.14,1.478,7.2,8.11,1.4],[-10.12,5.43,-63.41,12.62,1.4]]:
  var at=Vector3(v[0],v[1],v[2])
  if level==2:shafts.bundle(at,v[3],v[4])
  else:shafts.scatter(at,v[3],3.77*v[4],.643,29)
 # Model the stained-glass floor prints as the oblique projection of an arch.
 for v in [[10.28,3.1,-32.65,0],[10.28,3.1,-37.97,0],[10.28,3.1,-43.25,0],[14.11,5.42,-62.01,0],[14.11,5.42,-66.88,0],[14.11,5.42,-71.63,0],[14.11,5.42,-76.58,0],[24.33,1.2,37.91,1],[29.,1.2,37.91,1],[33.65,1.2,37.91,1],[73.,3.2,21.4,0],[73.,3.2,26.86,0],[73.,3.2,32.23,0],[63.09,3.2,38.,1],[68.3,3.2,38.,1]]:
  var window=Vector3(v[0],v[1],v[2])
  var u=Vector3.RIGHT if v[3] else Vector3.FORWARD
  var slope=Vector3(SUN.x,0.,SUN.z)/SUN.y
  var head=5.63 if v[1]>3.15 else 4.87
  var foot=window-slope*head
  foot.y+=.009
  if land.material(B.flat(foot))!="stone":continue
  shafts.scatter(foot,head*1.241,3.41,.862,59 if level==2 else 18)
  shafts.scatter(foot+u*.629,head*1.228,.824,.626,14)
  shafts.scatter(foot-u*.693,head*1.229,.669,.473,8)
  windows.append(Transform3D(Basis(u*3.427,Vector3.UP,slope*5.649),foot))
 for i in 3:
  shafts.scatter(Vector3(39.74+6.32*i,1.582+.612*i,25.69),8.291,3.757,.871,29)
 shafts.build(.174)

