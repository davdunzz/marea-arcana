shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx,shadows_disabled;
#include "comune.gdshaderinc"
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D controllo : filter_linear, repeat_disable;
uniform sampler2D bioma : filter_linear, repeat_disable;
uniform float meta=1024.;
uniform float cella=2.;
uniform float da=0.;      // distanza minima di questo livello
uniform float a=26.;      // distanza massima
uniform float alto=.62;
uniform int fiori=0;
uniform vec4 case_[8];   // pavimenti delle case aperte: centro x,z e coseno, seno della rotazione
uniform int n_case=0;
global uniform vec4 vento;
global uniform float orologio;
global uniform vec3 occhio;
global uniform vec3 giocatore;
varying vec3 col;varying float t;varying float petalo;
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
void vertex(){
	vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec2 p=b.xz;vec2 mu=(p+meta)/(2.*meta);
	vec4 ct=textureLod(controllo,mu,0.),bio=textureLod(bioma,mu,0.);float r=INSTANCE_CUSTOM.x,r2=INSTANCE_CUSTOM.y;
	float y=alt(p);float d=distance(vec3(p.x,y,p.y),occhio);
	float mac=vn(p*.16),mac2=vn(p*.045+4.);
	float den=ct.a*(.45+.8*mac);if(fiori==1)den=ct.a*bio.a*smoothstep(.5,.78,vn(p*.10+31.))*.8;
	float k=step(r,den)*(1.-smoothstep(a*.78,a,d+r2*3.))*(da>0.?smoothstep(da-4.,da,d+r2*3.):1.)*step(.25,y);
	if(k>0.)for(int i=0;i<n_case;i++){vec2 q=p-case_[i].xy;if(abs(dot(q,vec2(case_[i].z,-case_[i].w)))<3.15&&abs(dot(q,vec2(case_[i].w,case_[i].z)))<4.15)k=0.;}
	float hh=alto*(.55+.65*mac2+.35*r2)*mix(.75,1.15,ct.a)*(1.+bio.g*.6);if(fiori==1)hh=alto*(.75+.4*r2);
	vec3 v=mat3(MODEL_MATRIX)*vec3(VERTEX.x,0.,VERTEX.z);t=VERTEX.y;v.y=t*hh;
	float raff=sin(orologio*1.5+dot(p,vento.xy)*.22)*.5+.5;raff*=sin(orologio*.63+dot(p,vento.xy)*.07+mac*5.)*.35+.75;
	vec2 pie=vento.xy*(.12+raff*.42)*vento.z+vec2(sin(orologio*4.+r*40.),cos(orologio*3.6+r2*40.))*.035*vento.z;
	vec2 g=p-giocatore.xz;float gd=length(g);float sp=(1.-smoothstep(.15,1.05,gd))*step(abs(y-giocatore.y),1.6);pie+=normalize(g+vec2(.001))*sp*1.15;
	v.xz+=pie*t*t*hh;v.y-=dot(pie,pie)*.35*t*t*hh;
	vec3 w=vec3(p.x,y-.03,p.y)+v*k;if(k<.02)w=vec3(p.x,y-50.,p.y);
	vec3 c=tinta_prato(p,bio);float ra=.85+.3*r2;
	col=mix(c*.45,c*1.38+vec3(.012,.030,0.),t)*ra;petalo=0.;
	if(fiori==1&&COLOR.r>.5){petalo=1.;float s=floor(vn(p*.05+77.)*5.);vec3 f=s<1.?vec3(.85,.12,.10):(s<2.?vec3(.95,.78,.15):(s<3.?vec3(.45,.25,.85):(s<4.?vec3(.95,.95,.92):vec3(.95,.45,.62))));col=f*(.75+.4*r2);if(COLOR.g>.5)col=vec3(.95,.7,.1);}
	vec3 gn=normalize(vec3(alt(p-vec2(2.,0.))-alt(p+vec2(2.,0.)),4.,alt(p-vec2(0.,2.))-alt(p+vec2(0.,2.))));
	NORMAL=normalize((inverse(MODEL_MATRIX)*vec4(normalize(gn+vec3(pie.x,0.,pie.y)*.5+normalize(v+vec3(.001))*.15),0.)).xyz);
	VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;
}
void fragment(){ALBEDO=col;ROUGHNESS=.85;SPECULAR=.12;BACKLIGHT=col*.55;AO=mix(.35,1.,t);AO_LIGHT_AFFECT=.5;if(!FRONT_FACING)NORMAL=NORMAL;}
