shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform float scale0=14.67;
uniform float snow=1.;
varying vec3 wn;
varying vec3 wp;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
void fragment(){
 vec3 n=normalize(wn);
 vec2 tex=vec2(wp.x+wp.z*.514,-wp.y+.126*wp.x-.213*wp.z)/scale0;
 vec3 rock=texture(stone_diff,tex).rgb;
 vec3 dark=texture(stone_diff,tex*3.563+wp.z*.078).rgb;
 vec2 slope=texture(stone_nor,tex).rg*2.-1.;
 float tier=dot(rock,vec3(.232,.691,.077));
 float dirt=dot(dark,vec3(.232,.691,.077));
 float ink=.804*tier+.196*dirt;
 vec3 shale=vec3(.566,.681,.723)*ink*1.439;
 float edge=smoothstep(.12,.747,n.y+slope.y*.273);
 float turf=smoothstep(.116,.73,ink+edge*.469);
 vec3 green=vec3(.173,.258,.184)+vec3(.138,.169,.04)*dirt;
 float water=smoothstep(-26.,2.,wp.y);
 vec3 face=mix(shale,green,turf*.877);
 face*=.747+.286*water;
 float cap=smoothstep(35.,48.,wp.y+(tier-.42)*13.723+slope.y*1.418)*edge*snow;
 face=mix(face,vec3(.847,.886,.898),cap*.879);
 vec3 perturb=vec3(slope.x,slope.y,slope.x*.351);
 NORMAL=normalize(mat3(VIEW_MATRIX)*(n+(perturb-n*dot(n,perturb))*.722));
 ALBEDO=face;
 ROUGHNESS=.894;
 SPECULAR=.184;
}

