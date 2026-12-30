// interni con luce precalcolata nei vertici: rgb = candele e fuochi, a = finestre (cambia con l'ora)
global uniform vec3 giocatore;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable, hint_default_white;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rug : filter_linear_mipmap, repeat_enable, hint_default_white;
uniform vec4 tinta : source_color=vec4(1.);
uniform vec2 scala=vec2(1.);
uniform float forza=1.;
uniform float ruvido=.8;
uniform float metallo=0.;
uniform float speculare=.4;
uniform float luminoso=0.;
#ifdef PIATTO
varying vec3 op;varying vec3 on;
#endif
#ifdef NOMI
uniform sampler2D masch : filter_linear_mipmap, repeat_enable;
uniform float lume=0.;
varying vec3 wp;
#endif
#include "res://shaders/luce_cotta.gdshaderinc"
void vertex(){
	LUCE_V
#ifdef PIATTO
	op=VERTEX*scala.x;on=NORMAL;TANGENT=normalize(cross(vec3(0.,1.,.01),NORMAL)+vec3(1e-4));BINORMAL=cross(NORMAL,TANGENT);
#endif
#ifdef NOMI
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
#endif
}
void fragment(){
	if(rotto(NORMAL))NORMAL=VIEW;
#ifdef PIATTO
	vec3 b=pow(abs(on)/max(length(on),1e-4),vec3(4.));b/=max(b.x+b.y+b.z,1e-4);vec3 g=texture(tex,op.zy).rgb*b.x+texture(tex,op.xz).rgb*b.y+texture(tex,op.xy).rgb*b.z;float m=dot(textureLod(tex,vec2(.5),8.).rgb,vec3(.33));vec3 c=tinta.rgb*mix(1.,dot(g,vec3(.33))/max(m,.02),forza);vec3 r=texture(nor,op.zy).xyz*b.x+texture(nor,op.xz).xyz*b.y+texture(nor,op.xy).xyz*b.z;ROUGHNESS=max(ruvido,.2);float fz=forza*.8;
#else
	vec2 u=UV*scala;vec4 t=texture(tex,u);
#ifdef TAGLIO
	if(t.a<.5)discard;
#endif
	vec3 c=t.rgb*tinta.rgb;vec3 r=texture(nor,u).xyz;ROUGHNESS=max(texture(rug,u).r*ruvido,.2);float fz=forza;
#endif
	mat3 Mm=mat3(VIEW_MATRIX*MODEL_MATRIX);vec3 Nm=normalize(NORMAL*Mm),Vm=normalize(VIEW*Mm);vec2 nq=(r.xy*2.-1.)*fz;vec3 Pm=normalize((TANGENT*nq.x+BINORMAL*nq.y+NORMAL*sqrt(max(1.-dot(nq,nq),.05)))*Mm);vec3 Lq,Sq;
	NORMAL_MAP=r;NORMAL_MAP_DEPTH=fz;ALBEDO=c;METALLIC=metallo;SPECULAR=speculare;
	LUCE(ROUGHNESS)IRRADIANCE=vec4(sano(Lq),1.);EMISSION=sano(Sq*(1.-metallo*.5)*speculare*2.+c*luminoso);ALBEDO=sano(ALBEDO);
#ifdef NOMI
	vec3 mk=texture(masch,u).rgb;float d=length(wp-giocatore-vec3(0.,1.2,0.));float v=lume*smoothstep(11.,2.,d+sin(wp.x*1.7+wp.z*2.3+TIME*1.3)*1.2);EMISSION+=(vec3(1.,.74,.34)*mk.r*2.6+vec3(1.,.55,.18)*mk.g*.8)*v+vec3(.30,.16,.75)*mk.b*(.25+.2*sin(TIME*1.6+wp.z*.8))*.6;
#endif
}
