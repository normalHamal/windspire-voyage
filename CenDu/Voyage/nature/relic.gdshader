shader_type spatial;
uniform sampler2D patina_diff : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D patina_arm : filter_linear_mipmap,repeat_enable;
uniform sampler2D patina_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform vec4 fresh : source_color;
uniform vec4 aged : source_color;
uniform float span=1.03;
uniform float metal=.779;
uniform float gloss=.41;
uniform float strength=.36;
uniform float wear=.641;
uniform bool use_vertex_ao=true;
uniform bool cylindrical=false;
varying vec3 wp;
varying vec3 wn;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 b=abs(wn);
 vec2 tex=wp.zy*vec2(1.,-1.);
 if(b.y>b.x && b.y>b.z)tex=wp.xz;
 else if(b.z>b.x)tex=wp.xy*vec2(1.,-1.);
 tex=cylindrical?UV:tex/span;
 vec3 sample_c=texture(patina_diff,tex).rgb;
 vec3 arm=texture(patina_arm,tex).rgb;
 float v=dot(sample_c,vec3(.34,.38,.28));
 float worn=clamp((arm.g-.53)*2.37+(v-.215)*1.33+.481,0.,1.);
 float variation=clamp(.421+v*1.376+arm.r*.192,.451,1.204);
 float occlusion=use_vertex_ao?COLOR.r:1.;
 ALBEDO=mix(fresh.rgb,aged.rgb,worn*wear)*variation*occlusion;
 ROUGHNESS=clamp(gloss+(arm.g-.43)*.28+.211*worn,.18,.958);
 METALLIC=metal*(1.-worn*.471);
 AO=occlusion*arm.r;
 SPECULAR=.397;
 NORMAL_MAP=texture(patina_nor,tex).rgb;
 NORMAL_MAP_DEPTH=strength;
}
