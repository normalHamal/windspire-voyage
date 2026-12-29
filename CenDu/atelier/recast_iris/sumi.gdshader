// One sealed, skinned shell for each eye. Millimetres in the pigment plane.
// Positive u runs towards the nose on both eyes. Specular shapes are evaluated
// per incident light in light(). No screen-space or camera-locked white cards.
shader_type spatial;
render_mode cull_back;
uniform sampler2D iris: source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 pigment: source_color = vec4(.887,.865,.782,1.0);
uniform float glimmer=1.224;
uniform vec3 response = vec3(.957,.809,0.0);
uniform mat4 to_socket;
uniform vec4 lid_flex = vec4(3.);
uniform mat3 left_globe;
uniform mat3 right_globe;
// Printed centre, limbal radius, neutral pupil radius.
uniform vec4 print_mm = vec4(1.306,.303,6.76,2.041);
uniform vec2 settle_mm = vec2(.0,.0);
uniform vec4 focus_controls = vec4(1.,1.,1.,1.);
#include "res://shaders/fuyun_arc.gdshaderinc"
varying vec2 position_mm;
varying vec3 up_in_view;
varying vec3 nasal_in_view;
varying vec3 axis_in_view;
varying vec4 lens_shape;
varying vec4 lens_detail;

void vertex(){
    bool active_rig = lid_flex.x < 1.;
    vec4 point=vec4(VERTEX,1.);
    vec3 site=active_rig?(to_socket*point).xyz:VERTEX;
    position_mm=(site.xy-vec2(0.,1.76))*1000.;
    mat3 directions=mat3(MODELVIEW_MATRIX);
    if(active_rig){
        if(site.x>0.){ directions *= left_globe; }
        else { directions *= right_globe; }
    }
    up_in_view=normalize(directions[1]);
    nasal_in_view=normalize(directions[0])*((site.x>0.)?-1.:1.);
    axis_in_view=normalize(directions[2]);
}
void fragment(){
    bool alive = lid_flex.x < 1.;
    vec3 n=normalize(NORMAL);
    vec2 cap=(UV-.5)*32.84;
    vec2 print_centre=print_mm.xy;
    float R=print_mm.z;
    float a=print_mm.w;
    vec2 point=cap-print_centre-settle_mm;
    float d0=length(point)/R;
    vec2 incidence=vec2(dot(VIEW,nasal_in_view),-dot(VIEW,up_in_view));
    // View towards the camera along the eye's own tangents. A shallow
    // apparent depth under the transparent dome, fixed at the limbus.
    float relief=alive?focus_controls.x:0.;
    point-=incidence*(.23+.574*(1.-smoothstep(.11,.99,d0)))
        *(1.-smoothstep(.79,1.08,d0))*relief;
    float dist=length(point);
    float radial=dist/R;
    float dx=max(.0001,length(fwidth(point)));
    float close=1.-smoothstep(.63,1.87,dx);
    // Change the pupil radius without dragging the limbus or sclera.
    float k=clamp(response.x,.742,1.345);
    float iris_to=dist-(k-1.)*a*(1.-smoothstep(k*a,R*.939,dist));
    if(dist<k*a){ iris_to=dist/k; }
    vec2 scan=point*(iris_to/max(.0001,dist));
    vec2 sample_at=.5+(print_centre+scan)/32.84;
    vec3 paint=texture(iris,sample_at).rgb;
    float pupil=1.-smoothstep(a-.098-.12*dx,a+.176+.12*dx,iris_to);
    float shell=smoothstep(.911,1.153,radial);
    float rim=1.-smoothstep(.021,.116+dx*.022,abs(radial-.934));
    float tissue=(1.-pupil)*(1.-shell)*(1.-.83*rim);
    // Rim shadow is registered to the skull. It follows the animated
    // eyelid arcs, with a mild fallback on shared split-screen material.
    vec3 shade=aperture_light(position_mm,lid_flex);
    float medial=alive?(1.-smoothstep(19.5,24.9,abs(position_mm.x))):smoothstep(9.67,14.,cap.x);
    float axial=alive?position_mm.y-1.44:-point.y;
    float overhang=smoothstep(-.87,3.49,axial);
    vec3 eave=aperture_light(position_mm+vec2(.0,1.713),lid_flex);
    float shelter=max(.0,eave.x-.327*eave.y)*smoothstep(-2.36,.63,axial);
    float occlusion=clamp((shade.x*.574+.148*overhang+.443*shelter)*focus_controls.w,0.,.902);
    float sky=clamp(dot(n,VIEW),0.,1.);
    float wet=(1.-occlusion*.749)*(.98-.615*shell)*(.74+.26*close);
    float corner=medial*shell;
    vec3 scleral_tint=mix(vec3(1.),vec3(1.053,.898,.871),corner);
    scleral_tint*=1.-shell*shade.y*vec3(.038,.085,.094);
    float down=smoothstep(.42,4.46,-axial)*(1.-.42*shade.x);
    float to_light=down*tissue*focus_controls.z;
    vec3 coat=mix(vec3(1.),pigment.rgb,.452);
    vec3 base=paint*coat*scleral_tint;
    base=mix(base,base*.52+vec3(.087,.066,.052),.398*tissue);
    base*=1.-occlusion*vec3(.832,.902,.952);
    base*=1.-.052*rim;
    base*=1.+to_light*vec3(.217,.177,.098);
    base*=1.-.024*pupil;
    base*=1.-shell*vec3(.104,.102,.086);
    base*=1.-tissue*(.157+.195*overhang);
    base*=1.-.095*tissue*vec3(.28,.0,.0);
    base*=1.-.081*shell*overhang;
    base*=1.-.011*rim;
    base*=1.-.020*shell;
    ALBEDO=base;
    ROUGHNESS=mix(.241,.343,shell);
    SPECULAR=.024;
    vec3 reflected=reflect(-VIEW,n);
    float span=length(fwidth(reflected));
    // A very broad, dim wash from the world sky. No white decal in the map.
    float altitude=dot(reflected,VIEW_MATRIX[1].xyz);
    float broad=smoothstep(-.01,.33,altitude)*(1.-smoothstep(.42,.976,altitude));
    float glaze=broad*wet*(.62+.38*sky)*response.y;
    float underside=shade.z*(1.-shade.x)*close;
    vec3 dome=vec3(.708,.827,.981)+response.z*vec3(.323,.057,-.41);
    vec3 glade=dome*(glaze*.020+underside*(.019+.011*corner));
    vec3 vapour=base*(.054+.065*tissue+.179*to_light);
    float pupil_haze=(.597*overhang+.278)*wet*response.y*(.973*pupil+.349*tissue+.307*rim);
    float arc=smoothstep(-.31,.208,altitude)*(1.-smoothstep(.26,.828,altitude));
    float fade=1.-smoothstep(.51,1.07,radial);
    glade+=dome*wet*response.y*(.104*arc+.054*broad)*(.56+.44*fade);
    glade+=vec3(.193,.198,.211)*pupil_haze;
    EMISSION=glade*(OUTPUT_IS_SRGB?1.:.081)+vapour;
    // Fragment to light. A filtered footprint prevents a one-pixel glint
    // from sparkling when all four players share a frame.
    lens_shape=vec4(wet,smoothstep(.23,.88,sky),span,close);
    lens_detail=vec4(to_light,occlusion,corner,alive?1.:0.);
}

