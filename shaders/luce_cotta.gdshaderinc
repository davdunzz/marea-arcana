// Luce precalcolata degli interni (tools/hd/forno.py). Due strade: nei vertici (COLOR: rgb candele e fuochi, a finestre) per gli arredi scansionati,
// o stesa in tre tavole (MAPPA) per muri, pavimenti e tutto cio' che e' grande: penombre, contatti e rimbalzi di colore. I conti sono nelle misure della stanza, comunque sia girata la scuola.
global uniform float notte;
// un punto solo con un numero senza senso, visto dalla sonda dei riflessi, si spande e rende neri i pavimenti, le porte e le persone di tutta la stanza
bool rotto(vec3 v){uvec3 b=floatBitsToUint(v)&uvec3(0x7fffffffu);return b.x>=0x7f800000u||b.y>=0x7f800000u||b.z>=0x7f800000u;}
vec3 sano(vec3 v){return rotto(v)?vec3(0.):clamp(v,vec3(0.),vec3(60.));}
instance uniform vec4 luci=vec4(1.);
instance uniform vec4 ombra_a=vec4(0.);        // le due lampade che fanno l'ombra di chi passa: posto nella stanza e forza (0: spenta)
instance uniform vec4 ombra_b=vec4(0.);
varying vec3 pl_;varying vec3 k_a;varying vec3 k_b;
// l'occhio si abitua al giallo delle candele: ne resta un poco meno di quanto direbbe la fisica
vec3 abitua(vec3 L){return mix(vec3(dot(L,vec3(.32,.52,.16))),L,.76);}
vec3 finestre(){return mix(vec3(1.12,1.05,.95),vec3(.10,.16,.34),smoothstep(.1,.8,notte));}
// il fuoco del camino respira, e con lui tutta la luce che manda nella stanza
float guizzo(float t){return .97+.07*sin(t*7.1+sin(t*3.3)*2.)+.05*sin(t*13.7+sin(t*5.1)*1.7);}
vec3 lustro(vec3 L,vec3 d,vec3 P,vec3 V,float ro){vec3 h=normalize(d+V);float a=min(max(ro*ro,.02)+.10,1.),a2=a*a,nh=clamp(dot(P,h),0.,1.),q=nh*nh*(a2-1.)+1.,D=a2/(3.1416*q*q),lh=clamp(dot(d,h),0.,1.),f=.04+.96*pow(1.-lh,5.),nl=clamp(dot(P,d),0.,1.);return L*(3.1416*.25*D*f*nl/max(lh*lh*(ro+.5),.08));}
// quanta della luce cotta, in questo punto, arriva proprio da quella lampada
float mezza(vec4 o,vec3 d,vec3 N){vec3 v=o.xyz-pl_;float l=length(v);v/=max(l,.01);return o.w*smoothstep(.35,.95,dot(d,v))*smoothstep(-.02,.15,dot(N,v))*smoothstep(15.,7.,l);}
#ifdef MAPPA
uniform sampler2D luce_l : filter_linear,repeat_disable,hint_default_black;      // candele e fuochi
uniform sampler2D luce_f : filter_linear,repeat_disable,hint_default_black;      // r finestre, g quanto viene dal fuoco
uniform sampler2D luce_g : filter_linear,repeat_disable;                         // da che parte arrivano: rg candele, ba finestre
varying vec2 uvl;
#define LUCE_V pl_=VERTEX;uvl=CUSTOM0.xy;
#else
#define LUCE_V pl_=VERTEX;
#endif
// N normale della superficie, P normale col rilievo, V verso l'occhio, nelle misure della stanza. «bagna» e' la luce che cade sulla superficie, «lucida» quella che rimbalza
void luce_qui(vec4 cv,vec3 N,vec3 P,vec3 V,float ro,float t,out vec3 bagna,out vec3 lucida,out vec3 ka,out vec3 kb){
#ifdef MAPPA
	vec3 L=abitua(max(texture(luce_l,uvl).rgb,vec3(0.))*luci.rgb);vec2 f=texture(luce_f,uvl).rg;vec4 g=(texture(luce_g,uvl)*2.-1.)*3.;L*=1.+f.g*(guizzo(t)-1.);vec3 W=f.r*f.r*4.*luci.a*finestre();
	vec3 T=normalize(cross(abs(N.y)>.9?vec3(1.,0.,0.):vec3(0.,1.,0.),N)),B=cross(N,T);vec2 p=vec2(dot(P,T),dot(P,B));float z=max(dot(P,N),0.);vec3 dl=normalize(N+g.x*T+g.y*B),dw=normalize(N+g.z*T+g.w*B);
	vec3 Lb=L*max(z+dot(g.xy,p),.10);bagna=Lb+W*max(z+dot(g.zw,p),.10);lucida=lustro(L,dl,P,V,ro)+lustro(W,dw,P,V,ro);
#else
	vec3 L=abitua(cv.rgb*cv.rgb*4.*luci.rgb),W=cv.a*cv.a*4.*luci.a*finestre();float r=clamp(1.+(P.y-N.y)*.8+dot(P-N,vec3(.35,0.,.25)),.35,1.7);vec3 dl=normalize(N+vec3(0.,.9,0.)),Lb=L*r;
	bagna=Lb+W*r;lucida=lustro(L+W,dl,P,V,ro)*.5;
#endif
	float a=mezza(ombra_a,dl,N),b=mezza(ombra_b,dl,N)*(1.-a);ka=Lb*a;kb=Lb*b;bagna=max(bagna-ka-kb,vec3(0.));
}
#define LUCE(ro_) vec3 ka_,kb_;luce_qui(COLOR,Nm,Pm,Vm,ro_,TIME,Lq,Sq,ka_,kb_);k_a=ka_;k_b=kb_;
void light(){
	// le lampade d'ombra non aggiungono luce: rimettono quella cotta, tranne dove una persona la ferma. Le altre (incantesimi, Lux) illuminano come sempre
	if(SPECULAR_AMOUNT<.002){DIFFUSE_LIGHT+=(LIGHT_COLOR.r>LIGHT_COLOR.g?k_a:k_b)*ATTENUATION;}
	else{float nl=clamp(dot(NORMAL,LIGHT),0.,1.);DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*nl/PI;vec3 h=normalize(LIGHT+VIEW);float nh=clamp(dot(NORMAL,h),0.,1.),a=max(ROUGHNESS*ROUGHNESS,.02),a2=a*a,q=nh*nh*(a2-1.)+1.;SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*mix(vec3(.04),ALBEDO,METALLIC)*(a2/(PI*q*q))*.25/(ROUGHNESS+.4)*SPECULAR_AMOUNT*nl;}
}
