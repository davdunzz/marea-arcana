shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform vec3 iride : source_color=vec3(.60,.72,.16);
uniform float lume=1.1;
uniform vec3 centro=vec3(0.);          // dove sta l'occhio, se fa parte di una testa piu' grande (x vale per tutti e due i lati)
uniform float fessura=1.;             // 1 pupilla a taglio, 0 rotonda
instance uniform float dilata=0.;
instance uniform vec2 sguardo=vec2(0.);
instance uniform float palpebra=1.;    // 1 aperta, 0 chiusa (la Muta)
uniform vec3 pelle : source_color=vec3(.20,.175,.31);
varying vec3 d;
void vertex(){vec3 v=VERTEX-vec3(centro.x*sign(VERTEX.x),centro.yz);d=v/max(length(v),1e-4);}
void fragment(){
	// l'occhio guarda verso +z (la Muta) o verso l'esterno (la tartaruga): si sceglie l'asse piu' lungo
	vec3 e=fessura>.5?d:vec3(-d.z*sign(d.x),d.y,abs(d.x));vec2 p=e.xy-sguardo;float r=length(p);float av=smoothstep(0.,.15,e.z);
	float a=atan(p.y,p.x);float ra=.60+.24*sin(a*47.+sin(a*9.)*3.+r*4.)+.17*sin(a*83.+r*11.+sin(a*5.)*4.)+.14*sin(a*23.-r*17.);ra=mix(ra,ra*.55,smoothstep(.12,.0,abs(r-.58-.03*sin(a*13.))));
	float pu=fessura>.5?smoothstep(.0,.05,length(vec2(p.x*(4.6-dilata*3.),p.y*.95))-.52):smoothstep(0.,.04,r-(.24+dilata*.12));
	float R_=fessura>.5?.84:.70;float ir=1.-smoothstep(R_-.05,R_+.03,r);vec3 bi=fessura>.5?vec3(.075,.10,.15)*(.6+.8*smoothstep(1.,.8,r)):vec3(.62,.58,.46)*(.55+.45*smoothstep(1.,.6,r));
	vec3 c=mix(bi,mix(iride,iride*vec3(1.35,.62,.35),smoothstep(.35,.0,abs(r-.46)))*ra*(1.25-r*.8),ir);c*=1.-.75*smoothstep(.07,.0,abs(r-R_));c=mix(vec3(.01),c,pu);c*=av;
	// le palpebre: pelle attorno all'occhio, che si chiude da sopra e da sotto
	float lim=palpebra*(1.06-.34*e.x*e.x)-.05;float lid=fessura>.5?max(1.-av,smoothstep(lim-.03,lim+.03,abs(e.y+.06*(1.-palpebra)))):0.;
	float piega=smoothstep(.0,.07,abs(abs(e.y+.06*(1.-palpebra))-lim));vec3 pl=pelle*(.35+.65*piega)*(.80+.35*smoothstep(-.6,.8,e.y))*(.86+.14*sin(abs(e.y)*34.+sin(e.x*7.+e.y*3.)*1.8))*(.8+.4*sin(e.x*11.+sin(e.y*13.))*.5);
	ALBEDO=mix(c,pl,lid);ROUGHNESS=mix(.2,.50,lid);SPECULAR=mix(.8,.5,lid);RIM=.55*lid;RIM_TINT=.3;EMISSION=iride*ir*pu*ra*av*lume*.6*(1.-lid);
}
