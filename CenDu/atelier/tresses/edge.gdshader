// Fine companion curves. The centre and the sides of one ribbon need
// different energy at close range, then merge into a filtered fine line.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
uniform vec4 dye : source_color=vec4(1.);
uniform float strength=1.06;
uniform float pigment=.745;
uniform float shine=1.;
varying vec3 axis;
void fragment(){
 float x=UV.x;
 float fs=fwidth(x);
 float t=UV.y;
 float spread=COLOR.b;
 float angle=(spread*24.+t*13.63);
 float stem=abs(2.*x-1.);
 float core=1.-smoothstep(.14,.997,stem);
 float wisp=.73+.173*sin(x*14.2+angle*.088)+.097*cos(x*27.93+angle*.153);
 float coverage=mix((.112+.888*core)*wisp,.693,smoothstep(.132,.816,fs));
 ALPHA=min(1.,coverage*COLOR.g*strength);
 float gain=COLOR.r*(pigment+.069*sin(angle*.47));
 ALBEDO=dye.rgb*(OUTPUT_IS_SRGB?gain:gain*gain);
 vec3 n=normalize(NORMAL);
 if(dot(n,VIEW)<.0)n=-n;
 NORMAL=n;
 axis=normalize(TANGENT);
 SPECULAR=.114;
 ROUGHNESS=.642;
}
void light(){
 float diffuse=max(.0,(dot(NORMAL,LIGHT)+.17)/1.17);
 vec3 h=normalize(VIEW+LIGHT);
 float longitudinal=dot(axis,h);
 float reflection=pow(clamp(1.-longitudinal*longitudinal,.0,1.),14.);
 float facing=max(.0,dot(NORMAL,h));
 DIFFUSE_LIGHT+=(.104+diffuse*.871)*ATTENUATION*LIGHT_COLOR/PI;
 vec3 gleam=mix(vec3(1.),ALBEDO,.312);
 SPECULAR_LIGHT+=shine*(.0031+.0073*facing*facing)*reflection*gleam*ATTENUATION*LIGHT_COLOR;
}
