extends SceneTree

# Offline conversion and verification. A dense bake preserves the subframe
# velocity of a released string independently of the game's display rate.
const SEGMENTS = {
    "Bow_Cycle": [0.0, 105.0, 1.0],
    "Bow_Draw": [0.0, 31.0, 1.0],
    "Bow_Aim": [31.0, 91.0, 1.0],
    "Bow_Loose": [91.0, 105.0, 1.0],
    "Arrow_Study": [88.0, 105.0, 12.0],
}

func _initialize() -> void:
    call_deferred("check")

func check() -> void:
    var args:=OS.get_cmdline_user_args()
    if args.size()!=2:
        push_error("Expected GLB input and packed scene output paths")
        quit(1)
        return
    var glb:=GLTFDocument.new()
    var data:=GLTFState.new()
    if glb.append_from_file(args[0],data)!=OK:
        push_error("Cannot decode Whitefeather")
        quit(1)
        return
    var fresh:Node3D=glb.generate_scene(data,960.0,false,false)
    if not fresh or not fresh.has_node("AnimationPlayer"):
        push_error("Could not instantiate animation")
        quit(1)
        return
    var source:AnimationPlayer=fresh.get_node("AnimationPlayer")
    var library:=source.get_animation_library("")
    # Some import modes consume the _Cycle suffix and enable looping.
    if not source.has_animation("Bow_Cycle") and source.has_animation("Bow"):
        library.rename_animation("Bow","Bow_Cycle")
    for label in SEGMENTS:
        if not source.has_animation(label):
            push_error("Missing "+label)
            quit(1)
            return
        var clip:=source.get_animation(label)
        clip.loop_mode=Animation.LOOP_LINEAR if label in ["Bow_Cycle","Bow_Aim"] else Animation.LOOP_NONE
    var packed:=PackedScene.new()
    var flags:=ResourceSaver.FLAG_COMPRESS|ResourceSaver.FLAG_BUNDLE_RESOURCES
    if packed.pack(fresh)!=OK or ResourceSaver.save(packed,args[1],flags)!=OK:
        push_error("Cannot write "+args[1])
        quit(1)
        return
    fresh.free()
    var saved:PackedScene=ResourceLoader.load(args[1],"PackedScene",ResourceLoader.CACHE_MODE_IGNORE)
    var deps:=ResourceLoader.get_dependencies(args[1])
    if not saved or not deps.is_empty():
        push_error("Unpacked resources "+str(deps))
        quit(1)
        return
    var rig:Node3D=saved.instantiate()
    root.add_child(rig)
    var player:AnimationPlayer=rig.get_node("AnimationPlayer")
    var bow:MeshInstance3D=rig.get_node("Bow")
    var shaft:Node3D=rig.get_node("Bow/Arrow")
    var upper:Node3D=rig.get_node("Bow/Upper")
    var lower:Node3D=rig.get_node("Bow/Lower")
    var nock:Node3D=rig.get_node("Bow/Nock")
    var shelf:Node3D=rig.get_node("Bow/Shelf")
    var shape:=bow.find_blend_shape_by_name("Draw")
    if shape<0 or player.get_animation_list().size()!=5:
        push_error("Missing Draw morph or animation")
        quit(1)
        return
    var count:=0
    var draw_max:=-10.0
    var draw_min:=10.0
    for label in SEGMENTS:
        var name:String=label
        var clip:=player.get_animation(name)
        if not clip or ((clip.loop_mode!=Animation.LOOP_NONE)!=(name in ["Bow_Cycle","Bow_Aim"])):
            push_error("Clip or loop mode "+label)
            quit(1)
            return
        var domain:Array=SEGMENTS[label]
        var t0:float=domain[0]
        var t1:float=domain[1]
        var rate:float=domain[2]
        if absf(clip.length-(t1-t0)*rate/30.0)>.00001:
            push_error("Changed duration "+label)
            quit(1)
            return
        var errors:=PackedFloat32Array([0.0,0.0,0.0,0.0])
        var worst_tick:=-1.0
        player.play(name)
        player.advance(0.0)
        var samples:=roundi((t1-t0)*64.0)
        for i in samples+1:
            var t:=t0+float(i)/64.0
            player.seek((t-t0)*rate/30.0,true)
            var draw:=bow.get_blend_shape_value(shape)
            draw_min=minf(draw_min,draw)
            draw_max=maxf(draw_max,draw)
            var center:=nock.global_position
            var limb:=Vector3(0.0,.665-.0732*draw,-.178-.0992*draw)
            var string_error:=maxf(upper.to_global(Vector3.UP).distance_to(center),lower.to_global(Vector3.UP).distance_to(center))
            if string_error>errors[0]:
                errors[0]=string_error
                worst_tick=t
            errors[1]=maxf(errors[1],upper.position.distance_to(limb))
            limb.y=-limb.y
            errors[1]=maxf(errors[1],lower.position.distance_to(limb))
            if t>=7.0 and t<=93.0:
                errors[2]=maxf(errors[2],shaft.global_position.distance_to(center))
                var ax:=shaft.global_basis.y.normalized()
                errors[3]=maxf(errors[3],ax.cross(shelf.global_position-center).length())
            count+=1
        if errors[0]>.00014 or errors[1]>.00014 or errors[2]>.00004 or errors[3]>.00004:
            push_error(name+" outside tolerance "+str(errors))
            quit(1)
            return
        print("CD ",name,"   Loop ",clip.loop_mode,"   Peak string, tip, nock and shelf in mm ",Array(errors).map(func(e):return snappedf(e*1000.0,.0001)),"   String peak at tick ",worst_tick)
    print("CD Draw ",draw_min," → ",draw_max,"  samples ",count)
    if draw_min>.0001 or draw_max<.9999 or count!=14533:
        push_error("Missing drawn or braced position")
        quit(1)
        return
    print("CD Godot scene ready. No external resources.")
    quit()
