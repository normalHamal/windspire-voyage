shader_type spatial;
render_mode unshaded;
varying vec3 pt;
void vertex(){pt=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
 float x=pt.x,z=pt.z;
 float phase=sin(x*2.19+z*5.13+TIME)+.51*sin(z*10.7-x*4.12+TIME*1.63);
 float glint=pow(clamp(phase*.74,0.,1.),8.);
 float r=length(pt.xz);
 ALBEDO=mix(vec3(.156,.385,.441),vec3(.569,.734,.786),smoothstep(12.,62.,r))+.04*phase+.24*glint;
}

