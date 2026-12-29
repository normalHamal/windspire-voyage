shader_type spatial;
render_mode cull_disabled;
uniform sampler2D rock_diff : source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D rock_nor : hint_normal,filter_linear_mipmap,repeat_enable;
uniform sampler2D rock_arm : filter_linear_mipmap,repeat_enable;
varying vec3 wp;
varying vec3 n;
varying vec3 dye;
varying float typ;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 n=MODEL_NORMAL_MATRIX*NORMAL;
 typ=COLOR.a;
 dye=COLOR.rgb;
 if(OUTPUT_IS_SRGB)dye=max(vec3(0.),1.055*pow(dye,vec3(.41666667))-.055);
}
void fragment(){
 vec3 norm=normalize(n);
 vec3 sq=abs(norm);
 vec3 x=sq.x>max(sq.y,sq.z)?vec3(0,0,1):vec3(1,0,0);
 vec3 y=sq.y>max(sq.x,sq.z)?vec3(0,0,-1):vec3(0,1,0);
 vec2 uv=vec2(dot(wp,x),dot(wp,y))*.873;
 vec3 rock=texture(rock_diff,uv).rgb;
 vec2 crack=texture(rock_arm,uv).rg;
 vec2 bump=texture(rock_nor,uv).rg*2.-1.;
 float plant=1.-step(.24,typ);
 float ice=step(.68,typ);
 float variation=dot(rock,vec3(.34,.47,.19));
 vec3 pigment=dye*(.48+variation*1.293)*(.613+.534*crack.r);
 vec3 ground=mix(pigment,dye*(.81+.474*variation),plant);
 ground=mix(ground,dye*(.653+.676*variation),ice);
 ALBEDO=ground;
 EMISSION=ice*ground*vec3(.103,.171,.224)+ground*plant*.114;
 vec3 d=(x*bump.r+y*bump.g)*(.884-.668*ice-.75*plant);
 vec3 corrected=normalize(norm+d-norm*dot(norm,d));
 NORMAL=normalize(mat3(VIEW_MATRIX)*corrected);
 SPECULAR=.207+.501*ice;
 ROUGHNESS=.137+.764*crack.y*(1.-.931*ice);
 AO=crack.r;
}

