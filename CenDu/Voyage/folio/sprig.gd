## A close-up, an overhead view and a wind-following detail of one living specimen.
extends RefCounted
const Herbs=preload("res://herbal/herbarium.gd")
const SPAN={
 "herb_haven":.592,"herb_court":.525,"herb_fen":.541,"herb_kiln":.549,
 "herb_bell":.351,"herb_keep":.407,"herb_spire":.781
}
var key:=""
var plant:Node3D
var time:=.0
var blowing:=true
var radius:=.0
var height:=.0
func install(pivot:Node3D,id:String)->bool:
 plant=Herbs.craft(id)
 if plant==null:return false
 key=id
 var bounds:Vector2=Herbs.Notes.BOUNDS[id]
 radius=bounds.x
 height=bounds.y
 pivot.add_child(plant)
 plant.pose(.0)
 return true
func center()->Vector3:
 return Herbs.focus(key,time)+Vector3.UP*float({"herb_fen":.033,"herb_court":.008,"herb_kiln":-.012,"herb_spire":.008}.get(key,.0))
func animate(dt:float):
 if blowing and dt>0.:
  time=fposmod(time+dt,8.)
  plant.pose(time)
func look(mode:int,aspect:float)->Array:
 var angle:=Herbs.view(key)
 var overhead:=float({"herb_haven":1.293,"herb_court":1.229,"herb_fen":1.411,"herb_kiln":1.375,"herb_bell":1.465,"herb_keep":1.553,"herb_spire":1.174}[key])
 var tall:=minf(1.,aspect/1.38)
 var front:=float({"herb_haven":1.554,"herb_court":1.611,"herb_fen":1.549,"herb_kiln":1.307,"herb_bell":1.779,"herb_keep":1.852,"herb_spire":1.789}[key])
 if mode==1:
  return [center(),float(SPAN[key])/tall,angle.x,angle.y]
 if mode==2:
  return [Vector3(.0,height*.618,.0),overhead/tall,angle.x,1.118 if key=="herb_bell" else 1.271]
 return [Vector3(.0,height*.514,.0),front/tall,angle.x,angle.y]
