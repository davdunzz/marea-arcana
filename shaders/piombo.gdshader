// finestre: vetri a piombo (giorno, tramonto, notte con la luna e la neve sul davanzale) e rosone colorato
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
global uniform float notte;
global uniform vec4 colore_sole : source_color;
uniform int rosa=0;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
float h(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5);}
void fragment(){vec2 u=UV;vec3 c;float pb;float n=smoothstep(.1,.75,notte);
	if(rosa==1){vec2 p=(u-.5)*2.;float r=length(p),a=atan(p.y,p.x)/6.28318+.5;float an=floor(r*5.);float k=an<1.?6.:(an<3.?12.:24.);float s=a*k+an*.5;float v=h(vec2(floor(s),an));c=v<.26?vec3(.06,.20,1.):(v<.46?vec3(1.,.08,.12):(v<.66?vec3(1.,.62,.08):(v<.82?vec3(.05,.75,.42):vec3(.55,.18,1.))));c*=.65+.7*texture(rumore,u*3.).r;
		float e=min(abs(fract(s)-.0),1.-fract(s))*r*6.283/k;pb=smoothstep(.006,.016,e)*smoothstep(.02,.07,min(fract(r*5.),1.-fract(r*5.)));c*=mix(1.5,.55,n);}
	else if(rosa==2){vec2 p=vec2((u.x-.5)*2.,u.y*7.);float bo=step(.80,abs(p.x));vec2 g=vec2(p.x*1.25,fract(p.y)*2.-1.);float an=atan(g.y,g.x)/6.28318+.5,r=length(g);float riga=floor(p.y);float v;float e;
		if(bo>.5){float k=floor(p.y*3.);v=h(vec2(k,sign(p.x)*3.));e=min(fract(p.y*3.),1.-fract(p.y*3.))*.33;e=min(e,min(abs(abs(p.x)-.80),1.-abs(p.x))*1.2);}
		else if(r<.82){float an2=r<.34?1.:8.;v=h(vec2(floor(an*an2+riga*.5),riga+an2*7.));e=min(abs(r-.34),abs(r-.82));if(r>=.34){float s=fract(an*8.+riga*.5);e=min(e,min(s,1.-s)*r*.785);}}
		else{vec2 q=vec2(p.x*3.+p.y*3.,p.x*3.-p.y*3.);v=h(floor(q)+3.);vec2 f=fract(q);e=min(min(f.x,1.-f.x),min(f.y,1.-f.y))*.24;e=min(e,abs(r-.82));}
		c=v<.22?vec3(.08,.22,1.):(v<.42?vec3(1.,.10,.12):(v<.62?vec3(1.,.66,.10):(v<.78?vec3(.06,.70,.40):(v<.9?vec3(.95,.90,.75):vec3(.50,.20,1.)))));c*=.6+.8*texture(rumore,u*vec2(1.,2.5)).r;pb=smoothstep(.010,.032,e);c*=mix(1.45,.42,n);}
	else{vec2 p=u*vec2(4.,9.);vec2 q=vec2(p.x+p.y,p.x-p.y);vec2 f=fract(q)-.5;pb=smoothstep(.02,.055,.5-max(abs(f.x),abs(f.y)));float v=h(floor(q));float nu=texture(rumore,u*vec2(.8,.5)+vec2(TIME*.003,0.)).r;
		vec3 gi=mix(vec3(.95,.90,.80),vec3(.55,.72,.95),clamp(1.-u.y*1.1,0.,1.))*(.85+.35*nu);gi=mix(gi,colore_sole.rgb*1.1,.35);vec3 no=mix(vec3(.10,.14,.30),vec3(.02,.04,.12),clamp(1.-u.y,0.,1.));float lu=smoothstep(.16,.13,length((u-vec2(.66,.30))*vec2(1.,2.2)));no+=vec3(.75,.85,1.)*lu*1.3+vec3(.16,.22,.42)*exp(-length((u-vec2(.66,.30))*vec2(1.,2.2))*5.);
		c=mix(gi*1.25,no,n)*(.82+.30*v)+vec3(.9,.95,1.)*pow(max(0.,1.-abs(f.x+f.y+.3)),18.)*.10;float neve=smoothstep(.02,-.02,(1.-u.y)-.035-.03*sin(u.x*9.+1.)-.02*sin(u.x*23.));c=mix(c,mix(vec3(.95,.97,1.),vec3(.28,.34,.52),n),neve);}
	ALBEDO=mix(vec3(.015),c,pb);}
