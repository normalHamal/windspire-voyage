extends SceneTree
const F=preload('res://raptor/specimen.gd')
## A proof reader for imported meshes. Animations are sought in absolute
## time and each camera is rendered manually, matching the game's clock.
var hall:=Node3D.new()
var camera:=Camera3D.new()
var cast={}
var samples=[]
var frame:=-1
var phase:=0
var output=""
var tag=""
var problems:=0
var exhibit=false
func check(test:bool,note:String):
 if not test:problems+=1;print("FAIL ",note)
func light(pos:Vector3,level:float,tone:Color):
 var source=DirectionalLight3D.new()
 source.light_color=tone
 source.light_energy=level
 hall.add_child(source)
 source.position=pos
 source.look_at(Vector3.ZERO)
func _init():call_deferred("setup")
func setup():
 var args=OS.get_cmdline_user_args()
 tag=args[0]
 var mode=args[1]
 output=ProjectSettings.globalize_path("res://../shots")
 root.add_child(hall)
 hall.add_child(camera)
 camera.current=true
 camera.fov=22.
 camera.near=.006
 camera.far=31.
 root.msaa_3d=Viewport.MSAA_4X
 var world=WorldEnvironment.new()
 var env=Environment.new()
 env.background_mode=Environment.BG_COLOR
 env.background_color=Color("263849")
 env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
 env.ambient_light_color=Color("ebefff")
 env.ambient_light_energy=.551
 env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
 env.tonemap_mode=Environment.TONE_MAPPER_ACES
 env.tonemap_exposure=1.09
 env.tonemap_white=2.465
 world.environment=env
 hall.add_child(world)
 light(Vector3(-.88,1.26,1.31),1.344,Color("ffe1bf"))
 light(Vector3(1.13,.304,.63),.541,Color("b6ddfa"))
 light(Vector3(-.426,1.14,-1.3),1.704,Color("ffddbc"))
 light(Vector3(.1,-.79,.446),.351,Color("c8e2fa"))
 for file in ["windfalcon","slipstream","highwind"]:
  var model:Node3D=F.create("Soar") if file=="windfalcon" else F.airborne(file=="slipstream")
  hall.add_child(model)
  var player:AnimationPlayer=model.find_children("*","AnimationPlayer",true,false)[0]
  var rig:Skeleton3D=model.find_children("*","Skeleton3D",true,false)[0]
  var mesh:MeshInstance3D=model.find_children("*","MeshInstance3D",true,false)[0]
  check(player.callback_mode_process==AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL,"manual clock")
  mesh.lod_bias=9.
  var material=mesh.mesh.surface_get_material(0)
  print("SPEC ",file," ",rig.get_bone_count()," bones ",player.get_animation_list()," ",mesh.mesh.get_surface_count()," surfaces ",mesh.get_aabb()," first ",material.vertex_color_use_as_albedo)
  check(player.has_animation("Passage"),"main flight animation")
  check(rig.get_bone_count()==(53 if file=="windfalcon" else 11),"bone count")
  cast[file]=[model,player,rig,mesh]
  model.hide()
 var center=Vector3(0.,.0,-.051)
 var view=Vector3(1.58,1.466,2.384)
 var near=Vector3(0,.029,.19)
 var target=near+Vector3(.381,.089,.352)
 var hero=["hero","windfalcon",view,center,22.6,"Soar",.03]
 match mode:
  "pose":
   for i in range(8):
    samples.append(["pose"+str(i),"windfalcon",Vector3(.336,.332,3.08),center,24.9,"Wingbeat",i*.375/8.])
  "eye":
   for i in [0,1,2,3]:
    samples.append(["look"+str(i),"windfalcon",target,near,19.4,"Soar",[.017,1.921,3.18,3.46][i]])
  "flight":
   for file in ["highwind","slipstream","windfalcon"]:
    samples.append([file,file,view,center,22.6,"Passage",.0])
    samples.append([file+"low",file,Vector3(1.25,-1.96,2.213),center,23.6,"Passage",1.52])
    samples.append([file+"back",file,Vector3(.01,3.31,-.008),center,22.,"Passage",2.764])
  _:
   samples=[hero,["beak","windfalcon",target,near,19.5,"Soar",.0],
    ["belly","windfalcon",Vector3(.01,-3.612,.0),center,21.17,"Soar",.0],
    ["back","windfalcon",Vector3(.01,3.612,-.1),center,21.17,"Soar",.0],
    ["loop","windfalcon",Vector3(1.817,.58,1.474),center,24.63,"BankRight",1.152],
    ["bank","windfalcon",Vector3(-1.417,-1.58,2.64),center,24.61,"BankLeft",1.154]]
 frame=0
func _process(_dt):
 if frame<0:return false
 if frame==samples.size():
  print("Complete ",problems," problems")
  quit(problems);return false
 var s=samples[frame]
 if phase==0:
  for file in cast:cast[file][0].visible=(file==s[1])
  var a=cast[s[1]][1]
  a.play(s[5])
  a.seek(s[6],true)
  camera.position=s[2]
  camera.look_at(s[3])
  camera.fov=s[4]
 RenderingServer.force_draw(false,1./60.)
 if phase==2:
  var image=root.get_texture().get_image()
  var dest=output+"/"+tag+"_"+s[0]+".png"
  print("Render ",dest," ",image.get_size())
  check(image.save_png(dest)==OK,dest)
  phase=-1;frame+=1
 phase+=1
 return false
