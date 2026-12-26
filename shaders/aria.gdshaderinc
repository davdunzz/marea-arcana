// Aria vera: diffusione di Rayleigh, Mie e ozono. La usano il cielo e il pittore di nuvole.
uniform float copertura=.42;
uniform float tempesta=0.;
uniform float t=0.;
uniform float aurora=0.;
uniform float fosco=0.;               // 1: niente colori dell'alba
uniform float potenza=2.5;            // la forza del sole fuori dall'aria
uniform vec3 dir_sole=vec3(.3,.6,.4);
uniform vec3 dir_luna=vec3(-.3,.6,-.4);
const vec3 BR=vec3(5.802e-6,13.558e-6,33.1e-6);const float BM=7.5e-6;const vec3 BO=vec3(.650e-6,1.881e-6,.085e-6);const float RT=6371000.;
float q2_(float x){return x*x;}      // pow() con base negativa su certe schede video da' nero
float h3(vec3 p){p=fract(p*vec3(443.897,441.423,437.195));p+=dot(p,p.yzx+19.19);return fract((p.x+p.y)*p.z);}
float chap(float X,float c){float k=sqrt(1.5707963*X);if(c>=0.)return k/((k-1.)*c+1.);float x0=sqrt(max(1.-c*c,0.))*X;return 2.*sqrt(1.5707963*x0)*exp(min(X-x0,60.))-k/((k-1.)*-c+1.);}
vec3 spess(float h,float c){float r=exp(-h/8000.)*8000.*chap((RT+h)/8000.,c),m=exp(-h/1200.)*1200.*chap((RT+h)/1200.,c);float o=max(0.,1.-abs(h-25000.)/15000.);return BR*r+vec3(BM*1.1)*m+BO*(15000.*min(1./max(c+.06,.05),12.)*(h<25000.?1.:o));}
vec3 aria(vec3 d,vec3 s,int n){
	d.y=max(d.y,.004);d=normalize(d);float b=RT*d.y,tm=-b+sqrt(b*b+2.*RT*100000.+10000000000.);float mu=dot(d,s);
	float pr=.0596831*(1.+mu*mu),g=.78,pm=.1193662*((1.-g*g)*(1.+mu*mu))/((2.+g*g)*pow(max(1.+g*g-2.*g*mu,1.0e-4),1.5));
	vec3 L=vec3(0.),od=vec3(0.);float t0=0.;
	for(int i=0;i<n;i++){float f=float(i+1)/float(n);float t1=tm*f*f*f,dt=t1-t0,tt=(t0+t1)*.5;t0=t1;float h=max(sqrt(RT*RT+tt*tt+2.*RT*tt*d.y)-RT,0.);
		float r=exp(-h/8000.)*dt,m=exp(-h/1200.)*dt,o=max(0.,1.-abs(h-25000.)/15000.)*dt;vec3 e=BR*r+vec3(BM*1.1)*m+BO*o;od+=e*.5;
		float cs=(RT*s.y+tt*mu)/(RT+h);vec3 ts=exp(-spess(h,cs));vec3 tv=exp(-od);
		L+=tv*(ts*(BR*r*pr+BM*m*pm)+exp(-spess(h,max(cs,.02))*.32)*smoothstep(-.20,.10,cs)*(BR*r+vec3(BM)*m)*.0302);od+=e*.5;}
	return L*potenza*3.14159;
}
vec3 notturno(vec3 d){float y=max(d.y,0.);return mix(vec3(.018,.032,.065),vec3(.0045,.009,.026),1.-exp(-y*3.6));}
vec3 gradiente(vec3 d,float s,int n){
	float y=max(d.y,0.);float gi=smoothstep(-.12,.22,s);vec3 a=aria(d,dir_sole,n);a=mix(a,vec3(dot(a,vec3(.33)))*vec3(.62,.85,1.25),fosco*.85);
	vec3 c=a+notturno(d)*(1.-gi);
	vec3 st=mix(vec3(.006,.009,.014),vec3(.22,.25,.285),gi)*mix(vec3(1.),vec3(.62,.92,1.42),fosco);return mix(c,mix(st*1.25,st*.7,y),tempesta*.92);
}
