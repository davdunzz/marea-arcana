shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// vesti, mantelli e ricami: trama fine, bordo morbido controluce, un filo di vento dove il vertice e' libero (colore rosso)
uniform vec3 colore : source_color=vec3(.2,.3,.6);
uniform vec3 oro : source_color=vec3(.79,.59,.23);
uniform sampler2D trama : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rilievo : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform float ricamo=0.;
uniform vec2 scala=vec2(4.);
uniform float mosso=1.;
uniform float ruvido=.86;
global uniform vec4 vento;
global uniform float orologio;
#include "res://shaders/ambiente.gdshaderinc"
void vertex(){
	float l=COLOR.r*mosso;
	if(l>.001){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float t=orologio;float r=.55+.45*sin(t*.9+w.x*.35+w.z*.27);float o=sin(t*2.3+w.x*2.1+w.z*1.7+w.y*3.)*.5+sin(t*3.7+w.x*4.3-w.z*3.1+w.y*5.)*.25;vec3 d=vec3(vento.x,0.,vento.y)*(r*.6+o*.5)*.030*vento.z*l+NORMAL*o*.012*l;VERTEX+=(inverse(MODEL_MATRIX)*vec4(d,0.)).xyz;}
}
void fragment(){
	vec2 uv=UV*scala;vec3 n=texture(rilievo,uv).xyz;
	if(ricamo>.5){vec3 r=texture(trama,uv).rgb;float m=r.g;ALBEDO=mix(colore*.62,oro*(.75+.55*r.r),m);METALLIC=m*.45;ROUGHNESS=mix(.9,.42,m);NORMAL_MAP=n;NORMAL_MAP_DEPTH=.6;SPECULAR=.4;}
	else{vec3 c=colore*texture(trama,uv).rgb*1.12;ALBEDO=c;ROUGHNESS=ruvido;SPECULAR=.22;NORMAL_MAP=n;NORMAL_MAP_DEPTH=.26;float f=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);ALBEDO+=(c*.9+vec3(.012))*f*.8;}
	BACKLIGHT=colore*.05;
	if(!FRONT_FACING)ALBEDO*=.55;
	AMBIENTE
}
