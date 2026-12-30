// Un materiale solo per case, castello, navi e arredi: lo strato sta in UV2.x, la tinta in UV2.y, le UV sono in metri.
// Colore del vertice: r ombra, g pulito (0 sporco), b asciutto (0 muschio), a sorte del pezzo.
uniform sampler2DArray strati_d : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform float rilievo=1.;            // quanto lavora il rilievo delle pietre (0: spento)
uniform float fuori=1.;              // 1 all'aperto: pioggia, muschio e polvere
uniform float cotta=0.;              // 1: il colore del vertice porta la luce gia' calcolata (interni della scuola)
global uniform float bagnato;
#include "res://shaders/strati_tab.gdshaderinc"
#ifdef COTTA
#include "res://shaders/luce_cotta.gdshaderinc"
uniform sampler2DArray interni_d : source_color,filter_linear_mipmap_anisotropic,repeat_enable;      // strati da 28 in su: i materiali fini, solo dentro la scuola
uniform sampler2DArray interni_n : filter_linear_mipmap_anisotropic,repeat_enable;
varying flat float sorte;
uniform float fughe=0.;                // tavole una per una: la UV x conta le tavole, larghe cosi'; la fuga tra l'una e l'altra si disegna qui
varying float tavola;
vec4 leggi_d(vec3 q,vec2 dx,vec2 dy){return q.z<27.5?textureGrad(strati_d,q,dx,dy):textureGrad(interni_d,vec3(q.xy,q.z-28.),dx,dy);}
vec4 leggi_n(vec3 q,vec2 dx,vec2 dy){return q.z<27.5?textureGrad(strati_n,q,dx,dy):textureGrad(interni_n,vec3(q.xy,q.z-28.),dx,dy);}
#else
#define leggi_d(q,dx,dy) textureGrad(strati_d,q,dx,dy)
#define leggi_n(q,dx,dy) textureGrad(strati_n,q,dx,dy)
#endif
instance uniform vec3 muro : instance_index(6)=vec3(1.);      // ogni casa ha il suo intonaco
instance uniform float scuri : instance_index(7)=-1.;         // e la vernice dei suoi scuri
instance uniform float tetto_ : instance_index(8)=-1.;        // e il colore del tetto
varying flat int st;varying flat float scorre;varying flat int tn;varying flat vec3 tv;varying vec3 wp;varying vec3 wn;
#ifndef COTTA
#include "res://shaders/ambiente.gdshaderinc"
#endif
void vertex(){
#ifdef COTTA
	LUCE_V
	sorte=clamp((UV2.y-floor(UV2.y+.5))/.8+.5,0.,1.);tavola=UV.x;if(fughe>0.)UV.x*=fughe;
#endif
	st=clamp(int(UV2.x+.5),0,NS-1);scorre=step(fract(UV2.x+.01),.1)*RG[st];tn=clamp(int(UV2.y+.5),0,NT-1);tv=TI[(st==17&&scuri>=0.)?int(scuri+.5):tn];if(st>=6&&st<=8)tv*=muro;if(st>=12&&st<=14&&tetto_>=0.)tv=TI[int(tetto_+.5)];if(st==14)tv*=.70;UV*=SC[st];wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec2 u=UV;float s=float(st),di=length(VERTEX);float ri=RI[st]*.75*rilievo*(1.-smoothstep(7.,15.,di))*smoothstep(.06,.38,dot(VIEW,NORMAL));vec2 dx=dFdx(UV),dy=dFdy(UV);
	// le file orizzontali di pietre e lastre scorrono a caso l'una sull'altra: la scansione non si riconosce mai
	if(scorre>0.){float r=floor((UV.y-RO[st])*scorre);u.x+=fract(sin(r*12.9898)*43758.5453);}
	if(ri>.0005&&FRONT_FACING){vec3 v=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL));float nz=max(v.z,.18);int n=int(mix(18.,7.,nz));vec2 p=vec2(v.x,-v.y)/nz*ri/float(n);float h=0.,pa=1./float(n),z=1.,b=0.,bz=1.;u+=p*float(n)*.30;
		for(int i=0;i<18;i++){if(i>=n)break;h=leggi_d(vec3(u,s),dx,dy).a;if(h>=z)break;b=h;bz=z;u-=p;z-=pa;}
		float a=h-z,c=bz-b;u+=p*clamp(a/max(a+c,.001),0.,1.);}
	vec4 d=leggi_d(vec3(u,s),dx,dy),n=leggi_n(vec3(u,s),dx,dy);
	vec3 c=d.rgb*tv;float ro=n.b*RU[st],ao=n.a,me=ME[st];
	float m1=texture(rumore,wp.xz*.043+wp.y*vec2(.031,.057)).r,m2=texture(rumore,vec2(wp.x+wp.z,wp.y*.35)*.21).r,m3=texture(rumore,(wp.xz+wp.y*.7)*.37).r;
