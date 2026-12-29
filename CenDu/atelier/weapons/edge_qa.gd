## Run against an imported adventure project with --headless --script.
## Exercise real actors and geometry. All saves are in-memory snapshots.
extends SceneTree
const F=preload("res://core/fighter.gd")
const B=preload("res://core/book.gd")
const A=preload("res://core/arsenal.gd")
const Journey=preload("res://core/journey.gd")
const Puppet=preload("res://world/puppet.gd")
const Brush=preload("res://world/brush.gd")
const Portrait=preload("res://world/portrait.gd")
const Viewer=preload("res://folio/viewer.gd")
var errors:={}
var checks:=0
var poses:=0
var paths:=0
var high:=0
var vertices:={}
var measured:=0
var clearance:=INF
var table:Array[Puppet]=[]
var locs:Array=[.0,.37,.79,1.17]
var book:=0
var blade_hash:=0
var clock:=.0
var slope:Dictionary={}
var colors:={}
var largest:=.0
var kit_count:=0
func _initialize():
    _run.call_deferred()
func check(ok:bool,tag:String):
    checks+=1
    if not ok:
        if not errors.has(tag):errors[tag]=0
        errors[tag]+=1
func _add(game:Journey,level:int):
    for s in game.land.spans:
        if s.id=="drain":slope=s
    colors.clear()
    for i in game.players.size():
        var p:F=game.players[i]
        var rig:=Puppet.new()
        root.add_child(rig)
        rig.build(Brush.new(),p,false,level)
        rig.floor_at=game.land
        table.append(rig)
        var c=rig.courier
        check(not colors.has(c.edge_fit.get_instance_id()),"shared motion state")
        check(not colors.has(c.ribbon.get_instance_id()),"shared mesh")
        colors[c.edge_fit.get_instance_id()]=true
        colors[c.ribbon.get_instance_id()]=true
        check(c.ribbon.layers==rig.layer and rig.layer==1<<(5+i),"wrong layer")
        check(c.edge_fit.times.is_empty(),"warm trail after construction")
func _clear():
    for rig in table:
        var weak=weakref(rig.courier.edge_fit)
        rig.free()
        check(weak.get_ref()==null,"retained instance")
    table.clear()
func _tick(rig:Puppet,dt:float):
    var p=rig.actor
    var snap=hash(p.snapshot())
    var wind=[p.action_serial,p.action,p.move,p.elapsed,p.duration,p.start_hit,p.stop_hit,p.body_yaw,p.yaw]
    clock+=dt
    rig.tick(dt,clock)
    poses+=1
    var c=rig.courier
    var sh=c.edge_fit
    check(snap==hash(p.snapshot()),"game state changed")
    check(wind==[p.action_serial,p.action,p.move,p.elapsed,p.duration,p.start_hit,p.stop_hit,p.body_yaw,p.yaw],"timing changed")
    check(c.budget.current in [0,1,2],"bad geometry")
    var live=p.action=="attack" and A.edges.has(p.move) and sh.deck!=null
    if not live:
        check(sh.times.is_empty() and sh.hands.is_empty() and sh.tips.is_empty(),"retained stale samples")
    if p.action!="attack":
        check(c.ribbon.strokes.get_surface_count()==0,"retained stale stroke")
    else:
        if live:
            paths+=1
            check(sh.owner_id==p.get_instance_id() and sh.last_serial==p.action_serial and sh.last_move==p.move and sh.last_weapon==p.weapon,"incorrect owner")
            check(sh.times.size()==sh.hands.size() and sh.times.size()==sh.tips.size(),"unbalanced histories")
            for i in range(1,sh.times.size()):check(sh.times[i]>sh.times[i-1],"clock order")
            check(sh.times.size()>0 and is_equal_approx(sh.times[-1],c.tick),"stale clock")
            if sh.times.size()>3:check(sh.times[2]>=c.tick-4.-.00001,"oversized history")
            high=maxi(high,sh.times.size())
            var hand=(c.skeleton.get_bone_global_pose(c.joints.hand_r)*c.gear.right_anchor).origin
            var at=sh.track(c.tick,0,Vector3.ZERO)
            var err:float=at.distance_to(hand)
            largest=maxf(largest,err)
            check(err<.000015,"grip drift")
            if p.elapsed>=p.start_hit and p.elapsed<=p.stop_hit:
                check(c.ribbon.strokes.get_surface_count()==3,"missing trail")
        else:check(sh.times.is_empty(),"unnecessary history")
func _place(rig:Puppet):
    var p:F=rig.actor
    p.pos=rig.floor_at.position(slope.p.x+locs[p.index],slope.p.y-.93+p.index*.67)
    p.yaw=B.bearing(slope.axis)+p.index*.153
    p.body_yaw=p.yaw
    p.grounded=true
