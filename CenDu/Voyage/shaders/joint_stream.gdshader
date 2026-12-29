shader_type spatial;
render_mode cull_disabled;
#include "res://shaders/cornea.gdshaderinc"

// Three vec4 rows per affine transform. 96 joints occupy 4.5 KiB per
// palette, leaving ample uniform space even on a 16 KiB GL uniform block.
uniform vec4 bones[288];
uniform sampler2D diffuse:source_color,hint_default_white,filter_linear_mipmap_anisotropic;
uniform sampler2D normal_tex:hint_normal,filter_linear_mipmap_anisotropic;
uniform sampler2D rough_tex:hint_default_white,filter_linear_mipmap;
uniform sampler2D metal_tex:hint_default_white,filter_linear_mipmap;
uniform vec4 paint:source_color=vec4(1.);
uniform vec4 rough_channel=vec4(0.,1.,0.,0.);
uniform vec4 metal_channel=vec4(0.,0.,1.,0.);
uniform float rough=.6;
uniform float metal=.0;
uniform float spec=.5;
uniform float relief=1.;
uniform float scissor=.0;
uniform float impulse=.0;
uniform bool colored=true;
uniform bool has_normal=false;
uniform bool lens=false;
void vertex(){
 ivec4 q=ivec4(CUSTOM0+.5)*3;
 vec4 weights=CUSTOM1;
 vec4 x=vec4(.0);
 vec4 y=vec4(.0);
 vec4 z=vec4(.0);
 for(int j=0;j<4;j++){
  x+=bones[q[j]]*weights[j];
  y+=bones[q[j]+1]*weights[j];
  z+=bones[q[j]+2]*weights[j];
 }
 mat3 directions=mat3(x.xyz,y.xyz,z.xyz);
 vec4 v=vec4(VERTEX,1.);
 VERTEX=vec3(dot(v,x),dot(v,y),dot(v,z));
 NORMAL=normalize(NORMAL*directions);
 TANGENT=TANGENT*directions;
 BINORMAL=BINORMAL*directions;
}
void fragment(){
 vec4 base=texture(diffuse,UV)*paint;
 if(colored)base*=COLOR;
 if(base.a<scissor)discard;
 ALBEDO=base.rgb;
 METALLIC=metal*dot(texture(metal_tex,UV),metal_channel);
 ROUGHNESS=rough*dot(texture(rough_tex,UV),rough_channel);
 SPECULAR=spec;
 if(has_normal){
  NORMAL_MAP=texture(normal_tex,UV).rgb;
  NORMAL_MAP_DEPTH=relief;
 }
 vec3 glint=vec3(.0);
 if(lens)glint=lens_glint(VIEW,normalize(NORMAL),.86);
 float rim=pow(1.0-clamp(dot(VIEW,NORMAL),0.,1.),2.);
 EMISSION=glint+vec3(1.0,.45,.197)*(.31+.69*rim)*impulse*(.471+.337*rim);
}
