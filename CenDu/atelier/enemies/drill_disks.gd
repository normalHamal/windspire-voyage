## Verify projected enemy warning disks and shadows without a viewport or campaign.
extends SceneTree
const Actor=preload("res://core/fighter.gd")
const Atlas=preload("res://core/atlas.gd")
const Book=preload("res://core/book.gd")
const Puppet=preload("res://world/puppet.gd")
const Brush=preload("res://world/brush.gd")
var checks:=0
var heights:=.0
var radii:=.0
var pieces:=0
var bad:=[]
var rig:Puppet

func _initialize():
    _probe.call_deferred()

func _disk(node:MeshInstance3D, slab:Dictionary, s:float, radius:float, elevation:float):
    if not node.visible:
        bad.append("Missing disk")
        return
    var arrays:=node.mesh.surface_get_arrays(0)
    var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var uv:PackedVector2Array=arrays[Mesh.ARRAY_TEX_UV]
    var gradient:float=(slab.b.y-slab.a.y)/slab.length
    if node.mesh is ArrayMesh:
        pieces+=1
    for i in vertices.size():
        var local:Vector3=rig.basis*(node.transform*vertices[i])
        var along:float=Book.flat(local).dot(slab.axis)
        var expected:float=gradient*(clampf(s+along,.0,slab.length)-clampf(s,.0,slab.length))+elevation
        var reach:float=radius*(uv[i]*2.-Vector2.ONE).length()
        heights=maxf(heights,absf(local.y-expected))
        radii=maxf(radii,absf(Book.flat(local).length()-reach))
        checks+=1

func _probe():
    if ProjectSettings.get_setting("application/config/name","")!="Citadel Drill Offline":
        quit(2)
        return
    var p=Actor.new()
    p.setup_enemy({"id":"boss00","k":"boss","pos":Vector3.ZERO,"angle":.0},1)
    var land=Atlas.new()
    rig=Puppet.new()
    root.add_child(rig)
    rig.build(Brush.new(),p,false)
    rig.floor_at=land
    var samples:=0
    for slab in land.spans:
        if slab.a.y==slab.b.y:continue
        for s in [-.27,.0,.732,slab.length*.5,slab.length-.73,slab.length,slab.length+.27]:
            var pt:Vector2=Book.flat(slab.a)+slab.axis*s
            p.pos=land.position(pt.x,pt.y)
            p.attack("quake")
            for step in 52:
                p.elapsed=p.start_hit*step/52.
                p.yaw=TAU*step/52.
                rig.tick(.0,step/40.)
                _disk(rig.shade,slab,s,p.radius*1.983,.04)
                _disk(rig.telegraph,slab,s,Book.MOVES.quake[5]*(.29+.71*step/52.),.104)
                samples+=1
        p.pos=land.position(.0,24.)
        rig.tick(.0,1.73)
        for node in [rig.shade,rig.telegraph]:
            if node.mesh!=Brush.forms.plane or absf(node.basis.x.y)>.00001 or absf(node.basis.z.y)>.00001:
                bad.append("Did not reset")
    print("CD Disk ",samples," poses ",checks," vertex checks ",pieces," seam meshes, height mm ",heights*1000.," radius mm ",radii*1000.," errors ",bad.size())
    rig.free()
    quit(0 if heights<.000018 and radii<.000018 and pieces>100 and bad.is_empty() else 1)
