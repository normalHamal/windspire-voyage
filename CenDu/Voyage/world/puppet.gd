## Shared humanoid rig. The IK solver works in unscaled, character-local metres (+Z forward).
extends Node3D
const Art=preload("res://world/brush.gd")
const Byways=preload("res://world/byways.gd")
const HostilePose=preload("res://world/hostile_pose.gd")
const Courier=preload("res://world/courier.gd")
var courier:Courier
var local_actor:Node3D
var local_ready:=false
var single_costume:=false
var local_costume
var enemy_kit
var provisioning:=false
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
const COLORS=[Color("ffffff"),Color("ffbf89"),Color("bcbfff"),Color("ffc0dd")]
const LOADOUT={
	"hero":["spear","stick","bow","buckler","mirror"],"guard":["sabre","tower"],
	"archer":["bow"],"scout":["sickle"],"elite":["greatsword","rime"],"boss":["sunaxe","aegis"]
}
const SHIELDS=["buckler","mirror","tower","rime","aegis"]
var actor:F
var base:Node3D
var silhouette:Node3D
var brush:Art
var mat:ShaderMaterial
var parts:Dictionary={}
var origin:Dictionary={}
var attachments:Dictionary={}
var shade:MeshInstance3D
var telegraph:MeshInstance3D
var signal_glow:MeshInstance3D
var warning:MeshInstance3D
var fire:MeshInstance3D
var scale_factor:=1.
var phase:=0.
var walk:=0.
var air:=0.
var pace:=0.
var effort:=0.
var stride:=Vector2(0,1)
var supplies:Dictionary={}
var right_hand:Vector3
var layer:=1
var demo:=false
var strings:Array=[]
var arrow:Node3D
var spark:Node3D
var prop:Node3D
var face_tilt:=0.
var face_yaw:=0.
var gesture:=0.
var reading:=.0
var clock:=0.
var floor_at=null
var distant:MeshInstance3D
static var lod_cache:Dictionary={}
var hidden_far:=false
var motion_t:=0.
var previous_elapsed:=0.
var angled_disks:=false

func build(a:Art,p:F,display:=false,level:=0):
	brush=a
	actor=p
	demo=display
	if p.hero and not demo:layer=1<<(5+p.index)
	var tint:Color=COLORS[p.index] if p.hero else Color.WHITE
	mat=brush.pigment({"tint":tint,"lightness":1.061,"cutaway":.0 if demo else .497})
	base=Art.group(self,"Pivot")
	scale_factor=p.tall/1.859
	base.scale=Vector3.ONE*scale_factor
	if p.hero:
		courier=Courier.new()
		base.add_child(courier)
		courier.setup(p,layer,demo,level)
		silhouette=courier
		_layers(base,layer)
		shade=brush.shadow(self,Vector3.ZERO,p.radius*1.69,.414)
		var footprint:=ShaderMaterial.new()
		footprint.shader=preload("res://shaders/soles.gdshader")
		footprint.render_priority=1
		shade.material_override=footprint
		shade.layers=layer
		tick(0.,0.)
		return
	if p.villager and not demo:
		distant=Byways.place(base,p.kind)
		if distant:
			single_costume=true
			distant.layers=layer
			silhouette=Art.group(base,"Stand")
			silhouette.hide()
			shade=brush.shadow(self,Vector3.ZERO,p.radius*1.983,.513)
			shade.layers=layer
			position=p.pos
			rotation.y=PI-p.yaw
			return
	silhouette=brush.model(base,p.kind,Vector3.ZERO,1.,0.,mat)
	for m in silhouette.get_children():
		parts[String(m.name)]=m
		if String(m.name).begins_with("skirt") or String(m.name)=="ribbon":m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for key in parts:
		var k:=String(key)
		var joint:Node3D=parts[k]
		var parent:Node3D=parts.body
		if k=="body" or k.begins_with("thigh"):parent=silhouette
		elif k.begins_with("elbow"):parent=parts["arm"+k[-1]]
		elif k.begins_with("hand"):parent=parts["elbow"+k[-1]]
		elif k.begins_with("shin"):parent=parts["thigh"+k[-1]]
		elif k.begins_with("foot"):parent=parts["shin"+k[-1]]
		elif k in ["tail","gaze","lips"]:parent=parts.head
		if joint.get_parent()!=parent:joint.reparent(parent)
		origin[k]=joint.position
	for k in LOADOUT.get(p.kind,[]):
		var factor:=.887 if k in ["spear","stick","buckler","mirror"] else 1.
		var item:=brush.model(silhouette,k,Vector3.ZERO,factor,0.,mat)
		attachments[k]=item
		if k=="bow":
			for sign in [-1.,1.]:
				strings.append(brush.bar(item,Vector3.UP*sign,Vector3.ZERO,.003,Color("ffe2a5")))
			arrow=brush.model(item,"arrow",Vector3.ZERO,.967,PI,mat)
	if p.hero:
		for k in B.TIMERS:
			var item:=brush.model(silhouette,k,Vector3.ZERO,.77,0.,mat)
			item.hide()
			supplies[k]=item
		spark=Art.group(silhouette,"Wisp")
		brush.light(spark,Vector3.ZERO,.32,Color(.13,1.,.84,.78))
		brush.light(spark,Vector3.ZERO,.17,Color("f4fff0"),.923,0.,true,true)
		for j in 6:brush.light(spark,Vector3.ZERO,.03,Art.MINT,.79,0.,true,true)
	_layers(base,layer)
	shade=brush.shadow(self,Vector3.ZERO,p.radius*1.983,.513)
	shade.layers=layer
	if not p.hero and not p.villager:
		telegraph=brush.light(self,Vector3.UP*.079,1.,Color(.99,.292,.099,.68),.125,.913,false)
		signal_glow=brush.light(self,Vector3.UP*p.tall,.36,Color(1.,.411,.116,.843))
		signal_glow.material_override=signal_glow.material_override.duplicate()
		warning=brush.light(self,Vector3.UP*p.tall,.23,Color("fff396"),1.,0.,true,true)
		fire=brush.light(self,Vector3.UP*(p.tall*.63),.44,Color(1.,.27,.098,.67))
	tick(0.,0.)
	if not demo and not p.hero and p.action=="idle" and not lod_cache.has(p.kind):
		var mesh:=SurfaceTool.new()
		_collect_lod(silhouette,Transform3D.IDENTITY,mesh)
		lod_cache[p.kind]=mesh.commit()
	if not p.villager and not p.hero:
		enemy_kit=preload("res://world/hostiles.gd").new()
		if enemy_kit is Node:add_child(enemy_kit)
		if enemy_kit.setup(self):
			_layers(base,layer)
			enemy_kit.advance(.0,.0)
		else:
			if enemy_kit is Node:enemy_kit.queue_free()
			enemy_kit=null

