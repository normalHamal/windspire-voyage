## Integration example only. This does not alter the game, save slots or audio.
## Run with --script example.gd -- voices 1280 2. Esc exits.
extends SceneTree
const Stage=preload("res://coda/ending.gd")
var v:Stage
var screen:TextureRect
var playing:=true
func _initialize():
 begin.call_deferred()
func begin():
 var args=OS.get_cmdline_user_args()
 var key=args[0] if args.size()>0 else "moor"
 var width=clampi(int(args[1]),640,2560) if args.size()>=2 else 1280
 var quality=clampi(int(args[2]),0,2) if args.size()>=3 else 2
 var dimensions=Vector2i(width,roundi(width*9./16.))
 root.size=dimensions
 v=Stage.new()
 root.add_child(v)
 if not v.setup(key,dimensions,quality):
  printerr("Choose moor or voices")
  quit(2)
  return
 screen=TextureRect.new()
 root.add_child(screen)
 screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 screen.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
 screen.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_CENTERED
 screen.texture=v.get_texture()
 root.window_input.connect(receive)
 root.close_requested.connect(finish)
 root.title="归汀     1  群山归港     2  万家和声     Space  暂停     ← / →  定位     Esc  退出"
func receive(e:InputEvent):
 if not(e is InputEventKey and e.pressed):return
 match e.keycode:
  KEY_ESCAPE:finish()
  KEY_1,KEY_2:
   if e.echo:return
   v.setup("moor" if e.keycode==KEY_1 else "voices",v.size,v.quality)
  KEY_SPACE:
   if not e.echo:playing=not playing
  KEY_LEFT,KEY_RIGHT:
   playing=false
   v.seek(v.clock+(1. if e.keycode==KEY_RIGHT else -1.)/30.)
  KEY_HOME:
   playing=false
   v.seek(0.)
  KEY_END:
   playing=false
   v.seek(v.duration)
func _process(seconds:float)->bool:
 if playing and is_instance_valid(v) and not v.failed:v.tick(seconds)
 return false
func finish():
 if screen:screen.texture=null
 if v:v.reset()
 quit()

