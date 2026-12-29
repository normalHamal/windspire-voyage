## An isolated view of the two outcomes. The story controller owns the
## time cursor, subtitles and audio. Scripted captures may seek directly.
extends SubViewport
const Rail=preload("res://coda/clockwork.gd")
const Weather=preload("res://coda/weather.gd")
const Provisions=preload("res://coda/props.gd")
const Town=preload("res://harbor/wharf.gd")
var duration:float:
 get:return Rail.LENGTH
var kind:="moor"
var marks:Array:
 get:return Rail.LAST if kind=="voices" else Rail.FIRST
var clock:=.0
var quality:=2
var lens:Camera3D
var weather:Weather
var port:Town
var props:Provisions
var failed:=false
var state:Dictionary={}
var stage:Node3D
var shot:=0
var placed:Array[Node3D]=[]

func reset():
 if is_instance_valid(stage):
  stage.free()
 stage=null
 weather=null
 port=null
 props=null
 lens=null
 placed.clear()
 state.clear()
 clock=.0
 shot=0
 failed=false

func setup(ending:String,dimensions:Vector2i=Vector2i(1280,720),grade:int=2)->bool:
 reset()
 if not ending in ["moor","voices"]:
  failed=true
  return false
 kind=ending
 quality=clampi(grade,0,2)
 own_world_3d=true
 handle_input_locally=false
 render_target_update_mode=SubViewport.UPDATE_ALWAYS
 msaa_3d=Viewport.MSAA_4X if quality>=2 else (Viewport.MSAA_2X if quality else Viewport.MSAA_DISABLED)
 resize(dimensions)
 stage=Node3D.new()
 stage.name="Guiting"
 add_child(stage)
 lens=Camera3D.new()
 stage.add_child(lens)
 lens.cull_mask=7
 lens.near=.039
 lens.far=461.
 lens.current=true
 weather=Weather.new()
 stage.add_child(weather)
 weather.setup(self,lens,kind=="voices",quality)
 port=Town.new()
 stage.add_child(port)
 port.setup(quality)
 props=Provisions.new()
 stage.add_child(props)
 if not props.setup(weather,kind=="voices",quality):
  failed=true
  return false
 for n in stage.find_children("*","Node3D",true,false):
  if n is VisualInstance3D:placed.append(n)
 seek(.0)
 return true
func resize(dimensions:Vector2i):
 size=Vector2i(maxi(1,dimensions.x),maxi(1,dimensions.y))
 if weather:weather.resize()

func tick(dt:float):
 if dt!=.0:seek(fposmod(clock+dt,duration))

func seek(seconds:float):
 if failed or not lens:return
 clock=clampf(seconds,.0,duration)
 var d=Rail.sample(kind,clock)
 shot=d.shot
 state=d
 lens.position=d.eye
 lens.look_at(d.focus,Vector3.UP)
 lens.fov=d.fov
 lens.near=.022 if shot==2 else .097
 lens.force_update_transform()
 lens.reset_physics_interpolation()
 port.pose(clock,1. if d.night else .0,d.wave,d.tide)
 props.seek(d)
 weather.seek(d)
 flush_placement()

func flush_placement():
 for n in placed:n.force_update_transform()

