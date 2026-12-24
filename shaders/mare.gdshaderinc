// onde: le stesse formule sono in game/mare.gd per il galleggiamento
global uniform float onde;
global uniform float orologio;
const vec4 W[6]={vec4(.86,.51,.062,.52),vec4(-.35,.94,.095,.33),vec4(.98,-.17,.151,.20),vec4(-.77,-.64,.235,.115),vec4(.29,-.96,.37,.066),vec4(.62,.78,.58,.038)}; // dir.xy, k, ampiezza
float onda(vec2 p,int n,out vec2 g){float h=0.;g=vec2(0.);for(int i=0;i<n;i++){float k=W[i].z,f=dot(W[i].xy,p)*k-orologio*sqrt(9.8*k)*.82+float(i)*1.7;float e=exp(1.35*(sin(f)-1.));h+=W[i].w*(e*2.-.62);g+=W[i].xy*(W[i].w*2.*e*1.35*cos(f)*k);}return h;}
