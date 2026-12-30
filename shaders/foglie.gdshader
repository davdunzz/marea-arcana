shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx,alpha_to_coverage;
#include "flora.gdshaderinc"
// Fronde fotografate da foglie vere: colore, trasparenza e normale. Il vertice porta l'ombra che c'e' dentro la chioma.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tinta : source_color=vec4(1.);
uniform float soglia=.45;
uniform float ampiezza=1.;
uniform float chioma=1.;             // 0: rampicante su un muro, non segue il tronco
uniform float traslucenza=.55;
uniform float lucido=.35;
varying vec4 ist;varying float ombra_;
void vertex(){
	ist=INSTANCE_CUSTOM;ombra_=COLOR.r;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	w=ondeggia(w,b,max(w.y-b.y,0.)*chioma,ampiezza);
	dcam_=distance(b,occhio);VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;
}
void fragment(){if(scarta(FRAGCOORD.xy))discard;
	vec4 t=texture(tex,UV);float a=t.a;
	vec2 sz=vec2(textureSize(tex,0));vec2 dx=dFdx(UV)*sz,dy=dFdy(UV)*sz;float mip=max(0.,.5*log2(max(dot(dx,dx),dot(dy,dy))));a*=1.+mip*.26;
	// da lontano una fronda diventerebbe una macchia piena: si confronta ogni punto con la media attorno, e restano i vuoti e le punte delle foglie
	float lont=smoothstep(1.3,3.2,mip);if(lont>.01){vec4 me=textureLod(tex,UV,mip+2.6);a=mix(a,soglia+(t.a-me.a)*1.9+(me.a-.34)*.75,lont);t.rgb*=mix(1.,clamp(1.+(dot(t.rgb,vec3(1.))/max(dot(me.rgb,vec3(1.)),.02)-1.)*2.2,.45,1.7),lont*.8);}
	ALPHA=a;ALPHA_SCISSOR_THRESHOLD=soglia;ALPHA_ANTIALIASING_EDGE=.18;ALPHA_TEXTURE_COORDINATE=UV*sz;
	vec3 c=t.rgb*tinta.rgb;
	// variante: x=casuale, y=tinta autunno, z=neve, w=secchezza
	c*=.78+.44*ist.x;c=mix(c,c*vec3(1.22,1.02,.62),ist.w*.4);c*=mix(vec3(1.),vec3(1.10,1.,.86),fract(ist.x*5.7));
	if(ist.y>.01){float l=dot(t.rgb,vec3(.3,.6,.1))*3.1;vec3 au=mix(vec3(.62,.29,.035),vec3(.46,.085,.022),ist.x);au=mix(au,vec3(.66,.46,.06),step(.72,fract(ist.x*7.3)));c=mix(c,au*l,ist.y);}
	if(ist.z>.01){float n=smoothstep(.0,.55,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y+.12);c=mix(c,vec3(.80,.85,.92),n*ist.z*.92);}
	float om=mix(1.,ombra_,.75);
	ALBEDO=c*mix(.78,1.,om);ROUGHNESS=mix(mix(.52,.8,lont),.8,ist.z);SPECULAR=lucido*om*mix(1.,.45,lont);
	BACKLIGHT=c*vec3(1.25,1.30,.55)*traslucenza*(1.-ist.z*.6)*mix(.7,1.,om);
	if(!FRONT_FACING)NORMAL=-NORMAL;     // la normale guarda sempre fuori dalla chioma
	NORMAL_MAP=texture(nor,UV).xyz;NORMAL_MAP_DEPTH=.8;
	AO=om;AO_LIGHT_AFFECT=.15;
}
