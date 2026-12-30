shader_type spatial;
render_mode specular_schlick_ggx;
// Occhio: l'iride sta in fondo, dietro la cornea che la ingrandisce e la sposta quando si guarda di lato; attorno il bianco con le venuzze, in ombra sotto le palpebre.
uniform sampler2D tex : filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec3 dentro : source_color=vec3(.42,.24,.12);
uniform vec3 fuori : source_color=vec3(.23,.13,.06);
uniform float pupilla=.37;
const float RI=.475;      // raggio dell'iride sul bulbo
varying vec3 pn;varying vec3 vl;varying vec3 ni;varying float ir;varying float oc;
#include "res://shaders/ambiente.gdshaderinc"
void vertex(){pn=VERTEX;vl=(inverse(MODEL_MATRIX)*vec4(CAMERA_POSITION_WORLD,1.)).xyz-VERTEX;}
void fragment(){
	vec3 p=normalize(pn),v=normalize(vl);float lr=length(p.xy)/RI;ir=(1.-smoothstep(.93,1.05,lr))*step(0.,p.z);
	vec3 n=normalize(p+vec3(p.xy*.55*ir,0.));vec3 rf=refract(-v,n,.75);float zi=sqrt(1.-RI*RI)-.035;vec2 i=(p.xy+rf.xy*max((p.z-zi)/max(-rf.z,.25),0.))/RI;float r=length(i);
	vec4 a=texture(tex,i*.5+.5);vec4 b=texture(tex,p.xy*.5+.5);
	vec3 c=mix(dentro,fuori,smoothstep(pupilla,.86,r));c=mix(c,vec3(.27,.14,.05)*(.5+dot(c,vec3(1.2))),(1.-smoothstep(pupilla,pupilla+.20,r))*.45);
	c*=mix(.38,1.75,a.r)*(1.-.62*a.g);c*=mix(1.,.16,smoothstep(.76,1.02,r));c*=smoothstep(pupilla-.035,pupilla+.03,r);
	vec3 s=vec3(.66,.60,.56)*mix(vec3(1.),vec3(.98,.80,.74),smoothstep(.50,1.,abs(p.x)));s=mix(s,vec3(.48,.13,.10),b.b*.42);s*=mix(.62,1.,smoothstep(.98,1.22,lr));
	// le palpebre fanno ombra: molta sopra, poca sotto e agli angoli
	float o=smoothstep(-.04,.50,p.y)*.84+smoothstep(-.32,-.75,p.y)*.40+smoothstep(.45,.95,abs(p.x))*.45;o=clamp(o,0.,.88);
	ALBEDO=mix(s*.60,c*.36,ir)*(1.-o*.84);ROUGHNESS=mix(.16,.045,ir);SPECULAR=mix(.38,.55,ir)*(1.-o*.7);oc=1.-o*.85;AO=oc;AO_LIGHT_AFFECT=.35;
	ni=normalize((VIEW_MATRIX*MODEL_MATRIX*vec4(normalize(vec3(-i*.75,1.)),0.)).xyz);
	AMBIENTE
}
void light(){
	float d=dot(NORMAL,LIGHT),e=clamp(dot(ni,LIGHT),0.,1.);float w=clamp((d+.30)/1.30,0.,1.);DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR/PI*mix(w*w,e*1.15*smoothstep(-.1,.25,d),ir);
	vec3 h=normalize(LIGHT+VIEW);float nh=clamp(dot(NORMAL,h),0.,1.),g=mix(.030,.0075,ir);float q=nh*nh*(g-1.)+1.;SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*min(g/(PI*q*q),60.)*.04*clamp(d*3.,0.,1.)*SPECULAR_AMOUNT*.5*oc;
}
