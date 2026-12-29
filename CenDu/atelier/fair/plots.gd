extends SceneTree
const Grove=preload("res://nature/grove.gd")
const Verge=preload("res://fair/verge.gd")
const Street=preload("res://fair/pieces.gd")
const Atlas=preload("res://core/atlas.gd")
const Art=preload("res://world/brush.gd")
const Trial=preload("res://core/trial.gd")
const L=preload("res://fair/lanes.gd")
const Draft=preload("res://core/draft.gd")
const B=preload("res://core/book.gd")
var count:=0
var faults:=0
func test(v:bool,note:String):
 if v:count+=1
 else:faults+=1;printerr("FAIL ",note)
func _initialize():run.call_deferred()
func run():
 var grove=Grove.new()
 var brush=Art.new()
 var garden=Verge.new()
 var market=Street.new()
 var user=Node3D.new()
 root.add_child(user)
 grove.initialize(159723)
 var seed0=grove.random.state
 for key in Verge.KIND:
  for coarse in [false,true]:
   var mesh=Verge.source(grove,key,coarse)
   test(mesh!=null,"loaded "+key)
   if mesh==null:continue
   test(mesh.get_surface_count()==1,"single surface")
   test(Verge.material(grove,key)==Verge.material(grove,key),"reused material")
   var bounds=mesh.get_aabb()
   var tris=mesh.surface_get_array_index_len(0)/3
   print("VERGE ",key," reduced ",coarse," ",bounds.position," to ",bounds.end," ",tris," triangles")
   test(tris<870 if coarse else tris<2400,"LOD")
   test(bounds.end.y<1.55 and bounds.position.y<0.,"height")
   for v in [bounds.position.x,bounds.end.x,bounds.position.z,bounds.end.z]:
    test(absf(v)<.92,"grid footprint")
   var arrays=mesh.surface_get_arrays(0)
   test(arrays[Mesh.ARRAY_NORMAL].size()==arrays[Mesh.ARRAY_VERTEX].size(),"normals")
   test(arrays[Mesh.ARRAY_TEX_UV].size()==arrays[Mesh.ARRAY_VERTEX].size(),"UV mapping")
   if key=="rock":test(arrays[Mesh.ARRAY_TANGENT].size()==arrays[Mesh.ARRAY_VERTEX].size()*4,"rock tangents")
  var item=Verge.preview(grove,key)
  test(item.mesh==Verge.source(grove,key),"editor matches play")
  test(item.material_override==Verge.material(grove,key),"same palette")
  item.free()
 test(seed0==grove.random.state,"fixed world RNG preserved")
 for x in 4:
  var blueprint=Atlas.blank(true)
  Trial.piece(blueprint,"rock",0,0,x)
  Trial.piece(blueprint,"shrub",2,0,x)
  var geometry=Atlas.new(blueprint)
  test(geometry.blocked(Vector2.ZERO,.0,.27),"boulder remains solid")
  test(not geometry.blocked(Vector2(2.,.0),.0,.27),"shrub passable")
  test(geometry.walls.size()==1,"no extra walls")
 var cuttings=[]
 var shops=[]
 for i in 900:
  var p=Vector2((i%30-15)*2,(floori(i/30.)-15)*2)
  var d={"id":"b:"+str(i+1),"x":p.x,"z":p.y,"k":Verge.KIND[i%2],"rot":i%4}
  cuttings.append([d,0.])
  var shop=d.duplicate()
  shop.k=B.FAIR[i%8]
  shops.append([shop,0.])
 for group in [[true,false],[false,false],[false,true]]:
  var t0=Time.get_ticks_usec()
  garden.layout(user,brush,grove,cuttings,group[0],group[1])
  var t1=Time.get_ticks_usec()
  market.layout(user,brush,shops,group[0],group[1])
  var t2=Time.get_ticks_usec()
  var map=garden.live.duplicate()
  var hall=market.cache.duplicate()
  garden.layout(user,brush,grove,cuttings,group[0],group[1])
  market.layout(user,brush,shops,group[0],group[1])
  var t3=Time.get_ticks_usec()
  test(garden.live==map and market.cache==hall,"unchanged blocks retained")
  for suite in [map,hall]:
   var instances:=0
   for val in suite.values():
    var chunk=val.node
    test(chunk.get_child_count()==(1 if group[0] else 2),"editor / radial LOD")
    instances+=chunk.get_child(0).multimesh.instance_count
    if not group[0]:
     var detail=chunk.get_child(0)
     var far=chunk.get_child(1)
     test(detail.custom_aabb==far.custom_aabb,"paired bounds")
     test(detail.visibility_range_end==far.visibility_range_begin,"continuous LOD")
     test(detail.material_override==far.material_override,"single material")
     if group[1]:test(detail.cast_shadow==GeometryInstance3D.SHADOW_CASTING_SETTING_OFF,"split shadow budget")
   test(instances==900,"full load")
  print("Chunks ",group," / 900 vegetation ",map.size()," / 900 stalls ",hall.size()," us ",[t1-t0,t2-t1,t3-t2])
  test(map.size()<=72 and hall.size()<=200,"consolidated batches")
  await process_frame
 garden.layout(user,brush,grove,[],false,false)
 market.layout(user,brush,[],false,false)
 await process_frame
 test(garden.live.is_empty() and market.cache.is_empty() and user.get_child_count()==0,"deletion releases both detail layers")
 user.free()
 grove.free()
 print("BATCH ",count," checks, ",faults," failures")
 quit(int(faults>0))

