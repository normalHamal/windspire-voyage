## Synthetic controller model names, including multi-byte names and long IDs.
## No joypad registration, mappings or operating system settings are changed.
extends SceneTree
const App=preload("res://main.gd")
const Ports=App.Ports
const Menu=App.Menu
class Pads extends Ports:
 var names=["Wireless Gamepad","手柄 77","七钟群岛  ·  悬钟堡与天轮圣所  ·  造境工坊  ·  旅人手柄 2047","Wireless USB / Bluetooth Multi-Mode Game Controller 71-RED"]
 func model_name(device:int)->String:
  return names[device] if device>=0 else ""
var ports:=Pads.new()
var menu:=Menu.new()
var sim=App.Journey.new(4)
var lobby=[0,1,2,3]
var opts=App.Vault.DEFAULTS.duplicate()
var reassign=false
var coop_slot=-1
var seat=0
var ok:=0
var failed:=0
var path=""
func _initialize():
 path=OS.get_environment("ATLAS_REVIEW")
 if path!="":DirAccess.make_dir_recursive_absolute(path)
 check_all.call_deferred()
func require(value:bool,reason:String):
 if value:ok+=1
 else:
  printerr("FAILED ",reason)
  failed+=1
func page(tag:String):
 for tick in 3:
  menu.tick(.025)
  await process_frame
 if DisplayServer.get_name()!="headless" and path!="":
  RenderingServer.force_draw(false)
  require(root.get_texture().get_image().save_png(path.path_join(tag+".png"))==OK,"save "+tag)
func check_all():
 root.add_child(menu)
 menu.setup(self)
 ports.setup(lobby,opts)
 ports.last=3
 for width in [259.,282.]:
  var point=17 if width<270. else 16
  for i in 4:
   var raw=ports.names[i]
   var model=menu.controller_model(i,point,width)
   require(menu.text_width(model,point)<=width,"no clipping")
   if menu.text_width(raw,point)<=width:require(raw==model,"keep a fitting model")
   else:
    require(model.ends_with(raw.right(5)),"keep model ID")
    require(model.begins_with(raw.left(5)),"keep maker")
    require(model.contains("…"),"mark omitted characters")
  require(menu.controller_model(Ports.KB,point,width)=="","no device model for keyboard")
  require(menu.controller_model(Ports.KEYS,point,width)=="","no device model for arrows")
 for i in 4:
  var caption=menu.owner_caption(i)
  require(menu.text_width(caption,17)<=396.,"bag caption fits beside status message")
  require(caption.ends_with(ports.names[i].right(4)),"controller suffix in bag")
 menu.prepare("lobby")
 await page("devices")
 for i in 4:
  var key="seat:"+str(i)
  require(menu.targets.has(key),"seat button "+key)
  if menu.targets.has(key):
   var p=menu.origin+menu.targets[key].get_center()*menu.factor
   require(menu.pick(p)==key,"device hit "+key)
 seat=2
 menu.prepare("inventory")
 menu.notify("快捷补给  ·  红蜜果")
 await page("devices_bag")
 ports.names[0]=" \nDevice\tName\r "
 var cleaned=menu.controller_model(0,16,282.)
 require(cleaned=="Device Name","one line hardware description")
 menu.queue_free()
 await process_frame
 print("DEVICE_TEXT ",ok," checks passed, ",failed," failures")
 quit(int(failed>0))

