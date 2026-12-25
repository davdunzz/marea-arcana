shader_type spatial;
render_mode cull_disabled;      // le scogliere grandi sono gusci: viste da dietro devono esserci lo stesso
#include "flora.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform vec4 tinta : source_color=vec4(1.);
uniform float muschio=.7;
uniform float nevicata=0.;
varying vec3 wn;varying vec3 wp;varying vec4 ist;
void vertex(){wn=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;ist=INSTANCE_CUSTOM;dcam_=distance((MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz,occhio);if(nascosto(dcam_))VERTEX=vec3(0.);}
void fragment(){if(scarta(FRAGCOORD.xy))discard;vec3 c=texture(tex,UV).rgb;float l=dot(c,vec3(.33));c=mix(c,vec3(l)*vec3(1.02,1.,.97),.45)*tinta.rgb*(.85+.3*ist.x);vec3 n=normalize(wn);
	float ns=max(ist.z,nevicata);float m=smoothstep(.45,.85,n.y+(l-.3)*.5)*muschio*(1.-ns)*smoothstep(.6,3.,wp.y);c=mix(c,vec3(.13,.19,.045)*(.5+l*2.),m*.8);
	c=mix(c,vec3(.87,.92,.98),smoothstep(.3,.62,n.y+(l-.3)*.4)*ns);
	float bg=1.-smoothstep(.2,1.4,wp.y);c*=mix(1.,.5,bg);
	ALBEDO=c;NORMAL_MAP=texture(nor,UV).xyz;ROUGHNESS=mix(.86,.3,bg);SPECULAR=.35;}
