## Render the real journey assets together under the studio lighting rig.
## Use a standalone Godot project with Voyage/residents and Lab studio files.
extends SceneTree
const Local=preload("res://world/locals.gd")
const Box=preload("res://world/lightbox.gd")
const ALT={"ling":1.704,"mu":1.781,"lu":1.793,"yan":1.805,"su":1.663,"po":1.757,"chi":1.888,"bai":1.708,"ke":1.736,"jin":1.823,"lou":1.861,"nia":1.674,"yuan":1.788,"li":1.803}
const ROWS=[
 ["lu","ke","nia","ling","bai","su","yuan"],
 ["lou","jin","mu","chi","yan","po","li"]]
const YAW=[[26.,-12.,14.,-14.,-25.,12.,-22.],[25.,-19.,22.,-11.,17.,-21.,-19.]]
var port:=SubViewport.new()
var lens:=Camera3D.new()
var set_light:=Box.new()
var actors:=Node3D.new()
var side_shade:Material
var width=1600
var wanted=[]
func _initialize():
 call_deferred("take")
func band(span:Vector3,position:Vector3,colour:String,m:=.05):
 var stone:=MeshInstance3D.new()
 var surface:=StandardMaterial3D.new()
 surface.albedo_color=Color(colour)
 surface.metallic=m
 surface.roughness=.758 if m<.056 else .411
 var shape:=BoxMesh.new()
 shape.size=span
 stone.mesh=shape
 stone.material_override=surface
 actors.add_child(stone)
 stone.position=position
 return stone
func stage():
 set_light.setup(lens)
 set_light.shadow.visible=false
 set_light.backdrop.material_override.set_shader_parameter("focus_color",Color("708886"))
 set_light.backdrop.material_override.set_shader_parameter("rim_color",Color("101e27"))
 for o in set_light.get_children():
  if o is MeshInstance3D and o!=set_light.shadow:
   o.material_override.shader=o.material_override.shader.duplicate()
   o.material_override.shader.code=o.material_override.shader.code.replace("p=wpos.xz","p=wpos.xz*vec2(.48,.92)")
   o.mesh.size=Vector2(21,10)
 set_light.key.shadow_opacity=.562
 set_light.key.directional_shadow_max_distance=21.
 set_light.env.ambient_light_energy=.402
 set_light.env.tonemap_exposure=1.054
 lens.current=true
 lens.near=.024;lens.fov=15.3
func build_cast(double:bool=true,select:=0):
 for o in actors.get_children():o.free()
 if double:
  var h=.566
  for step in 3:
   var y=h*(step+1.)/3.
   var d=-.483-.173*step
   band(Vector3(7.081,h/3.,1.57),Vector3(.0,y-h/6.,d-.785),"142327")
   band(Vector3(7.104,.023,1.62),Vector3(.0,y-.01151,d-.785),"28373c")
   band(Vector3(7.097,.005,1.618),Vector3(.0,y-.033,d-.785),"dbb57b",.59)
 for row in 2:
  if not double and row!=select:continue
  for i in 7:
   var id=ROWS[row][i]
   var person:=Local.new()
   actors.add_child(person)
   assert(person.setup(id,true))
   var rest:=i-3
   var rear:=row==1 and double
   var z=(.226 if not rear else -1.116)-(.033 if not rear else .021)*rest*rest
   var x:=rest*(.742 if not rear else .848)
   if double:x+=(-.201 if rear else .19)
   var angle:float=YAW[row][i]
   person.scale=Vector3.ONE*ALT[id]/1.859
   person.position=Vector3(x,.566 if rear else 0.,z)
   person.rotation_degrees.y=angle
   var t:float=(4.*(3.786+sin(person.offset)*.59)-person.offset+1.737+.196*i)/sqrt(person.pace)
   var eye:float=-deg_to_rad(angle)*.461-.013*rest
   var gesture:float=(.144 if id=="ling" else .713) if id in ["lou","ke","ling","yuan"] else .0
   person.advance(0.,t,eye,.019,gesture,.0)
   person.rig.force_update_all_bone_transforms()
   var shade=set_light.shadow.duplicate()
   actors.add_child(shade)
   shade.visible=true
   shade.position=person.position+Vector3(.016,.001,.006)
func shoot(name:String,factor:float,height:float,target:Vector3,pitch:=.077):
 port.size=Vector2i(width,roundi(width/factor))
 var dist=height*.5/tan(.5*deg_to_rad(lens.fov))
 lens.position=target+Vector3(.0,sin(pitch),cos(pitch))*dist
 lens.look_at(target)
 for i in 4:
  RenderingServer.force_draw(false,1./60.)
  await process_frame
 var image=port.get_texture().get_image()
 var dest=ProjectSettings.globalize_path("res://../shots/"+name+".png")
 assert(image.save_png(dest)==OK)
 print("Saved ",name," ",image.get_size())
func take():
 var args=OS.get_cmdline_user_args()
 if args.size()>0:width=int(args[0])
 wanted=Array(args[1].split(",")) if args.size()>1 else ["seven"]
 root.add_child(port)
 port.own_world_3d=true
 port.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 port.msaa_3d=Viewport.MSAA_4X
 port.add_child(lens)
 port.add_child(set_light)
 port.add_child(actors)
 stage()
 if "seven" in wanted:
  build_cast()
  await shoot("seven",2.237,3.042,Vector3(0,1.183,-.4))
 if "near" in wanted:
  build_cast()
  await shoot("seven_near",3.091,2.071,Vector3(0,1.569,-.4),.011)
 for i in 2:
  if "row"+str(i) in wanted:
   build_cast(false,i)
   await shoot("seven_row"+str(i),2.59,2.298,Vector3(0,.961,.0))
 quit()

