shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_schlick_ggx,depth_draw_always;
#include "comune.gdshaderinc"
#include "mare.gdshaderinc"
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D campi : filter_linear, repeat_disable;
uniform sampler2D increspa : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform float meta=1024.;
uniform float cella=2.;
uniform vec3 basso : source_color=vec3(.08,.56,.52);
uniform vec3 fondo : source_color=vec3(.008,.115,.185);
uniform vec4 scia[16];
uniform mat4 barca;
uniform float barca_on=0.;
// lo scafo tiene fuori l'acqua: stesse curve di tools/barca.py
bool dentro_scafo(vec3 w){vec3 l=(barca*vec4(w,1.)).xyz;if(abs(l.x)>1.1||l.z<-2.86||l.z>3.2||abs(l.y)>1.2)return false;float s=(l.z+2.9)/6.2;
	float b=s>.38?1.08*(1.-pow(max((s-.38)/.62,0.),2.4)):1.08-.30*pow(max((.38-s)/.38,0.),2.),t=.60+(s>.35?.65*pow(max((s-.35)/.65,0.),2.2):.15*pow(max((.35-s)/.35,0.),2.)),f=-.42+(s<.3?.17*pow(max((.3-s)/.3,0.),2.):0.)+(s>.55?pow(max((s-.55)/.45,0.),2.6)*1.25:0.);
	float r=(l.y-f)/(t-f);if(r<=0.)return false;if(r>1.)r=1.;float c=1.-pow(r,1./.9);return abs(l.x)<b*pow(sqrt(max(1.-c*c,0.)),.7)-.02;}
global uniform vec3 occhio;
global uniform float notte;
global uniform vec3 sole;
global uniform vec4 colore_sole : source_color;
global uniform float bagnato;
varying vec3 wp;varying float amp;varying float hh;
float alt(vec2 p){vec2 q=abs(p);if(max(q.x,q.y)>meta)return -60.;return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
float aperto(vec2 p){vec2 q=abs(p);if(max(q.x,q.y)>meta)return 1.;return textureLod(campi,(p+meta)/(2.*meta),0.).g;}
void vertex(){
	vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float d=-alt(w.xz);
	amp=mix(.10,1.,aperto(w.xz))*smoothstep(.15,5.,d)*onde;float dist=length(w.xz-occhio.xz);
	vec2 g;hh=onda(w.xz,6,g);w.y+=hh*amp*(1.-smoothstep(500.,1800.,dist));
	wp=w;VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;NORMAL=vec3(0.,1.,0.);TANGENT=vec3(1.,0.,0.);BINORMAL=vec3(0.,0.,1.);
}
void fragment(){
	if(barca_on>.5&&dentro_scafo(wp))discard;
	vec2 p=wp.xz;float dist=length(wp-occhio);float terra=alt(p);float prof=max(wp.y-terra,0.);
	vec2 g;float h=onda(p,6,g);g*=amp;
	float fd=1.-smoothstep(60.,700.,dist);
	vec2 q=p+vec2(orologio*.35,orologio*.22);
	vec3 n1=texture(increspa,p*.085+vec2(orologio*.021,orologio*.013)).xyz*2.-1.,n2=texture(increspa,p*.031-vec2(orologio*.012,-orologio*.009)).xyz*2.-1.,n3=texture(increspa,p*.27+vec2(-orologio*.05,orologio*.04)).xyz*2.-1.;
	vec2 dn=(n1.xy*.42+n2.xy*.5+n3.xy*.25*fd)*mix(.35,1.,amp)*(.35+.65*fd)/(1.+dist*.010);
	// scia della barca
	float sc=0.;for(int i=0;i<16;i++){if(scia[i].w>0.){float dd=length(p-scia[i].xy);sc=max(sc,scia[i].w*(1.-smoothstep(scia[i].z*.35,scia[i].z,dd))*(.55+.45*sin(dd*3.-orologio*4.)));}}
	vec3 wn=normalize(vec3(-g.x-dn.x*.32,1.,-g.y-dn.y*.32));if(!FRONT_FACING)wn=-wn;
	NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
	vec3 vd=normalize(occhio-wp);float fre=pow(1.-clamp(dot(wn,vd),0.,1.),5.);fre=mix(.02,1.,fre);
	// rifrazione
	vec2 off=wn.xz*.055*clamp(prof*.6,0.,1.)/(1.+dist*.035);vec2 su=SCREEN_UV+off;
	float zd=textureLod(profondita,su,0.).r;vec4 ups=INV_PROJECTION_MATRIX*vec4(su*2.-1.,zd,1.);float lz=-ups.z/ups.w;float qui=-VERTEX.z;
	if(lz<qui)su=SCREEN_UV;zd=textureLod(profondita,su,0.).r;ups=INV_PROJECTION_MATRIX*vec4(su*2.-1.,zd,1.);lz=-ups.z/ups.w;
	float spes=max(lz-qui,0.);float eff=min(spes,prof*2.2+.05);if(dist>400.)eff=max(eff,prof);
	vec3 tr=exp(-eff*vec3(.42,.115,.095));
	vec3 bg=textureLod(schermo,su,0.).rgb;
	float luce=mix(1.,.035,notte)*(1.-bagnato*.45);
	vec3 dif=mix(basso,fondo,1.-exp(-prof*.105));
	float sss=pow(clamp(dot(vd,-normalize(vec3(sole.x,.15,sole.z))),0.,1.),3.)*clamp(h*amp*1.4+.25,0.,1.);
	dif+=vec3(.02,.22,.18)*sss*(1.-notte);dif*=luce;
	// schiuma: riva, creste, scia
	float nf=vn(p*1.5+orologio*.12)*.6+vn(p*4.3-orologio*.2)*.4;
	float lin=sin(prof*3.1-orologio*1.05+vn(p*.2)*5.)*.5+.5;
	float riva=(1.-smoothstep(0.,.26,prof))*.8+smoothstep(.72,1.,lin)*(1.-smoothstep(.2,2.1,prof))*.85;
	float cr=smoothstep(.46,.85,h*amp)*smoothstep(.42,.7,nf)*.8;
	float sch=clamp(riva*smoothstep(.30,.62,nf+riva*.25)+cr+sc*smoothstep(.25,.6,nf+.12),0.,1.)*fd;
	if(FRONT_FACING){
		EMISSION=(bg*tr+dif*(1.-tr))*(1.-fre)*(1.-sch);
		ALBEDO=vec3(.66,.76,.79)*sch;ROUGHNESS=mix(mix(.11,.34,smoothstep(25.,500.,dist)),.75,sch);SPECULAR=.55;METALLIC=0.;
		ALPHA=clamp(smoothstep(0.,.07,spes)+sch*.0,0.,1.);
	}else{EMISSION=mix(bg,dif*1.6,.45);ALBEDO=vec3(0.);ROUGHNESS=.2;ALPHA=1.;}
}
