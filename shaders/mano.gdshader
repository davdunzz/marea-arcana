shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_back,specular_schlick_ggx;
#include "res://shaders/vista.gdshaderinc"
// pelle della mano: colore e rilievo dipinti, la luce passa un poco attraverso le dita
uniform vec3 tono:source_color=vec3(.86,.62,.50);
uniform sampler2D tinta:filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D rilievo:hint_default_white,filter_linear_mipmap_anisotropic,repeat_disable;
uniform float bagnata=0.;uniform vec3 magia:source_color=vec3(0.);uniform float smalto=0.;uniform vec3 col_smalto:source_color=vec3(.1,.1,.2);
varying float fine;varying float sottile;
void vertex(){POSITION=vista((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz,PROJECTION_MATRIX);}
void fragment(){
	vec4 t=texture(tinta,UV);vec3 r=texture(rilievo,UV).rgb;vec3 n=vec3(r.xy*2.-1.,0.);n.z=sqrt(max(1.-dot(n.xy,n.xy),0.));
	NORMAL=normalize(TANGENT*n.x+BINORMAL*n.y+NORMAL*n.z);
	float o=COLOR.r;vec3 c=tono*t.rgb/.74;c=mix(c,col_smalto,t.a*smalto);
	// dove le dita si toccano l'ombra resta calda
	ALBEDO=c*mix(vec3(.62,.34,.28),vec3(1.),smoothstep(.0,.75,o));AO=mix(.35,1.,o);AO_LIGHT_AFFECT=.35;ROUGHNESS=mix(r.b,.16,bagnata*.75);SPECULAR=mix(.38,.5,t.a);fine=o;sottile=COLOR.g;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.5);ALBEDO+=tono*f*.07;EMISSION=magia*(f*.55+.045)*o;ALPHA=1.;
}
void light(){
	float d=dot(NORMAL,LIGHT);float w=clamp((d+.30)/1.30,0.,1.);vec3 t=mix(vec3(.64,.17,.09),vec3(1.),smoothstep(-.06,.60,d));
	DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*w*w*mix(vec3(1.),t,.75)/PI*1.05*mix(.55,1.,fine);
	// controluce: il sangue si accende ai bordi delle dita
	float tr=pow(clamp(dot(VIEW,-normalize(LIGHT+NORMAL*.35)),0.,1.),3.)*(1.-clamp(d*.5+.5,0.,1.));DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*vec3(.95,.22,.08)*tr*.34*fine*sottile/PI;
	vec3 h=normalize(LIGHT+VIEW);float nh=clamp(dot(NORMAL,h),0.,1.);
	float a=ROUGHNESS*ROUGHNESS;float a2=a*a;float q=nh*nh*(a2-1.)+1.;float g=a2/(PI*q*q);float b=.36*.36*.36*.36;float q2=nh*nh*(b-1.)+1.;float g2=b/(PI*q2*q2);
	float fr=.04+.96*pow(1.-clamp(dot(h,VIEW),0.,1.),5.);SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*(g*.8+g2*.2)*fr*clamp(d,0.,1.)*SPECULAR_AMOUNT*mix(.4,1.,fine)*1.3;
}
