shader_type spatial;
render_mode unshaded,cull_disabled;
#include "res://harbor/salt.gdshaderinc"
uniform sampler2D salt:source_color,filter_linear_mipmap,repeat_enable;
uniform float night=.0;
varying vec3 axis;
varying vec3 site;
void vertex(){axis=NORMAL;site=VERTEX;}
void fragment(){
 vec3 chip=to_srgb(texture(salt,UV*.759).rgb);
 float grain=dot(chip,vec3(.27,.61,.12));
 float sun=max(.0,dot(axis,normalize(vec3(-.31,.24,-1.))));
 float moon=max(.0,dot(axis,normalize(vec3(-.64,.54,.5))));
 float mist=1.-smoothstep(.55,29.,site.y);
 float outward=1.-smoothstep(-144.,-58.,site.z);
 float shelf=axis.y*.286+grain*.227+.296;
 vec3 dawn=mix(vec3(.236,.348,.382),vec3(.576,.626,.631),outward)*(.823+.341*shelf);
 dawn+=vec3(.699,.415,.227)*pow(sun,1.6)*(.297+.266*grain);
 dawn+=vec3(.154,.114,.092)*mist;
 vec3 dusk=mix(vec3(.037,.073,.121),vec3(.08,.148,.245),outward)*(.621+.616*shelf);
 dusk+=vec3(.06,.116,.174)*moon*(.534+.596*grain);
 dusk+=vec3(.052,.073,.101)*mist;
 ALBEDO=to_engine(mix(dawn,dusk,night));
}

