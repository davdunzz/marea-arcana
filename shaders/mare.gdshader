shader_type spatial;
render_mode cull_disabled,diffuse_lambert,specular_schlick_ggx,depth_draw_always;
#include "comune.gdshaderinc"
#include "mare.gdshaderinc"
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D campi : filter_linear, repeat_disable;
uniform sampler3D moto : filter_linear_mipmap_anisotropic, repeat_enable;     // onde piccole vere, da uno spettro: pendenza, altezza, cresta che si ripiega
uniform sampler2D schermo : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform float meta=1024.;
uniform float cella=2.;
uniform vec3 basso : source_color=vec3(.08,.56,.52);
uniform vec3 fondo : source_color=vec3(.008,.115,.185);
uniform vec4 scia[16];
uniform mat4 barca;
uniform float barca_on=0.;
// nei porti: la scena capovolta (game/riflesso.gd). Sostituisce il cielo riflesso, solo dove l'acqua e' calma
uniform sampler2D specchio : hint_default_black, repeat_disable, filter_linear;
uniform float specchio_f=0.;
vec2 allo_specchio(vec3 p,vec3 r,mat4 v,mat4 pr){vec3 q=p+r*34.;vec4 c=pr*v*vec4(q.x,-q.y,q.z,1.);vec2 u=c.xy/max(c.w,.01)*.5+.5;return vec2(u.x,1.-u.y);}
// lo scafo tiene fuori l'acqua: stesse curve di tools/barca.py
bool dentro_scafo(vec3 w){vec3 l=(barca*vec4(w,1.)).xyz;if(abs(l.x)>1.1||l.z<-2.86||l.z>3.2||abs(l.y)>1.2)return false;float s=(l.z+2.9)/6.2;
	float b=s>.38?1.08*(1.-pow(max((s-.38)/.62,0.),2.4)):1.08-.30*pow(max((.38-s)/.38,0.),2.),t=.60+(s>.35?.65*pow(max((s-.35)/.65,0.),2.2):.15*pow(max((.35-s)/.35,0.),2.)),f=-.42+(s<.3?.17*pow(max((.3-s)/.3,0.),2.):0.)+(s>.55?pow(max((s-.55)/.45,0.),2.6)*1.25:0.);
	float r=(l.y-f)/(t-f);if(r<=0.)return false;if(r>1.)r=1.;float c=1.-pow(r,1./.9);return abs(l.x)<b*pow(sqrt(max(1.-c*c,0.)),.7)-.02;}
