## Verify the actual imported resources and wetting function, without the editor.
extends SceneTree
const Seals=preload("res://signets/seals.gd")
const COUNTS=[18712,18388,22144,13964,28956,23988,30486]
const RAISED=[431,269,376,297,543,268,508]
var failed:int=0
var tested:int=0

func _initialize():
 call_deferred("inspect")

func require(ok:bool,label:String):
 tested+=1
 if not ok:
  failed+=1
  push_error(label)

func inspect_one(key:String,i:int)->Dictionary:
 var item:=Seals.create(key)
 require(item!=null,"Missing "+key)
 if not item:return {}
 var pivot:=Node3D.new()
 pivot.name="Fixture"
 root.add_child(pivot)
 pivot.add_child(item)
 var meshes:=item.find_children("*","MeshInstance3D",true,false)
 if item is MeshInstance3D:meshes.append(item)
 require(meshes.size()==1,key+" extra surfaces")
 var m:MeshInstance3D=meshes[0]
 var x:=m.global_transform
 require(x.is_equal_approx(Transform3D.IDENTITY),key+" imported with offset")
 require(m.mesh.get_surface_count()==1,key+" multiple surfaces")
 var attr:=m.mesh.surface_get_arrays(0)
 var verts:PackedVector3Array=attr[Mesh.ARRAY_VERTEX]
 var norms:PackedVector3Array=attr[Mesh.ARRAY_NORMAL]
 var shade:PackedColorArray=attr[Mesh.ARRAY_COLOR]
 var indices:PackedInt32Array=attr[Mesh.ARRAY_INDEX]
 require(indices.size()==COUNTS[i]*3,key+" triangles")
 require(shade.size()==verts.size() and norms.size()==verts.size(),key+" color/normal")
 var metal:ShaderMaterial=m.material_override as ShaderMaterial
 require(metal!=null and metal.shader==Seals.CUT,key+" shader")
 require(metal.get_shader_parameter("temper")==Seals.GRAIN,key+" grain")
 var instance:=Seals.create(key)
 var second:=instance.get_meta("signet_material") as ShaderMaterial
 require(second!=metal,key+" missing material instance")
 for amount in [-1.,.316,.85,1.,1.26,.0]:
  Seals.inked(item,amount)
  var actual:float=metal.get_shader_parameter("dye")
  require(is_equal_approx(actual,clampf(amount,0.,1.)),key+" transfer")
  require(is_zero_approx(second.get_shader_parameter("dye")),key+" transfer shared")
 instance.free()
 var radius:=.0
 var low:=.0
 var high:=.0
 var colors:Dictionary={}
 var finite:=true
 for j in verts.size():
  var p:=verts[j]
  radius=maxf(radius,Vector2(p.x,p.z).length())
  low=minf(low,p.y)
  high=maxf(high,p.y)
  if not p.is_finite() or absf(norms[j].length_squared()-1.)>.0002:finite=false
  colors[shade[j].a8]=true
 require(finite,key+" finite")
 require(radius<.02285,key+" storage radius")
 require(absf(low+.026)<.00000003 and absf(high-.026)<.00000003,key+" height")
 require(colors.size()>=6,key+" lost surface finish")
 var count:=0
 var base:=.0
 var err:=.0
 var rim:=.0
 var below:=.0
 for j in range(0,indices.size(),3):
  var p:=verts[indices[j]]
  var q:=verts[indices[j+1]]
  var r:=verts[indices[j+2]]
  if maxf(maxf(p.y,q.y),r.y)<-.0259999:
   count+=1
   var area:=(r-p).cross(q-p)*.5
   err=maxf(err,absf(area.x)+absf(area.z))
   base-=area.y*1000000.
   below=maxf(below,area.y)
   rim=maxf(rim,maxf(maxf(absf(p.y+.026),absf(q.y+.026)),absf(r.y+.026)))
 require(count==RAISED[i],key+" contact count")
 require(base>220. and base<470. and below<1.e-12,key+" face direction: "+str(base))
 require(rim<.000000004 and err<1.e-11,key+" cap")
 var near:=Vector3(.083,.213,-.045)
 var yaw:=Basis(Vector3.UP,.6781)
 pivot.transform=Transform3D(yaw,near+Vector3.UP*.026)
 var floor_err:=.0
 for v in verts:
  if v.y<-.0259999:
   var dipped:=m.to_global(v)
   floor_err=maxf(floor_err,absf(dipped.y-near.y))
 require(floor_err<.00000005,key+" world plane")
 # Turn from upright to the reader's inspection position and back.
 # With page top along -Z, an X-coordinate must reverse under the die.
 for step in range(0,33):
  var a:=PI*step/32.
  var orbit:=Basis(Vector3.FORWARD,a)
  pivot.transform=Transform3D(orbit,near)
  var axis:=m.to_global(Vector3.DOWN*.026)-near
  require(absf(axis.length()-.026)<.00000008,key+" turn centre")
  if step==32:
   require(axis.y>.0259999 and (m.to_global(Vector3.RIGHT*.014)-near).x<-.01399,key+" reversed")
   require((m.to_global(Vector3.FORWARD*.016)-near).z<-.01599,key+" page axis")
 var image:=Seals.print_texture(key)
 require(image!=null,key+" impression")
 require(image.get_size()==Vector2(1024,1024),key+" print resolution")
 var rgba:=image.get_image()
 require(rgba!=null and rgba.detect_alpha()!=Image.ALPHA_NONE,key+" alpha")
 var ext:=rgba.get_used_rect()
 require(ext.size.x>720 and ext.size.y>720 and ext.end.x<994 and ext.end.y<994,key+" margins "+str(ext))
 pivot.free()
 print("Signet ",key," ",verts.size()," vertices / ",colors.size()," finishes / ",count," contact triangles / ",base," sq.mm")
 return {"vertices":verts.size(),"finishes":colors.size(),"triangles":COUNTS[i],"contact_faces":count,"area_mm2":base,"error_m":rim,"world_error_m":floor_err,"overall_radius_mm":radius*1000.,"alpha_bounds":[ext.position.x,ext.position.y,ext.size.x,ext.size.y]}

func inspect():
 var result:Dictionary={}
 require(not Seals.create("../x"),"untrusted model path")
 require(not Seals.print_texture("invalid"),"untrusted print path")
 Seals.inked(null,2.)
 for i in Seals.ORDER.size():
  var key:String=Seals.ORDER[i]
  result[key]=inspect_one(key,i)
 result["tests"]=tested
 result["failed"]=failed
 print(tested," checks, ",failed," failed")
 var out:=OS.get_cmdline_user_args()
 if out.size()>0:
  var f:=FileAccess.open(out[0],FileAccess.WRITE)
  f.store_string(JSON.stringify(result,"  ")+"\n")
  f.close()
 quit(0 if not failed else 42)

