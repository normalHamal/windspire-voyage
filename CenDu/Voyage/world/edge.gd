extends MeshInstance3D
var strokes=ImmediateMesh.new()
var tint=StandardMaterial3D.new()
func _ready():
 mesh=strokes
 cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 tint.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 tint.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 tint.blend_mode=BaseMaterial3D.BLEND_MODE_ADD
 tint.vertex_color_use_as_albedo=true
 tint.cull_mode=BaseMaterial3D.CULL_DISABLED
 tint.render_priority=3
func sample(data:Array,t:float,part:int)->Vector3:
 t=clampf(t,0.,float(data.size()-1))
 var j=int(t)
 var a=data[j][part];var b=data[mini(j+1,data.size()-1)][part]
 var pre=data[maxi(0,j-1)][part];var post=data[mini(data.size()-1,j+2)][part]
 return Vector3(a[0],a[1],a[2]).cubic_interpolate(Vector3(b[0],b[1],b[2]),Vector3(pre[0],pre[1],pre[2]),Vector3(post[0],post[1],post[2]),t-j)
func trace(data:Dictionary,t:float,enabled:bool,guide=null):
 strokes.clear_surfaces()
 if not enabled or not data.has("blade"):return
 var curve=data["blade"]
 for region in data["damage_windows"]:
  var start=float(region.on)-1.45
  var stop=float(region.off)+.35
  var fade=clampf((stop+3.5-t)/3.5,0.,1.)
  if t<=start or fade<=0.:continue
  var c=Color("#87e6ef") if int(region.strike)<3 else Color("#ffd185")
  var head=minf(t,stop)
  var path:=PackedVector3Array()
  for i in 25:
   var at=lerpf(maxf(start,t-3.86),head,i/24.)
   for part in 2:
    var point:=sample(curve,at,part)
    path.append(guide.track(at,part,point) if guide else point)
  for strip in [[.54,.995,.0,.278],[.988,1.,.81,1.],[.831,.839,.251,.366]]:
   strokes.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP,tint)
   for i in 25:
    var u=i/24.
    var g:=path[i*2];var tip:=path[i*2+1]
    var k=pow(u,1.64)*fade
    for j in 2:
     c.a=k*strip[j+2]
     strokes.surface_set_color(c)
     var v:=g.lerp(tip,strip[j])
     strokes.surface_add_vertex(guide.protect(v) if guide else v)
   strokes.surface_end()

