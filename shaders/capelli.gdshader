shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx;
// capelli, barbe, ciglia: la ciocca e' in grigio, il colore si sceglie; il riflesso scorre lungo la ciocca
uniform sampler2D tex : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 colore : source_color=vec3(.3,.2,.12);
uniform float soglia=.42;
uniform float lucido=.5;
uniform float ombreggia=1.;
#include "res://shaders/ambiente.gdshaderinc"
void fragment(){
	vec4 t=texture(tex,UV);float l=t.r;float a=t.a*(1.+max(0.,textureQueryLod(tex,UV).x)*.28);
	ALPHA=a;ALPHA_SCISSOR_THRESHOLD=soglia;
	ALBEDO=colore*mix(1.,mix(.28,1.55,l),ombreggia);ROUGHNESS=.62-.2*l*lucido;SPECULAR=.35*lucido;BACKLIGHT=colore*.18;
	if(!FRONT_FACING)NORMAL=-NORMAL;
	AMBIENTE
}
void light(){
	float d=dot(NORMAL,LIGHT);float w=clamp((d+.25)/1.25,0.,1.);DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*w/PI;
	vec3 su=normalize((VIEW_MATRIX*vec4(0.,1.,0.,0.)).xyz);vec3 tg=normalize(su-NORMAL*dot(su,NORMAL)+vec3(1e-4));vec3 h=normalize(LIGHT+VIEW);float th=dot(tg,h);float s=pow(max(1.-th*th,0.),38.)*.5+pow(max(1.-th*th,0.),9.)*.10;
	SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*s*lucido*clamp(d+.3,0.,1.)*(.10+ALBEDO*.8);
}
