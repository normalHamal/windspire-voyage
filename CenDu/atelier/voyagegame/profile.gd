extends SceneTree
const Field=preload("res://world/playfield.gd")
const J=Field.J
const Vault=preload("res://core/vault.gd")
var host:=Node.new()
var field:=Field.new()
var sim:=J.new()
var speaker:=Field.Sound.new()
var frames:=0
var idx:=0
var cfg=Vault.DEFAULTS.duplicate()
var ports=Field.Ports.new()
var closing=false
var start_usec:=0
var batch_size=21
var cpu=0
var cases=["static","cpu","nohair","nodetails","norigs","noplayers","onlyhero","nobg","player","people","nopeople","onlyactors","fewer","none","fast","baseline","AA2","AAoff","single","nearshadow","unshadowed","noflora","noworld","nohero","nocastle","empty"]
func _initialize():
 root.add_child.call_deferred(host)
 var args=OS.get_cmdline_user_args()
 if "-low" in args:cfg.quality=0
 elif "-mid" in args:cfg.quality=1
 if not args.is_empty():
  var sub=[]
  for arg in args:
   if arg in cases:sub.append(arg)
  if not sub.is_empty():cases=sub
func setopts(tag):
 field.resize()
 var v=field.views[0]
 var sun=field.sky.sun
 for m in field.bodies.p0.courier.meshes:
  m.visible=not ("Hair" in str(m.name) and tag in ["nohair","nodetails"])
  if "Skin" in str(m.name) and tag=="nodetails":m.hide()
 field.stage.visible=tag not in ["noworld","empty"]
 field.sky.visible=tag not in ["noworld","empty"]
 field.stage.woods.visible=tag!="noflora"
 field.stage.fortress.visible=tag!="nocastle"
 var mask=1|480
 if tag in ["nohero","empty"]:mask=1
 if tag!="baseline":v.vp.msaa_3d=Viewport.MSAA_2X if tag=="AA2" else Viewport.MSAA_DISABLED
 if tag in ["single","nearshadow"]:
  sun.directional_shadow_mode=DirectionalLight3D.SHADOW_ORTHOGONAL
  sun.directional_shadow_max_distance=18. if tag=="nearshadow" else 38.
 elif tag not in ["baseline","AA2","AAoff"]:sun.shadow_enabled=false
 field.draw_frame(1./60.,1./60.)
 v.cam.cull_mask=mask
func _process(_dt):
 if closing:return false
 if frames==0:
  host.add_child(speaker)
  speaker.setup(cfg)
  host.add_child(field)
  field.setup(cfg,ports,speaker)
  ports.setup([-1],cfg)
  field.start(sim)
  field.set_screen("play")
  field.views[0].hud.hide()
 var tag=cases[idx]
 var n=frames%batch_size
 if n==0:setopts(tag)
 if n==4:start_usec=Time.get_ticks_usec();cpu=0
 var a=Time.get_ticks_usec()
 if tag!="static":field.draw_frame(1./60.,1./60.)
 cpu+=Time.get_ticks_usec()-a
 if tag=="noplayers":field.views[0].cam.cull_mask=1|30
 if tag=="onlyhero":field.views[0].cam.cull_mask=32
 if tag=="norigs":field.views[0].cam.cull_mask=1
 if tag=="nobg":field.views[0].cam.cull_mask=32|30
 if tag in ["nohero","empty"]:field.views[0].cam.cull_mask=1
 if tag=="player":field.views[0].cam.cull_mask=32
 if tag=="people":field.views[0].cam.cull_mask=30
 if tag=="nopeople":field.views[0].cam.cull_mask=1|480
 if tag=="onlyactors":field.views[0].cam.cull_mask=((1<<19)-1)&~1
 if tag!="cpu":RenderingServer.force_draw(false)
 if n==batch_size-1:
  var ms=(Time.get_ticks_usec()-start_usec)/(batch_size-4.)/1000.
  print("METRIC ",tag," ",snappedf(ms,.1)," ms, script ",snappedf(cpu/(1000.*(batch_size-4)),.01)," ms ",snappedf(1000./ms,.01)," fps   batches ",Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"   primitives ",Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"   VRAM ",snappedf(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.,.1),"MiB")
  idx+=1
  if idx>=cases.size():
   speaker.finish()
   field.clear()
   host.queue_free()
   closing=true
   create_timer(.18).timeout.connect(quit)
 frames+=1
 return false

