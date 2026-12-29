extends SceneTree
const J=preload("res://core/journey.gd")
const Puppet=preload("res://world/puppet.gd")
const Art=preload("res://world/brush.gd")
const Box=preload("res://folio/lightbox.gd")
var studio=Box.new()
var room:=SubViewport.new()
var camera:=Camera3D.new()
func _initialize():run.call_deferred()

func block(pos:Vector3,len:float,rot:float,color:String):
 var q:=MeshInstance3D.new()
 room.add_child(q)
 q.position=pos
 q.mesh=BoxMesh.new()
 q.mesh.size=Vector3(len,.19,1.58)
 q.rotation.z=rot
 var m=StandardMaterial3D.new()
 m.albedo_color=Color(color)
 m.roughness=.88
 q.material_override=m

func run():
 var args=OS.get_cmdline_user_args()
 room.own_world_3d=true
 room.size=Vector2i(1100,616)
 room.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 room.msaa_3d=Viewport.MSAA_2X
 root.add_child(room)
 room.add_child(studio)
 room.add_child(camera)
 studio.setup(camera)
 studio.set_mood(0)
 studio.floor_plate.hide()
 studio.shadow.hide()
 camera.current=true
 camera.fov=20.
 var game:=J.new()
 var p=game.players[0]
 var figure=Puppet.new()
 room.add_child(figure)
 figure.build(Art.new(),p)
 figure.floor_at=null if args.has("old") else game.land
 var r:Dictionary
 for s in game.land.spans:
  if s.id=="drain":r=s
 var g:float=(r.b.y-r.a.y)/r.length
 var top:=.0955*sqrt(1.+g*g)-.082
 block(r.a-Vector3(1.5,.095,0.),3.,0.,"6b6156")
 block(r.b+Vector3(1.5,-.095,0.),3.,0.,"6b6156")
 for i in 30:
  block(r.a.lerp(r.b,(i+.5)/30.)-Vector3.UP*.082,r.a.distance_to(r.b)/30.,atan(g),"4f6267" if i%2==0 else "475961")
 var take=0
 for q in [[6.,1.,"down",26],[6.,1.,"down",33],[6.,-1.,"dead",52],[.0,1.,"down",33],[.0,-1.,"down",33],[12.,1.,"down",33],[12.,-1.,"dead",52],[12.,-1.,"rise",6],[.32,-1.,"down",16],[6.,-1.,"roll",8],[6.,1.,"roll",10],[.24,-1.,"rise",12],[6.,1.,"dead",14],[6.,1.,"rise",17],[11.63,1.,"roll",6]]:
  p.pos=r.a+Vector3(q[0],g*q[0],0.)
  p.yaw=PI*.5*q[1]
  p.body_yaw=p.yaw
  p.action=q[2]
  p.duration={"down":33.,"rise":22.,"dead":52.,"roll":20.}[q[2]]/30.
  p.elapsed=q[3]/30.
  p.action_serial+=1
  figure.tick(.0,.0)
  var aim=p.pos+Vector3.UP*(.309 if take<10 else .51)
  camera.position=aim+Vector3(.0,.923,4.57)
  camera.look_at(aim,Vector3.UP)
  for j in 3:
   await process_frame
   RenderingServer.force_draw(false)
  var shot:=room.get_texture().get_image()
  assert(shot.save_png(args[0]+"/"+str(take)+".png")==OK)
  print(take," ",q)
  take+=1
 room.queue_free()
 await process_frame
 quit()

