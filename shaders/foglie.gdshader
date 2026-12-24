shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx;
#include "flora.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec4 tinta : source_color=vec4(1.);
uniform float soglia=.45;
uniform float ampiezza=1.;
uniform float traslucenza=.55;
varying vec4 ist;varying float cima;varying vec3 wp;
void vertex(){
	ist=INSTANCE_CUSTOM;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	cima=VERTEX.y;w=ondeggia(w,b,max(w.y-b.y,0.),ampiezza);wp=w;
	dcam_=distance(b,occhio);VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;
}
void fragment(){if(scarta(FRAGCOORD.xy))discard;
	vec4 t=texture(tex,UV);float a=t.a;
	vec2 sz=vec2(textureSize(tex,0));vec2 dx=dFdx(UV)*sz,dy=dFdy(UV)*sz;float mip=max(0.,.5*log2(max(dot(dx,dx),dot(dy,dy))));a*=1.+mip*.28;
	ALPHA=a;ALPHA_SCISSOR_THRESHOLD=soglia;
	vec3 c=t.rgb*tinta.rgb;
	// variante: y=tinta autunno, z=neve, x=casuale
	c*=.8+.4*ist.x;c=mix(c,c*vec3(1.25,1.02,.55),ist.w*.4);
	if(ist.y>.01){float l=dot(t.rgb,vec3(.3,.6,.1))*2.6;vec3 au=mix(vec3(.86,.42,.04),vec3(.74,.13,.02),ist.x);au=mix(au,vec3(.92,.66,.07),step(.72,fract(ist.x*7.3)));c=mix(c,au*l,ist.y);}
	if(ist.z>.01){float n=smoothstep(.0,.55,(INV_VIEW_MATRIX*vec4(NORMAL,0.)).y+.12);c=mix(c,vec3(.86,.91,.97),n*ist.z*.92);}
	ALBEDO=c;ROUGHNESS=.72;SPECULAR=.18;
	BACKLIGHT=c*traslucenza*(1.-ist.z*.6);
	if(!FRONT_FACING)NORMAL=-NORMAL;
	NORMAL=normalize(mix(NORMAL,normalize((VIEW_MATRIX*vec4(normalize(wp-(MODEL_MATRIX*vec4(0.,cima*.35,0.,1.)).xyz+vec3(0.,1.5,0.)),0.)).xyz),.35));
	AO=.75+.25*clamp(t.g*2.,0.,1.);AO_LIGHT_AFFECT=.3;
}