// il vortice della Muta, le onde ad anello e le strisce d'avviso: l'acqua si muove davvero (stesse formule in game/mare.gd)
uniform vec4 gorgo=vec4(0.,0.,60.,0.);            // x, z, raggio, forza
uniform int n_urti=0;uniform vec4 urti[6];uniform vec4 urti_tinta[6]; // x, z, raggio, altezza; colore e luce
uniform int n_linee=0;uniform vec4 linee[8];uniform vec4 linee_d[8];  // da dove (x, z) e verso dove; lunghezza, mezza larghezza, forza
float in_piu(vec2 p,out vec2 g){float h=0.;g=vec2(0.);
	if(gorgo.w>.001){vec2 v=p-gorgo.xy;float l=max(length(v),.01),r=l/gorgo.z,q=1.+25.*r*r,s=1.-smoothstep(.6,1.,r);h-=gorgo.w*7.*s/q;g+=v/l*(gorgo.w*7.*s*50.*r/(q*q*gorgo.z));}
	for(int i=0;i<n_urti;i++){vec2 v=p-urti[i].xy;float l=max(length(v),.01),la=5.+urti[i].z*.02,q=(l-urti[i].z)/la,e=urti[i].w*exp(-q*q);h+=e;g-=v/l*(2.*q/la*e);}
	return h;}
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
	vec2 g;hh=onda(w.xz,6,g);w.y+=hh*amp*(1.-smoothstep(500.,1800.,dist));vec2 g2;w.y+=in_piu(w.xz,g2)*smoothstep(.15,5.,d);
	wp=w;VERTEX=(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;NORMAL=vec3(0.,1.,0.);TANGENT=vec3(1.,0.,0.);BINORMAL=vec3(0.,0.,1.);
}
void fragment(){
	if(barca_on>.5&&dentro_scafo(wp))discard;
	vec2 p=wp.xz;float dist=length(wp-occhio);float terra=alt(p);float prof=max(wp.y-terra,0.);
	// dall'alto le onde lunghe farebbero un disegno regolare: lontano da chi guarda si storcono e vanno a gruppi, come nel mare vero
	float lo2=smoothstep(60.,240.,dist);vec2 pl=p;float gr=1.;if(lo2>.001){vec2 z=p/170.+vec2(orologio*.006,-orologio*.004);pl+=lo2*(vec2(vn(z+3.7),vn(z.yx*1.13+71.3))*2.-1.)*62.+lo2*(vec2(vn(p/53.+19.1),vn(p.yx/47.+5.9))*2.-1.)*15.;gr=mix(1.,.25+1.5*vn(p/118.+41.7),lo2);}
	vec2 g;float h=onda(pl,6,g);g*=amp*gr;float lo_=smoothstep(160.,850.,dist);g*=1.-.90*lo_;vec2 g2;in_piu(p,g2);g+=g2*smoothstep(.15,5.,prof);
	float fd=1.-smoothstep(60.,700.,dist);
	vec2 q=p+vec2(orologio*.35,orologio*.22);
	// tre misure della stessa superficie, girate e col loro tempo: non si vede mai la ripetizione
	float tz=orologio/6.;vec2 q2=vec2(p.x*.829-p.y*.559,p.x*.559+p.y*.829),q3=vec2(pl.x*.342+pl.y*.940,-pl.x*.940+pl.y*.342),q4=vec2(pl.x*.574+pl.y*.819,-pl.x*.819+pl.y*.574);
	vec4 m1=texture(moto,vec3(p/24.,tz)),m2=texture(moto,vec3(q2/6.9,tz*1.86+.31)),m3=texture(moto,vec3(q3/97.,tz*.50+.62));
	vec2 s1=(m1.rg*2.-1.)*.7,s2=(m2.rg*2.-1.)*.7,s3=(m3.rg*2.-1.)*.7;s2=vec2(s2.x*.829+s2.y*.559,-s2.x*.559+s2.y*.829);s3=vec2(s3.x*.342-s3.y*.940,s3.x*.940+s3.y*.342);
	vec2 s4=(texture(moto,vec3(q4/263.,tz*.23+.17)).rg*2.-1.)*.7;s4=vec2(s4.x*.574-s4.y*.819,s4.x*.819+s4.y*.574);
	float calmo=mix(.30,1.,amp)*mix(.45,1.,smoothstep(0.,1.6,prof));vec2 dn=(s1*.95*(1.-.62*lo_)+s2*.62*fd+s3*.70*(1.-.55*lo_)*gr+s4*.50*lo_)*calmo;
	// scia della barca
	float sc=0.;for(int i=0;i<16;i++){if(scia[i].w>0.){float dd=length(p-scia[i].xy);sc=max(sc,scia[i].w*(1.-smoothstep(scia[i].z*.35,scia[i].z,dd))*(.55+.45*sin(dd*3.-orologio*4.)));}}
	vec3 wn=normalize(vec3(-g.x-dn.x,1.,-g.y-dn.y));if(!FRONT_FACING)wn=-wn;
	NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);
	vec3 vd=normalize(occhio-wp);float fre=pow(1.-clamp(dot(wn,vd),0.,1.),5.);fre=mix(.02,1.,fre)*mix(1.,.62,smoothstep(40.,900.,dist));
	// rifrazione
	vec2 off=wn.xz*.055*clamp(prof*.6,0.,1.)/(1.+dist*.035);vec2 su=SCREEN_UV+off;
	float zd=textureLod(profondita,su,0.).r;vec4 ups=INV_PROJECTION_MATRIX*vec4(su*2.-1.,zd,1.);float lz=-ups.z/ups.w;float qui=-VERTEX.z;
	if(lz<qui)su=SCREEN_UV;zd=textureLod(profondita,su,0.).r;ups=INV_PROJECTION_MATRIX*vec4(su*2.-1.,zd,1.);lz=-ups.z/ups.w;
	float spes=max(lz-qui,0.);float eff=min(spes,prof*2.2+.05);if(dist>400.)eff=max(eff,prof);
	vec3 tr=exp(-eff*vec3(.42,.115,.095));
	vec3 bg=textureLod(schermo,su,0.).rgb;
	float luce=mix(1.,.055,notte)*(1.-bagnato*.45);
	vec3 dif=mix(basso,fondo,1.-exp(-prof*.105));
	float sss=pow(clamp(dot(vd,-normalize(vec3(sole.x,.15,sole.z))),0.,1.),3.)*clamp(h*amp*1.4+.25,0.,1.);
	dif+=vec3(.02,.22,.18)*sss*(1.-notte);dif*=luce;
	// schiuma: riva, creste, scia
	float nf=vn(p*1.5+orologio*.12)*.6+vn(p*4.3-orologio*.2)*.4;
	// il merletto: due rumori che scorrono uno contro l'altro lasciano una rete di fili
	vec2 pm=p+dn*.5;float re1=pow(1.-abs(vn(pm*1.15+vec2(orologio*.11,-orologio*.07))-vn(pm*1.15-vec2(orologio*.09,orologio*.06)+9.)),6.),re2=pow(1.-abs(vn(pm*3.4+vec2(-orologio*.16,orologio*.12))-vn(pm*3.4+vec2(orologio*.13,orologio*.09)+4.)),5.);
	float rete=mix(re1*.68+re2*.42,nf,smoothstep(25.,120.,dist)*.6);
	float lin=sin(prof*3.1-orologio*1.05+vn(p*.2)*5.)*.5+.5;
	float riva=(1.-smoothstep(0.,.26,prof))*.8+smoothstep(.72,1.,lin)*(1.-smoothstep(.2,2.1,prof))*.85;
	float cre=clamp(smoothstep(.64,1.25,h*amp)+smoothstep(.30,.75,m1.a*.7+m3.a*.6)*amp*smoothstep(.25,.9,h*amp+.25)*.7,0.,1.);float cr=cre*smoothstep(.80-cre*.34,1.02,rete+nf*.16)*.82;
	float sch=clamp(riva*smoothstep(.34,.86,rete*.72+nf*.30+riva*.22)+cr+sc*smoothstep(.40,.95,rete+sc*.22),0.,1.)*fd;
	// il vortice: braccia di schiuma che girano e un buco nero in mezzo
	vec3 luci=vec3(0.);
	if(gorgo.w>.001){vec2 v=p-gorgo.xy;float r=length(v)/gorgo.z;if(r<1.){
		float an=atan(v.y,v.x)+log(max(r,.012))*3.2+orologio*1.15;vec2 sp=vec2(cos(an),sin(an))*r*gorgo.z;float st=vn(sp*.42)*.62+vn(sp*1.25+7.)*.38,br=.5+.5*sin(an*3.);
		float fg=smoothstep(.46,.86,st*.72+br*.42)*(1.-smoothstep(.45,1.,r))*smoothstep(.035,.11,r),bu=(1.-smoothstep(.015,.17,r))*gorgo.w;
		sch=max(sch,fg*gorgo.w)*(1.-bu);dif*=1.-.92*bu;fre*=1.-.75*bu;tr*=1.-.9*bu;}}
	for(int i=0;i<n_urti;i++){float l=length(p-urti[i].xy),q=(l-urti[i].z)/(5.+urti[i].z*.02),e=exp(-q*q*2.2),co=smoothstep(-5.,0.,q)*step(q,0.);luci+=urti_tinta[i].rgb*urti_tinta[i].a*(e*(.35+.75*rete)+co*co*.22*rete);sch=max(sch,e*urti_tinta[i].a*smoothstep(.35,.75,rete)*.8);}
	for(int i=0;i<n_linee;i++){vec2 v=p-linee[i].xy;float u=dot(v,linee[i].zw),w=abs(dot(v,vec2(-linee[i].w,linee[i].z))),lg=linee_d[i].x,la=linee_d[i].y;
		float b=(1.-smoothstep(la*.72,la,w))*smoothstep(-1.,1.,u)*(1.-smoothstep(lg-3.,lg,u)),s=.5+.5*sin(u*1.9-orologio*9.+sin(w*2.3+orologio*4.)*1.2),bo=smoothstep(la*.42,la*.80,w);luci+=vec3(.22,.80,1.)*b*(.08+.34*s+.60*bo)*linee_d[i].z;}
	if(FRONT_FACING){
		EMISSION=(bg*tr+dif*(1.-tr))*(1.-fre)*(1.-sch)+luci;
		ALBEDO=vec3(.66,.76,.79)*sch;ROUGHNESS=mix(mix(.055,.40,smoothstep(0.,1.,pow(clamp(dist/900.,0.,1.),.55)))*mix(.7,1.1,calmo),.8,sch);SPECULAR=mix(.36,.5,sch);METALLIC=0.;
		ALPHA=clamp(smoothstep(0.,.07,spes)+sch*.0,0.,1.);
		float spf=specchio_f*(1.-smoothstep(.30,.75,amp))*(1.-sch);
		if(spf>.004){
			// il raggio riflesso dalle onde, seguito fin dove di solito c'e' qualcosa; l'acqua lontana lo stira in verticale, come fa davvero
			vec3 av=normalize(vec3(-vd.x,0.,-vd.z));float st=mix(.030,.075,smoothstep(4.,45.,dist))*mix(.5,1.,calmo);vec3 n0=normalize(vec3(wn.x*.75,1.,wn.z*.75));
			vec3 ra=reflect(-vd,normalize(n0+av*st)),rb=reflect(-vd,normalize(n0-av*st));ra.y=max(ra.y,.004);rb.y=max(rb.y,.004);
			vec2 ua=allo_specchio(wp,ra,VIEW_MATRIX,PROJECTION_MATRIX),ub=allo_specchio(wp,rb,VIEW_MATRIX,PROJECTION_MATRIX);vec3 so=vec3(0.);float pe=0.;
			for(int i=0;i<9;i++){float t=float(i)/8.,k=1.-abs(t*2.-1.)*.8;vec2 u=mix(ua,ub,t);vec2 bo=smoothstep(vec2(0.),vec2(.03),u)*smoothstep(vec2(0.),vec2(.03),1.-u);k*=bo.x*bo.y+.0001;so+=min(textureLod(specchio,clamp(u,.002,.998),0.).rgb,vec3(24.))*k;pe+=k;}
			RADIANCE=vec4(so/pe,spf*clamp(pe*.5,0.,1.));
		}
	}else{EMISSION=mix(bg,dif*1.6,.45);ALBEDO=vec3(0.);ROUGHNESS=.2;ALPHA=1.;}
}
