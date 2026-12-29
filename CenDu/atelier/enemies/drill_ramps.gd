## Compare articulated armour against the actual campaign grades in an isolated project.
extends "res://sample_drill.gd"
const Atlas=preload("res://core/atlas.gd")
var land=Atlas.new()

func _moves(_k:String):
    rig.floor_at=land
    var battle:=OS.get_environment("BATTLE")=="1"
    var count:=maxi(8,int(OS.get_environment("TURNS")))
    for road in land.spans:
        var grade:float=(road.b.y-road.a.y)/road.length
        if grade==.0:continue
        var points:=[.5*road.length]
        for d in [-1.42,-.81,-.367,-.113,.0,.113,.367,.81,1.42]:
            points.append(d)
            points.append(road.length+d)
        for along in points:
            var pt:Vector2=Book.flat(road.a)+road.axis*along
            var ground:=Vector3(pt.x,land.height(pt),pt.y)
            var expected:float=road.a.y+clampf(along,.0,road.length)*grade
            if absf(ground.y-expected)>.001:continue
            for turn in count:
                actor.yaw=TAU*turn/count
                var full:bool=road.id=="drain" and (along==points[0] or absf(along)<.001 or absf(along-road.length)<.001)
                var tests:=[["dead",1.2,1.15]]
                if along==points[0]:
                    tests.append(["down",1.1,.78])
                    tests.append(["rise",.76,.027])
                if full and OS.get_environment("AT_REST")!="1":
                    for action in ([] if battle else ["dead","down","rise"]):
                        for j in range(1,48):
                            var t:=j/60.
                            if action=="rise" and t>.76:break
                            tests.append([action,1.2 if action=="dead" else (1.1 if action=="down" else .76),t])
                    tests.append(["idle",1.,.0])
                    tests.append(["guard",1.,.0])
                    for j in 19:
                        tests.append(["walk",.78,j/24.])
                    var moves:Array=RECIPES[_k]
                    for move in moves:
                        var row:Array=Book.MOVES[move]
                        var duration:float=row[0]+row[1]+row[2]
                        var ticks:=[row[0]*.63,row[0],row[0]+row[1]*.47,row[0]+row[1]]
                        if battle:
                            for j in ceili(duration*30.):
                                ticks.append(j/30.)
                            ticks.sort()
                        for t in ticks:
                            tests.append(["attack",duration,t,move])
                    if battle:
                        for k in ["block","parry","break","stagger","hurt","roar"]:
                            if k=="roar" and kind!="boss":
                                continue
                            for j in 13:
                                tests.append([k,.83,.83*j/13.])
                for step in tests:
                    actor.pos=ground
                    actor.grounded=true
                    actor.hp=0. if step[0]=="dead" else actor.max_hp
                    actor.cue(step[0],step[1])
                    if step[0]=="attack":
                        actor.attack(step[3])
                        actor.aim=actor.eye()+Book.v3(actor.front()*8.)
                        actor.connected=step[2]>=actor.start_hit
                    actor.guard_pose=1. if actor.guarding else .0
                    actor.force=2 if step[0]in["break","stagger","roar"]else 1
                    actor.hit_from=Vector2(.661,-.75)
                    rig.walk=1. if step[0]=="walk" else .0
                    rig.pace=2.4*rig.walk
                    rig.phase=TAU*step[2]/.78 if rig.walk>0. else .0
                    actor.velocity=actor.front()*rig.pace
                    actor.elapsed=step[2]
                    actor.vy=.0
                    rig.air=.0
                    if step[0]=="down":
                        var elapsed:float=step[2]
                        actor.vy=2.19-19.72*elapsed
                        actor.pos.y+=maxf(.0,2.19*elapsed-9.86*elapsed*elapsed)
                        actor.grounded=actor.pos.y<=ground.y
                        rig.air=clampf(minf(elapsed*8.7,1.-(elapsed-4.38/19.72)*8.7),.0,1.)
                    rig.tick(.0,anchor+actor.elapsed)
                    var tilt:Vector2=road.axis
                    stats.clips.append([road.id,turn,grade,along,road.length,ground.y,step[0],step[2],_store(),tilt.x,tilt.y,actor.move])
                    samples+=1

func _store() -> int:
    var data:=PackedFloat32Array()
    var bit:=0
    var center:=Vector3(actor.pos.x,land.height(actor.xy()),actor.pos.z)
    for key in channels:
        var obj:Node3D=rig.silhouette if key=="Root" else costume[key]
        if key.begins_with("item_") and obj.is_visible_in_tree():
            bit|=2 if key=="item_arrow" else 1
        var m:Transform3D=obj.global_transform
        for v in [m.basis.x,m.basis.y,m.basis.z,m.origin-center]:
            data.append(v.x)
            data.append(v.y)
            data.append(v.z)
    file.store_buffer(data.to_byte_array())
    return bit
