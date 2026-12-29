## Dedicated, save-free capture in a copy of Voyage. Only Fighter and the
## actual Puppet/Hostiles solver are instantiated. The campaign is never run.
extends SceneTree
const Fighter=preload("res://core/fighter.gd")
const Book=preload("res://core/book.gd")
const Brush=preload("res://world/brush.gd")
const Puppet=preload("res://world/puppet.gd")
const RECIPES={
    "guard":["cut","bash","cleave"],
    "elite":["cleave","dash","cut","whirl","bash"],
    "boss":["smite","swing","rush","quake"],
    "scout":["swipe","chop"],
    "archer":["bolt"]
}
const RATE:=30.
const EXTRA:=2
var anchor:=2.84
var brush=Brush.new()
var actor
var rig
var costume:Dictionary
var file:FileAccess
var channels:Array=[]
var stats:Dictionary={}
var samples:=0
var folder:String
var kind:String

func _initialize():
    _collect.call_deferred()

func _abort(why:String):
    push_error(why)
    quit(1)

func _collect():
    if ProjectSettings.get_setting("application/config/name","")!="Citadel Drill Offline":
        return _abort("Use the isolated rehearsal project")
    var args:=OS.get_cmdline_user_args()
    if args.size()!=1 or not DirAccess.dir_exists_absolute(args[0]):
        return _abort("Pass a separate sample directory")
    folder=args[0]
    if OS.has_environment("AT_TIME"):
        anchor=float(OS.get_environment("AT_TIME"))
    for role in RECIPES:
        kind=role
        actor=Fighter.new()
        actor.setup_enemy({"id":kind+"00","k":kind,"pos":Vector3.ZERO,"angle":0.},1)
        rig=Puppet.new()
        root.add_child(rig)
        rig.build(brush,actor,false)
        if not rig.enemy_kit:
            return _abort("Missing costume "+role)
        costume={}
        for node in rig.enemy_kit.pieces:
            var tag:=String(node.name)
            if tag=="FaceMid":
                continue
            if tag=="FaceNear":
                tag="portrait"
            elif tag=="body" and node!=rig.parts.body:
                for item in rig.attachments:
                    if rig.attachments[item]==node.get_parent():
                        tag="item_"+item
                if role=="archer" and rig.arrow==node.get_parent():
                    tag="item_arrow"
            if costume.has(tag):
                return _abort("Repeated section "+tag)
            costume[tag]=node
        channels=costume.keys()
        channels.sort()
        channels.push_front("Root")
        samples=0
        file=FileAccess.open(folder+"/"+role+".bin",FileAccess.WRITE)
        if not file:
            return _abort("Cannot write matrix data")
        stats={"id":role,"rate":RATE,"scale":rig.scale_factor,"tall":actor.tall,
            "joints":channels,"clips":[],"guard_capable":actor.can_guard(),
            "engine":Engine.get_version_info().string,"seed":actor.anim_seed}
        _moves(role)
        stats.samples=samples
        file.close()
        var listing:=FileAccess.open(folder+"/"+role+".json",FileAccess.WRITE)
        listing.store_string(JSON.stringify(stats,"\t",false,true)+"\n")
        listing.close()
        print("CD Drill ",role,"   sections ",channels.size(),"   clips ",stats.clips.size(),"   poses ",samples)
        rig.free()
    print("CD Capture complete")
    quit()