# Bake the assembled rest pose once per costume. Far, inactive residents need a single draw.
# Keep the hip transform shared so that both representations have exactly the same scale.
func _collect_lod(parent:Node3D,offset:Transform3D,output:SurfaceTool):
	if not parent.visible:return
	var pose:=offset*parent.transform
	if parent is MeshInstance3D and parent.mesh is ArrayMesh:
		output.append_from(parent.mesh,0,pose)
	for child in parent.get_children():
		if child is Node3D:_collect_lod(child,pose,output)
func _resident():
	if provisioning:return
	provisioning=true
	var res:="res://world/locals.gd"
	if not ResourceLoader.exists(res):return
	local_actor=load(res).new()
	base.add_child(local_actor)
	if not local_actor.setup(actor.kind,demo):
		local_actor.queue_free()
		local_actor=null
		return
	local_ready=true
	if demo:preload("res://world/iris.gd").coat(local_actor)
	else:
		local_costume=preload("res://world/local_budget.gd").new()
		local_costume.bind(local_actor,actor.kind)
	_layers(local_actor,layer)
	silhouette.hide()
func reduced(value:bool,range2:float=0.,level:int=0)->bool:
	if actor.villager and not demo:
		if not value:_resident()
		if single_costume and not local_ready:value=true
		if local_ready:
			local_actor.visible=not value
			if not value:
				local_costume.attend(range2,level)
				if is_instance_valid(distant) and distant.visible:
					distant.hide()
					motion_t=.158
				silhouette.hide()
				return false
	if value:
		if not is_instance_valid(distant):
			var key:=actor.kind
			if not lod_cache.has(key):return false
			distant=Art.mesh(base,lod_cache[key],mat)
			distant.layers=layer
			distant.visibility_range_end=41. if actor.villager else (62. if actor.kind in ["elite","boss"] else 36.)
		if not distant.visible or silhouette.visible:
			distant.show()
			silhouette.hide()
			mat.set_shader_parameter("frost",.0)
			mat.set_shader_parameter("emission",.0)
			if is_instance_valid(telegraph):
				telegraph.hide()
				signal_glow.hide()
				warning.hide()
				fire.hide()
		visible=true
		position=actor.pos
		rotation.y=PI-actor.yaw
		return true
	if not silhouette.visible:
		distant.hide()
		silhouette.show()
		motion_t=.15
	return false

func _layers(obj:Node,mask:int):
	if obj is VisualInstance3D:
		obj.layers=mask
		if not demo and not actor.hero and obj is GeometryInstance3D:
			obj.visibility_range_end=41. if actor.villager else (62. if actor.kind in ["elite","boss"] else 36.)
	for q in obj.get_children():_layers(q,mask)
