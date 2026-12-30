// luce precalcolata nei vertici: rgb = candele e fuochi, a = finestre (cambia con l'ora)
global uniform float notte;
// un punto solo con un numero senza senso, visto dalla sonda dei riflessi, si spande e rende neri i pavimenti, le porte e le persone di tutta la stanza
bool rotto(vec3 v){uvec3 b=floatBitsToUint(v)&uvec3(0x7fffffffu);return b.x>=0x7f800000u||b.y>=0x7f800000u||b.z>=0x7f800000u;}
vec3 sano(vec3 v){return rotto(v)?vec3(0.):clamp(v,vec3(0.),vec3(60.));}
instance uniform vec4 luci=vec4(1.);
vec3 luce_cotta(vec4 c){vec3 a=c.rgb*c.rgb*4.*luci.rgb;float f=c.a*c.a*4.*luci.a;vec3 L=a+f*mix(vec3(1.12,1.05,.95),vec3(.10,.16,.34),smoothstep(.1,.8,notte));return L*mix(.42,1.06,smoothstep(.0,.85,dot(L,vec3(.33))));}
// n2: normale della tessitura; il rilievo si vede anche senza una lampada vera, e le superfici lisce rimandano un poco della luce della stanza
vec3 illumina(vec3 c,vec4 cv,vec2 n2,float ro,vec3 N,vec3 V){vec3 L=luce_cotta(cv);float ril=clamp(1.+n2.y*.85+n2.x*.45,.35,1.75);float fr=pow(1.-clamp(abs(dot(N,V)),0.,1.),4.);return c*L*ril+L*(.012+.30*fr)*smoothstep(.75,.15,ro);}
