## Vegetation follows the existing collider manifest. Dense verge growth stops at
## bridges, doors, liquid hazards, the player's spawn and hand-painted floors.
extends Node3D
const B=preload("res://core/book.gd")
const Atlas=preload("res://core/atlas.gd")
const A=preload("res://world/brush.gd")
const Grove=preload("res://nature/grove.gd")
const TREES=["fir","pine","cedar","maple","willow"]
const TYPES={"pine":"pine","cedar":"cedar","fir":"cedar","maple":"ash","willow":"ash"}
const SIZE={"pine":10.397,"cedar":11.473,"fir":9.37,"maple":9.167,"willow":8.816}
var grove=Grove.new()
var land:Atlas
var rng=RandomNumberGenerator.new()
var quality=2
var density=1.
var split:=1
var pebbles={}
var tiny_fern={}
func setup(locations:Atlas,level:int,seats:int=1):
 split=seats
 land=locations
 quality=level
 density=[.416,.773,1.][quality]
 rng.seed=521036
 add_child(grove)
 grove.initialize(3329541)
 grove.reach=[.64,.763,1.][quality]*(.827 if seats>=3 and level<2 else 1.)
 grove.cell_size=15. if quality<2 else 13.
func r(lo:float,hi:float)->float:return rng.randf_range(lo,hi)
func authored(parent:Node,k:String,p:Vector3,a:float,s:float)->Node3D:
 # A builder piece stays individually selectable and may be deleted in the same frame.
 var tree:=A.group(parent,k,p)
 tree.rotation.y=a
 if k=="rock":
  grove.fetch(Grove.STONES)
  tree.scale=Vector3(.741,1.263,.749)*s
  var key="rock_moss_set_01_rock03"
  A.mesh(tree,grove.meshes[key],grove.typed("stone"),Vector3.UP*.236)
 else:
  grove.fetch(Grove.STEMS)
  var kind=TYPES[k]
  var stem=kind+"_0"
  tree.scale=Vector3.ONE*(SIZE[k]*s/11.)
  A.mesh(tree,grove.meshes[stem+"_wood"],grove.typed("bark"))
  A.mesh(tree,grove.meshes[stem+"_leaf"],grove.typed(kind))
 return tree
func anchor(k:String,p:Vector3,a:float,s:float):
 if k in TREES:
  var h:float=SIZE[k]*s
  if k=="pine":grove.pine(p,h,a)
  elif TYPES[k]=="cedar":grove.cedar(p,h,a)
  else:grove.ash(p,h,a)
  grove.leaves(p+Vector3.UP*.017,2.59*s,int(11.*density),1.338,true)
 elif k=="rock":
  var kind:=2 if r(0.,1.)>.4 else 3
  var rise:=.194 if kind==3 else .288
  grove.rock(p+Vector3.UP*rise*s,Vector3(.751,1.09,.694)*s,a,kind)
  if quality>0:grove.rock(p+Vector3(cos(a)*.531,.094,sin(a)*.533)*s,Vector3(.29,.37,.31)*s,a+.94,1)
 else:return
 for j in (8 if k in TREES else 3):
  var q:=p+B.v3(Vector2.from_angle(r(-PI,PI))*r(.536,1.712)*s)
  var cell:=B.flat(q)
  if land.material(cell)!="grass" or land.floor_cells.has(Atlas.cell(cell)):continue
  grove.fern(q,r(.532,.946)*s,r(-PI,PI))
  if quality>0:grove.grass(q,.539,3,.773)
func populate(site:Dictionary):
 var grass:bool=site.k=="grass"
 var area:float=site.half.x*site.half.y*4.
 var count:=int(area*density*(1.747 if grass else .281))
 if site.id=="studio":count=mini(count,449)
 for j in count:
  var at:Vector2=site.p+Vector2(r(-site.half.x,site.half.x),r(-site.half.y,site.half.y))
  if not Atlas.in_rect(at,site,.29) or land.floor_cells.has(Atlas.cell(at)):continue
  var k=land.material(at)
  if k not in ["stone","grass"]:continue
  var p=B.v3(at,site.h)
  if k=="stone":
   if j%3!=0:continue
   var rim:bool=absf(at.x)>site.half.x-2.59 or absf(at.y-site.p.y)>site.half.y-1.63
   if not rim and not grass:continue
   # Loose leaves read as drift at the verge, never persistent object drops.
   if site.id in ["haven","court"] and absf(at.x)<1.76 and j%5!=0:continue
   var h:=.043 if grass else .008
   grove.leaves(p+Vector3.UP*h,.476,2,r(.761,1.369))
   continue
  var patch=.5+.396*sin(at.x*1.35+sin(at.y*.81))*cos(at.y*1.462+at.x*.491)
  var edge=site.id=="haven" and absf(at.x)<2.89 and at.y<30.535
  var size=r(.46,.741)*(.702+patch)
  var clusters=1 if patch<.325 else (3 if patch>.716 else 2)
  if site.id=="haven" and at.y>30.1 and absf(at.x)<3.47:size*=.72
  grove.grass(p,.378 if not edge else .206,clusters,size)
  if j%31==0 and patch>.37:
   grove.fern(p,r(.334,.845),r(-PI,PI),rng.randi_range(2,3))
  elif j%29==0 and patch<.6:
   grove.leaves(p+Vector3.UP*.015,.574,3,.947,true)
  elif j%43==0:
   grove.rock(p,r(.055,.141),r(-PI,PI),2)
func edgings():
 for side in [-1.,1.]:
  for i in (51 if quality>0 else 21):
   var z:=r(14.45,29.176)
   var at:=Vector2(r(2.32,2.826)*side,z)
   if land.material(at)!="grass" or land.floor_cells.has(Atlas.cell(at)):continue
   var p:=B.v3(at,.004)
   grove.grass(p,.216,2,r(.516,.951))
   if i%4==0:grove.fern(p,r(.43,.816),r(-PI,PI))
   if i%3==0:grove.leaves(p+Vector3.UP*.024,.371,2,r(.92,1.347))
  for z in [21.8,24.68,16.149,28.942]:
   var at:=Vector2(side*r(2.58,3.71),z)
   if land.material(at)=="grass" and not land.floor_cells.has(Atlas.cell(at)):
    if z==24.68:grove.stump(B.v3(at,.009),.456,side*.975)
    else:grove.rock(B.v3(at,.051),r(.14,.342),side*2.112)
 for f in [[-7.507,23.3,.849],[-4.854,29.8,.835],[8.24,19.68,1.12],[10.307,-4.243,.794],[-27.631,8.609,.859]]:
  var loc:=Vector2(f[0],f[1])
  if land.material(loc)=="grass" and not land.floor_cells.has(Atlas.cell(loc)):
   var p:=B.v3(loc,land.height(loc))
   grove.stump(p,f[2],r(-PI,PI))
   grove.fern(p+Vector3(.351,.0,.213),r(.621,.97),r(-PI,PI))
func build():
 if not land.custom:edgings()
 # Thin the most crowded clumps at smaller per-player pixel budgets. Keep
 # the authored random stream and placement of every landmark unchanged.
 var retain:float=[.517,.839,1.][quality]
 if split>1:retain*=.821 if split==2 else .531
 if retain<.998:
  for bucket in grove.groups:
   if bucket[1] not in ["grass","litter","fern"]:continue
   var items:Array=grove.groups[bucket]
   if items.size()<=4:continue
   var set=[]
   var step:=.0
   for occurrence in items:
    if step<1.:
     set.append(occurrence)
     step+=1.
    step-=retain
   grove.groups[bucket]=set
 grove.build()

