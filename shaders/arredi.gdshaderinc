// Oggetti scansionati raccolti in un array: strato in UV2.x, tinta in UV2.y. Colore + metallo, normale + ruvidita' + ombra.
uniform sampler2DArray tex_d : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2DArray tex_n : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform float fuori=1.;
global uniform float bagnato;
#include "res://shaders/strati_tab.gdshaderinc"
#ifdef COTTA
#include "res://shaders/luce_cotta.gdshaderinc"
#endif
varying flat float st;varying flat vec3 ti;varying vec3 wp;varying vec3 wn;
#ifndef COTTA
#include "res://shaders/ambiente.gdshaderinc"
#endif
void vertex(){
#ifdef COTTA
	LUCE_V
#endif
	st=floor(UV2.x+.5);ti=TI[clamp(int(UV2.y+.5),0,NT-1)];wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec4 d=texture(tex_d,vec3(UV,st)),n=texture(tex_n,vec3(UV,st));vec3 c=d.rgb*ti;float ro=n.b,me=d.a;
#ifdef COTTA
	mat3 Mm=mat3(VIEW_MATRIX*MODEL_MATRIX);vec3 Nm=normalize(NORMAL*Mm),Vm=normalize(VIEW*Mm);vec2 nq=(n.xy*2.-1.)*1.;vec3 Pm=normalize((TANGENT*nq.x+BINORMAL*nq.y+NORMAL*sqrt(max(1.-dot(nq,nq),.05)))*Mm);vec3 Lq,Sq;LUCE(ro)IRRADIANCE=vec4(sano(Lq),1.);EMISSION=sano(Sq*n.a);c=sano(c);AO=n.a;
#else
	c*=mix(.86,1.12,COLOR.a);
	float m2=texture(rumore,wp.xz*.31+wp.y*.23).r;
	float sp=(1.-COLOR.g)*(.5+m2);c=mix(c,c*vec3(.46,.41,.35),clamp(sp,0.,1.)*.85);ro=mix(ro,.95,clamp(sp,0.,1.)*.6);
	float mu=smoothstep(.45,.8,(1.-COLOR.b)*(.5+1.1*m2));c=mix(c,vec3(.075,.082,.030)*(.5+m2),mu*.9);ro=mix(ro,.96,mu);
	float w=bagnato*fuori*(.55+.45*max(wn.y,0.));c*=mix(1.,.62,w*(1.-me));ro=mix(ro,.22,w*.8);
	AO=n.a*COLOR.r;
#endif
	ALBEDO=c;ROUGHNESS=clamp(ro,.06,1.);METALLIC=me;NORMAL_MAP=vec3(n.xy,1.);AO_LIGHT_AFFECT=.3;SPECULAR=.45;
#ifndef COTTA
	AMBIENTE
#endif
}
