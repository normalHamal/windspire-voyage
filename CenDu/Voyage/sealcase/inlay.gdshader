shader_type spatial;
render_mode cull_back,diffuse_burley,specular_schlick_ggx;

uniform sampler2D lacquer : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D chisel : filter_linear_mipmap_anisotropic, repeat_disable;

// Table lamp adaptation for a low-dynamic-range compatibility display.
uniform float adaptation : hint_range(0.,1.) = 1.;
varying flat vec4 chart;
varying flat float family;

void vertex() {
 // The half-height surface roll has a 16 texel gutter around every repeat.
 float key=round(COLOR.a*7.0);
 float index=key<.5 ? .0 : key+1.0;
 vec2 shift=vec2(mod(index,4.0),floor(index*.25))*512.0+16.;
 vec2 width=vec2(key<.5 ? 992.:480.,480.);
 chart=vec4(shift,width)/vec4(2048.,1024.,2048.,1024.);
 family=key;
}

void fragment() {
 vec2 point=chart.xy+fract(UV)*chart.zw;
 vec2 s=dFdx(UV)*chart.zw;
 vec2 t=dFdy(UV)*chart.zw;
 vec4 surface=textureGrad(lacquer,point,s,t);
 vec3 finish=textureGrad(chisel,point,s,t).rgb;
 vec3 tint=OUTPUT_IS_SRGB ? COLOR.rgb : pow(COLOR.rgb,vec3(2.2));
 vec3 body=tint*surface.rgb;
 float white=smoothstep(.375,.92,dot(body,vec3(.307,.541,.152)));
 float response=1.;
 if(family==0.0 || family==6.0)response=.807;
 if(family==2.0)response=.821;
 if(family==4.0)response=.933-.366*white;
 if(family==5.0)response=.576;
 float ldr=OUTPUT_IS_SRGB ? adaptation : .0;
 ALBEDO=body*mix(1.,response,ldr);
 NORMAL_MAP=vec3(finish.rg,1.);
 NORMAL_MAP_DEPTH=1.0;
 METALLIC=finish.b;
 ROUGHNESS=clamp(surface.a,.14,.87);
 SPECULAR=family==2.0 ? .309 : .441;
 if(family==4.0) {
   ROUGHNESS+=.081*ldr;
   SPECULAR-=.116*ldr;
 }
 if(family==5.0) {
   ROUGHNESS+=.087*ldr;
   SPECULAR-=.107*ldr;
 }
 if (family==2.0) {
   RIM=.145;
   RIM_TINT=.86;
 }
}
