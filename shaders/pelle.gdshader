shader_type spatial;
render_mode cull_back,specular_schlick_ggx;
// Pelle vera: disegno e rughe dalla fotografia (divisi per il tono medio), pori vicino, luce che filtra e vira al rosso nell'ombra.
uniform sampler2D tex : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D nor : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D pori : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform vec3 tono : source_color=vec3(.85,.62,.48);
uniform float sudore=.0;
uniform float rughe=.42;

#include "res://shaders/ambiente.gdshaderinc"
void fragment(){
	vec3 t=texture(tex,UV).rgb/.45;vec3 v=COLOR.rgb*1.6;
	vec3 to=mix(vec3(dot(tono,vec3(.3,.5,.2))),tono,.80);
	vec3 c=to*.86*mix(vec3(1.),t,.80)*v;float vic=1.-smoothstep(1.2,3.6,length(VERTEX));
	vec3 n=texture(nor,UV).xyz*2.-1.,p=texture(pori,UV*34.).xyz*2.-1.;vec2 nn=n.xy*rughe+p.xy*.24*vic;
	float m=texture(rumore,UV*9.).r;c*=mix(.94,1.05,m);float l=dot(t,vec3(.33));
	ALBEDO=c;ROUGHNESS=mix(clamp(.50+.10*m+(1.-clamp(l,0.,1.))*.25,.3,.9),.30,sudore);SPECULAR=.34;NORMAL_MAP=vec3(nn*.5+.5,1.);NORMAL_MAP_DEPTH=1.;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);ALBEDO+=tono*f*.08;
	AMBIENTE
}
void light(){
	float d=dot(NORMAL,LIGHT);vec3 w=clamp((vec3(d)+vec3(.34,.16,.10))/(1.+vec3(.34,.16,.10)),0.,1.);
	DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*w*w*mix(vec3(1.),w,.35)/PI*1.10;
	vec3 h=normalize(LIGHT+VIEW);float nh=clamp(dot(NORMAL,h),0.,1.),nl=clamp(d,0.,1.);
	float a1=ROUGHNESS*ROUGHNESS,b1=a1*a1;float q=nh*nh*(b1-1.)+1.;float g1=b1/(PI*q*q);float a2=a1*.42,b2=a2*a2;q=nh*nh*(b2-1.)+1.;float g2=b2/(PI*q*q);
	float fr=.028+.972*pow(1.-clamp(dot(VIEW,h),0.,1.),5.);SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*mix(g1,g2,.18)*fr*nl*.55*SPECULAR_AMOUNT;
}
