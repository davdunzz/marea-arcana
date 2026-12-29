shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "comune.gdshaderinc"
uniform vec3 iride : source_color=vec3(.60,.72,.16);
uniform float lume=1.1;
uniform vec3 centro=vec3(0.);          // dove sta l'occhio, se fa parte di una testa piu' grande (x vale per tutti e due i lati)
uniform float fessura=1.;             // 1 pupilla a taglio, 0 rotonda
instance uniform float dilata=0.;
instance uniform vec2 sguardo=vec2(0.);
instance uniform float palpebra=1.;    // 1 aperta, 0 chiusa (la Muta)
uniform vec3 pelle : source_color=vec3(.20,.175,.31);
global uniform vec3 sole;
global uniform vec4 colore_sole : source_color;
global uniform float notte;
varying vec3 d;
void vertex(){vec3 v=VERTEX-vec3(centro.x*sign(VERTEX.x),centro.yz);d=v/max(length(v),1e-4);}
// rumore che gira attorno alla pupilla: n raggi, senza cucitura
float gira(float a,float r,float n){float x=(a/6.2831853+.5)*n,i=floor(x),f=fract(x),j=floor(r),g=fract(r);f=f*f*(3.-2.*f);g=g*g*(3.-2.*g);float k=mod(i+1.,n);i=mod(i,n);return mix(mix(h21(vec2(i,j+n)),h21(vec2(k,j+n)),f),mix(h21(vec2(i,j+1.+n)),h21(vec2(k,j+1.+n)),f),g);}
void fragment(){
	// l'occhio guarda verso +z (la Muta) o verso l'esterno (la tartaruga): si sceglie l'asse piu' lungo
	vec3 e=fessura>.5?d:vec3(-d.z*sign(d.x),d.y,abs(d.x));vec2 p=e.xy-sguardo;float r=length(p);float av=smoothstep(0.,.15,e.z);
	float a=atan(p.y,p.x),R_=fessura>.5?.84:.70,q=r/R_;
	float pu=fessura>.5?smoothstep(.0,.05,length(vec2(p.x*(4.6-dilata*3.),p.y*.95))-.52):smoothstep(0.,.04,r-(.24+dilata*.12));
	float bp=fessura>.5?smoothstep(.34,.0,length(vec2(p.x*(4.6-dilata*3.),p.y*.95))-.52):smoothstep(.14,.0,r-(.24+dilata*.12));
	// le fibre: raggi fitti e sottili sopra raggi larghi, piu' il cerchio frastagliato attorno alla pupilla e le fosse scure
	float a1=a+.016*sin(r*11.+a*3.)+.007*sin(r*31.+a*7.);float f1=gira(a1,q*2.1,96.),f2=gira(a1+.3,q*3.4,214.),f3=gira(a1+.7,q*6.,430.),f4=gira(a,q*1.7,19.);
	float fi=pow(clamp(f1*.36+f2*.38+f3*.26,0.,1.),2.4)*3.9;float co=.52+.09*(gira(a,1.5,31.)-.5)+.05*(gira(a,2.5,83.)-.5);float cr=smoothstep(.030,.0,abs(q-co));
	float fo=smoothstep(.60,.82,gira(a+.1,q*5.5,24.))*smoothstep(co,co+.10,q)*smoothstep(.92,.80,q);
	vec3 den=iride*vec3(1.70,.78,.26),fuo=iride*vec3(.86,.80,.80);vec3 ic=mix(den,fuo,smoothstep(co-.22,co+.16,q+(f4-.5)*.12));
	ic*=.20+.92*fi;ic*=1.-.55*fo;ic+=iride*vec3(1.5,1.1,.5)*cr*.30*f2;ic=mix(ic,iride*vec3(1.6,.55,.16)*(.4+f3),bp*.55);
	ic*=1.-.92*smoothstep(.76,1.,q);                                   // il bordo scuro, morbido
	vec3 so=normalize((inverse(MODEL_MATRIX)*vec4(sole,0.)).xyz);vec2 sl=normalize(so.xy+vec2(1e-4));
	ic*=.72+1.05*pow(max(dot(p/max(r,1e-4),-sl),0.),2.)*smoothstep(.15,.75,q);   // la luce entra da una parte e si raccoglie dall'altra
	ic*=mix(.42,1.,smoothstep(.80,.05,e.y));                            // l'ombra della palpebra
	float ir=1.-smoothstep(R_-.03,R_+.03,r);vec3 bi=fessura>.5?vec3(.075,.10,.15):vec3(.62,.58,.46);bi*=(.45+.65*smoothstep(1.,.8,r))*(.75+.5*vn(p*9.));bi=mix(bi,vec3(.30,.05,.04),.35*smoothstep(.80,.93,1.-abs(gira(a+.12*sin(r*22.),r*1.5,46.)-.5)*2.));
	vec3 c=mix(bi,ic,ir);c=mix(vec3(.004),c,pu);c*=av;
	// le palpebre: pelle attorno all'occhio, che si chiude da sopra e da sotto
	float lim=palpebra*(.93-.36*e.x*e.x)-.05;float yy=e.y+.06*(1.-palpebra);yy=yy>0.?yy*1.16:-yy*1.02;float lid=fessura>.5?max(1.-av,smoothstep(lim-.03,lim+.03,yy)):0.;
	float piega=smoothstep(.0,.07,abs(yy-lim));float ru=vn(e.xy*vec2(26.,60.))*.5+vn(e.xy*vec2(70.,140.))*.5;vec3 pl=pelle*(.35+.65*piega)*(.80+.35*smoothstep(-.6,.8,e.y))*(.80+.2*sin(yy*34.+sin(e.x*7.+e.y*3.)*1.8))*(.45+.95*ru);
	float om=1.-.65*smoothstep(.22,.0,lim-yy)*(1.-lid)*step(.5,fessura);c*=om;
	// la cornea bagnata: ci si specchiano l'orizzonte e il sole
	vec3 nw=normalize((INV_VIEW_MATRIX*vec4(NORMAL,0.)).xyz),vw=normalize((INV_VIEW_MATRIX*vec4(VIEW,0.)).xyz);nw=normalize(nw+(MODEL_MATRIX*vec4(p*.22*ir,0.,0.)).xyz/max(length(MODEL_MATRIX[0].xyz),1e-4)+(vn(e.xy*7.)-.5)*.02);
	vec3 rf=reflect(-vw,nw);float fr=.05+.95*pow(1.-clamp(dot(nw,vw),0.,1.),5.);vec3 cs=colore_sole.rgb;float gi=mix(1.,.12,notte);
	vec3 cielo=mix(cs*vec3(.95,.62,.45)*1.1,vec3(.10,.14,.22),smoothstep(.0,.42,rf.y))*smoothstep(-.10,.02,rf.y)+vec3(.012,.05,.055)*smoothstep(.02,-.2,rf.y);cielo*=.62+.76*vn(rf.xz*4.+rf.y*7.);
	vec3 ve=cielo*fr*3.2*gi;float ls=max(dot(rf,normalize(sole+vec3(0.,.22,0.))),0.);ve+=cs*(pow(ls,420.)*9.+pow(ls,46.)*.35)*gi;ve*=(1.-lid)*av;
	ALBEDO=mix(c*.8,pl,lid);ROUGHNESS=mix(.10,.46-.16*ru,lid);SPECULAR=mix(.7,.5,lid);RIM=.55*lid;RIM_TINT=.3;EMISSION=(ic*ir*pu*av*lume*.62*om+ve)*(1.-lid);
}
