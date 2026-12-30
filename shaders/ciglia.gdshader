shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled,depth_draw_never,shadows_disabled;
// ciglia e sopracciglia: peli sottili che sfumano sulla pelle, niente bordi a dentini
uniform sampler2D tex : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 colore : source_color=vec3(.3,.2,.12);
uniform float forza=.8;
#include "res://shaders/ambiente.gdshaderinc"
void vertex(){VERTEX+=NORMAL*.0006;}
void fragment(){vec4 t=texture(tex,UV,-.7);ALPHA=smoothstep(.10,.95,t.a)*forza*(1.-smoothstep(4.,9.,length(VERTEX))*.4);ALBEDO=colore*mix(.55,1.35,t.r);ROUGHNESS=.8;if(!FRONT_FACING)NORMAL=-NORMAL;
	AMBIENTE
}
