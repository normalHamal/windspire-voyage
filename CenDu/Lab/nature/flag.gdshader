shader_type spatial;
render_mode cull_disabled;
uniform sampler2D dye_noise : filter_linear_mipmap,repeat_enable;
uniform vec4 silk : source_color=vec4(.612,.14,.086,1.);
uniform vec4 old_gold : source_color=vec4(.831,.571,.282,1.);
varying float shade;
void vertex(){
 vec3 p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 float impulse=sin(dot(p.xz,vec2(.25,.78))+TIME*1.41+UV.y*4.)*.59+.28*sin(UV.y*9.+TIME*3.02+p.z*.67)+.13*cos(UV.x*8.+TIME*5.);
 VERTEX.x+=UV.y*(.32+.287*impulse);
 VERTEX.z+=UV.y*(-.13+.166*impulse);
 VERTEX.y+=UV.y*UV.y*(.02+.071*impulse);
 shade=.756+.208*cos(UV.x*27.1+UV.y*4.+impulse);
}
float edge(float x,float d){
 return 1.-smoothstep(d,d+.007,abs(x));
}
void fragment(){
 vec2 p=vec2(abs(UV.x-.5),(UV.y-.429)*2.37);
 float r=length(p);
 float mark=edge(r-.358,.012)+edge(r-.393,.005);
 mark+=1.-smoothstep(.025,.034,p.x+.093*abs(p.y+.069));
 for(int j=0;j<3;j++){
  float u=float(j);float l=.116-.022*u;
  vec2 k=vec2(.143-.023*u,-.1+.074*u);
  vec2 d=p-k;
  mark+=1.-smoothstep(l,l+.008,abs(d.x)+abs(1.94*(d.y+d.x*.577)));
 }
 mark+=edge(p.x-.443,.012)+edge(p.x-.416,.002);
 mark+=edge(UV.y-.826,.008)+edge(UV.y-.807,.003);
 vec3 sample0=texture(dye_noise,UV*vec2(.72,1.65)).rgb;
 vec3 fiber=texture(dye_noise,UV*vec2(3.73,9.06)).rgb;
 float weather=clamp(sample0.r*2.46+.181,.0,1.);
 float q=clamp(mark*weather,0.,1.);
 ALBEDO=mix(silk.rgb,old_gold.rgb,q)*shade*clamp(.628+fiber.r*1.244+sample0.b*.39,.646,1.162);
 METALLIC=.138*q;ROUGHNESS=.731;SPECULAR=.177;
 BACKLIGHT=ALBEDO*.34;
}
