// Generated from CenDu.Stage.glb by atelier/visage/arc.py.
// x and y are transformed back to head rest space in millimetres.
// Lids are packed as upper left, lower left, upper right, lower right.
vec3 aperture_light(vec2 site, vec4 actuators){
 float whose=sign(site.x);
 vec2 flexion=site.x>=0.0?actuators.xy:actuators.zw;
 float t=clamp((abs(site.x)-33.0)/14.0,-1.0,1.0);
 float roof=(4.8203503 + t*(1.1417081 + t*(-1.1528395 + t*(-1.2915173 + t*(-3.6155466 + t*(4.1532870 + t*(0.8579918 + t*-1.4170761)))))))
   + flexion.x*(18.1028793 + t*(-1.2476270 + t*(-7.4796496 + t*(5.2081824 + t*-14.6596018))))
   + whose*(0.1058558 + t*(0.1870900 + t*-0.1219281))
   + flexion.x*flexion.x*(-8.1170433 + t*(1.6880966 + t*5.6781718));
 float rim=(-3.0418480 + t*(-1.2897934 + t*(5.4002336 + t*(6.6181655 + t*(-4.0045035 + t*(-4.8145515 + t*(2.6671054 + t*0.6371888)))))))
   + flexion.y*(13.1009983 + t*(-3.6210141 + t*(-11.0994703 + t*(0.2427225 + t*0.4440751))))
   + whose*(0.0185221 + t*(0.0249474 + t*0.0994262))
   + flexion.y*flexion.y*(67.9273991 + t*(59.4074568 + t*-42.3834422));

 float softness=clamp(0.47*length(fwidth(site)),0.03,1.77);
 float topEdge=roof-site.y;
 float lowEdge=site.y-rim;
 float overhead=1.0-smoothstep(-0.36-softness,2.71+softness,topEdge);
 float sheltered=1.0-smoothstep(-0.27-softness,0.79+softness,lowEdge);
 float endFold=smoothstep(0.59,1.01,abs(t));
 float shade=1.0-(1.0-0.491*overhead)*(1.0-0.278*sheltered)*(1.0-0.433*endFold);
 float wet=1.0-smoothstep(0.046,0.24+softness,abs(lowEdge-0.27));
 float width=1.0-smoothstep(0.63,2.1,softness);
 return vec3(shade,endFold,wet*width)*(1.0-smoothstep(1.0,1.42,actuators.x));
}
