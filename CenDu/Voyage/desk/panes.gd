## Room reflections for the desk and the exchange. A fast Back/Repeat can
## mount and dismiss the viewport in one input pass. In GLES, destroying a
## Sky before its first draw can strand its two mip chains until shutdown.
extends WorldEnvironment
const Glass=preload("res://desk/room.gdshader")
var level:=Sky.RADIANCE_SIZE_256
func _ready():
 if DisplayServer.get_name()!="headless":
  RenderingServer.frame_pre_draw.connect(first_light)
func _exit_tree():
 if RenderingServer.frame_pre_draw.is_connected(first_light):
  RenderingServer.frame_pre_draw.disconnect(first_light)
func first_light():
 if not is_inside_tree() or is_queued_for_deletion():return
 var v:=get_viewport()
 if v is SubViewport and (v.is_queued_for_deletion() or v.render_target_update_mode==SubViewport.UPDATE_DISABLED):return
 RenderingServer.frame_pre_draw.disconnect(first_light)
 var mat:=ShaderMaterial.new()
 mat.shader=Glass
 var room:=Sky.new()
 room.sky_material=mat
 room.radiance_size=level
 room.process_mode=Sky.PROCESS_MODE_QUALITY
 environment.sky=room
