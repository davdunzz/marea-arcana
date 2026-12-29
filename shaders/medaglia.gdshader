shader_type canvas_item;
// una medaglia coniata: bordo zigrinato, segno in rilievo, metallo che riflette
uniform sampler2D segni:filter_linear_mipmap,repeat_disable;
uniform vec2 cella=vec2(0.);
uniform int metallo=0;
uniform float acceso=1.;
uniform float lampo=-1.;
float alt(vec2 p){
	float r=length(p);float h=.55*smoothstep(.76,.81,r)*(1.-smoothstep(.90,.96,r));
	float a=atan(p.y,p.x);float g=length(vec2(r-.70,(fract(a*36./6.2831853)-.5)*.122));h+=.22*smoothstep(.030,.012,g);
	vec2 q=p*.86*.5/.60+.5;if(q.x>.02&&q.x<.98&&q.y>.02&&q.y<.98)h+=.62*textureLod(segni,(cella+q)/vec2(6.,7.),1.2).a;
	return h-.10*(1.-r*r);
}
void fragment(){
	vec2 p=UV*2.-1.;float r=length(p);float an=atan(p.y,p.x);float R=.955+.012*cos(an*56.);float e=.018;
	vec3 n=normalize(vec3((alt(p-vec2(e,0.))-alt(p+vec2(e,0.)))*1.5,(alt(p-vec2(0.,e))-alt(p+vec2(0.,e)))*1.5,.16*2.));
	vec3 base=metallo==0?vec3(.72,.42,.22):(metallo==1?vec3(.74,.78,.84):(metallo==2?vec3(1.,.76,.30):vec3(.90,.88,.96)));
	vec3 l=normalize(vec3(-.5,-.75,.65));float d=clamp(dot(n,l),0.,1.);vec3 h=normalize(l+vec3(0.,0.,1.));float s=pow(clamp(dot(n,h),0.,1.),26.);
	float cielo=.5-.5*n.y;float banda=smoothstep(.0,.25,abs(sin((p.x+p.y*.6+n.x*.7)*3.1+.6)));
	vec3 c=base*(.16+.62*d+.26*cielo)*mix(.86,1.10,banda)+mix(base,vec3(1.),.6)*s*.85;
	if(metallo==3){c=mix(c,(.5+.5*cos(6.2831853*(vec3(.0,.33,.67)+dot(n.xy,vec2(.5,.7))+r*.55)))*.9,.30);}
	c*=mix(.62,1.,smoothstep(1.0,.80,r));
	vec3 spento=vec3(.10,.125,.17)*(.55+.75*d)+vec3(.05,.07,.10)*s;c=mix(spento,c,acceso);
	if(lampo>=0.)c+=base*1.4*exp(-pow((p.x+p.y*.5-mix(-2.,2.,lampo))*4.5,2.));
	COLOR=vec4(c,smoothstep(R,R-.022,r)*COLOR.a);
}
