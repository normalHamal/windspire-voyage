extends "res://look.gd"
var mode:=""
var index:=0
var sheet:=SubViewport.new()
var w:=464
var h:=424
const DEFAULT=[
 ["Idle",22.,24,176.,12.,1.06,.406],
 ["Idle",22.,24,90.,5.,1.08,.406],
 ["Idle",22.,24,133.,38.,.583,.617],
 ["Bow_Draw",4.9,24,171.,13.,.773,.505],
 ["Bow_Aim",5.,17,157.,21.,1.29,.406],
 ["Bow_Loose",7.,5,-172.,1.,1.07,.406],
 ["Roll",11.,24,67.,22.,1.27,.277],
 ["Fall",26.,24,85.,32.,1.02,.422],
 ["Hit_Heavy",8.,24,151.,4.,1.01,.506]]
const MOTION=[
 ["Fall",6.,24,123.,15.,1.23,.363],
 ["Fall",17.,24,94.,29.,1.14,.411],
 ["Fall",20.,24,88.,22.,1.06,.372],
 ["Fall",25.,24,135.,38.,1.04,.388],
 ["Fall",33.,24,36.,14.,1.1,.406],
 ["Rise",3.,24,105.,10.,.95,.406],
 ["Roll",9.,24,88.,9.,1.27,.277],
 ["Roll",11.,24,93.,5.,1.08,.335],
 ["Roll",12.,24,105.,4.,1.21,.506]]
const WORK=[
 ["Idle",11.,24,183.,7.,.581,.267],
 ["Idle",11.,24,148.,4.,.49,.572],
 ["Idle",11.,24,152.,39.,.436,.689],
 ["Idle",11.,0,166.,33.,.461,.531],
 ["Idle",11.,24,109.,-8.,.587,.178],
 ["Idle",11.,24,-120.,2.,.651,.355],
 ["Bow_Draw",4.9,2,149.,48.,.653,.591],
 ["Hit_Heavy",8.,24,-97.,12.,.92,.366],
 ["Run",8.,24,151.,2.,.95,.409]]
func arrange():
 p=Fighter.new()
 p.setup(int(OS.get_environment("SEAT")),Vector3.ZERO,0.)
 p.weapon="bow"
 actor=Courier.new()
 roots.add_child(actor)
 actor.setup(p,1,true,int(OS.get_environment("LOD")))
 equip("jade","cleats")
 actor.advance(0.,0.)
 root.add_child(sheet)
 sheet.size=Vector2i(w*3,h*3)
 sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
 stage.size=Vector2i(w,h)
 stage.msaa_3d=Viewport.MSAA_2X
 var plane:=MeshInstance3D.new()
 var tile:=BoxMesh.new()
 var paint:=StandardMaterial3D.new()
 tile.size=Vector3(17.,.25,16.)
 paint.albedo_color=Color("354853")
 tile.material=paint
 plane.mesh=tile
 plane.position=Vector3(0.,-.125,0.)
 roots.add_child(plane)
func draw(row):
 p.bag["arrow"]=int(row[2])
 p.connected=row[0]=="Bow_Loose" and row[1]>=2.
 pose(row[0],row[1],"bow")
 actor.quiver.advance(actor)
 var item=actor.quiver
 var focus:Vector3=item.body.global_transform*Vector3(0.,row[6],0.)
 frame(focus,row[3],row[4],row[5])
 print("QuiverLook ",row.slice(0,3)," ",item.carried," ",item.contact," ",focus)
 if DisplayServer.get_name()=="headless":return
 stage.render_target_update_mode=SubViewport.UPDATE_ONCE
 await RenderingServer.frame_post_draw
 var tile:=TextureRect.new()
 tile.position=Vector2((index%3)*w,floori(index/3.)*h)
 tile.texture=ImageTexture.create_from_image(stage.get_texture().get_image())
 sheet.add_child(tile)
 index+=1
func run():
 if ProjectSettings.get_setting("application/config/name")!="CenDu Quiver Offline":
  quit(1)
  return
 setup()
 arrange()
 mode=OS.get_environment("MODE")
 var set0=DEFAULT
 if mode=="work":set0=WORK
 if mode=="motion":set0=MOTION
 for row in set0:
  await draw(row)
 var error:=0
 if index>0:
  sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
  await RenderingServer.frame_post_draw
  error=sheet.get_texture().get_image().save_png(out+"View"+mode+OS.get_environment("LOD")+".png")
 stage.queue_free()
 sheet.queue_free()
 await process_frame
 quit(error)

