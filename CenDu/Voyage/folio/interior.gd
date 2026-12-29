## Fold the roof for a plan view, step indoors to the writing height, and
## inspect the stamp on its actual stand. No story progression is read.
extends "res://invest_hall/atrium.gd"
const Seals=preload("res://signets/seals.gd")
const FRAMES=["门面","剖面","堂内","印钮"]
const SCALE=.19
var bronze:Node3D
func theme(at:int):
 var place:String=ORDER[at]
 setup(place)
 if bronze:bronze.free()
 bronze=Seals.create(place)
 add_child(bronze)
 bronze.position=SEAT
 bronze.rotation.y=PI
func fit(at:int):
 builder()
 theme(at)
 scale=Vector3.ONE*SCALE
 position.y=.119*SCALE
func look(mode:int)->Array:
 cutaway(mode==1)
 set_exterior(mode>1)
 match mode:
  1:return [to_global(Vector3(.0,.36,.0)),12.67*SCALE,68.,59.]
  2:return [to_global(Vector3(-.036,1.21,.0)),.913*SCALE,103.,9.]
  3:return [to_global(SEAT),.112*SCALE,157.,19.]
  _:return [to_global(Vector3(.0,1.998,.0)),11.12*SCALE,68.,21.]