func _tell(p:F,clock:float):
	var ready:bool=p.action=="attack" and p.elapsed<B.MOVES[p.move][0]
	var guard:bool=p.guarding and p.guard_window>0.
	var danger:bool=ready and B.MOVES[p.move][4]==2
	telegraph.visible=danger and p.move=="quake"
	signal_glow.visible=ready or guard
	warning.visible=ready or guard
	fire.visible=p.alive() and (p.kind in ["elite","boss"] or guard)
	if fire.visible:
		fire.position=B.v3(p.front()*(.313*scale_factor),p.tall*.56)
		fire.scale=Vector3.ONE*(.176 if p.kind=="elite" else .258)*scale_factor*(1.+.164*cos(clock*5.1))
	if ready or guard:
		var progress:float=p.elapsed/B.MOVES[p.move][0] if ready else .55
		var r:float=(1.+.112*sin(clock*23.))*scale_factor*(.156+.22*progress)
		if telegraph.visible:
			telegraph.scale=Vector3.ONE*(.29+.71*progress)*B.MOVES[p.move][5]
			telegraph.position.y=.104
		var color=Color(.12,.897,1.,.85) if guard else (Color(1.,.13,.047,.89) if danger else Color(1.,.549,.07,.79))
		var side:float=.45*scale_factor if guard else -.349*scale_factor
		var pos:=B.v3(p.front()*.41*scale_factor-p.right()*side,p.tall*(.561 if guard else .83))
		signal_glow.position=pos
		warning.position=pos+Vector3.UP*.008
		signal_glow.material_override.set_shader_parameter("color",color)
		signal_glow.scale=Vector3.ONE*r*1.61
		warning.scale=Vector3.ONE*r

# A closed-form two-link solve. The pole defines the knee or elbow's bending plane.
func _solve(root:Transform3D,a:String,b:String,c:String,goal:Vector3,pole:Vector3,end_basis:Basis)->Vector3:
	var upper:Node3D=parts[a]
	var lower:Node3D=parts[b]
	var distal:Node3D=parts[c]
	# The pelvis can translate independently of the original bind pose.
	var pivot:Vector3=root*upper.position
	var l1:float=-origin[b].y
	var l2:float=-origin[c].y
	var v:=goal-pivot
	var d:=clampf(v.length(),absf(l1-l2)+.004,l1+l2-.0003)
	v=v.normalized() if v.length_squared()>.0001 else Vector3.DOWN
	var hinge:=pole-v*pole.dot(v)
	if hinge.length_squared()<.0001:hinge=v.cross(Vector3.RIGHT if absf(v.x)<.85 else Vector3.UP)
	var l:float=(l1*l1-l2*l2+d*d)/(2.*d)
	var bend:=pivot+v*l+hinge.normalized()*sqrt(maxf(.0,l1*l1-l*l))
	var wrist:=pivot+v*d
	var upper_rot:=Basis(Quaternion(Vector3.DOWN,pivot.direction_to(bend)))
	var lower_rot:=Basis(Quaternion(Vector3.DOWN,bend.direction_to(wrist)))
	upper.basis=root.basis.transposed()*upper_rot
	lower.basis=upper_rot.transposed()*lower_rot
	distal.basis=lower_rot.transposed()*end_basis
	return wrist

func _arm(side:String,grasp:Vector3,rotation:Vector3,pole:Vector3)->Vector3:
	var basis:=Basis.from_euler(rotation)
	var wrist:=basis*Vector3(0.,.065,-.022)
	return _solve(parts.body.transform,"arm"+side,"elbow"+side,"hand"+side,grasp+wrist,pole,basis)-wrist
func _legs(p:F,fall:float,tuck:float,slash:float,grip:float,hit:float,drop:float,draw:float,pivot_step:float,road:Dictionary):
	# Contact runs backwards during stance, then the trailing ankle lifts into swing.
	var core:Vector3=parts.body.position-origin.body
	var angular:=atan2(stride.x,stride.y)
	for side in ["R","L"]:
		var sign:float=-1. if side=="R" else 1.
		var ph:=phase if sign>0. else phase+PI
		var ahead:=cos(ph)
		var lift:=maxf(0.,-sin(ph))
		var forward:=Vector3(stride.x,0.,stride.y)
		var leg:Node3D=parts["thigh"+side]
		leg.position=origin["thigh"+side]+core
		var spread:=.154+grip*.062+hit*.046+draw*.078
		var foot:=Vector3(sign*spread,.102,sign*(.086+.13*grip-.32*slash))
		if p.villager:foot=Vector3(sign*.117,.102,sign*.042)
		var run:=clampf((pace-2.5)*.29,.0,1.)
		var stride_len:=lerpf(.254,.414,run)*walk
		foot.z*=1.-.93*walk
		foot.x*=1.-.15*walk
		foot+=forward*stride_len*ahead
		foot.y+=walk*(.083+.093*run)*lift*lift
		foot.y+=walk*run*.199*maxf(0.,-ahead)*lift
		foot.z-=run*walk*.094*lift
		var heel:=.56*lift*walk*(1.-ahead)*(.5+.52*run)
		if pivot_step>.0:
			if sign>.0:
				heel+=.135*pivot_step
			else:
				foot.y+=.113*pivot_step
				heel+=.219*pivot_step
		# Raise the ankle just enough for a planted toe as the heel turns.
		foot.y=maxf(foot.y,.102*cos(heel)+.228*sin(heel))
		var open:=sign*.129
		if air>.0:
			var rising:=clampf(p.vy/7.,0.,1.)
			var kick:=Vector3(sign*.176,.238+(.147+.113*rising if sign<0. else .104),.312 if sign<0. else -.447)
			foot=foot.lerp(kick,air)
			heel=lerpf(heel,.52 if sign<0. else 1.044,air)
		if tuck>0.:
			foot=foot.lerp(Vector3(sign*.169,.595,-.182+.091*sign),tuck)
			heel=lerpf(heel,1.175,tuck)
		if fall>0.:
			foot=foot.lerp(Vector3(.22*sign,.114+(.147 if sign>0. else .0),-.139),fall)
			heel=lerpf(heel,.38,fall)
		var turn:=open+clampf(angular,-.38,.38)*walk*.53
		var sole:=Basis.from_euler(Vector3(heel,turn,0.))
		if not road.is_empty() and road.weight<1. and tuck<.001:
			var ankle:=HostilePose.shoe(self,road,Transform3D(sole,foot))
			foot=ankle.origin
			sole=ankle.basis
		elif floor_at!=null and drop<.4 and fall<.001 and tuck<.001 and air<.001:
			var planted:=silhouette.transform*foot if pivot_step>.0 else foot
			var world:=p.pos+(basis*planted)*scale_factor
			var rise:float=floor_at.height(B.flat(world))-p.pos.y
			if absf(rise)<.38:foot.y+=rise/scale_factor
		var knee:=Vector3(sign*.128+.28*walk*stride.x,.052,1.)
		_solve(Transform3D.IDENTITY,"thigh"+side,"shin"+side,"foot"+side,foot,knee,sole)
		if parts.has("skirt"+side):
			parts["skirt"+side].rotation=Vector3(.02+.19*walk+.24*lift*walk+.114*air+.038*sin(clock*3.33+sign)+tuck*.32,.083*sign*walk,-.04*sign-.08*sign*walk)
