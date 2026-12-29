shader_type spatial;
render_mode cull_disabled;
uniform sampler2D stone_diff:source_color,filter_linear_mipmap,repeat_enable;
uniform sampler2D stone_nor:hint_normal,filter_linear_mipmap,repeat_enable;
varying vec3 p;
varying vec3 normal_hint;
void vertex(){
 // The upper facets bend as one continuous object. The position-only
 // offset preserves all shared edge positions on the original skyline.
 vec3 q=VERTEX;
 float a=sin(dot(q,vec3(.139,.244,.361)));
 float b=cos(dot(q,vec3(.341,-.174,.316)));
 float c=sin(dot(q,vec3(.657,.563,-.314)));
 q+=vec3(.74*a+.62*c,.823*a+1.166*b+.621*c,.76*b-.57*c);
 VERTEX=q;
 p=(MODEL_MATRIX*vec4(q,1.)).xyz;
 normal_hint=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
vec3 dye(vec3 c){
 return OUTPUT_IS_SRGB?c:pow(c,vec3(2.2));
}
void fragment(){
 // Eroded seams fade into moist air along the lower valley.
 vec3 n=normalize(normal_hint);
 vec3 side=cross(dFdx(p),dFdy(p));
 if(dot(side,side)>.0000000001){
  side=normalize(side);
  if(dot(side,n)<.0)side=-side;
  n=normalize(mix(n,side,.113));
 }
 vec2 drift=vec2(.132*sin(p.y*.523),.176*cos(.206*p.x+.118*p.z));
 vec2 a=vec2(p.x,-p.y)*vec2(.091,.042)+drift;
 vec2 b=vec2(p.z,-p.y)*vec2(.078,.057)-drift*.741;
 float u=smoothstep(-.512,.48,abs(n.x)-abs(n.z));
 vec3 field=mix(texture(stone_diff,a).rgb,texture(stone_diff,b).rgb,u);
 vec2 relief=texture(stone_nor,a+b*.644).rg*2.-1.;
 float rock=dot(field,vec3(.256,.643,.101));
 float warm=clamp(rock*1.282+relief.x*.117,.0,1.);
 float flank=clamp(n.y+relief.y*.383,.0,1.);
 float dark=clamp(.713+rock*.689+flank*.229,.569,1.136);
 vec3 base=dye(mix(vec3(.214,.299,.348),vec3(.449,.452,.437),warm))*dark;
 float cover=smoothstep(.188,.662,flank+.17*rock);
 vec3 trees=dye(vec3(.173,.282,.221))*(.84+rock*.51);
 base=mix(base,trees,cover*.768);
 float altitude=p.y+6.173*rock+2.19*relief.y;
 float snow=smoothstep(35.,47.,altitude)*smoothstep(.103,.643,flank);
 base=mix(base,dye(vec3(.831,.869,.847)),snow*.787);
 vec3 bumps=vec3(relief.x,relief.y,relief.x*.438);
 n=normalize(n+(bumps-n*dot(n,bumps))*.421);
 NORMAL=normalize(mat3(VIEW_MATRIX)*n);
 float haze=.346+.654*(1.-smoothstep(-6.,22.,p.y));
 ALBEDO=base*(1.-.081*haze);
 EMISSION=base*dye(vec3(.229,.287,.354))*(1.069-.522*flank)+dye(vec3(.059,.079,.089))*haze;
 ROUGHNESS=.927;
 SPECULAR=.113;
}

