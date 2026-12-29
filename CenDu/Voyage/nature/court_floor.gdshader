shader_type spatial;
uniform sampler2D paving_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D paving_nor : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D paving_height : filter_linear_mipmap,repeat_enable;
uniform sampler2D cobble_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D cobble_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D cobble_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D ground_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D ground_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D ground_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec2 sockets[5];
uniform float wetness=.63;
uniform float shade=.943;
varying vec3 point;
float hash(vec2 p){
 vec3 a=fract(vec3(p.xyx)*vec3(.1273,.1387,.1559));
 a+=dot(a,a.yzx+18.181);
 return fract((a.x+a.y)*a.z);
}
float noise(vec2 p){
 vec2 a=floor(p),t=fract(p);
 t=t*t*(3.-2.*t);
 return mix(mix(hash(a),hash(a+vec2(1.,0.)),t.x),mix(hash(a+vec2(0.,1.)),hash(a+1.),t.x),t.y);
}
float line(float p,float half_width,float aa){
 return (1.-smoothstep(max(0.,half_width-aa),half_width+aa,abs(p)))*min(1.,half_width/aa);
}
void vertex(){
 vec3 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float radius=length(wp.xz);
 float field=textureLod(paving_height,wp.xz/4.51+vec2(.26,.09),1.).r;
 VERTEX.y+=(clamp(field,.084,.956)-.643)*.015*(1.-smoothstep(7.239,8.04,radius));
 VERTEX.y+=smoothstep(10.761,18.47,radius)*(.314*sin(wp.x*.814+wp.z*.45)*cos(wp.z*.88)-.17);
 VERTEX.y-=smoothstep(17.049,25.48,radius)*5.8;
 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=point.xz;
 float r=length(p);
 float aa=clamp(fwidth(r)*.7,.00039,.132);
 vec2 f_uv=p/4.51+vec2(.26,.09);
 vec2 v_world=(INV_VIEW_MATRIX*vec4(VIEW,0.)).xz;
 float depth=texture(paving_height,f_uv).r;
 // A small parallax step for mortar joints viewed at grazing angles.
 f_uv+=v_world*(depth-.617)*.0054;
 vec2 c_uv=p*.319;
 vec2 l_uv=p*.5121;
 float clouds=noise(p*.322+3.178);
 float stains=noise(p*1.22+clouds*.53);
 float fine=noise(p*5.841+stains*.45);
 vec3 slab=texture(paving_diff,f_uv).rgb;
 vec3 relief=texture(paving_nor,f_uv).rgb;
 vec3 arm=texture(paving_arm,f_uv).rgb;
 vec3 cobble=texture(cobble_diff,c_uv).rgb;
 vec3 leaf=texture(ground_diff,l_uv).rgb;
 float holes=clamp(stains*.383+clouds*.411+fine*.244-(depth-.549)*.31,.0,1.);
 float rim=smoothstep(7.423,7.457,r)*(1.-smoothstep(10.088,10.189,r));
 float growth=max(smoothstep(10.31,11.64,r),smoothstep(.709,.871,holes)*smoothstep(4.738,8.231,r));
 float cracks=smoothstep(.5,.86,1.-arm.r+holes*.451);
 vec3 alabaster=mix(slab,vec3(dot(slab,vec3(.309,.592,.099))),.621)*vec3(.957,1.019,1.063);
 vec3 deck=mix(alabaster,clamp(cobble*vec3(.793,.812,.749),0.,1.),rim);
 deck=mix(deck,leaf*.799,growth);
 relief=mix(relief,texture(cobble_nor,c_uv).rgb,rim);
 relief=mix(relief,texture(ground_nor,l_uv).rgb,growth);
 arm=mix(arm,texture(cobble_arm,c_uv).rgb,rim);
 arm=mix(arm,texture(ground_arm,l_uv).rgb,growth);
 // Worn brass lines and dark grooves inlaid in the central practice circle.
 float angle=atan(p.y,p.x)-.183;
 float fold=acos(clamp(cos(angle*7.),-.99999,.99999))/7.;
 vec2 ray=r*vec2(cos(fold),sin(fold));
 float radial=line(r-3.717,.012,aa)+line(r-3.534,.021,aa)+line(r-3.443,.006,aa);
 radial+=line(r-1.142,.013,aa)+line(r-1.247,.021,aa);
 radial+=line(r-7.327,.016,aa)+line(r-7.471,.017,aa);
 float leaf_r=abs(ray.x-2.143)*.269+ray.y;
 radial+=line(leaf_r-.316,.018,aa)*smoothstep(1.206,1.394,r);
 radial+=line(abs(ray.x-.56)*.32+ray.y-.147,.015,aa);
 float slab_rim=line(r-3.621,.121,aa)+line(r-1.173,.091,aa)+line(r-7.33,.098,aa);
 float markings=clamp(radial*(.53+stains*.47)*smoothstep(.361,.669,depth),.0,1.);
 float tarnish=clamp(.176+stains*.423+fine*.467,.0,1.);
 vec3 copper=mix(vec3(.249,.248,.147),vec3(.765,.59,.323),tarnish);
 deck=mix(deck,deck*vec3(.583,.68,.735),slab_rim*.816);
 deck=mix(deck,copper,markings);
 // Lower, damp depressions retain a thin film. Dry high points remain rough.
 float puddle=wetness*smoothstep(.501,.689,holes*.71+(1.-depth)*.54+stains*.121);
 puddle*=1.-growth*.43;
 float key=clamp((1.-.31*cracks)*(1.-.193*puddle)*(.816+.141*clouds+.177*stains),.446,1.097);
 float contact=1.-.342*smoothstep(8.681,10.036,r);
 for(int j=0;j<5;j++){
  float dst=distance(p,sockets[j]);
  float socket=.36+.64*smoothstep(.232,.51,dst);
  socket*=.773+.227*smoothstep(.231,.723,dst);
  contact*=socket;
 }
 ALBEDO=deck*shade*key*contact*mix(.558,1.,arm.r);
 METALLIC=.639*markings;
 ROUGHNESS=clamp(arm.g*.865-puddle*.669-markings*.143,.141,.909);
 SPECULAR=mix(.27,.563,puddle);
 NORMAL_MAP=relief;
 NORMAL_MAP_DEPTH=mix(.874,.393,puddle)*(1.-.42*markings);
 AO=arm.r*contact;
}
