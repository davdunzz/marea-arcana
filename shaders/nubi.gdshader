shader_type canvas_item;
render_mode unshaded,blend_disabled;
// Il pittore di nuvole: riempie un panorama (azimut per altezza sull'orizzonte) un riquadro per fotogramma. Il cielo poi lo legge e basta:
// cosi' le nuvole possono avere cento passi di calcolo e costare meno di prima.
uniform sampler2D cumuli : filter_linear_mipmap, repeat_enable;      // la pianta delle nuvole: cupole a gruppi (tools/hd/cumuli.py)
uniform sampler3D nuvole3d : filter_linear_mipmap, repeat_enable;
uniform int passi=80;
uniform int luci=5;
uniform vec4 pezzo=vec4(0.,0.,1.,1.);   // riquadro da dipingere, in frazioni della fascia
#include "res://shaders/aria.gdshaderinc"
const float N0=1400.;
float quota(){return mix(2100.,3600.,smoothstep(.2,.8,tempesta));}
// quanto cielo e' coperto (campo liscio), una cupola che si stringe salendo, base piatta; poi il rumore a cavolfiore gonfia e scava la superficie
float dens(vec3 p,float hf,float cop,bool fine,float lo){
	vec2 v=vec2(t*7.,t*3.),q=p.xz+v;float c=textureLod(cumuli,q*4.16667e-5,max(lo-2.,0.)).r*1.3+(cop-.57)*1.30;if(c<=.05)return 0.;c=min(c,1.15);
	float f=(c*1.10-pow(hf,.9)*mix(1.45,.86,smoothstep(.45,1.,c)))*smoothstep(0.,.07,hf);if(f<=0.)return 0.;
	vec3 r=p+vec3(v.x*1.3,0.,v.y*1.3);float b=textureLod(nuvole3d,r*vec3(.000270,.000330,.000270),max(lo-2.,0.)).r;float e=(1.-b)*.66;
	float m=textureLod(nuvole3d,r*.00088+.3,max(lo-.5,0.)).g;e+=(m-.45)*.46;
	float de=clamp((f-e)*2.4,0.,1.);
	if(fine&&de>0.){float g=textureLod(nuvole3d,(p+vec3(v.x*1.6,t*2.,v.y*1.6))*.0027,lo+1.).g,g2=textureLod(nuvole3d,(p+vec3(v.x*1.8,t*3.,v.y*1.8))*.0083,lo+2.6).g;de=clamp(de-(1.-de)*(g*.62+g2*.38)*mix(.66,.46,hf)*(1.-tempesta*.5),0.,1.);}
	return de;
}
vec4 nuvole(vec3 d,vec3 sf,float s,int n,int nl){
	if(d.y<.012)return vec4(0.);
	float cop=mix(copertura,.90,smoothstep(.05,.5,tempesta));float hh=quota();float b=RT*d.y;
	float t0=-b+sqrt(b*b+2.*RT*N0+N0*N0),t1=-b+sqrt(b*b+2.*RT*(N0+hh)+q2_(N0+hh));t1=min(t1,t0+mix(16000.,7000.,smoothstep(0.,.35,d.y)));
	vec3 ls=dir_sole.y>-.06?normalize(vec3(dir_sole.x,max(dir_sole.y,.02),dir_sole.z)):dir_luna;
	float mu=dot(d,ls);float gi=smoothstep(-.12,.06,s);
	vec3 so=mix(vec3(.050,.065,.11)*2.2,exp(-spess(N0,max(dir_sole.y,-.01)))*potenza*3.14159,gi);so=mix(so,vec3(dot(so,vec3(.33)))*vec3(.66,.90,1.22),fosco);so*=mix(1.,.16,tempesta);
	vec3 am=(sf*.55+aria(vec3(0.,1.,0.),dir_sole,4)*.9+notturno(vec3(0.,1.,0.)))*mix(1.,.55,tempesta);
	float f1=mix(.0795775*(1.-.5625)/pow(1.5625-1.5*mu,1.5),.0795775*(1.-.04)/pow(1.04+.4*mu,1.5),.42),f2=.0795775*(1.-.16)/pow(1.16-.8*mu,1.5);
	// passi lunghi nel vuoto; appena si tocca una nuvola si torna indietro e si va piano
	float lu_=(t1-t0)/(float(n)*.62),co=lu_*.22;vec3 L=vec3(0.);float T=1.,tw=0.,w=0.;float dt=lu_,tt=t0;int vuoti=0;
	for(int i=0;i<n*2;i++){if(tt>t1||T<.02)break;vec3 p=d*tt;float lo=clamp(log2(tt*.0024*.16),0.,5.);float al=sqrt(RT*RT+tt*tt+2.*RT*tt*d.y)-RT;float hf=clamp((al-N0)/hh,0.,1.);
		if(dt>co*1.5){if(dens(p,hf,cop,false,lo)>.0){tt=max(tt-dt*.92,t0);dt=co;vuoti=0;}else tt+=dt;continue;}
		float de=dens(p,hf,cop,true,lo);
		if(de>.002){vuoti=0;float od=0.,pa=90.;vec3 q=p;float hq=al;for(int k=0;k<nl;k++){q+=ls*pa;hq+=ls.y*pa;od+=dens(q,clamp((hq-N0)/hh,0.,1.),cop,false,lo+float(k)*.6)*pa;pa*=1.9;}
			float si=.0105*mix(1.,1.3,tempesta);od*=si;float se=de*si;
			vec3 lu=so*(exp(-od)*f1+exp(-od*.25)*f2*.50+exp(-od*.06)*.0795775*.30)*(1.-exp(-de*7.)*.60)+am*mix(.22,1.,hf)*.20;
			float tr=exp(-se*dt);L+=T*lu*(1.-tr)*3.1;tw+=tt*T*(1.-tr);w+=T*(1.-tr);T*=tr;}
		else{vuoti++;if(vuoti>5)dt=lu_;}
		tt+=dt;}
	float a=1.-T;if(a<.002)return vec4(0.);float di=tw/max(w,1.0e-4);float fo=exp(-di/mix(52000.,20000.,tempesta));
	L=mix(sf*a,L,fo);return vec4(L,a)*smoothstep(.012,.05,d.y);
}


void fragment(){
	vec2 q=pezzo.xy+UV*pezzo.zw;float az=(q.x-.5)*6.2831853,el=q.y*q.y*1.5707963;
	vec3 d=vec3(cos(az)*cos(el),sin(el),sin(az)*cos(el));
	COLOR=nuvole(d,gradiente(d,dir_sole.y,10),dir_sole.y,passi,luci);
}
