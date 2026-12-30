shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Tappeto annodato (tools/hd/tappeti.py): il quarto di disegno si specchia dalle UV, l'alfa dice che cosa prende il colore della Casa. Il pelo si schiarisce di taglio
uniform sampler2D tex : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D nor : filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec4 tinta : source_color=vec4(.12,.14,.34,1.);
uniform float casa=1.;
#include "res://shaders/luce_cotta.gdshaderinc"
void vertex(){LUCE_V}
void fragment(){
	if(rotto(NORMAL))NORMAL=VIEW;
	vec4 d=texture(tex,UV),n=texture(nor,UV);float l=dot(d.rgb,vec3(.3,.59,.11));vec3 t=mix(vec3(dot(tinta.rgb,vec3(.33))),tinta.rgb,.82);vec3 c=mix(d.rgb,t*l*5.2,smoothstep(.02,.98,d.a)*casa);
	float f=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),2.5);c*=1.+f*.8;ALBEDO=c;ROUGHNESS=.95;SPECULAR=.12;NORMAL_MAP=vec3(n.rg,1.);NORMAL_MAP_DEPTH=1.;
	mat3 Mm=mat3(VIEW_MATRIX*MODEL_MATRIX);vec3 Nm=normalize(NORMAL*Mm),Vm=normalize(VIEW*Mm);vec2 nq=(n.rg*2.-1.);vec3 Pm=normalize((TANGENT*nq.x+BINORMAL*nq.y+NORMAL*sqrt(max(1.-dot(nq,nq),.05)))*Mm);vec3 Lq,Sq;LUCE(.95);IRRADIANCE=vec4(sano(Lq)*mix(.7,1.,n.a),1.);
}