void light(){
    float ndl=max(0.,dot(NORMAL,LIGHT));
    float far_weight=1.-lens_shape.w;
    vec3 power=LIGHT_COLOR*ATTENUATION*(1./PI);
    float energy=max(.00001,max(max(power.r,power.g),power.b));
    float diffuse=(ndl+.077)/1.077;
    DIFFUSE_LIGHT+=power*diffuse;
    // Reflect each emitter on the cap. Tangent directions turn with the
    // real lamp. The upper part of a large source carries less radiance.
    vec3 sky_axis=VIEW_MATRIX[1].xyz;
    vec3 face=normalize(axis_in_view);
    vec3 curve_n=normalize(mix(face,NORMAL,1.+.61*lens_detail.w));
    vec3 ray=reflect(-VIEW,curve_n);
    vec3 X=normalize(cross(sky_axis,LIGHT)+vec3(.0001,0.,0.));
    vec3 Y=cross(LIGHT,X);
    vec2 local=vec2(dot(ray,X),dot(ray,Y));
    float up=dot(sky_axis,LIGHT);
    float front=dot(LIGHT,face);
    float aa=min(.36,.29*lens_shape.z);
    float density=.0086/(.0086+aa*aa);
    float direct=smoothstep(.417,.943,dot(ray,LIGHT));
    vec2 q=local;
    q.x-=.165*q.y;
    q.y+=.0127*sin(q.x*31.+.418);
    float d1=length(vec2(q.x+q.y*.115,q.y*1.206));
    float panel=1.-smoothstep(.043,.136+aa,d1);
    float d2=length(vec2(q.x-.181,.963*q.y-.024));
    float pane=1.-smoothstep(.029,.079+aa,d2);
    float d3=length(vec2(q.x-.038,q.y*1.65+.032));
    float soft=1.-smoothstep(.047,.313+aa,d3);
    float curve=(panel+.803*pane)*density+.117*soft;
    float strength=(.16+.84*smoothstep(.188,.616,up))*(1.-.685*smoothstep(.76,.981,up));
    float in_front=smoothstep(-.104,.463,front);
    if(lens_detail.w<.5){ in_front=smoothstep(.01,.563,ndl); }
    vec3 dye=mix(power/energy,vec3(.626,.787,1.)+vec3(.259,.03,-.386)*response.z,.66);
    float lit=energy/(.27+energy);
    float film=curve*direct*strength*in_front*lens_shape.x*lens_shape.y;
    film*=.851*glimmer*focus_controls.y*(.666+.434*response.y)*(1.-.77*far_weight);
    SPECULAR_LIGHT+=dye*(lit*film)*(OUTPUT_IS_SRGB?1.043:.484);
}

