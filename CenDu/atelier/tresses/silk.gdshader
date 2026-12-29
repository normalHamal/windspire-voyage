// Native cards. UV2.x stores emergence distance in millimetres. UV2.y
// identifies each type of lock, with a fractional strand-scale variation.
shader_type spatial;
render_mode cull_disabled, blend_mix, depth_prepass_alpha, diffuse_burley, specular_schlick_ggx;
uniform sampler2D fibres : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 dye : source_color = vec4(1.);
uniform float onset=1.;
uniform float shine=1.;
uniform float feather=1.;
uniform float value=.956;
varying vec4 thread;

void fragment() {
 vec4 swatch=texture(fibres,UV);
 float block=floor(UV2.y);
 float tone=fract(UV2.y);
 float axial=1.-UV.y;
 float side=fract(UV.x*4.);
 float tip=1.-smoothstep(.828,.995,axial);
 float rim=min(side,1.-side);
 float exposure=max(-.94,UV2.x);
 bool sparse=block==2.;
 bool drape=block==3.;
 bool sideburn=block==4.;
 bool beard=block<.5;
 // Soft contact is calculated across a lock, not just along it. This
 // follows the asymmetric forehead and the narrow curls before the ears.
 float collar=drape?.082:(sparse?.121:.084);
 float emerge=smoothstep(-.56,sparse?1.92:1.52,exposure);
 float margin=smoothstep(.002,.091+.081*tone,rim);
 float footprint=max(.0,fwidth(side));
 float relief=sin(16.*side+tone*7.13+6.21*axial);
 float mild=sin(31.54*side+tone*4.7+3.63*axial);
 float tooth=sin(113.85*side+tone*7.11+13.24*axial);
 float offset=.017*relief+.0097*mild+.009*tooth*(1.-smoothstep(.011,.068,footprint));
 float stem=smoothstep(.0,collar+offset,axial);
 float white=smoothstep(.48,.84,dot(COLOR.rgb,vec3(.28,.57,.15)));
 float alpha=mix(.315*onset,1.,stem);
 alpha*=mix(sparse?.226:(drape?.775:.483)*onset,1.,emerge);
 alpha*=mix(drape?.313:.516,1.,margin);
 alpha*=mix(sideburn?.011:.084,1.,tip);
 if(sparse)alpha*=.749+.251*stem;
 if(block==5.)alpha=mix(alpha,1.,.32*tip);
 if(sideburn)alpha*=.927;
 if(beard)alpha=1.;
 ALPHA=swatch.a*mix(1.,min(1.,alpha),feather);
 vec3 strand=normalize(BINORMAL);
 // Avoid the silver slashes produced by a few planar, back-facing cards.
 vec3 n=normalize(NORMAL);
 if(dot(n,VIEW)<.0)n=-n;
 NORMAL=n;
 float ridge=(.062*relief+.044*mild+.024*tooth)*(1.-smoothstep(.008,.057,footprint));
 float dark=.776+.172*emerge+.047*tip;
 dark*=.927+.107*tone+ridge;
 dark*=1.-.093*(1.-stem);
 dark*=mix(1.,.928,white);
 if(drape)dark*=1.018;
 if(beard)dark=1.;
 vec3 base=swatch.rgb*COLOR.rgb*dye.rgb;
 float gain=beard?1.:value;
 ALBEDO=base*(OUTPUT_IS_SRGB?dark*gain:dark*dark*gain*gain);
 ROUGHNESS=beard?.606:.677+.061*(1.-tone);
 SPECULAR=beard?.19:.102;
 float strength=(.65+.51*tone)*(.28+.72*emerge);
 thread=vec4(strand,strength*shine);
}
void light() {
 vec3 axis=thread.xyz;
 float face=dot(NORMAL,LIGHT);
 float back=max(.0,-face);
 float wrap=max(.0,(face+.134)/1.134);
 float cross_light=sqrt(clamp(1.-pow(abs(dot(axis,LIGHT)),2.),.0,1.));
 float diffusion=.912*wrap+.056*cross_light+.03*back;
 vec3 warmth=mix(vec3(1.),vec3(1.,.823,.683),back);
 DIFFUSE_LIGHT+=diffusion*warmth*ATTENUATION*LIGHT_COLOR/PI;
 // The reflected band is wider around the fibre than along the strand.
 vec3 h=normalize(VIEW+LIGHT);
 float along=dot(axis,h);
 float tube=clamp(1.-along*along,.0,1.);
 float wing=max(.0,dot(NORMAL,h));
 float broad=pow(tube,7.1)*(.19+.81*wing*wing);
 float silk=pow(tube,22.)*pow(wing,6.8);
 vec3 tint=mix(vec3(1.),ALBEDO,.262);
 vec3 glint=(.00764*broad+.0182*silk)*thread.w*wrap*tint;
 SPECULAR_LIGHT+=glint*ATTENUATION*LIGHT_COLOR;
}
