shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx,shadows_disabled,alpha_to_coverage;
#include "comune.gdshaderinc"
// Fiori di campo, erbacce, felci basse: sedici piante vere in un atlante. Ogni zona ha le sue, a chiazze.
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D controllo : filter_linear, repeat_disable;
uniform sampler2D bioma : filter_linear, repeat_disable;
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float meta=1024.;
uniform float cella=2.;
uniform float da=0.;
uniform float a=34.;
uniform float alto=1.;
uniform float fissa=0.;   // 1: messe a mano ai piedi dei muri (game/minuzie.gd): solo erbacce e qualche fiore, anche dove il prato non arriva
uniform vec4 case_[8];
uniform int n_case=0;
global uniform vec4 vento;
global uniform float orologio;
global uniform vec3 occhio;
global uniform vec3 giocatore;
varying float t;varying vec3 tin;varying vec3 gn;
const float MIS[16]=float[](.34,.42,.44,.36,.52,.52,.34,.36,.70,.60,.52,.32,.62,.26,.40,.50);
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
void vertex(){
	vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec2 p=b.xz;vec2 mu=(p+meta)/(2.*meta);
	vec4 ct=textureLod(controllo,mu,0.),bio=textureLod(bioma,mu,0.);float r=INSTANCE_CUSTOM.x,r2=INSTANCE_CUSTOM.y;
	float y=alt(p),d=distance(vec3(p.x,y,p.y),occhio);float bosco=smoothstep(.3,.7,ct.b),umido=smoothstep(.35,.7,bio.g);
	float pz=vn(p*.10+31.),fi=ct.a*bio.a*smoothstep(.42,.72,pz),er=ct.a*.22*smoothstep(.35,.8,vn(p*.21+3.)),bo=bosco*.55*smoothstep(.30,.75,vn(p*.13+9.))*(1.-ct.r)*(1.-ct.g),um=umido*ct.a*.5;
	float den=fissa>.5?2.:max(max(fi*.75+er,bo),um)*(1.-bio.b);
	float k=step(r,den)*(1.-smoothstep(a*.80,a,d+r2*3.))*step(.25,y);
	if(k>0.)for(int i=0;i<n_case;i++){vec2 q=p-case_[i].xy;if(abs(dot(q,vec2(case_[i].z,-case_[i].w)))<3.15&&abs(dot(q,vec2(case_[i].w,case_[i].z)))<4.15)k=0.;}
	if(k<.02){VERTEX=vec3(0.,-9999.,0.);t=0.;gn=vec3(0.,1.,0.);tin=vec3(1.);}
	else{
		// quale pianta: a chiazze, con qualche intrusa
		float s=floor(clamp(vn(p*.045+77.)*1.25-.12+(r2-.5)*.55,0.,.999)*4.);float riga=um>max(fi,bo)?3.:(bo>max(fi*.75,er)?2.:(fract(r2*9.7)<fi/(fi+er+.001)?0.:1.));
		if(fissa>.5){riga=fract(r2*9.7)<.20?0.:1.;s=floor(fract(r2*13.7+r*3.1)*3.999);}
		float id=riga*4.+s;float m=MIS[int(id)]*alto*(.70+.55*fract(r2*5.3+r*3.));t=COLOR.r;
		vec3 v=mat3(MODEL_MATRIX)*VERTEX*m;v.y*=k;UV=(vec2(s,riga)+UV)/4.;
		vec2 pie=vento.xy*(.05+.16*(.5+.5*sin(orologio*1.4+dot(p,vento.xy)*.25+r*6.)))*vento.z;vec2 g=p-giocatore.xz;pie+=normalize(g+vec2(.001))*(1.-smoothstep(.15,.95,length(g)))*step(abs(y-giocatore.y),1.6)*.9;
		v.xz+=pie*t*t*m;gn=normalize(vec3(alt(p-vec2(2.,0.))-alt(p+vec2(2.,0.)),4.,alt(p-vec2(0.,2.))-alt(p+vec2(0.,2.))));
		tin=mix(vec3(.82,.86,.80),vec3(1.12,1.08,.98),fract(r2*3.7));VERTEX=(inverse(MODEL_MATRIX)*vec4(p.x+v.x,y-.02+v.y+dot(v.xz,-gn.xz/max(gn.y,.3))*.6,p.y+v.z,1.)).xyz;
	}
}
void fragment(){
	vec4 c=texture(tex,UV);vec2 sz=vec2(textureSize(tex,0));vec2 dx=dFdx(UV)*sz,dy=dFdy(UV)*sz;float mip=max(0.,.5*log2(max(dot(dx,dx),dot(dy,dy))));
	ALPHA=c.a*(1.+mip*.3);ALPHA_SCISSOR_THRESHOLD=.42;ALPHA_ANTIALIASING_EDGE=.2;ALPHA_TEXTURE_COORDINATE=UV*sz;
	ALBEDO=c.rgb*tin*mix(.70,1.05,t);if(!FRONT_FACING)NORMAL=-NORMAL;NORMAL_MAP=texture(nor,UV).xyz;NORMAL_MAP_DEPTH=.8;
	ROUGHNESS=.6;SPECULAR=.3;BACKLIGHT=c.rgb*vec3(1.05,1.05,.6)*.55;AO=mix(.45,1.,t);AO_LIGHT_AFFECT=.5;
}
