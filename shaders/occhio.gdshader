shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Occhio: iride fotografata, bulbo che si scurisce verso le palpebre, velo di lacrima lucido.
uniform sampler2D tex : source_color,filter_linear_mipmap_anisotropic;
varying vec3 pn;
#include "res://shaders/ambiente.gdshaderinc"
void vertex(){pn=normalize(VERTEX);}
void fragment(){
	vec3 c=texture(tex,UV).rgb;c*=c*mix(.55,1.,.6)+.38;float o=smoothstep(.10,.72,pn.y)*.72+smoothstep(-.35,-.80,pn.y)*.35+smoothstep(.45,.95,abs(pn.x))*.45;c*=1.-clamp(o,0.,.85);
	ALBEDO=c*.92;ROUGHNESS=.07;SPECULAR=.75;CLEARCOAT=.6;CLEARCOAT_ROUGHNESS=.03;AO=1.-clamp(o,0.,.8);AO_LIGHT_AFFECT=.5;
	AMBIENTE
}
