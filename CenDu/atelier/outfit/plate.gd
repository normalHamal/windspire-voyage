## Five live projections in the four campaign dyes. The contact sheet is a
## Godot viewport as well. Nothing is retouched after the frame is drawn.
extends "res://look.gd"
var sheet:=SubViewport.new()
var typeface:=FontFile.new()
var count:=0

func block(origin:Vector2,span:Vector2,color:String):
 var box:=ColorRect.new()
 box.position=origin
 box.size=span
 box.color=Color(color)
 sheet.add_child(box)

func textline(at:Vector2,line:String,px:int,hue:String):
 var label:=Label.new()
 label.text=line
 label.position=at
 label.add_theme_font_override("font",typeface)
 label.add_theme_font_size_override("font_size",px)
 label.add_theme_color_override("font_color",Color(hue))
 sheet.add_child(label)

func panel(n:int,part:String,title:String,where:Vector2i,pixels:Vector2i,seat:int):
 if is_instance_valid(actor):actor.free()
 stage.size=pixels
 p=Fighter.new()
 p.setup(seat,Vector3.ZERO,PI)
 actor=Courier.new()
 roots.add_child(actor)
 actor.setup(p,1,true,0)
 actor.portrait=true
 equip("jade" if n==1 else "cinder","reed" if n==4 else "cleats")
 pose("Idle",18.)
 match n:
  1:
   actor.rest=1.282
   actor.advance(.0,.0)
   frame(Vector3(-.012,1.544,.026),-18.1,3.,.789)
  2:
   var co:=Vector3(-.081,1.408,.163)
   var joint:=actor.joints.spine_03 as int
   frame(actor.skeleton.get_bone_global_pose(joint)*actor.skeleton.get_bone_global_rest(joint).affine_inverse()*co,-6.,8.2,.211)
  3:
   frame(point("lowerarm_r").lerp(point("hand_r"),.518),-102.,17.,.312)
  4,5:
   var c:=point("foot_l").lerp(point("foot_r"),.5)+Vector3(.0,.073,.051)
   frame(c,-16. if n==4 else 17.,8.,.593)
 stage.render_target_update_mode=SubViewport.UPDATE_ONCE
 await RenderingServer.frame_post_draw
 var img:=TextureRect.new()
 img.position=Vector2(where)
 img.size=Vector2(pixels)
 img.texture=ImageTexture.create_from_image(stage.get_texture().get_image())
 sheet.add_child(img)
 var edge:=Vector2(where)+Vector2(.0,pixels.y)
 block(edge,Vector2(pixels.x,57.),"16282c")
 block(edge,Vector2(69.,2.),"e9be72")
 textline(edge+Vector2(17,12),"0"+str(n),21,"e9be72")
 textline(edge+Vector2(62,7),title,27,"fff2d8")
 textline(edge+Vector2(pixels.x-76,11),part,22,"99c7bf")
 count+=1
 print("Look panel ",n," seat ",seat," draws ",stage.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME))

func run():
 setup()
 stage.msaa_3d=Viewport.MSAA_4X
 var path:=out.path_join("../../Voyage/art/WindSC.ttf").simplify_path()
 typeface.data=FileAccess.get_file_as_bytes(path)
 sheet.size=Vector2i(1760,982)
 sheet.own_world_3d=true
 sheet.disable_3d=true
 sheet.render_target_update_mode=SubViewport.UPDATE_DISABLED
 root.add_child(sheet)
 block(Vector2.ZERO,Vector2(sheet.size),"09171c")
 block(Vector2(24,26),Vector2(4,38),"edbf6c")
 textline(Vector2(46,14),"岑渡  /  随身装备",37,"ffefd5")
 textline(Vector2(1473,23),"风栖遗境  ·  巡剑篇",27,"90c3b7")
 await panel(1,"护符","青羽面罩",Vector2i(24,88),Vector2i(636,814),0)
 await panel(2,"护符","烬石护符",Vector2i(678,88),Vector2i(520,369),1)
 await panel(3,"腕具","磐岩护腕",Vector2i(1216,88),Vector2i(520,369),2)
 await panel(4,"足具","芦苇长靴",Vector2i(678,532),Vector2i(520,370),3)
 await panel(5,"足具","霜齿钉靴",Vector2i(1216,532),Vector2i(520,370),2)
 sheet.render_target_update_mode=SubViewport.UPDATE_ONCE
 await RenderingServer.frame_post_draw
 var e:=sheet.get_texture().get_image().save_png(out+"Fittings.png")
 print("Look Fittings ",count," panels, save ",e)
 sheet.queue_free()
 stage.queue_free()
 await process_frame
 quit(0 if count==5 and e==OK else 1)