func _cloth(p:F,t:float,fall:float,tuck:float,bend:float):
	var breeze:=sin(t*2.01+p.anim_seed)
	var gust:=cos(t*3.96+p.anim_seed)
	if parts.has("cloak"):
		if enemy_kit!=null:parts.cloak.scale=Vector3.ONE
		parts.cloak.rotation=Vector3(.014+.14*walk+.054*breeze+.38*tuck+.156*air-.55*bend,-.062*breeze,.042*gust)
	if parts.has("ribbon"):
		if enemy_kit!=null:parts.ribbon.scale=Vector3.ONE
		parts.ribbon.rotation=Vector3(.061+.476*walk+.169*gust+.223*air+.331*tuck+.191*breeze,.27+.259*sin(t*1.82)+.172*walk,.114*cos(t*3.24))
	if parts.has("tail"):
		parts.tail.rotation=Vector3(.084+.157*walk+.091*cos(t*3.14)+.038*walk*cos(phase*2),.103*gust+.119*walk,.116*breeze)
	if parts.has("halo"):
		parts.halo.rotation.z=.12*t*(2. if p.enraged else 1.)
		parts.halo.position.y=origin.halo.y+.022*breeze
	if parts.has("gaze"):
		var blink:=.0
		if not p.alive():blink=1.
		elif not demo or reading>0.:
			var phase_eye:=fposmod(t+float(p.kind.hash()%67)*.317,3.59)
			blink=1.-smoothstep(.018,.114,absf(phase_eye-1.781))
		parts.gaze.scale.y=lerpf(1.,.103,blink)
	if parts.has("lips"):
		parts.lips.scale.y=1.+reading*1.92*maxf(.0,.11+.671*sin(t*22.28)+.464*sin(t*13.419))
	if p.villager:
		parts.head.rotation.y+=face_yaw
		parts.head.rotation.x+=face_tilt
func _weapons(p:F,grip_r:Vector3,grip_l:Vector3,sword_basis:Basis,shield_basis:Basis,hide:bool,bow_rot:Basis,draw:float,lifted:float,spell:bool):
	var using:=p.action in ["eat","drink"]
	for id in attachments:
		var item:Node3D=attachments[id]
		var left:bool=id in SHIELDS
		if p.hero:
			item.visible=not hide and not spell and (id==p.slots["护盾"] and p.weapon!="bow" if left else (p.weapon==id and not using))
		else:item.visible=not hide
		if not item.visible:continue
		var b:=shield_basis if left else (bow_rot if id=="bow" else sword_basis)
		item.basis=b.scaled(Vector3.ONE*(.887 if id in ["spear","stick","buckler","mirror"] else 1.))
		item.position=grip_l+shield_basis.z*.058 if left else (grip_l if id=="bow" else grip_r)
		if id=="bow":
			var middle:Vector3=Vector3(0,.03,.176)
			var offset:=item.transform.affine_inverse()*grip_r
			var recurve:bool=enemy_kit!=null and p.kind=="archer" and p.action=="attack" and p.move=="bolt"
			var lead:float=B.MOVES["bolt"][0]
			middle=HostilePose.serving(p.elapsed,lead,offset) if recurve else middle.lerp(offset,draw)
			for j in 2:
				Art.aim(strings[j],Vector3(0.,.702*(-1. if j==0 else 1.),.201),middle,.003)
			var seated:bool=p.elapsed>=lead*HostilePose.SEAT_END and p.elapsed<=lead+.000001 if recurve else draw>.16
			arrow.visible=seated and (p.action=="draw" or not p.connected)
			if arrow.visible:
				arrow.position=middle
				var shelf:=HostilePose.SHELF if recurve else Vector3(0.,.052,.0)
				arrow.basis=Basis(Quaternion(Vector3.FORWARD,middle.direction_to(shelf))).scaled(Vector3.ONE*.997)
	if p.hero:
		for id in supplies:
			var item:Node3D=supplies[id]
			item.visible=using and p.item==id
			if not item.visible:continue
			var drinking:=p.action=="drink"
			item.rotation=Vector3(-1.95*lifted if drinking else -.88*lifted,.0,.184)
			item.position=grip_r-item.basis.y*(.084 if drinking else .021)
			if drinking:item.get_node("stopper").visible=p.ratio()<.21
		spark.visible=spell
		if spell:
			spark.position=grip_r+Vector3.UP*.142
			for j in 6:
				var a:=clock*6.+j*TAU/6.
				spark.get_child(j+2).position=Vector3(cos(a),.58*sin(a-clock*3.),sin(a))*.244

