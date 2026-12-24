shader_type spatial;
#include "flora.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec4 tinta : source_color=vec4(1.);
uniform float muschio=.5;
varying vec4 ist;varying vec3 wn;varying float yl;
void vertex(){ist=INSTANCE_CUSTOM;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;yl=w.y-b.y;w=ondeggia(w,b,max(yl,0.),0.);dcam_=distance(b,occhio);VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;wn=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;}
void fragment(){if(scarta(FRAGCOORD.xy))discard;vec3 c=texture(tex,UV).rgb*tinta.rgb;vec3 n=normalize(wn);
	float m=smoothstep(.1,.8,n.y*.6+n.x*.25+.35-yl*.12)*muschio;c=mix(c,vec3(.10,.16,.035)*(.6+c.g*2.5),m*(1.-ist.z));
	c=mix(c,vec3(.86,.91,.97),smoothstep(.35,.75,n.y)*ist.z);
	ALBEDO=c;NORMAL_MAP=texture(nor,UV).xyz;ROUGHNESS=.92;SPECULAR=.2;AO=clamp(.55+yl*.4,0.,1.);AO_LIGHT_AFFECT=.4;}
