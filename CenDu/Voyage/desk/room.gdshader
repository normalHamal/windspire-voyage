shader_type sky;
render_mode use_half_res_pass;
float hole(float v,float w,float feather){
 return 1.-smoothstep(w,w+feather,abs(v));
}
void sky(){
 vec3 dir=normalize(EYEDIR);
 float hill=smoothstep(-.16,.915,dir.y);
 vec3 out_rgb=mix(vec3(.113,.067,.047),vec3(.38,.39,.424),hill);
 // Broad north-light panes and the reflected strip of the writing lamp.
 vec2 north=dir.zy/max(.01,-dir.x);
 float key=hole(north.x+.16,.84,.084)*hole(north.y-.71,.55,.12);
 key*=1.-.936*hole(sin(north.x*10.),.121,.063);
 key*=1.-.861*hole(sin(north.y*7.66),.118,.058);
 out_rgb+=vec3(2.81,2.24,1.67)*key;
 vec2 side=dir.xy/max(.01,-dir.z);
 out_rgb+=vec3(.98,1.63,2.57)*hole(side.y-.52,.173,.166)*hole(side.x-.754,.52,.09);
 vec2 lamp=dir.zy/max(.01,dir.x);
 out_rgb+=vec3(2.36,1.28,.67)*hole(lamp.x-.84,.07,.097)*hole(lamp.y-.414,.76,.174);
 COLOR=out_rgb;
}
