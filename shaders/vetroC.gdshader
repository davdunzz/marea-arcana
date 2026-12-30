shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Finestre di casa: lastrine soffiate legate a piombo, stanza buia dietro, luce calda la sera.
global uniform float notte;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
varying flat float tipo;varying vec3 wp;
float h1(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5);}
void vertex(){tipo=UV2.x;wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 u=UV;vec2 q=tipo<.5?vec2(u.x/.125,u.y/.165):vec2(u.x/.15+u.y/.21,u.x/.15-u.y/.21);vec2 c=floor(q),f=fract(q);
	vec2 e=min(f,1.-f)*(tipo<.5?vec2(.125,.165):vec2(.105));float px=fwidth(u.x)+fwidth(u.y);float w=max(.0055,px*.45);float pb=1.-smoothstep(w*.6,w*1.3,min(e.x,e.y));pb*=min(1.,.0055/w*1.6);
	float r=h1(c+floor(COLOR.a*97.)),r2=h1(c*1.7+3.);
	// ogni lastrina pende un poco per conto suo: i riflessi si spezzano
	vec2 pe=(vec2(r,r2)-.5)*.16+(texture(rumore,u*1.7+c*.37).rg-.5)*.10+(f-.5)*vec2(.05,.05);
	NORMAL=normalize(NORMAL+(TANGENT*pe.x+BINORMAL*pe.y)*(1.-pb));
	vec3 v=mix(vec3(.030,.040,.036),vec3(.060,.070,.050),r2);v+=vec3(.04,.035,.022)*smoothstep(.45,.8,texture(rumore,u*.6+COLOR.a*7.).r);
	ALBEDO=mix(v,vec3(.10,.10,.105),pb);ROUGHNESS=mix(.07+.10*r,.55,pb);METALLIC=pb*.6;SPECULAR=mix(.72,.5,pb);
	float ac=step(.34,h1(vec2(COLOR.a*31.,floor(wp.x/9.)+floor(wp.z/9.)*3.)));vec2 g=vec2(u.x*1.1,u.y*.8);
	float li=ac*smoothstep(.15,.7,notte)*(.85+.15*sin(TIME*(2.+COLOR.a*2.)+COLOR.a*40.));// il lume sta in basso, da qualche parte nella stanza: vicino a lui la lastra e' piu' chiara
	vec2 lu=u-vec2(.30+.5*h1(vec2(COLOR.a*17.,3.)),.62);float vi=exp(-dot(lu,lu)*2.2);
	EMISSION=mix(vec3(1.,.44,.13),vec3(1.,.58,.23),r)*li*(1.-pb)*(1.5+1.1*texture(rumore,g*.35+COLOR.a*3.).r+2.2*vi)*(.75+.5*r2);
}
