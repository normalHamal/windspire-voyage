extends Node3D
## Irregular, concentric mountain ridges. The distant conifer stands are real
## meshes. The same geometry works for both views in a split-screen viewport.
const CLIFF=preload("res://nature/highland.gdshader")
const UP=Vector3.UP
const NO_SHADOW=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
var rng=RandomNumberGenerator.new()
var noise=FastNoiseLite.new()
var conifers:Mesh
var conifer_mat:=ShaderMaterial.new()
var cliff_mat:=ShaderMaterial.new()
func initialize(seed_int:int):
 rng.seed=seed_int
 noise.seed=seed_int
 noise.frequency=.047
 noise.fractal_octaves=4
 noise.fractal_lacunarity=2.43
 noise.fractal_gain=.511
 cliff_mat.shader=CLIFF
 cliff_mat.set_shader_parameter("slate",load("res://nature/dark_rock/dark_rock_diff_1k.jpg"))
 conifer_mat.shader=preload("res://nature/ridge_fir.gdshader")
 conifer_mat.set_shader_parameter("bough",load("res://nature/fir_tree_01/fir_tree_01_twig_alpha_1k.jpg"))
 conifers=tree()
func tree():
 var st=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 var count=24
 var prev=Vector3.ZERO
 for i in count:
  var u=i/float(count)
  var a=TAU*.383*i
  var h=.116+.867*u
  var e=Vector3(sin(a),0,cos(a));var s=UP.cross(e)
  var r=.223*pow(1.-u,.74)*rng.randf_range(.549,1.079)
  var origin=UP*h+Vector3(.023*sin(u*4.771),0.,.017*cos(u*5.714))*h
  var top=origin+e*r+UP*rng.randf_range(-.087,.047)*pow(1.-u,.68)
  var tone=Color("233933")*rng.randf_range(.72,1.088)
  tone.a=1.
  for j in 2:
   var axis=UP*.753+s*.51
   if j:axis=s*.88-UP*.571
   var side=axis*r*.791
   var points=[origin-side,origin+side,top+side,top-side]
   var uv=[Vector2(.287,.786),Vector2(.638,.786),Vector2(.638,.403),Vector2(.287,.403)]
   for k in [0,1,2,0,2,3]:
    st.set_normal((e*.474+UP*.727+axis*.286).normalized())
    st.set_color(tone)
    st.set_uv(uv[k])
    st.add_vertex(points[k])
  if i%6!=0:continue
  var q=prev-UP*.128 if i==0 else prev
  for j in 3:
   var x=Vector3(cos(j*TAU/3.),0.,sin(j*TAU/3.))*.013
   var z=x.rotated(UP,TAU/3.)
   var v=maxf(.068,1.-h)
   for p in [q+x*(v+.192),q+z*(v+.192),origin+z*v,q+x*(v+.192),origin+z*v,origin+x*v]:
    st.set_color(Color(0.,0.,0.,0.));st.set_normal(x.normalized());st.set_uv(Vector2.ZERO)
    st.add_vertex(p)
  prev=origin
 st.index()
 return st.commit()

func treeline(poses):
 if not poses.size():return
 var mm=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D
 mm.mesh=conifers;mm.instance_count=poses.size()
 for i in poses.size():mm.set_instance_transform(i,poses[i])
 var obj=MultiMeshInstance3D.new();obj.multimesh=mm
 obj.material_override=conifer_mat;obj.cast_shadow=NO_SHADOW
 add_child(obj)
func ridge(radius:float,elevation:float,amplitude:float,peak_width:float,trees:float=0.,canopy:float=5.7):
 var rock=SurfaceTool.new()
 rock.begin(Mesh.PRIMITIVE_TRIANGLES)
 var n=roundi(radius*5.78)
 var depth=8;var width=depth+1
 var bands=[[],[],[],[],[],[]]
 var origin=rng.randf_range(-500.,500.)
 var bend=rng.randf_range(-23.,81.)
 for i in n+1:
  var a=TAU*i/n
  var d=Vector3(sin(a),0,cos(a))
  var b=d*radius
  var off=noise.get_noise_2d(b.x*.617+origin,b.z*.617)
  var summit=b/peak_width
  var slope=UP.cross(d)*1.833
  var cap=noise.get_noise_2d(summit.x,summit.z+bend)*.474
  for signum in [-1.,1.]:
   var u=summit+slope*signum
   cap+=noise.get_noise_2d(u.x,u.z+bend)*.263
  var height=elevation+amplitude*(cap+.36*off-.137*absf(sin(4.*a)))
  var crown=noise.get_noise_2d(b.x*.343,b.z*.343+origin*.526)
  for j in depth+1:
   var t=float(j)/depth
   var up=1.-pow(1.-t,1.812)
   var q=b+d*(t*10.39)
   var rough=noise.get_noise_2d(q.x*1.293,q.z*1.293)
   var cut=noise.get_noise_2d(b.x*1.65+origin,b.z*1.65)
   var y=lerpf(-16.,height,up)+rough*1.56-cut*.77
   var r=radius-12.*(1.-t)+off*4.81+(cut*3.86+rough*4.46)*sin(.67*PI*t)
   var p=d*r+UP*y
   rock.set_color(Color(clampf(.83+.446*off+.426*cut+.214*rough,.23,1.),.5+crown,.0))
   rock.add_vertex(p)
   if t>.68 and i<n and (radius>39. or absf(angle_difference(1.096,a))>.111) and rng.randf()<(trees*maxf(.08,.569+.812*crown+.542*rough)):
    var h=canopy*rng.randf_range(.451,1.438)
    var w=h*rng.randf_range(.68,1.315)
    var basis=Basis(UP,4.*p.x).scaled(Vector3(w,h,w))
    bands[int(i*6/n)].append(Transform3D(basis,p-UP*.57))
   if j==0 or i==0:continue
   var k=i*width+j
   for index in [k-width-1,k-1,k,k-width-1,k,k-width]:rock.add_index(index)
 rock.generate_normals()
 var obj=MeshInstance3D.new()
 obj.mesh=rock.commit();obj.material_override=cliff_mat
 obj.cast_shadow=NO_SHADOW;add_child(obj)
 for poses in bands:treeline(poses)
func valley(seed_int:int=44031):
 initialize(seed_int)
 ridge(36.,-.38,8.61,1.171,.591,5.47)
 ridge(49.,5.97,13.21,.86,.528,4.46)
 ridge(67.,17.4,29.47,.717,.226,3.92)
 ridge(82.,27.11,31.43,.774)

