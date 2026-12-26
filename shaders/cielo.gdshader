shader_type sky;
render_mode use_quarter_res_pass;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float copertura=.42;
uniform float tempesta=0.;
uniform float t=0.;
uniform float aurora=0.;
uniform float fosco=0.;               // 1: niente colori dell'alba
uniform vec3 dir_sole=vec3(.3,.6,.4);
uniform vec3 dir_luna=vec3(-.3,.6,-.4);
float q2_(float x){return x*x;}      // pow() con base negativa su certe schede video da' nero
float h3(vec3 p){p=fract(p*vec3(443.897,441.423,437.195));p+=dot(p,p.yzx+19.19);return fract((p.x+p.y)*p.z);}
vec3 gradiente(vec3 d,float s){
	float y=max(d.y,0.);float gi=smoothstep(-.12,.22,s),tr=exp(-q2_(s*5.2-.12))*(1.-fosco);
	vec3 zen=mix(vec3(.0045,.009,.026),vec3(.105,.285,.66),gi),ori=mix(vec3(.018,.032,.065),vec3(.56,.74,.90),gi);
	float vs=dot(normalize(vec3(d.x,0.,d.z)+1e-4),normalize(vec3(dir_sole.x,0.,dir_sole.z)+1e-4))*.5+.5;
	ori=mix(ori,mix(vec3(.62,.30,.36),vec3(1.25,.52,.16),pow(vs,2.)),tr*.85);zen=mix(zen,vec3(.17,.17,.38),tr*.55);
	vec3 c=mix(ori,zen,1.-exp(-y*mix(3.6,2.6,tr)));
	vec3 st=mix(vec3(.006,.009,.014),vec3(.20,.235,.27),gi)*mix(vec3(1.),vec3(.62,.92,1.42),fosco);return mix(c,mix(st*1.25,st*.7,y),tempesta*.92);
}
vec4 nuvole(vec3 d,vec3 cielo,float s,int passi){
	if(d.y<.015)return vec4(0.);
	vec4 a=vec4(0.);float cop=mix(copertura,.86,smoothstep(.05,.5,tempesta));float gi=smoothstep(-.12,.2,s),tr=exp(-q2_(s*5.2-.12))*(1.-fosco);
	vec3 lu=mix(vec3(.05,.065,.11),vec3(1.12,1.07,1.),gi);lu=mix(lu,vec3(1.35,.70,.42),tr*.85);vec3 om=mix(vec3(.014,.02,.038),vec3(.42,.51,.66),gi);om=mix(om,vec3(.36,.24,.38),tr*.7);
	lu=mix(lu,vec3(.30,.33,.37)*mix(.12,1.,gi),tempesta*.85);om=mix(om,vec3(.085,.10,.125)*mix(.15,1.,gi),tempesta*.9);lu*=mix(vec3(1.),vec3(.66,.90,1.22),fosco);om*=mix(vec3(1.),vec3(.60,.86,1.25),fosco);
	float pe=.55*pow(max(dot(d,dir_sole),0.),6.)*(1.-tempesta);
	for(int i=0;i<passi;i++){float f=float(i)/float(passi);float alt_=mix(1.,1.24,f);vec2 u=d.xz/(d.y+.085)*alt_;
		vec2 b=u*.052+vec2(t*.0011,t*.0005);float n=texture(rumore,b).r*.62+texture(rumore,b*3.1+t*.0009).r*.26+texture(rumore,b*8.3-t*.0012).r*.12;
		float prof=1.-abs(f*2.-.8)*.55;float de=smoothstep(1.-cop,1.-cop+.24,n*prof+.06);
		if(de>.01){vec2 v=b+dir_sole.xz*.012;float n2=texture(rumore,v).r*.68+texture(rumore,v*3.1+t*.0009).r*.32;float il=clamp(.55+(n-n2)*3.2+f*.42,0.,1.);
			vec3 c=mix(om,lu,il)+lu*pe*(1.-de);float al=de*(1.-a.a)*(passi>5?.30:.7);a.rgb+=c*al;a.a+=al;}
		if(a.a>.97)break;}
	float oz=smoothstep(.015,.16,d.y);return a*oz;
}
void sky(){
	vec3 d=EYEDIR;float s=dir_sole.y;vec3 c=gradiente(d,s);
	if(AT_CUBEMAP_PASS){vec4 n=nuvole(d,c,s,4);c=c*(1.-n.a)+n.rgb;c+=vec3(1.,.8,.5)*pow(max(dot(d,dir_sole),0.),180.)*3.*step(0.,s)*(1.-tempesta);if(d.y<0.)c=mix(c,c*vec3(.35,.45,.45),smoothstep(0.,-.25,d.y));COLOR=c;}
	else if(AT_QUARTER_RES_PASS){vec4 n=nuvole(d,c,s,13);COLOR=n.rgb;ALPHA=n.a;}
	else{
		float nt=(1.-smoothstep(-.14,.06,s))*(1.-tempesta*.97);
		if(nt>.01&&d.y>-.05){vec3 q=d*190.;vec3 i=floor(q);float r=h3(i);if(r>.9945){vec3 f=fract(q)-.5;float b=smoothstep(.42,0.,length(f))*(.35+.65*fract(r*913.))*(.75+.25*sin(t*2.6+r*900.));c+=mix(vec3(.75,.85,1.),vec3(1.,.85,.65),fract(r*77.))*b*2.4*nt;}
			// via lattea: il rumore corre lungo la fascia, non in verticale, e al centro ha una vena di polvere
			vec3 ax=normalize(vec3(.35,.25,.9)),bx=normalize(cross(ax,vec3(0.,1.,0.))),by=cross(ax,bx);float da=dot(d,ax);vec2 mu=vec2(atan(dot(d,bx),dot(d,by))/6.2832,da);
			float m1=texture(rumore,mu*vec2(2.,.55)).r,m3=texture(rumore,mu*vec2(7.,2.1)+.3).r,m4=texture(rumore,mu*vec2(23.,6.4)+.6).r;float mn=m1*.5+m3*.32+m4*.18;float ml=exp(-q2_((da+(m1-.5)*.16)*3.9));
			float ve=exp(-q2_((da+(m3-.5)*.22)*13.))*smoothstep(.34,.62,m3*.6+m1*.4);c+=mix(vec3(.050,.066,.122),vec3(.115,.098,.125),smoothstep(.45,.75,mn))*ml*(.12+1.75*smoothstep(.30,.80,mn))*(1.-ve*.8)*nt;
			vec3 q2=d*330.;vec3 i2=floor(q2);float r2=h3(i2+7.);if(r2>.9975-ml*.012){vec3 f2=fract(q2)-.5;c+=vec3(.55,.62,.8)*smoothstep(.40,0.,length(f2))*.30*fract(r2*517.)*nt;}}
		// luna grande e luna piccola
		float lm=dot(d,dir_luna);if(lm>.9985){vec3 ux=normalize(cross(dir_luna,vec3(0.,1.,0.)));vec3 uy=cross(ux,dir_luna);vec2 m=vec2(dot(d,ux),dot(d,uy))/.0525;float r=length(m);if(r<1.){float cr=texture(rumore,m*.16+.3).r;c=mix(c,vec3(.95,.93,.86)*(.6+cr*.62)*1.5,smoothstep(1.,.93,r)*mix(.35,1.,nt));}}
		vec3 l2=normalize(dir_luna+vec3(.32,.12,.1));float m2=dot(d,l2);if(m2>.99985)c=mix(c,vec3(.55,.75,1.)*1.4,smoothstep(.99985,.99990,m2)*mix(.3,1.,nt));
		c+=vec3(.35,.42,.6)*pow(max(lm,0.),260.)*.35*nt;
		float sd=clamp(dot(d,dir_sole),0.,.99999);vec3 sc=mix(vec3(1.4,.55,.18),vec3(1.3,1.15,.92),smoothstep(0.,.3,s));
		c+=sc*(pow(sd,2400.)*26.+pow(sd,90.)*.28+pow(sd,10.)*.11)*smoothstep(-.08,.02,s)*(1.-tempesta*.95);
		if(aurora>.01&&d.y>.02){float a=0.;vec3 ac=vec3(0.);for(int i=0;i<5;i++){float f=float(i)/5.;vec2 u=d.xz/(d.y+.12)*(1.+f*.18);float w=texture(rumore,u*vec2(.035,.10)+vec2(t*.0016,0.)).r;float b=exp(-abs(w-.5)*46.);ac+=mix(vec3(.10,.95,.55),vec3(.45,.25,.95),f)*b*(1.-f*.6);}c+=ac*.17*aurora*nt*smoothstep(.02,.25,d.y)*smoothstep(.95,.4,d.y);}
		vec4 n=QUARTER_RES_COLOR;c=c*(1.-n.a)+n.rgb;
		if(d.y<0.)c=mix(c,gradiente(vec3(d.x,0.,d.z),s)*.9,1.);
		COLOR=c;
	}
}