func tick(dt:float,t:float):
	var p:=actor
	var q:=p.ratio()
	var k:=p.action
	var dead:=k=="dead"
	var end:=B.smooth((p.elapsed-1.21)/.571) if dead and not p.hero else 0.
	visible=end<1. and not hidden_far
	if not visible:return
	position=p.pos
	var heading:=p.body_yaw if p.hero else p.yaw
	rotation.y=PI-heading
	if p.hero:
		courier.edge_fit.terrain=floor_at
		if not demo and floor_at!=null:
			courier.footing.sample(floor_at,p)
		else:
			courier.footing.active=false
			shade.visible=p.grounded and not dead and not demo
		courier.advance(dt,t)
		if not demo and floor_at!=null:courier.footing.shadow(p,shade,rotation.y,courier.skeleton,courier.joints)
		right_hand=courier.hand
		return
	if p.villager and demo:_resident()
	if local_ready:
		local_actor.advance(dt,t,face_yaw,face_tilt,gesture,reading)
		if local_costume:local_costume.update()
		shade.visible=not demo
		return
	if single_costume:return
	if not p.villager:_tell(p,t)
	clock=t
	var speed:=p.velocity.length()/scale_factor
	var moving:float=clampf(speed/2.,0.,1.) if p.grounded and k!="roll" else 0.
	walk=move_toward(walk,moving,dt*8.3)
	air=move_toward(air,0. if p.grounded or dead else 1.,dt*8.7)
	pace=lerpf(pace,speed,1.-exp(-dt*11.3))
	if speed>.066:
		var dir:=p.velocity.normalized()
		var goal:=Vector2(-B.front(heading+PI*.5).dot(dir),B.front(heading).dot(dir))
		stride=stride.lerp(goal,1.-exp(-dt*14.))
	var run:=clampf((pace-2.4)*.291,0.,1.)
	var breath:=sin(t*2.71+p.anim_seed)
	phase=fposmod(phase+dt*clampf((1.+minf(speed,.74)*3.47+pace*1.736),0.,14.07)*walk,TAU)
	var swing:=cos(phase)*walk
	var dip:float=sin(phase)*sin(phase)
	var bounce:=lerpf(-.022-run*.027,.016+.048*run,dip)*walk
	var fall:=.0
	if k in ["dead","down"]:fall=B.smooth(p.elapsed/(.68 if dead else .39))
	elif k=="rise":fall=1.-B.smooth(q)
	if k=="glide":
		walk=.0
		air=1.
	var tuck:=B.smooth(q/.28)*(1.-B.smooth((q-.68)/.32)) if k=="roll" else 0.
	var spin:=TAU*B.smooth((q-.084)/.812) if k=="roll" else 0.
	var land:=sin((p.land/.264)*PI)
	var bend:=.034+.154*run*walk+.052*walk+.267*tuck+.116*air+.211*land
	if k=="glide":bend+=.61*sin(q*PI)
	var twist:=.062+.127*swing
	var tilt:=.031*swing
	var wheel:=.0
	var sweep:=.0
	var slash:=0.
	var pierce:=0.
	var lifted:=0.
	var wind:=0.
	var grip:=p.guard_pose
	var guard_push:=0.
	var heavy:=0.
	var draw:=0.
	var tension:=.0
	var lean:=0.
	var hit:=0.
	var reverse:=1.
	var spell:=k=="sun" or (k=="attack" and p.move=="wind")
	if k=="attack":
		var m:Array=B.MOVES[p.move]
		var pre:=minf(.169,m[0]*.414)
		var u:=B.smooth(p.elapsed/(m[0]-.54*pre))
		var v:=B.smooth((p.elapsed-m[0]+pre)/(m[1]*.57+pre))
		var w:=B.smooth((p.elapsed-m[0]-m[1]*.76)/(m[2]+.24*m[1]))
		wind=u*(1.-v)
		slash=v*(1.-w)
		if p.move in ["smite","quake","cleave","heavy","crush","chop"]:heavy=1.
		if p.move in ["dash","lance","thrust","jab","riposte","rush","bash"]:pierce=1.
		if p.move=="return":reverse=-1.
		if p.move in ["release","bolt"]:
			draw=1.-w if p.hero else u*(1.-w)
			tension=1.-v if p.hero else wind
			slash=0.;wind=0.
		var side:float=-1. if p.move=="bash" else 1.
		bend+=(-.136-.21*heavy)*wind+(.312+.091*heavy)*slash
		twist+=side*reverse*(-.517*wind+.739*slash)*(1.-pierce*.26)
		if p.move=="whirl":
			if enemy_kit!=null:
				# Turn the feet and grips together, facing forward at first contact.
				wheel=TAU*B.smooth((p.elapsed-m[0]*.114)/(m[0]*.886))
			else:twist+=TAU*v
		if enemy_kit!=null and p.move in ["whirl","swing","swipe","cut"]:
			sweep=4.*v*(1.-v)
		if p.move=="bash":guard_push=slash;grip=u*(1.-w)
	elif k=="draw":
		draw=B.smooth(p.elapsed/.192)
		tension=B.smooth(p.charge*1.61)
	elif k in ["drink","eat"]:
		lifted=B.smooth(q/.38)*(1.-B.smooth((q-.635)/.365))
	elif k in ["sun","roar"]:
		bend=-.249*sin(q*PI)
		wind=sin(q*PI)
		heavy=1.
	elif k in ["block","parry"]:
		hit=B.smooth(q*6.)*(1.-B.smooth((q-.183)/.817))
		guard_push=hit*(1.17 if k=="parry" else (-.235*(p.force+1)))
		bend-=hit*(.055+p.force*.129)
		twist+=.213*hit
	elif k in ["hurt","stagger","break"]:
		hit=B.smooth(q*6.1)*(1.-B.smooth((q-.22)/.78))
		var sign:=1. if p.hit_from.dot(p.right())<0. else -1.
		lean=(.234+p.force*.232)*hit
		bend=-lean if k=="hurt" else .79*hit
		twist+=sign*lean*.923
		tilt+=sign*lean*.487
		if k!="break" or enemy_kit==null:grip=0.
	if p.villager:
		bend=.008+.013*breath
		twist=.07*sin(t*.823+p.anim_seed)
		tilt=.031*sin(.47*t+p.anim_seed)
	bend+=.092*grip-.043*draw
	twist-=.542*grip+.714*draw
	tilt+=.123*grip
	var drop:=.045+.087*grip+.076*draw+.11*slash+.066*wind+.18*hit+.326*tuck+.131*land+.039*walk
	if p.villager:drop=.024
	base.scale=Vector3.ONE*scale_factor*maxf(.001,1.-end)
	# Somersault around the tucked centre of mass. Fall about a separate low pivot.
	silhouette.rotation=Vector3(spin-fall*1.519,wheel,fall*.12)
	silhouette.position=Vector3.UP*(.17*fall)
	var pivot_step:=.0
	if wheel>.0 and wheel<TAU:
		var pivot:=Vector3(.154,.0,.086)
		silhouette.position+=pivot-silhouette.basis*pivot
		pivot_step=sin(wheel*.5)*sin(wheel*.5)
	if k=="roll":
		silhouette.position=Vector3.UP*(.561*tuck)-silhouette.basis*Vector3.UP*(.809*tuck)
	var hip:=Vector3(.027*sin(phase)*walk+.028*grip,.012*breath+bounce-drop,.076*slash-.043*grip)
	var settle:=smoothstep(.52,.984,fall) if enemy_kit!=null else .0
	var resting:=Vector3.ZERO
	if settle>0.:
		resting=HostilePose.REST[p.kind]*settle
		hip.z-=resting.x
	parts.body.position=origin.body+hip
	parts.body.rotation=Vector3(bend+1.029*tuck-.12*fall,twist,tilt)
	parts.head.rotation=Vector3(-.026+.041*breath-.59*bend-.34*lifted+.496*tuck-.27*fall-p.pitch*draw*.56,clampf(-twist*.83,-.82,.82)+.061*sin(t*.919+p.anim_seed),-.31*tilt)
	if settle>0.:
		parts.body.rotation.x+=resting.y
		parts.head.rotation.x+=resting.z
	var grade:=HostilePose.grade(self,fall) if enemy_kit!=null and floor_at!=null and not demo else {}
	_legs(p,fall,tuck,slash,grip,hit,drop,draw,pivot_step,grade)
	_cloth(p,t,fall,tuck,bend)
	# Authored hand targets in character space. The solver keeps both hands on their grips.
	var wave:=sin(t*1.39+p.anim_seed)
	var swing_z:=swing*(.122+.169*run)*stride.y
	var right:=Vector3(-.347,1.015+.022*breath,.262+swing_z)
	var left:=Vector3(.343,.989+.014*breath,.184-swing_z)
	var blade_rotation:=Vector3(.497+.034*wave,-.317,.081)
	if p.weapon=="spear" and p.hero:
		blade_rotation=Vector3(.824+.26*run+.066*swing,-.196,.124-.11*run)
	if p.kind in ["guard","elite","boss","scout"]:
		blade_rotation=Vector3(.33,-.399,.327)
		right=Vector3(-.342,1.019,.303+swing_z)
	var guard_rotation:=Vector3(-.215,1.282,.198)
	var bow_rotation:=HostilePose.BOW_REST if enemy_kit!=null else Vector3(-.27,2.71,-.456)
	var wrist_r:=Vector3(-1.11,.0,-.145)
	var wrist_l:=Vector3(-.657,0.,.14)
	var elbow_r:=Vector3(-1.,-.91,-1.)
	var elbow_l:=Vector3(1.,-.91,-1.)
	if p.villager:
		var talking:=gesture
		var trade:float=.38 if p.kind in ["mu","chi","lou","jin","ke"] else .0
		right=Vector3(-.289, .88+.016*wave,.115).lerp(Vector3(-.169,1.115,.151),trade)
		left=Vector3(.286,.858+.022*wave,.117)
		wrist_r=Vector3(-.376-.72*trade,0.,.15)
		wrist_l.x=-.29
		if talking>0.:
			right=right.lerp(Vector3(-.28+.131*wave,1.282+.117*breath,.343+.053*breath),talking)
			wrist_r.x=-.621-1.111*talking
	if demo and p.hero and k=="idle" and p.weapon=="spear":
		right=Vector3(-.402,1.091+.018*wave,.206)
		left=Vector3(.326,.947+.016*breath,.133)
		guard_rotation=Vector3(-.29,.762,-.107)
		blade_rotation=Vector3(-.162,-.06,.23)
		parts.head.rotation.y+=.25
	if k=="glide":
		left=left.lerp(Vector3(.738,1.168,-.224),sin(q*PI))
		right=right.lerp(Vector3(-.516,1.459,.761),sin(q*PI))
		blade_rotation.x+=.575*sin(q*PI)
	if p.weapon=="bow":
		right=Vector3(-.295 if enemy_kit!=null else -.237,.965+.047*wave,.142+swing_z)
	if grip>0.:
		left=left.lerp(Vector3(.061,1.287,.611),grip)
		left+=Vector3(-.09,.093,.18)*guard_push
		guard_rotation=guard_rotation.lerp(Vector3(.019,.047,.0),grip)
		var cover:=Vector3(-.358,1.19,.291) if enemy_kit!=null else Vector3(-.26,1.176,.177)
		right=right.lerp(cover,grip)
		blade_rotation=blade_rotation.lerp(Vector3(.43,.42,.187),grip)
		wrist_l.x=lerpf(wrist_l.x,-1.28,smoothstep(.0,.91,grip)) if enemy_kit!=null else -1.28
	if wind+slash>0.:
		var pull:=Vector3(-.644,1.42,-.174)
		var reach:=Vector3(.324,1.14,.546)
		var r0:=Vector3(1.233,-1.96,.123)
		var r1:=Vector3(1.615,1.191,.032)
		if reverse<0.:
			pull=Vector3(.193,1.453,.337)
			reach=Vector3(-.709,1.261,.42)
			r0.y=1.02;r1.y=-1.414
		if pierce>0.:
			pull=Vector3(-.474,1.131,-.309)
			reach=Vector3(-.142,1.237,.916)
			r0=Vector3(1.131,.327,.11)
			r1=Vector3(1.509,.126,.0)
			if p.move=="riposte":
				pull.y=1.667;r0.x=1.762;r1.x=1.662
			if p.move=="bash":reach=Vector3(-.651,1.1,.16);r1=Vector3(.38,-.33,.311)
		elif heavy>0.:
			pull=Vector3(-.232,1.92,-.021)
			reach=Vector3(-.163,.83,.787)
			r0=Vector3(-.576,-.11,.24)
			r1=Vector3(2.025,.0,.0)
		right=right.lerp(pull,wind).lerp(reach,slash)
		if enemy_kit!=null and k=="attack":
			var handle:=HostilePose.clear_hilt(p.kind,wind,slash,sweep,pierce,heavy)
			right+=parts.body.basis*handle
		blade_rotation=blade_rotation.lerp(r0,wind).lerp(r1,slash)
		if p.move!="bash":left=left.lerp(Vector3(.524,1.17,-.261),slash).lerp(Vector3(.389,1.41,.379),wind)
		if k=="sun" or k=="roar":left=left.lerp(Vector3(.591,1.827,.262),wind)
		# Aim the elbow away from the rearward wrist path without moving either grip.
		if enemy_kit!=null and k=="attack" and p.move!="bash":
			if p.kind in ["guard","elite","boss"]:
				left+=parts.body.basis*(Vector3(.138,-.054,.083)*slash)
			elbow_l=elbow_l.lerp(Vector3(2.15,-.91,-1.68),wind+slash)
			if heavy>0.:elbow_r=elbow_r.lerp(Vector3(-1.6,-1.,-.5),wind)
		wrist_r.x-=(.46*(wind+slash))
	var recurve:bool=enemy_kit!=null and p.kind=="archer" and k=="attack" and p.move=="bolt"
	if draw>0. and not recurve:
		var a:=clampf(-p.pitch,-1.,1.)
		var aim_rot:=Basis(Vector3.RIGHT,a)
		var eye:=Vector3(-.061,1.662,.108)
		left=left.lerp(eye+aim_rot*Vector3(.027,-.051,.671),draw)
		right=right.lerp(eye+aim_rot*Vector3(-.117+.096*tension,-.039+.035*tension,.395-.357*tension),draw)
		bow_rotation=bow_rotation.lerp(Vector3(a,PI,-.132),draw)
		elbow_r=elbow_r.lerp(Vector3(-1.,.069,-1.),draw)
		var brace:=smoothstep(.0,.71,draw) if enemy_kit!=null else 1.
		wrist_l.x=lerpf(wrist_l.x,-1.431,brace)
		wrist_r.x=lerpf(wrist_r.x,-1.574,brace)
	if lifted>0.:
		var mouth:Vector3=parts.body.transform*parts.head.transform*Vector3(.0,.05,.114)
		var grasp:=mouth-hip+Vector3(-.012,.035,.094) if k=="drink" else mouth-hip+Vector3(-.012,-.041,.077)
		right=right.lerp(grasp,lifted)
		wrist_r.x=-2.146
	if lean>0.:
		if enemy_kit!=null and k in ["stagger","break"]:
			right=HostilePose.recoil(right,parts.body.transform*origin.armR-hip,-1.,hit,k=="break")
			left=HostilePose.recoil(left,parts.body.transform*origin.armL-hip,1.,hit,k=="break")
			elbow_r=elbow_r.lerp(Vector3(-.493,-1.014,-1.66),hit)
			elbow_l=elbow_l.lerp(Vector3(.493,-1.014,-1.66),hit)
		else:
			right=right.lerp(Vector3(-.726,1.418,-.113),lean)
			left=left.lerp(Vector3(.733,1.576,-.284),lean)
		if k=="hurt" and enemy_kit!=null:
			if p.kind=="guard":left+=parts.body.basis*(Vector3(.071,-.024,.034)*hit)
			if p.kind=="boss":
				right+=parts.body.basis*(Vector3(-.123,.0,.093)*hit)
				blade_rotation.z-=.298*hit
		blade_rotation.z+=lean
	var stun:=maxf(tuck,fall)
	if stun>0.:
		right=right.lerp(Vector3(-.283,.583,.261),tuck).lerp(Vector3(-.761,1.054,.095),fall)
		left=left.lerp(Vector3(.237,.541,.296),tuck).lerp(Vector3(.632,.911,.144),fall)
		if settle>0.:
			right+=Vector3(.046,.054,-.29)*settle
			left+=Vector3(-.037,.061,-.346)*settle
			right.z+=resting.x
			left.z+=resting.x
			if p.kind=="boss":
				right.z-=.020*settle
				left.z-=.018*settle
			elif p.kind=="archer":
				right.z-=.008*settle
				left.z-=.008*settle
	if k=="swap":
		right.y-=.15*sin(PI*q)
		blade_rotation.x+=.532*sin(PI*q)
	right+=hip
	left+=hip
	var bow_basis:=Basis.from_euler(bow_rotation)
	if recurve:
		var shot:=HostilePose.archery(self,B.MOVES["bolt"][0],left,right)
		right=shot.right
		left=shot.left
		wrist_l=shot.wrist_l
		wrist_r=shot.wrist_r
		elbow_l=shot.elbow_l
		elbow_r=shot.elbow_r
		bow_basis=shot.bow
	var shield_basis:=Basis.from_euler(guard_rotation)
	var blade_basis:=Basis.from_euler(blade_rotation)
	var grip_r:=_arm("R",right,wrist_r,elbow_r)
	if not grade.is_empty() and stun<=.42:
		left=HostilePose.guide(self,grade,left,bow_basis if p.kind=="archer" else shield_basis)
		if k=="attack" and p.kind!="archer":
			var guided:=HostilePose.strike(self,grade,Transform3D(blade_basis,grip_r))
			grip_r=guided.origin
			blade_basis=guided.basis
	var grip_l:=_arm("L",left,wrist_l,elbow_l)
	_weapons(p,grip_r,grip_l,blade_basis,shield_basis,stun>.42,bow_basis,draw,lifted,spell)
	var flash:=clampf(p.flash/.111,0.,1.)
	mat.set_shader_parameter("frost",flash*.84)
	mat.set_shader_parameter("emission",maxf(.0,(.096 if p.enraged else 0.)+.119*wind+.176*flash))
	if enemy_kit!=null:
		if fall>0. or hit>0. or not grade.is_empty() or (p.kind=="boss" and k in ["attack","roar"]):HostilePose.settle(self,fall,grade)
		enemy_kit.advance(dt,t)
		if angled_disks or not grade.is_empty():
			HostilePose.disk(shade,grade,p.radius*1.983,Art.forms.plane)
			if telegraph.visible or grade.is_empty():
				HostilePose.disk(telegraph,grade,telegraph.scale.y,Art.forms.plane)
			angled_disks=not grade.is_empty()
	right_hand=silhouette.to_global(grip_r)
	shade.visible=p.grounded and not dead
