shader_type spatial;
render_mode cull_disabled,specular_schlick_ggx,alpha_to_coverage;
// Capelli a ciocche (tools/umani/chiome.py): ogni capello ha il suo tono, due riflessi che scorrono lungo la ciocca (uno chiaro, uno del colore dei capelli), luce che passa ai bordi.
// Colore del vertice: r ombra (sotto le altre ciocche), g dalla radice alla punta, b sorte della ciocca, a sfuma all'attaccatura.
uniform sampler2D tex : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 colore : source_color=vec3(.3,.2,.12);
uniform float lucido=1.;
varying vec3 filo;varying float tono;varying float om;
#include "res://shaders/ambiente.gdshaderinc"
void fragment(){
	vec4 t=texture(tex,UV);float mip=max(textureQueryLod(tex,UV).x,0.);float a=t.a*(1.+mip*.42)*COLOR.a;
	ALPHA=a;ALPHA_SCISSOR_THRESHOLD=.40;ALPHA_ANTIALIASING_EDGE=.30;ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(tex,0));
	vec3 px=dFdx(VERTEX),py=dFdy(VERTEX);vec2 ux=dFdx(UV),uy=dFdy(UV);float de=ux.y*uy.x-uy.y*ux.x;filo=normalize((px*uy.x-py*ux.x)*(de<0.?-1.:1.)+vec3(1e-6));
	if(!FRONT_FACING)NORMAL=-NORMAL;
	tono=t.r;om=COLOR.r*mix(.50,1.,t.g);float g=dot(colore,vec3(.3,.59,.11));
	vec3 c=colore*mix(.42,1.42,t.r)*mix(.82,1.20,COLOR.b)*mix(.66,1.16,COLOR.g);c=mix(c,c*vec3(1.10,1.,.86),(COLOR.b-.5)*.7+COLOR.g*.25);
	ALBEDO=c;ROUGHNESS=.48;SPECULAR=.30*lucido;AO=om;AO_LIGHT_AFFECT=.55;BACKLIGHT=c*.10;
	AMBIENTE
}
void light(){
	float d=dot(NORMAL,LIGHT);float w=clamp((d+.38)/1.38,0.,1.);float ds=sqrt(max(1.-pow(dot(filo,LIGHT),2.),0.));DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*w*mix(w,ds,.45)/PI*1.05;
	vec3 h=normalize(LIGHT+VIEW);float s=(tono-.62)*.22;vec3 t1=normalize(filo-NORMAL*(.10+s)),t2=normalize(filo+NORMAL*(.14-s));float a1=sqrt(max(1.-pow(dot(t1,h),2.),0.)),a2=sqrt(max(1.-pow(dot(t2,h),2.),0.));float v=clamp((d+.30)/1.30,0.,1.)*om;
	SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR/PI*(pow(a1,150.)*.16*vec3(1.)*(.4+tono)+pow(a2,24.)*ALBEDO*1.05)*v*lucido*SPECULAR_AMOUNT*.75;
	float c=pow(clamp(dot(VIEW,-LIGHT),0.,1.),5.);DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*c*.30*om/PI;
}
