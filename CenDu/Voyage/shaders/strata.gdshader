shader_type spatial;
render_mode cull_disabled;
uniform sampler2D ore : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D relief : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D quartz : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D earth : source_color,filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 wn;
varying vec4 basin;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 basin=COLOR;
}
vec3 dye(vec3 c){
 if(OUTPUT_IS_SRGB)return c;
 return pow(max(c,vec3(.0)),vec3(2.2));
}
float value(vec3 c){
 return dot(c,vec3(.241,.637,.122));
}
void fragment(){
 vec3 up=normalize(wn);
 vec3 plane=cross(dFdx(wp),dFdy(wp));
 if(dot(plane,plane)>.000000000001){
  plane=normalize(plane);
  if(dot(up,plane)<.0)plane=-plane;
 }else plane=up;
 vec3 n=normalize(mix(up,plane,.64));
 float moisture=basin.r;
 float moss=basin.g;
 float light=basin.b;
 float part=basin.a;
 vec3 stone=dye(vec3(.395,.438,.473));
 vec3 bounce=vec3(.0);
 float roughness=.787;
 float ambient=.831;
 if(part>.182 && part<.697){
  // Each split root and leaf is part of the cliff mesh.
  if(part>.377){
   stone=dye(mix(vec3(.104,.207,.142),vec3(.459,.541,.248),moss));
   float vein=.819+.493*value(texture(ore,vec2(wp.x+wp.z*.637,wp.y)*.768).rgb);
   float spine=1.-smoothstep(.004,.034+fwidth(UV.x)*.654,abs(UV.x-.5));
   stone*=vein*(1.+.213*spine);
   bounce=stone*.239;
   n=normalize(mix(up,plane,.261)+vec3(.0,.394,.0));
  }else{
   stone=dye(mix(vec3(.141,.077,.046),vec3(.317,.184,.081),light));
  }
 }else{
  // Two wall projections and a cap projection keep the courses legible
  // on every bank. Cross-cut fractures interrupt the horizontal beds.
  vec3 bend=wp+vec3(.134*sin(wp.y*.695+wp.z),.226*sin(.817*wp.x+.614*wp.z),.141*cos(.717*wp.y+.347*wp.x));
  vec2 side_x=vec2(bend.z,-bend.y)*vec2(.153,.266);
  vec2 side_z=vec2(bend.x,-bend.y)*vec2(.174,.262);
  vec2 floor_uv=wp.xz*.193;
  float wall=smoothstep(-.273,.266,abs(n.x)-abs(n.z));
  float shelf=smoothstep(.494,.949,abs(n.y));
  vec3 iron=mix(texture(ore,side_z).rgb,texture(ore,side_x).rgb,wall);
  iron=mix(iron,texture(ore,floor_uv).rgb,shelf);
  vec2 r0=texture(relief,side_z).rg*2.-1.;
  vec2 r1=texture(relief,side_x).rg*2.-1.;
  vec2 detail=mix(r0,r1,wall);
  vec2 fine=vec2(.697*wp.x+.734*wp.z,-wp.y+.074*wp.x-.122*wp.z);
  float strata=value(texture(quartz,fine*.169).rgb);
  vec3 topsoil=texture(earth,floor_uv).rgb;
  vec3 dirt=mix(iron*.831+dye(vec3(.064)),topsoil,shelf);
  float grain=value(iron);
  float bed=wp.y*.817+sin(dot(wp.xz,vec2(.319,.441)))*.426+.371*grain+.171*detail.y;
  float joint=abs(fract(bed+.5)-.5);
  float crack=(1.-smoothstep(.007,.044+fwidth(bed)*.63,joint))*(1.-shelf);
  float terrace=.522*grain+1.19*strata+.107*detail.x+.059*cos(bed*9.574);
  float warm=smoothstep(.139,.726,terrace);
  vec3 slate=dye(mix(vec3(.246,.282,.301),vec3(.587,.574,.538),warm));
  vec3 furrow=dye(vec3(.291,.331,.327));
  stone=mix(slate,furrow,.237*crack+.446*moisture);
  stone*=.784+.744*grain+.311*strata-.236*crack;
  float growth=smoothstep(.27,.824,moss+.368*n.y+(grain-.361)*.69+.164*detail.y);
  vec3 lichen=dye(mix(vec3(.121,.203,.137),vec3(.314,.384,.201),smoothstep(.214,.521,value(dirt))));
  lichen*=.637+.861*value(dirt);
  if(part>.876){
   stone=dye(mix(vec3(.104,.209,.197),vec3(.211,.309,.296),moss))*(.871+.649*grain);
   growth*=.221;
  }else if(part>.7){
   stone=dye(vec3(.328,.293,.236))*(.629+1.216*grain-.173*crack);
   growth*=.794;
  }
  stone=mix(stone,lichen,growth*.877);
  vec3 relief_n=mix(vec3(r0.x,r0.y,.0),vec3(.0,r1.y,r1.x),wall);
  relief_n=mix(relief_n,vec3(detail.x,.0,detail.y),shelf);
  n=normalize(n+(relief_n-n*dot(n,relief_n))*(.439-.137*growth));
  ambient=clamp(.727+.214*warm-.187*crack,.411,1.);
  roughness=.862-.314*moisture+.057*growth;
  // Scattered valley light reaches into the recessed cliff bases.
  bounce=stone*dye(vec3(.189,.238,.278))*(1.073-.41*n.y);
 }
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 ALBEDO=stone*light;
 AO=ambient;
 ROUGHNESS=roughness;
 SPECULAR=.194+.214*moisture;
 EMISSION=bounce*light;
}

