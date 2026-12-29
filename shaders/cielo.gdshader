shader_type sky;
render_mode use_quarter_res_pass;
// L'aria si calcola a un quarto di risoluzione (e' liscia); le nuvole arrivano gia' dipinte da nubi.gdshader, qui si aggiunge solo il dettaglio dei bordi.
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform sampler2D nubi : filter_linear, repeat_enable;
uniform sampler2D luna : source_color, filter_linear_mipmap;
uniform vec4 nubi_ab=vec4(0.,0.,0.,0.);   // fascia vecchia, fascia nuova, eta' in secondi delle due
uniform float nubi_f=1.;
#include "res://shaders/aria.gdshaderinc"
vec4 fascia(vec3 d,float r,float eta){vec3 P=d/max(d.y,.015)*2400.+vec3(7.,0.,3.)*eta;P=normalize(P);float H=float(textureSize(nubi,0).y)/3.;float v=clamp(sqrt(asin(clamp(P.y,0.,1.))/1.5707963),.5/H,1.-.5/H);return texture(nubi,vec2(atan(P.z,P.x)/6.2831853+.5,(r+v)/3.));}
vec4 nuvole(vec3 d){if(d.y<.004)return vec4(0.);return mix(fascia(d,nubi_ab.x,nubi_ab.z),fascia(d,nubi_ab.y,nubi_ab.w),nubi_f);}
void sky(){
	vec3 d=EYEDIR;float s=dir_sole.y;
	if(AT_CUBEMAP_PASS){
		vec3 c=gradiente(d,s,6);vec4 n=nuvole(d);c=c*(1.-n.a)+n.rgb;c+=exp(-spess(200.,max(s,-.02)))*pow(max(dot(d,dir_sole),0.),180.)*4.*step(-.02,s)*(1.-tempesta)*(1.-n.a);
		if(d.y<0.)c=mix(c,c*vec3(.30,.32,.27),smoothstep(0.,-.25,d.y));COLOR=c;}
	else if(AT_QUARTER_RES_PASS){COLOR=gradiente(d,s,14);}
	else{
		vec3 c=QUARTER_RES_COLOR.rgb;
		float nt=(1.-smoothstep(-.14,.06,s))*(1.-tempesta*.97);
		if(nt>.01&&d.y>-.05){vec3 q=d*190.;vec3 i=floor(q);float r=h3(i);if(r>.9945){vec3 f=fract(q)-.5;float b=smoothstep(.42,0.,length(f))*(.35+.65*fract(r*913.))*(.75+.25*sin(t*2.6+r*900.));c+=mix(vec3(.75,.85,1.),vec3(1.,.85,.65),fract(r*77.))*b*2.4*nt;}
			// via lattea: il rumore corre lungo la fascia, non in verticale, e al centro ha una vena di polvere
			vec3 ax=normalize(vec3(.35,.25,.9)),bx=normalize(cross(ax,vec3(0.,1.,0.))),by=cross(ax,bx);float da=dot(d,ax);vec2 mu=vec2(atan(dot(d,bx),dot(d,by))/6.2832,da);
			float m1=texture(rumore,mu*vec2(2.,.55)).r,m3=texture(rumore,mu*vec2(7.,2.1)+.3).r,m4=texture(rumore,mu*vec2(23.,6.4)+.6).r;float mn=m1*.5+m3*.32+m4*.18;float ml=exp(-q2_((da+(m1-.5)*.16)*3.9));
			float ve=exp(-q2_((da+(m3-.5)*.22)*13.))*smoothstep(.34,.62,m3*.6+m1*.4);c+=mix(vec3(.050,.066,.122),vec3(.115,.098,.125),smoothstep(.45,.75,mn))*ml*(.12+1.75*smoothstep(.30,.80,mn))*(1.-ve*.8)*nt;
			vec3 q2=d*330.;vec3 i2=floor(q2);float r2=h3(i2+7.);if(r2>.9975-ml*.012){vec3 f2=fract(q2)-.5;c+=vec3(.55,.62,.8)*smoothstep(.40,0.,length(f2))*.30*fract(r2*517.)*nt;}}
		// luna grande e luna piccola
		float lm=dot(d,dir_luna);if(lm>.9990){vec3 ux=normalize(cross(dir_luna,vec3(0.,1.,0.)));vec3 uy=cross(ux,dir_luna);vec2 m=vec2(dot(d,ux),dot(d,uy))/.034;float r=length(m);if(r<1.){vec3 lu=texture(luna,vec2(.5+m.x*.5,.5-m.y*.5)).rgb;lu*=lu;float bo=smoothstep(1.,.965,r);c=mix(c+lu*vec3(.34,.33,.30)*bo*(1.-tempesta),mix(c,lu*vec3(2.6,2.45,2.15)+.02,bo),nt);}
			c+=vec3(.30,.33,.42)*exp(-max(r-1.,0.)*3.2)*step(1.,r)*.10*nt;}
		c+=vec3(.10,.115,.16)*pow(max(lm,0.),900.)*nt*.35;
		vec3 l2=normalize(dir_luna+vec3(.32,.12,.1));float m2=dot(d,l2);if(m2>.99985)c=mix(c,vec3(.55,.75,1.)*1.4,smoothstep(.99985,.99990,m2)*mix(.15,1.,nt));
		c+=vec3(.35,.42,.6)*pow(max(lm,0.),260.)*.35*nt;
		float sd=clamp(dot(d,dir_sole),0.,.999999);vec3 ts=exp(-spess(200.,max(s,-.03)))*potenza;
		c+=ts*(smoothstep(.999945,.999968,sd)*46.+pow(sd,1500.)*2.2+pow(sd,160.)*.10)*smoothstep(-.06,.0,s)*(1.-tempesta*.95);
		// l'aurora: ogni punto a terra accende una colonna di luce; le colonne si sommano lungo lo sguardo e diventano tende, coi raggi e l'orlo netto in basso
		if(aurora>.01&&d.y>.02){vec3 ac=vec3(0.);float gi=fract(52.9829189*fract(dot(floor(FRAGCOORD.xy),vec2(.06711056,.00583715)))+t*9.7);
			for(int i=0;i<20;i++){float f=(float(i)+gi)/20.;vec2 u=d.xz/(d.y+.12)*(1.+f*.46);float w=texture(rumore,u*vec2(.035,.10)+vec2(t*.0016,0.)).r;float b=exp(-abs(w-.5)*40.);
				if(b>.02){float ra=texture(rumore,u*vec2(.62,.95)+vec2(-t*.0045,t*.0021)).r;ac+=mix(vec3(.08,.95,.50),vec3(.52,.20,.95),smoothstep(.12,.85,f))*b*exp(-f*2.6)*smoothstep(0.,.09,f)*(.30+1.9*smoothstep(.36,.74,ra));}}
			c+=ac*.062*aurora*nt*smoothstep(.02,.25,d.y)*smoothstep(.95,.4,d.y);}
		// velature altissime: ghiaccio sottile, solo un graffio di bianco
		if(d.y>.03){vec2 u=d.xz/(d.y+.10);float r1=texture(rumore,u*vec2(.021,.058)+vec2(t*.00016,0.)).r,r2=texture(rumore,u*vec2(.09,.31)+r1*.12).r,r5=texture(rumore,u*vec2(.31,1.35)+r2*.2).r;float ci=smoothstep(.50,.86,r1*.72+r2*.40)*(.62+.76*r5)*.42*smoothstep(.03,.25,d.y)*(1.-tempesta);
			vec3 lc=mix(vec3(.05,.065,.11)*.35,exp(-spess(9000.,max(s,-.03)))*potenza*(.30+1.1*pow(max(dot(d,dir_sole),0.),7.)),smoothstep(-.10,.05,s));c=mix(c,c*.55+lc,ci);}
		// le nuvole: un'increspatura piu' fine del panorama rende vivi i bordi
		vec2 un=d.xz/(d.y+.16);vec2 w1=vec2(texture(rumore,un*1.9+t*.0011).r,texture(rumore,un*1.9+.5-t*.0009).r)-.5,w2=vec2(texture(rumore,un*6.1+.2).r,texture(rumore,un*6.1+.7).r)-.5;
		vec4 n=nuvole(normalize(d+vec3(w1.x+w2.x*.5,(w1.y+w2.y*.5)*.6,w1.y-w2.x*.4)*.0085));
		if(n.a>.002){float er=clamp(n.a-(1.-n.a)*n.a*4.*(.5+w1.x*1.2+w2.y*1.1)*.34,0.,1.);n*=er/n.a;c=c*(1.-n.a)+n.rgb;}
		COLOR=c;
		if(d.y<0.)COLOR=mix(COLOR,gradiente(vec3(d.x,0.,d.z),s,6)*.95,smoothstep(0.,-.02,d.y));
	}
}
