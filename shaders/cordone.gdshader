shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_back,specular_schlick_ggx;
#include "res://shaders/vista.gdshaderinc"
// cordone d'oro a tre capi: UV.x conta i giri, UV.y gira attorno
uniform vec3 filo:source_color=vec3(.86,.62,.24);
uniform vec3 spinta=vec3(0.);uniform float vento_m=0.;uniform vec3 magia:source_color=vec3(0.);uniform float brilla=0.;
global uniform float orologio;
void vertex(){
	float l=COLOR.b;VERTEX+=spinta*l;float t=orologio;VERTEX+=NORMAL*0.;VERTEX.y+=l*vento_m*.0025*sin(t*5.1+VERTEX.x*31.);
	POSITION=vista((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz,PROJECTION_MATRIX);
}
void fragment(){
	float s=(UV.x+UV.y)*6.2831853*1.5;float a=abs(sin(s));float d=cos(s)*sign(sin(s));vec3 T=normalize(TANGENT);
	NORMAL=normalize(NORMAL*(.35+a)+T*-d*.75);float fi=.5+.5*sin((UV.x*14.-UV.y*5.)*6.2831853);
	ALBEDO=filo*mix(.18,1.05,smoothstep(.0,.65,a))*(.8+.25*fi);METALLIC=.8;ROUGHNESS=.40;AO=COLOR.r;AO_LIGHT_AFFECT=.3;EMISSION=magia*.12*a+filo*a*brilla*.35;ALPHA=1.;
}
