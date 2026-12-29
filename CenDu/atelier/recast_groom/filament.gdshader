// Thick blue-black hair, shallow cuticle highlights. The comb follows the
// actual U and V of the authored strands, including the bent moving tail.
shader_type spatial;
render_mode depth_prepass_alpha,cull_disabled;
uniform sampler2D atlas:source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 tint:source_color=vec3(.95,.967,1.);
varying vec3 silk_axis;
varying vec2 glints;
void fragment(){
 vec4 fiber=texture(atlas,UV);
 float upper=1.-UV.y;
 float group=.5+.282*cos(89.*UV.x+7.*upper)+.193*sin(329.*UV.x);
 float softness=smoothstep(.0,.089+.052*group,upper);
 ALPHA=fiber.a*COLOR.a*mix(.683,1.,softness);
 float streak=smoothstep(OUTPUT_IS_SRGB?.075:.006,OUTPUT_IS_SRGB?.27:.038,fiber.r);
 ALBEDO=fiber.rgb*tint*mix(.942,1.21,streak)*mix(.83,1.08,COLOR.b);
 NORMAL=normalize(NORMAL+TANGENT*(streak-.47)*.214);
 ROUGHNESS=.602+.089*group;
 SPECULAR=.146;
 silk_axis=normalize(BINORMAL);
 glints=vec2(group,streak);
}
void light(){
 vec3 halfway=normalize(LIGHT+VIEW);
 float scatter=dot(NORMAL,LIGHT);
 float visibility=clamp((scatter+.265)/1.265,.0,1.);
 DIFFUSE_LIGHT+=LIGHT_COLOR*ATTENUATION*(visibility*(1./PI));
 float streak=glints.y;
 float shift=glints.x;
 float angle=dot(halfway,silk_axis);
 float facing=max(.0,dot(halfway,NORMAL));
 float d=angle+.051-(shift-.5)*.078;
 float e=angle-.233;
 float main_lobe=exp2(-113.*d*d)*(.012+.096*streak);
 float warm_lobe=exp2(-18.*e*e)*(.004+.022*streak);
 float envelope=(.018+.982*facing*facing)*smoothstep(-.27,.37,scatter);
 vec3 sheen=vec3(.812,.871,1.)*main_lobe+vec3(.988,.826,.755)*warm_lobe;
 float value=OUTPUT_IS_SRGB?.697:.253;
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*envelope*sheen*value;
}
