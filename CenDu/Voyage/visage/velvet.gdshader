// Close portrait shader. The three measured maps remain attached to their
// original skin UVs. Broader warm illumination falls across the terminator.
shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;
uniform sampler2D complexion : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D pores : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D gloss : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float depth = .568;
uniform float silk = .347;
void fragment() {
 vec3 source=texture(complexion,UV).rgb;
 vec3 underneath=texture(complexion,UV,1.33).rgb;
 vec3 color=mix(source,underneath,.497);
 color=mix(color,vec3(dot(color,vec3(.30,.56,.14))),.113);
 vec2 p=vec2(abs(UV2.x),UV2.y)*1000.;
 float cheek=1.-smoothstep(.0,1.,length((p-vec2(44.,88.))/vec2(23.,28.)));
 float warm=1.-smoothstep(.0,1.,length((p-vec2(31.,113.))/vec2(18.3,7.8)));
 float brow=1.-smoothstep(.0,1.,length((p-vec2(29.,130.))/vec2(28.,16.)));
 float nose=1.-smoothstep(.0,1.,length((p-vec2(.0,83.))/vec2(17.,23.)));
 float lip=1.-smoothstep(.0,1.,length((p-vec2(6.,49.))/vec2(21.,9.)));
 color+=vec3(.011,-.012,-.014)*cheek + vec3(.006,-.005,-.006)*nose;
 color-=vec3(.021,.017,.014)*brow;
 float chamber=1.-smoothstep(.0,1.,length((p-vec2(29.,128.))/vec2(24.,9.7)));
 color*=1.-.097*chamber;
 color=mix(color,color*vec3(.93,.95,.915),.53*warm);
 color+=vec3(-.016,.002,.006)*lip;
 float jaw=1.-smoothstep(.0,1.,length((p-vec2(11.,23.))/vec2(34.,27.)));
 color*=1.-.052*jaw;
 ALBEDO=color*(OUTPUT_IS_SRGB?vec3(.832,.833,.841):vec3(.839,.843,.85))*mix(COLOR.rgb,vec3(1.),.36);
 NORMAL_MAP=texture(pores,UV).rgb;
 NORMAL_MAP_DEPTH=.116;
 ROUGHNESS=clamp(.18+.835*texture(gloss,UV).g,.414,.86);
 SPECULAR=.165;
 EMISSION=color*.012*vec3(1.,.68,.43);
}
void light() {
 float ndl = dot(NORMAL,LIGHT);
 float mid = dot(VIEW,NORMAL);
 float wrap = max(0.,(ndl+silk)/(1.+silk));
 float through=pow(max(0.,-ndl),2.6);
 vec3 warmth = vec3(1.,.814,.613);
 vec3 broad = mix(wrap*warmth,vec3(max(ndl,.0)),smoothstep(-.056,.565,ndl));
 broad+=through*vec3(.026,.012,.007);
 float scatter = dot(-LIGHT,VIEW);
 vec3 transmitted = smoothstep(.327,.912,scatter)*vec3(.114,.035,.017)*(1.-smoothstep(.04,.661,mid));
 DIFFUSE_LIGHT += (broad*.882+transmitted)*ATTENUATION*LIGHT_COLOR/PI;
 vec3 h=normalize(VIEW+LIGHT);
 float n=max(dot(NORMAL,h),.0);
 float m=clamp(ROUGHNESS,.319,.874);
 float fres=.00388+.171*pow(1.-clamp(dot(h,VIEW),.0,1.),5.);
 float s1=mix(91.,7.,m);
 float s2=mix(239.,19.,m*m);
 float spec=(.61*(s1+2.)*pow(n,s1)+.39*(s2+2.)*pow(n,s2))/(8.*PI);
 SPECULAR_LIGHT+=LIGHT_COLOR*ATTENUATION*max(ndl,.0)*spec*fres;
}


