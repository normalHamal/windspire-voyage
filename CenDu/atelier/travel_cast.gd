## Studio photographs of the playable rigs for the printed field guide.
extends SceneTree
const Display=preload("res://world/portrait.gd")
var view:=Display.new()
var names:=["hero","ling","mu","lu","yan","su","po","chi","bai","ke","jin","lou","nia","yuan","li","back","spear","stick","bow","guard","sword"]
var frame:=0
var i:=0
var dest:=""
var failed:=0
func _initialize():
	var args=OS.get_cmdline_user_args()
	dest=args[0]
	if args.size()>1:names=args.slice(1)
	root.add_child.call_deferred(view)
func _process(dt):
	if i==names.size():return false
	if frame==0:
		view.setup(1188)
		view.size=Vector2i(940,1410)
		view.time=1.319
	var key:String=names[i]
	var action:=key.split("_")[0]
	var courier:bool=action in ["hero","sword","guard","bow","back","stick","spear"]
	if frame%6==0:
		view.size=Vector2i((2796 if action in ["spear","guard"] else 2090) if courier else 1012,1410)
		view.show_actor("hero" if courier else key,false)
		var cam:=view.camera
		var high:=.974 if courier else .963
		var fov:float={"hero":2.401,"spear":2.547,"guard":2.479,"stick":2.357,"bow":2.487,"sword":2.326}.get(action,2.248)
		var aim:=Vector3(.0,high,.0)
		if courier and action not in ["bow","spear"]:aim.x=-.243
		cam.fov=21.62
		cam.position=aim+Vector3(.0,.077,fov*.5/tan(deg_to_rad(cam.fov)*.5))
		cam.look_at(aim)
		if view.actor.local_ready:
			var pawn=view.actor.local_actor
			view.time=(3.*(3.786+sin(pawn.offset)*.59)-pawn.offset+1.271)/sqrt(pawn.pace)
		if courier and action!="hero":
			var p=view.actor.actor
			p.cue("idle")
			p.weapon="sword" if action in ["sword","back"] else "spear"
			if action=="guard":p.guard();p.guard_pose=1.
			if action=="bow":
				p.weapon=action
				p.cue("draw")
				p.elapsed=.931
				p.charge=.9
			if action=="stick":p.weapon=action
			if action=="spear":
				p.attack("jab")
				p.elapsed=.031 if key=="spear" or key.ends_with("_idle") else .247
	view.advance(1./60.,false)
	view.actor.rotation.y=-.097 if i%2==0 else .363
	match action:
		"hero":view.actor.rotation.y=.121
		"sword":view.actor.rotation.y=.043
		"stick":view.actor.rotation.y=.359
		"back":view.actor.rotation.y=PI-.437
		"spear":view.actor.rotation.y=.294
		"bow":view.actor.rotation.y=.473
		"guard":view.actor.rotation.y=.276
	if key.contains("_") and key.split("_")[1].is_valid_float():
		view.actor.rotation.y=float(key.split("_")[1])
	if frame%6==5:
		view.camera.force_update_transform()
		view.actor.force_update_transform()
		RenderingServer.force_draw(false)
		var picture:=view.get_texture().get_image()
		var rect:=picture.get_used_rect()
		print(key," ",view.actor.actor.tall," ",rect," aspect ",float(rect.size.x)/rect.size.y)
		if not rect.has_area() or not Rect2i(Vector2i.ZERO,picture.get_size()).encloses(rect.grow(2)):
			push_error("Portrait clipped, check framing "+key)
			failed+=1
		if courier:picture=picture.get_region(rect.grow(30).intersection(Rect2i(Vector2i.ZERO,picture.get_size())))
		if picture.save_png(dest+"/ward_"+key+".png")!=OK:failed+=1
		i+=1
		if i==names.size():view.release();quit(1 if failed else 0)
	frame+=1
	return false
