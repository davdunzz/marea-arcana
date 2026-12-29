shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
#include "flora.gdshaderinc"
varying float t;varying vec4 ist;
void vertex(){ist=INSTANCE_CUSTOM;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;t=VERTEX.y;float r=sin(orologio*1.4+dot(b.xz,vento.xy)*.25)*.5+.5;w.xz+=vento.xy*t*t*(.05+r*.22)*vento.z;dcam_=distance(b,occhio);VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;NORMAL=normalize(NORMAL*.4+vec3(0.,1.,0.));}
void fragment(){if(scarta(FRAGCOORD.xy+5.588238*floor(mod(TIME*24.,32.))))discard;vec3 c=mix(vec3(.30,.24,.05),vec3(.86,.56,.13),smoothstep(.1,.85,t))*(.8+.35*ist.x);ALBEDO=c;ROUGHNESS=.8;SPECULAR=.15;BACKLIGHT=c*.5;AO=mix(.35,1.,t);}
