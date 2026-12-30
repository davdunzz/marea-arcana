shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx,shadows_disabled;
#include "comune.gdshaderinc"
// Fili d'erba veri: strisce di geometria vestite con steli scansionati. Niente trasparenze, cosi' costa poco.
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D controllo : filter_linear, repeat_disable;
uniform sampler2D bioma : filter_linear, repeat_disable;
uniform sampler2D filo : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float meta=1024.;
uniform float cella=2.;
uniform float da=0.;      // distanza minima di questo livello
uniform float a=26.;      // distanza massima
uniform float alto=1.;    // scala
uniform vec4 case_[8];   // pavimenti delle case aperte: centro x,z e coseno, seno della rotazione
uniform int n_case=0;
uniform float ombra_bosco=0.;
uniform float fissa=0.;   // 1: ciuffi messi a mano ai piedi dei muri (game/minuzie.gd): ci sono anche dove il prato non arriva
uniform vec4 prato=vec4(0.,0.,1.,1.);   // un prato curato: centro x,z, raggio, quanto e' bassa l'erba
global uniform vec4 vento;
global uniform float orologio;
global uniform vec3 occhio;
global uniform vec3 giocatore;
global uniform float bagnato;
varying vec3 col;varying float t;varying vec3 gn;varying float lon;
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
void vertex(){
	vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec2 p=b.xz;vec2 mu=(p+meta)/(2.*meta);
	vec4 ct=textureLod(controllo,mu,0.),bio=textureLod(bioma,mu,0.);float r=INSTANCE_CUSTOM.x,r2=INSTANCE_CUSTOM.y;
	float y=alt(p);float d=distance(vec3(p.x,y,p.y),occhio);
	float mac=vn(p*.16),mac2=vn(p*.045+4.);
	float den=fissa>.5?2.:ct.a*(.50+.85*mac);
	float k=step(r,den)*(1.-smoothstep(a*.80,a,d+r2*3.))*(da>0.?smoothstep(da-3.,da,d+r2*2.5):1.)*step(.25,y);
	if(k>0.)for(int i=0;i<n_case;i++){vec2 q=p-case_[i].xy;if(abs(dot(q,vec2(case_[i].z,-case_[i].w)))<3.15&&abs(dot(q,vec2(case_[i].w,case_[i].z)))<4.15)k=0.;}
	if(k<.02){VERTEX=vec3(0.,-9999.,0.);col=vec3(0.);t=0.;gn=vec3(0.,1.,0.);lon=0.;}
	else{
		float hh=alto*(.50+.62*mac2+.42*r2)*mix(fissa>.5?.92:.70,1.15,ct.a)*(1.+bio.g*.6)*mix(prato.w,1.,smoothstep(prato.z-8.,prato.z,distance(p,prato.xy)));
		t=COLOR.r;vec3 v=mat3(MODEL_MATRIX)*VERTEX*hh;v.y*=k;v.xz*=mix(.6,1.,k);
		float raff=sin(orologio*1.5+dot(p,vento.xy)*.22)*.5+.5;raff*=sin(orologio*.63+dot(p,vento.xy)*.07+mac*5.)*.35+.75;
		vec2 pie=vento.xy*(.08+raff*.34)*vento.z+vec2(sin(orologio*4.+r*40.+COLOR.g*9.),cos(orologio*3.6+r2*40.+COLOR.g*7.))*.045*vento.z;
		vec2 g=p-giocatore.xz;float gd=length(g);float sp=(1.-smoothstep(.15,1.05,gd))*step(abs(y-giocatore.y),1.6);pie+=normalize(g+vec2(.001))*sp*1.25;
		v.xz+=pie*t*t*hh*.46;v.y-=dot(pie,pie)*.16*t*t*hh;
		gn=normalize(vec3(alt(p-vec2(2.,0.))-alt(p+vec2(2.,0.)),4.,alt(p-vec2(0.,2.))-alt(p+vec2(0.,2.))));
		float yv=y+dot(v.xz,-gn.xz/max(gn.y,.3));vec3 w=vec3(p.x+v.x,yv-.02+v.y,p.y+v.z);
		vec3 c=tinta_prato(p,bio);float q=COLOR.g,se=secchezza(p,bio);
		c*=mix(vec3(.80,.92,.95),vec3(1.24,1.10,.88),fract(q*7.31+r2));
		c=mix(c,vec3(.235,.180,.082),step(1.-(.05+se*.34),fract(q*3.17+r)));
		col=mix(c*vec3(.62,.58,.50),c*1.42,smoothstep(0.,.9,t))*(.84+.32*r2);
		lon=smoothstep(34.,66.,d);col=mix(col,tinta_prato(p,bio)*(1.02+.22*t+.12*r2),lon*.80);col*=1.-.44*ombra_bosco*smoothstep(.25,.75,ct.b);      // da lontano il ciuffo prende il colore del prato: niente puntini scuri
		NORMAL=normalize((inverse(MODEL_MATRIX)*vec4(normalize(mat3(MODEL_MATRIX)*NORMAL+vec3(pie.x,0.,pie.y)*.4*t),0.)).xyz);
		VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;
	}
}
void fragment(){
	vec3 f=texture(filo,UV).rgb;float l=dot(f,vec3(.33))/.212;
	ALBEDO=col*mix(1.,l,.75);vec3 g=normalize((VIEW_MATRIX*vec4(gn,0.)).xyz);NORMAL=normalize(mix(NORMAL,g,mix(.46,.95,lon)));
	ROUGHNESS=mix(.62,.30,bagnato);SPECULAR=.42*t;BACKLIGHT=col*vec3(1.1,1.12,.55)*.62*t;AO=mix(mix(.22,1.,smoothstep(0.,.75,t)),1.,lon);AO_LIGHT_AFFECT=.55;
}
