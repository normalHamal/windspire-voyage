## Four landings, seven open halls. Reproducible with a normal two-metre
## brush. The only visitors here are the local keepers, never campaign actors.
extends RefCounted
const Trial=preload("res://core/trial.gd")
const Atlas=preload("res://core/atlas.gd")
const B=preload("res://core/book.gd")
const NAME:="七潮别院"
# Hall centre, quarter-turns, guild, keeper and guest chest contents.
const ROWS=[
 [-12,12,0,"haven","ling","feather"],[12,12,2,"court","lu","mirror"],
 [-12,0,0,"fen","su","reed"],[12,0,2,"kiln","chi","cinder"],
 [-12,-12,3,"bell","ke","cleats"],[12,-12,3,"keep","lou","ward"],
 [0,-12,3,"spire","yuan","supplies"]]
static func tile(p:Dictionary,k:String,x:int,z:int,h:int):
 Trial.piece(p,k,x,z)
 p.parts.back().h=.375*h
static func make()->Dictionary:
 var p:=Atlas.blank(true)
 for z in range(-16,17,2):
  for x in range(-16,17,2):
   var a:=absi(x)
   var h:=0 if z>=6 else (1 if z>=-4 else (2 if z==-6 else 3))
   if a<=4 and z<=-4:h+=1
   var walk:=z in [-6,6] or a==6 or (a==0 and z>=-6)
   var garden:=a>=12 and z==6
   var threshold:=(z in [0,12] and a in [6,8]) or (z in [-6,-8] and a in [0,12])
   if garden:continue
   var surface:="wood" if threshold or (walk and not z in [-4,6]) else "stone"
   tile(p,surface,x,z,h)
 Trial.piece(p,"spawn",0,12,2)
 for block in ROWS:
  var x:int=block[0]
  var z:int=block[1]
  var angle:int=block[2]
  var face:=B.Hall.axis(angle*PI*.5)
  var side:=face.orthogonal()
  Trial.piece(p,B.Hall.KEY,x,z,angle)
  p.parts.back().guild=block[3]
  Trial.piece(p,block[4],x-2*int(face.x),z-2*int(face.y),(angle+1)%4)
  p.parts.back().type="guest"
  Trial.piece(p,"chest",x-2*int(side.x),z-2*int(side.y),angle,block[5])
 # Careful gaps are left between signposts and the approach to each door.
 Trial.piece(p,"lancet",0,6)
 Trial.piece(p,"camp",0,16)
 for sign_x in [-1,1]:
  var sx:int=sign_x
  for z in [-14,-6,6,14]:
   Trial.piece(p,"maple" if z in [-6,6] else "fir",18*sx,z)
  for z in [-10,10]:
   Trial.piece(p,"rock",18*sx,z)
  for z in [-14,-6,6,14]:
   Trial.piece(p,"shrub",6*sx,z)
  for z in [-10,-2,2,10]:
   Trial.piece(p,"lantern",6*sx,z)
  Trial.piece(p,"rampart",4*sx,6,0)
  Trial.piece(p,"flag",4*sx,14,1 if sx<0 else 3)
  Trial.piece(p,"lantern",2*sx,-6)
  Trial.piece(p,"shrub",2*sx,-4)
  Trial.piece(p,"lantern",2*sx,4)
  Trial.piece(p,"lantern",2*sx,8)
  Trial.piece(p,"maple",4*sx,0)
  Trial.piece(p,"shrub",4*sx,-2)
  Trial.piece(p,"shrub",4*sx,2)
  Trial.piece(p,"flag",14*sx,-6,0)
  Trial.piece(p,"lantern",10*sx,-6)
 return p
