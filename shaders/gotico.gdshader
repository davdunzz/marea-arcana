shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Vetrate legate a piombo. UV in metri dal centro del davanzale; UV2.x: 0 fuori, 1 dentro, 2 rosone fuori, 3 rosone dentro; UV2.y larghezza (o diametro).
global uniform float notte;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
varying flat float tipo;varying flat float larg;varying vec3 wp;
float h1(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5);}
vec2 h2(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5);}
vec3 tinte(float v){return v<.30?vec3(.045,.13,.62):v<.50?vec3(.62,.035,.04):v<.66?vec3(.80,.42,.06):v<.80?vec3(.05,.36,.16):v<.90?vec3(.30,.07,.42):vec3(.78,.80,.70);}
// tessere irregolari: colore a sorte e distanza dal piombo
vec4 tessere(vec2 p,float k){p*=k;vec2 c=floor(p),f=fract(p);float a=9.,b=9.;vec2 id=c;for(int y=-1;y<=1;y++)for(int x=-1;x<=1;x++){vec2 g=vec2(float(x),float(y)),o=h2(c+g)*.76+.12;vec2 r=g+o-f;float d=dot(r,r);if(d<a){b=a;a=d;id=c+g;}else if(d<b)b=d;}
	return vec4(tinte(h1(id*1.31+.7)),(sqrt(b)-sqrt(a))/k);}
void vertex(){tipo=UV2.x;larg=UV2.y;wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 u=UV;vec3 c;float bo;float px=fwidth(u.x)+fwidth(u.y);
	if(tipo>1.5){float R=larg*.5,r=length(u)/R,a=atan(u.y,u.x)/6.28318*12.;float s=floor(a),an=r<.27?0.:r<.67?1.:2.;vec4 t=tessere(u+vec2(7.),5.);float v=h1(vec2(mod(s,2.),an));c=mix(tinte(an<.5?.70:an<1.5?mix(.1,.4,mod(s+12.,2.)):mix(.55,.2,mod(s+12.,2.))),t.rgb,.30);bo=t.w;bo=min(bo,abs(fract(a)-.5<0.?fract(a):1.-fract(a))*r*R*.52);}
	else{float w=larg*.5;vec2 q=vec2(mod(u.x+w,w)-w*.5,-u.y);if(larg<1.45)q.x=u.x;float me=min(w,larg)*.5;if(larg<1.45)me=w;
		// losanghe chiare, bordo colorato, un medaglione ogni metro e sei
		vec2 d=vec2(q.x/.17+q.y/.24,q.x/.17-q.y/.24);vec2 f=fract(d);float v=h1(floor(d));c=mix(vec3(.62,.68,.55),vec3(.80,.74,.50),v);if(v>.93)c=vec3(.80,.42,.08);bo=min(min(f.x,1.-f.x),min(f.y,1.-f.y))*.10;
		float lato=me-abs(q.x);if(lato<.13){float g=floor(q.y/.22);c=tinte(mod(g,2.)<.5?.1:.4);if(mod(g,5.)<.5)c=vec3(.80,.5,.1);bo=min(abs(lato-.13),min(fract(q.y/.22),1.-fract(q.y/.22))*.22);bo=min(bo,lato);}
		float my=mod(q.y-.75,1.65)-.55;vec2 m=vec2(q.x,my);float R=me*.74;float r=length(m);if(r<R){vec4 t=tessere(m+floor((q.y-.75)/1.65)*7.3+floor(wp.zx*.05)*3.,8.);c=t.rgb;bo=t.w;if(r>R*.80){float g=atan(m.y,m.x)*3.2;c=mod(floor(g),2.)<.5?vec3(.62,.035,.04):vec3(.80,.50,.08);bo=min(fract(g),1.-fract(g))*R*.3;bo=min(bo,abs(r-R*.80));}bo=min(bo,R-r);}else bo=min(bo,r-R);}
	float w=max(.0065,px*.40);float pb=(1.-smoothstep(w*.7,w*1.4,bo))*min(1.,.0085/w*1.5);
	float m1=texture(rumore,u*.9).r,m2=texture(rumore,u*4.3+.3).r;c*=.65+.75*m1*mix(.8,1.2,m2);
	bool dentro=mod(tipo+.01,2.)>.9;
	vec2 pe=(h2(floor(u*7.))-.5)*.10+(texture(rumore,u*2.1).rg-.5)*.14;NORMAL=normalize(NORMAL+(TANGENT*pe.x+BINORMAL*pe.y)*(1.-pb));
	float n=smoothstep(.1,.8,notte);
	// di giorno da dentro passa il cielo; di notte da fuori si vedono le candele della sala
	vec3 luce=dentro?mix(vec3(1.55,1.50,1.42),vec3(.06,.10,.24),n):vec3(1.25,.72,.34)*n*(.7+.6*m1);
	ALBEDO=mix(c*(dentro?.10:.16)+vec3(.012),vec3(.055),pb);ROUGHNESS=mix(.12+.12*m2,.6,pb);METALLIC=pb*.5;SPECULAR=.6;EMISSION=c*luce*(1.-pb);
}
