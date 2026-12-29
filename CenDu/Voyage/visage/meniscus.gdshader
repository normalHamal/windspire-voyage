// Skinned eyelid margin and neighbouring eyelashes on the original surface.
// UV2 is the region tag and the signed distance from the centre of the face.
// Values stay fixed as the eyelid moves. No screen-space or per-eye texture.
shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform vec4 pigment : source_color=vec4(.808,.722,.706,1.);
void fragment(){
 vec3 c=COLOR.rgb*pigment.rgb;
 vec3 view=normalize(VIEW);
 vec3 n=normalize(NORMAL);
 float tag=UV2.x;
 float x=abs(UV2.y);
 float water=1.-smoothstep(.004,.147,abs(tag-1.));
 float duct=1.-smoothstep(.004,.147,abs(tag-2.));
 float lash=smoothstep(2.45,2.98,tag);
 float wet=max(water,duct);
 float fall=1.-smoothstep(.63,1.43,length(VERTEX));
 float rim=smoothstep(20.6,24.1,x)*(1.-smoothstep(42.7,47.8,x));
 vec3 reflection=reflect(-view,n);
 vec3 zenith=vec3(.68,.821,1.);
 float wet_glint=pow(max(0.,dot(reflection,normalize(vec3(-.44,.44,.8)))),38.);
 float grazing=1.-abs(dot(view,n));
 float filament=sin(.21*UV2.y+1.5*sin(UV2.y*.17));
 float scatter=.19+.781*smoothstep(-.63,.864,filament);
 float strip=smoothstep(-.16,.623,reflection.y)*(.47+.53*scatter);
 vec3 shine=zenith*(wet_glint*.317+strip*.236+.173*grazing*grazing);
 float corner=1.-smoothstep(20.8,25.8,x);
 // Lift the lash tips in the bounce under the eye, not the eyebrows.
 c+=vec3(.069,.037,.026)*lash;
 c=mix(c,c*vec3(1.056,1.177,1.175)+vec3(.032,.029,.027),wet);
 ALBEDO=c;
 ROUGHNESS=mix(.632,.27,wet);
 SPECULAR=mix(.19,.35,wet);
 EMISSION=wet*((shine*(.167+rim*.44*scatter)+vec3(.053,.074,.081))*fall*(1.-.513*corner)+c*.056);
}

