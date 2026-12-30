shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
// La luce che entra dalle finestre della scuola: fette sottili di pulviscolo, e la macchia chiara dove tocca terra. UV2.x: 0 fetta, 1 macchia, 2 macchia di vetrata; UV2.y: un numero a sorte
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
global uniform float notte;
global uniform float bagnato;
global uniform float orologio;
void fragment(){
	float k=smoothstep(.2,.8,notte);vec3 c=mix(vec3(1.,.86,.64),vec3(.34,.48,.95),k);
	float f=mix(.72-bagnato*.54,.24*(1.-bagnato*.6),k)*(1.-.8*exp(-pow((notte-.5)/.22,2.)));      // sole di giorno, luna di notte, al crepuscolo quasi niente
	if(UV2.x<.5){
		float b=smoothstep(0.,.26,UV.x)*smoothstep(1.,.74,UV.x),l=smoothstep(0.,.14,UV.y)*pow(1.-UV.y,.75);
		float n=texture(rumore,vec2(UV.x*.35+UV2.y,UV.y*.24-orologio*.006)).r*.6+texture(rumore,vec2(UV.x*1.1-orologio*.011,UV.y*.75+UV2.y)).r*.4;
		ALBEDO=c*b*l*mix(.25,1.45,smoothstep(.25,.75,n))*smoothstep(.04,.40,abs(dot(normalize(NORMAL),VIEW)))*smoothstep(.4,2.2,length(VERTEX))*f*.075;
	}else{
		vec2 p=UV*2.-1.;float m=smoothstep(1.,.78,abs(p.x))*smoothstep(-1.,-.88,p.y)*smoothstep(1.,.70,p.y+p.x*p.x*.55);
		vec2 g=abs(fract(vec2(p.x*2.+p.y*3.,p.x*2.-p.y*3.))-.5);m*=mix(.55,1.,smoothstep(.40,.30,max(g.x,g.y)));
		if(UV2.x>1.5){vec2 q=floor(vec2(p.x*2.5+p.y*3.,p.x*2.5-p.y*3.));float h=fract(sin(dot(q,vec2(12.98,78.23))+UV2.y*9.)*43758.5);c*=mix(vec3(1.),.62+.62*cos(6.283*(h+vec3(0.,.33,.67))),.65);}
		ALBEDO=c*m*f*.30;
	}
}
