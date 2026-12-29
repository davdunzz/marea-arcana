shader_type spatial;
#include "flora.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec4 tinta : source_color=vec4(1.);
uniform float muschio=.5;
uniform float ruvida=.88;
varying vec4 ist;varying vec3 wn;varying float yl;varying float om;
void vertex(){ist=INSTANCE_CUSTOM;om=COLOR.r;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;yl=w.y-b.y;w=ondeggia(w,b,max(yl,0.),0.);dcam_=distance(b,occhio);VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;wn=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;}
void fragment(){if(scarta(FRAGCOORD.xy+5.588238*floor(mod(TIME*24.,32.))))discard;vec3 c=texture(tex,UV).rgb*tinta.rgb*(.85+.3*ist.x);vec3 n=normalize(wn);float l=dot(c,vec3(.33));
	// il muschio sta a nord e dove l'acqua si ferma
	float m=smoothstep(.15,.85,n.y*.6-n.z*.35+.32-yl*.10+(l-.12)*1.2)*muschio;c=mix(c,vec3(.045,.066,.014)*(.5+l*5.),m*.85*(1.-ist.z));
	c=mix(c,vec3(.80,.85,.92),smoothstep(.35,.75,n.y)*ist.z);
	ALBEDO=c;NORMAL_MAP=texture(nor,UV).xyz;NORMAL_MAP_DEPTH=1.25;ROUGHNESS=ruvida;SPECULAR=.3;AO=clamp(.50+yl*.4,0.,1.)*om;AO_LIGHT_AFFECT=.4;}