#ifdef COTTA
	float g=sorte;
#else
	float g=COLOR.a;
#endif
	c*=mix(.80,1.16,g)*mix(.88,1.10,m1);c=mix(c,c*vec3(1.08,.99,.90),(g-.5)*.8*(1.-me));
	if(fuori>.5&&cotta<.5){
		float pa=texture(rumore,wp.xz*.011+wp.y*vec2(.017,.009)).r,pb=texture(rumore,vec2(wp.x+wp.z,wp.y*.22)*.045+.4).r;float me1=1.-me;float lu=dot(c,vec3(.3,.59,.11));c=mix(c,vec3(lu)*vec3(1.05,1.06,1.02),smoothstep(.42,.72,pa)*.50*me1);c*=mix(1.,.66,smoothstep(.50,.80,pb)*me1*MU[st]);
		// sporco: colature verticali e terra al piede dei muri
		float sp=clamp((1.-COLOR.g)*1.5-.55*m2+(1.-d.a)*.25*(1.-COLOR.g),0.,1.);c=mix(c,c*vec3(.44,.39,.33),sp*.85);ro=mix(ro,.95,sp*.6);
		// muschio: dove resta l'umido, prima nelle fughe
		float mu=MU[st]*((1.-COLOR.b)*1.25+max(wn.y,0.)*.16);mu=smoothstep(.40,.78,mu*(.40+1.15*m3)+(1.-d.a)*.26*step(.02,mu)*(.3+m1)-.10);
		c=mix(c,mix(vec3(.040,.046,.018),vec3(.110,.112,.044),d.a*.6+m2*.5)*(.6+.7*m3),mu*.92);ro=mix(ro,.96,mu);n.xy=mix(n.xy,vec2(.5),mu*.45);
		float w=bagnato*(.55+.45*max(wn.y,0.))*(1.-me);float pz=smoothstep(.55,.35,d.a)*max(wn.y,0.)*bagnato;c*=mix(1.,.58,w*(1.-mu*.4));ro=mix(ro,mix(.34,.10,pz),w*.85);n.xy=mix(n.xy,vec2(.5),pz*.8);}
#ifdef COTTA
	if(fughe>0.){float q=fract(tavola),d=min(q,1.-q)*fughe,w=max(fwidth(tavola)*fughe,.0006),k=(1.-smoothstep(.0014,.0014+w*1.5,d))*clamp(.0042/w,0.,1.);c*=mix(1.,.22,k);ro=mix(ro,.95,k);n.x=mix(n.x,q<.5?.15:.85,k*.7);}
	c=mix(vec3(dot(c,vec3(.33))),c,.92);mat3 Mm=mat3(VIEW_MATRIX*MODEL_MATRIX);vec3 Nm=normalize(NORMAL*Mm),Vm=normalize(VIEW*Mm);vec2 nq=(n.xy*2.-1.)*1.;vec3 Pm=normalize((TANGENT*nq.x+BINORMAL*nq.y+NORMAL*sqrt(max(1.-dot(nq,nq),.05)))*Mm);vec3 Lq,Sq;LUCE(ro)IRRADIANCE=vec4(sano(Lq),1.);EMISSION=sano(Sq*ao);c=sano(c);
#endif
	if(me<.5)c=mix(c,.50+.27*(1.-exp((.50-c)/.27)),step(vec3(.50),c));      // nessuna stoffa e nessun muro rimanda piu' luce di quanta ne riceve: i bianchi non brillano da soli
	ALBEDO=c;ROUGHNESS=clamp(ro,.06,1.);METALLIC=me*(1.-smoothstep(.35,.75,d.r-d.b)*.8);NORMAL_MAP=vec3(n.xy,1.);NORMAL_MAP_DEPTH=1.;
	AO=ao*mix(COLOR.r,1.,cotta);AO_LIGHT_AFFECT=.35;SPECULAR=mix(.42,.5,me)*mix(.5,1.,ao);
#ifndef COTTA
	AMBIENTE
#endif
}
