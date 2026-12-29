shader_type spatial;
render_mode unshaded;
uniform vec4 signal_color : source_color = vec4(.892,.302,.15,1.);
uniform bool attuned = false;
varying vec3 stone;
varying vec3 facet;
void vertex(){
 stone=VERTEX;
 facet=NORMAL;
}
void fragment(){
 vec3 n=normalize(facet);
 vec2 uv=stone.xy/vec2(.157,.174);
 float zone=clamp(1.-abs(uv.x)-abs(uv.y),.0,1.);
 float cut=dot(n,normalize(vec3(.678,.473,.487)))*.5+.5;
 float turn=attuned?1.76:1.12;
 float caustic=uv.x*.796+uv.y*.39-(cut-.57)*1.376;
 float breath=sin(TIME*turn+caustic*.9);
 float line=1.-smoothstep(.009,.156,abs(caustic-.198-.175*breath));
 float rim=pow(1.-clamp(dot(NORMAL,VIEW),.0,1.),3.);
 vec3 energy=signal_color.rgb*(.623+.499*cut+.264*zone);
 energy+=vec3(1.,.847,.47)*line*.331*cut;
 energy+=signal_color.rgb*(.142*rim+.061*breath);
 ALBEDO=energy;
}