func _moves(k:String):
    _clip("Idle","idle",70./RATE,0,{"loop":true})
    var speed:float=Book.FOES[k][3]
    var dist:float=speed/rig.scale_factor
    var blend:=clampf(dist/2.,0.,1.)
    var cycle:=TAU/(blend*clampf(1.+minf(dist,.74)*3.47+dist*1.736,0.,14.07))
    _clip("Walk","idle",roundf(cycle*RATE)/RATE,0,{"loop":true,"speed":speed})
    for move in RECIPES[k]:
        var spec:Array=Book.MOVES[move]
        var label:String="Attack" if move==RECIPES[k][0] else "Attack_"+String(move).capitalize()
        var window:float=spec[0]+spec[1]
        _clip(label,"attack",window+spec[2],spec[4],{"move":move,"contact":spec[0]*RATE,
            "recover":window*RATE,"reach":spec[5],"impact":spec[7],"strike":spec[3]})
    if k=="boss":
        _clip("Roar","roar",1.30,0,{"contact":.65*RATE,"recover":.78*RATE})
    if k=="archer":
        var back:=speed*.72
        dist=back/rig.scale_factor
        blend=clampf(dist/2.,0.,1.)
        cycle=TAU/(blend*clampf(1.+minf(dist,.74)*3.47+dist*1.736,0.,14.07))
        _clip("Retreat","idle",roundf(cycle*RATE)/RATE,0,{"loop":true,"speed":-back})
    var handoff:=RATE/10.7
    var guard_duration:=1.46 if k=="boss" else 1.18
    _clip("Guard_Raise","guard",handoff/RATE,0,{"contact":handoff,"defence":true})
    _clip("Guard","guard",guard_duration,0,{"loop":true,"defence":true})
    for j in 2:
        var d:float=Book.IMPULSE[j][1]
        _clip(["Block_Light","Block_Medium"][j],"block",d,j,
              {"contact":.0,"recover":.183*d*RATE,"defence":true})
    _clip("Parry","parry",.345,1,{"contact":.0,"recover":.183*.345*RATE,"defence":true})
    _clip("Guard_Lower","idle",handoff/RATE,0,{"defence":true})
    _clip("Guard_Break","break",1.19,2,{"contact":.0,"recover":.22*1.19*RATE,"defence":true})
    for j in 2:
        var d:float=Book.IMPULSE[j][0]
        _clip(["Hurt_Light","Hurt_Medium"][j],"hurt",d,j,{"contact":.0,"recover":.22*d*RATE})
    _clip("Repelled","stagger",1.87,2,{"contact":.0,"recover":.22*1.87*RATE})
    _clip("Fall","down",Book.IMPULSE[2][0],2,{"contact":.0,"recover":.39*RATE})
    _clip("Rise","rise",.76,0,{"recover":.76*RATE})
    _clip("Death","dead",1.20,2,{"contact":.0,"recover":.68*RATE})

