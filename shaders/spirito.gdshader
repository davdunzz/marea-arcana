shader_type spatial;
render_mode blend_mix,depth_draw_opaque,cull_back,diffuse_lambert_wrap,specular_schlick_ggx,shadows_disabled;
// figure fatte d'acqua e di luce: le sirene, la nave dei promessi
global uniform float orologio;
uniform vec3 colore : source_color=vec3(.35,.85,.95);
uniform float corpo=.30;
uniform float lume=1.;
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;VERTEX+=NORMAL*sin(w.y*5.+orologio*1.8)*.006;}
void fragment(){
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.2);float o=.5+.5*sin(w.y*3.4-orologio*1.6+sin(w.x*2.1+orologio)*1.3);
	ALBEDO=colore*.35;EMISSION=colore*(f*1.7+.10+o*.12)*lume;ROUGHNESS=.2;SPECULAR=.8;ALPHA=clamp(corpo+f*.62+o*.06,0.,1.);
}