# At the middle of the long drain all the vertices lie within the sloped
# board. Sum the support-plane projection in prop space. The rigid glove,
# blade and rim all use their real rendered transforms. The passive bow is
# unbent, so this path does not require a blend-shape approximation.
func _probe(rig:Puppet):
    var c=rig.courier
    var p=rig.actor
    var g:float=(slope.b.y-slope.a.y)/slope.length
    var plane:=Vector3.UP-B.v3(slope.axis)*g
    var top:=.0955*sqrt(1.+g*g)-.082
    var items:Array[MeshInstance3D]=[]
    if c.gear.blade.visible:items.append(c.gear.blade)
    for name0 in ["Shield","Mirror","Club","Bow","Spear","Arrow"]:
        var slot:Node3D=c.gear.slots[name0]
        if not slot.visible:continue
        if name0=="Bow" and c.shot.begins_with("Bow_"):continue
        for node in slot.find_children("*","MeshInstance3D",true,false):items.append(node)
    for mesh in items:
        var key:=mesh.mesh.get_instance_id()
        if not vertices.has(key):
            var pts:=PackedVector3Array()
            for i in mesh.mesh.get_surface_count():pts.append_array(mesh.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
            vertices[key]=pts
        var local:=mesh.global_basis.transposed()*plane
        var support:float=(mesh.global_position-slope.a).dot(plane)-top
        var min_y:=INF
        var points:PackedVector3Array=vertices[key]
        for v in points:min_y=minf(min_y,local.dot(v)+support)
        check(min_y>.0002,"penetration "+p.weapon+" "+c.shot+" "+mesh.name)
        clearance=minf(clearance,min_y)
        measured+=points.size()

func _contacts():
    for i in table.size():
        var rig:=table[i]
        var p:F=rig.actor
        var original=p.slots.duplicate()
        var old_pitch:=p.pitch
        _place(rig)
        p.weapon=["sword","spear","stick","bow"][i]
        p.slots["护盾"]="mirror"
        p.slots["腕具"]="ward"
        for heading in [.0,.69,-.22,PI]:
            p.yaw=B.bearing(slope.axis)+heading
            p.body_yaw=p.yaw
            p.cue("idle")
            p.crouched=false
            p.stance=.0
            p.velocity=Vector2.ZERO
            _tick(rig,.0)
            _probe(rig)
            p.crouched=true
            p.stance=1.
            p.velocity=p.front()*1.91
            for cycle in [.183,.309,.51,.827]:
                p.foot_phase=cycle
                _tick(rig,.0)
                _probe(rig)
            p.crouched=false
            p.stance=.0
            p.velocity=Vector2.ZERO
            if p.weapon=="bow":
                p.pitch=-1.09
                p.cue("draw")
                for t in 62:
                    p.elapsed=t/60.
                    _tick(rig,1./60.)
                    if t in [12,14,31,46,54,60]:_probe(rig)
                p.attack("release")
                for t in 4:
                    p.elapsed=t/60.
                    _tick(rig,1./60.)
                    _probe(rig)
                p.pitch=old_pitch
            else:
                for move in A.CHAINS[p.weapon]+[A.HEAVY[p.weapon]]:
                    p.attack(move)
                    for at in [p.start_hit,p.stop_hit,p.stop_hit+1./30.]:
                        p.elapsed=at
                        _tick(rig,.0)
                        _probe(rig)
            p.force=2
            p.cue("hurt",B.IMPULSE[2][0])
            # Feed the normal transition clock. A seek with dt=0 would
            # incorrectly retain the previous shot's full downward lean.
            for j in range(1,ceili(30.*p.duration)+1):
                p.elapsed=j/60.
                _tick(rig,1./60.)
                if j<6 or j%8==0 or p.ratio()>=.49:_probe(rig)
        p.cue("idle")
        p.slots=original

func _exercise():
    for i in table.size():
        _place(table[i])
        var p:F=table[i].actor
        p.weapon=["sword","spear","stick","sword"][i]
        p.attack(["bellfall","thrust","crush","crescent"][i])
    for step in 118:
        for rig in table:
            var p:F=rig.actor
            var delta:float=[1./120.,1./35.,1./60.,1./23.][p.index]
            p.elapsed=p.start_hit*minf(1.,step/72.)
            p.yaw+=.011
            p.body_yaw=p.yaw
            p.pos=rig.floor_at.position(p.pos.x+.001,p.pos.z+.002)
            _tick(rig,delta)
    for rig in table:
        var before:float=rig.courier.tick
        var size:int=rig.courier.edge_fit.times.size()
        for i in 21:
            _tick(rig,.0)
            check(rig.courier.tick==before and rig.courier.edge_fit.times.size()==size,"pause tick leak")
        var p:F=rig.actor
        p.elapsed=.0
        _tick(rig,.0)
        check(rig.courier.edge_fit.times.size()==1 and rig.courier.ribbon.strokes.get_surface_count()==0,"bad seek")
    for interrupt in ["swap","hurt","stagger","down","dead","guard","drink","eat","idle","draw","roll","rise"]:
        for rig in table:
            var p:F=rig.actor
            p.weapon="sword"
            p.attack("sunder")
            p.elapsed=p.start_hit+.012
            _tick(rig,1./60.)
            p.cue(interrupt,.7)
            p.weapon="bow" if interrupt=="draw" else "spear"
            for k in 4:
                p.elapsed=k/30.
                _tick(rig,1./30.)
            p.weapon="stick"
            p.attack("crush")
            _tick(rig,1./60.)
            check(rig.courier.edge_fit.times.size()==1,"interrupted strike survived")
    for rig in table:
        var p:F=rig.actor
        for weapon in ["sword","spear","stick"]:
            p.weapon=weapon
            for move in A.CHAINS[weapon]+[A.HEAVY[weapon]]:
                p.attack(move)
                p.elapsed=p.start_hit
                _tick(rig,1./60.)
                check(rig.courier.edge_fit.times.size()==1,"previous attack survived")
                p.elapsed+=.012
                _tick(rig,1./60.)
                check(rig.courier.edge_fit.times.size()==2,"sample not appended")
        p.pos=Vector3(.0,.0,24.)
        _tick(rig,1./60.)
        check(rig.courier.edge_fit.times.is_empty(),"left ramp with trail")
        _place(rig)
        _tick(rig,1./60.)
func _portrait():
    var view:=Portrait.new()
    root.add_child(view)
    view.setup(96)
    var rows:={}
    for rig in table:rows[rig.actor.index]=rig.courier.edge_fit.times.duplicate()
    for rig in table:
        var p:F=rig.actor
        view.show_actor("hero",false,p)
        for i in 24:
            view.advance(1./60.)
            check(view.actor.courier.edge_fit.times.is_empty(),"portrait trail pollution")
            check(rows[p.index]==rig.courier.edge_fit.times,"profile modified scene")
    view.release()
    view.free()
func _wardrobe():
    var viewer:=Viewer.new()
    root.add_child(viewer)
    viewer.setup(Vector2i(150,104))
    for id in viewer.Catalog.TRY_ON:
        viewer.select(id,2,true)
        check(viewer.wearing and not viewer.failed,"unable to preview "+id)
        viewer.trigger()
        for j in 67:
            viewer.frozen=j in [20,21,22,23]
            viewer.advance(.042)
            check(viewer.actor.courier.edge_fit.times.is_empty(),"wardrobe alias "+id)
            check(viewer.actor.courier.edge_fit.terrain==null,"wardrobe attached to scene")
        kit_count+=1
    viewer.wipe()
    viewer.free()
func _run():
    A.load_clips()
    book=hash(A.clips)
    blade_hash=hash(A.edges)
    var game:=Journey.new(4)
    _add(game,2)
    _contacts()
    _exercise()
    _portrait()
    var snapshot=game.serialize().duplicate(true)
    _clear()
    for pair in [[4,2],[2,1],[1,0]]:
        var loaded:=Journey.new(pair[0],{},snapshot)
        _add(loaded,pair[1])
        for rig in table:
            _tick(rig,1./60.)
            check(rig.actor.action!="attack" and rig.courier.ribbon.strokes.get_surface_count()==0,"load retained activation")
        _clear()
        var fresh:=Journey.new(pair[0])
        _add(fresh,pair[1])
        for rig in table:
            _tick(rig,1./60.)
            check(rig.courier.edge_fit.times.is_empty(),"restart retained trail")
        _clear()
    _wardrobe()
    check(book==hash(A.clips) and blade_hash==hash(A.edges),"trajectory mutated")
    check(kit_count==Viewer.Catalog.TRY_ON.size(),"wardrobe coverage")
    check(measured>0 and clearance>0.,"no mesh clearance")
    print("Edge geometry ",measured," vertices, min ",snappedf(clearance*1000.,.01)," mm, grip error ",snappedf(largest*1000.,.00001)," mm")
    print("Edge states ",poses," poses, ",paths," traces, ",high," samples max, ",kit_count," fittings")
    if not errors.is_empty():printerr("Failed checks ",errors)
    print("EDGE_QA ",checks," checks, ",errors.size()," failures")
    await process_frame
    quit(0 if errors.is_empty() else 1)