func _clip(label:String,state:String,duration:float,power:int,detail:Dictionary):
    var n:=ceili(duration*RATE-.000001)
    var info:={"name":label,"state":state,"duration":duration,"ticks":n,"force":power,"offset":samples}
    info.merge(detail)
    info["study"]=(detail.get("defence",false) and not actor.can_guard()) or (kind=="boss" and label in ["Fall","Rise"])
    var ticks:=[]
    for i in range(n*EXTRA+1):
        ticks.append(float(i)/EXTRA)
    var add:=[duration*RATE]
    if detail.has("contact"):
        add.append(detail.contact)
    if detail.has("recover"):
        add.append(detail.recover)
    # Subframe capture for sharp impulses. This preserves the original knee
    # path even if an importer interpolates rotations between two nearby keys.
    if state in ["block","parry","hurt","break","stagger"]:
        for j in range(ceili(minf(n*.32,5.)*16.)):
            add.append(j/16.)
        for j in range(mini(n,10)):
            add.append(j+.25)
            add.append(j+.75)
    if label in ["Guard_Raise","Guard_Lower","Fall","Death","Rise","Attack_Bash","Walk","Retreat"]:
        for j in range(n):
            add.append(j+.25)
            add.append(j+.75)
    if state=="attack":
        var lead:float=detail.contact
        add.append(lead-1./16.)
        add.append(lead+1./16.)
        if kind!="archer":
            for j in range(floori((lead-8.)*4.),ceili((lead+9.)*4.)):
                add.append(j/4.)
        if kind=="archer":
            info["nock"]=lead*Puppet.HostilePose.SEAT_END
            info["hold"]=lead*Puppet.HostilePose.PULL_END
            add.append(info.nock)
            add.append(info.hold)
            for j in range(floori(info.nock*8.),ceili(lead*8.)):
                add.append(j/8.)
            for j in range(129):
                add.append(lead-4.+j/16.)
    for t in add:
        var valid:bool=t>0. and t<float(n)
        if valid:
            for u in ticks:
                # Blender merges adjacent F-curve points within a hundredth
                # of a frame. Exact action events were appended first.
                if absf(u-t)<.012:
                    valid=false
                    break
        if valid:
            ticks.append(t)
    ticks.sort()
    info["times"]=ticks
    var vis:=[]
    actor.hp=actor.max_hp
    actor.guard_pose=0.
    actor.land=0.
    actor.enraged=(label=="Roar")
    actor.hit_from=(Vector2(.64,-.768) if label in ["Hurt_Medium","Repelled"] else Vector2(-.54,-.84)).normalized()
    if OS.get_environment("INVERT")=="1":
        actor.hit_from.x*=-1.
    actor.force=power
    actor.cue(state,duration)
    if state=="attack":
        actor.attack(detail.move)
    if state=="dead":
        actor.hp=0.
    for tick in ticks:
        var phase:float=tick/n
        var elapsed:float=tick/RATE
        actor.elapsed=elapsed
        actor.previous_time=maxf(.0,elapsed-.5/RATE)
        actor.grounded=true
        actor.connected=state=="attack" and elapsed+.0000001>=actor.start_hit
        actor.guard_pose=1. if actor.guarding else .0
        if label=="Guard_Raise":
            actor.guard_pose=clampf(elapsed*10.7,.0,1.)
        elif label in ["Guard_Lower","Guard_Break"]:
            actor.guard_pose=clampf(1.-elapsed*10.7,.0,1.)
        actor.vy=.0
        actor.pos=Vector3.ZERO
        actor.flash=.0
        rig.air=.0
        if state=="down":
            actor.vy=2.19-19.72*elapsed
            actor.pos.y=maxf(.0,2.19*elapsed-9.86*elapsed*elapsed)
            actor.grounded=actor.pos.y<=.0
            rig.air=clampf(minf(elapsed*8.7,1.-(elapsed-4.38/19.72)*8.7),.0,1.)
        var speed:float=info.get("speed",.0)
        actor.velocity=actor.front()*speed
        rig.pace=absf(speed)/rig.scale_factor
        rig.phase=TAU*phase if speed!=.0 else .0
        rig.stride=Vector2(0.,1. if speed>=0. else -1.)
        rig.walk=clampf(rig.pace/2.,0.,1.)
        rig.tick(.0,anchor+elapsed)
        vis.append(_store())
        samples+=1
    info["visible"]=vis
    stats.clips.append(info)

func _store() -> int:
    var inv:Transform3D=rig.base.global_transform.affine_inverse()
    var data:=PackedFloat32Array()
    var bit:=0
    for key in channels:
        var obj:Node3D=rig.silhouette if key=="Root" else costume[key]
        var m:Transform3D=inv*obj.global_transform
        if key.begins_with("item_") and obj.is_visible_in_tree():
            bit|=2 if key=="item_arrow" else 1
        if key=="item_arrow":
            # Keep moving the serving when the projectile has been handed off.
            var bow:Node3D=rig.attachments.bow
            var line:Node3D=rig.strings[0]
            var middle:Vector3=bow.to_local(line.to_global(Vector3.UP*.5))
            var direction:=middle.direction_to(Puppet.HostilePose.SHELF if actor.action=="attack" else Vector3(0.,.052,.0))
            var arrow:=Basis(Quaternion(Vector3.FORWARD,direction)).scaled(Vector3.ONE*.997)
            m=inv*bow.global_transform*Transform3D(arrow,middle)
            if obj.is_visible_in_tree() and (inv*obj.global_transform).origin.distance_to(m.origin)>.00001:
                push_error("Arrow nock disconnected")
        m.origin.y+=actor.pos.y/rig.scale_factor
        if not m.is_finite():
            push_error("Invalid "+key)
        for v in [m.basis.x,m.basis.y,m.basis.z,m.origin]:
            data.append(v.x)
            data.append(v.y)
            data.append(v.z)
    file.store_buffer(data.to_byte_array())
    return bit
