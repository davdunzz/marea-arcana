const float FINE_PUNTE=13.;   // metri: oltre, il secondo passaggio non si disegna
// Capelli a ciocche (tools/umani/chiome.py): ogni capello ha il suo tono, due riflessi che scorrono lungo la ciocca (uno chiaro, uno del colore dei capelli), luce che passa ai bordi.
// Colore del vertice: r ombra (sotto le altre ciocche), g dalla radice alla punta, b sorte della ciocca, a sfuma all'attaccatura. TANGENT: verso del capello.
uniform sampler2D tex : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 colore : source_color=vec3(.3,.2,.12);
uniform float lucido=1.;
uniform float corta=0.;      // 1: barbe rasate e corte, peli fini e tutti dello stesso colore
varying vec3 fv;varying vec3 filo;varying float tono;varying float om;varying float crespo;
#include "res://shaders/ambiente.gdshaderinc"
uniform float morbida=1.;   // 1: da vicino le punte e le attaccature le sfuma il secondo passaggio (chioma_m)
void vertex(){
	fv=MODELVIEW_NORMAL_MATRIX*TANGENT;
#ifdef PUNTE
	if((MODELVIEW_MATRIX*vec4(VERTEX,1.)).z<-FINE_PUNTE)VERTEX=vec3(0.);
#endif
}
void fragment(){
	crespo=step(.5,UV.y)*step(.375,UV.x)*step(UV.x,.625);float acuto=max(crespo,corta)*1.5;vec4 t=texture(tex,UV,-acuto);float mip=max(textureQueryLod(tex,UV).x-acuto,0.),piena=step(.875,UV.x)*step(UV.y,.5)*smoothstep(.70,1.,COLOR.a),vic=(1.-smoothstep(FINE_PUNTE*.62,FINE_PUNTE,-VERTEX.z))*morbida;
#ifdef PUNTE
	ALPHA=clamp(t.a*(1.+mip*.08)*mix(1.08,.66,corta)*COLOR.a,0.,1.)*vic;
#else
	ALPHA=t.a*(1.+mip*mix(.24,.06,vic))*COLOR.a+piena;ALPHA_SCISSOR_THRESHOLD=mix(.40,.66+.24*corta,vic);ALPHA_ANTIALIASING_EDGE=mix(.22,.10-.06*corta,vic);ALPHA_TEXTURE_COORDINATE=UV*vec2(textureSize(tex,0));
#endif
	if(!FRONT_FACING)NORMAL=-NORMAL;
	filo=normalize(fv+vec3(1e-6));tono=t.r;om=COLOR.r*mix(.46,1.,t.g);
	vec3 c=colore*colore*.35+colore*.42;c*=mix(mix(.40,1.46,t.r),mix(.35,2.6,t.r*t.r),crespo)*mix(1.,mix(.84,1.18,COLOR.b),1.-.7*corta)*mix(.68,1.12,COLOR.g);c=mix(c,c*vec3(1.10,1.,.86),(COLOR.b-.5)*.7*(1.-corta)+COLOR.g*.25);
	ALBEDO=c;ROUGHNESS=mix(.50,.85,crespo);SPECULAR=mix(.26,.12,crespo)*lucido;AO=om;AO_LIGHT_AFFECT=.55;BACKLIGHT=c*.10;
	AMBIENTE
}
void light(){
	float d=dot(NORMAL,LIGHT);float w=clamp((d+.36)/1.36,0.,1.);float ds=sqrt(max(1.-pow(dot(filo,LIGHT),2.),0.));DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*w*mix(w,ds,.40*(1.-crespo))/PI*1.10;
	vec3 h=normalize(LIGHT+VIEW);float s=(tono-.62)*.26;vec3 t1=normalize(filo-NORMAL*(.09+s)),t2=normalize(filo+NORMAL*(.15-s));float a1=sqrt(max(1.-pow(dot(t1,h),2.),0.)),a2=sqrt(max(1.-pow(dot(t2,h),2.),0.));float v=clamp((d+.25)/1.25,0.,1.)*om;
	SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR/PI*(pow(a1,170.)*.13*vec3(1.)*(.35+tono)+pow(a2,22.)*ALBEDO*1.25)*v*lucido*SPECULAR_AMOUNT*.75*(1.-crespo)+ATTENUATION*LIGHT_COLOR/PI*pow(clamp(dot(NORMAL,h),0.,1.),5.)*tono*tono*.030*crespo*om*SPECULAR_AMOUNT;
	float c=pow(clamp(dot(VIEW,-LIGHT),0.,1.),5.);DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*c*.35*om/PI;
}
