shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,shadows_disabled;
#include "comune.gdshaderinc"
// Quello che il mare lascia sulla riva: ciottoli, conchiglie, alghe e legnetti, a mucchi lungo la linea della marea e sparsi nell'acqua bassa.
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D controllo : filter_linear, repeat_disable;
uniform sampler2D bioma : filter_linear, repeat_disable;
uniform float meta=1024.;
uniform float cella=2.;
uniform float da=0.;
uniform float a=26.;
uniform float alto=1.;
uniform int tipo=0;      // 0 ciottoli, 1 conchiglie, 2 alghe, 3 legnetti
uniform float riva_y=2.3;
uniform float fissa=0.;  // 1: sassi messi a mano lungo le strade (game/minuzie.gd)
global uniform vec3 occhio;
global uniform float bagnato;
varying vec3 col;varying vec3 op;varying float umido;
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
void vertex(){
	vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;vec2 p=b.xz;vec2 mu=(p+meta)/(2.*meta);float r=INSTANCE_CUSTOM.x,r2=INSTANCE_CUSTOM.y;
	vec4 ct=textureLod(controllo,mu,0.),bio=textureLod(bioma,mu,0.);float y=alt(p),d=distance(vec3(p.x,y,p.y),occhio);
	float n1=vn(p*.21+3.),n2=vn(p*.9+31.);
	float sab=(1.-smoothstep(riva_y-1.1,riva_y+.2,y+(vn(p*.11)-.5)*1.2))*(1.-bio.g)*(1.-bio.b)*(1.-smoothstep(.2,.5,ct.g))*(1.-smoothstep(.3,.6,ct.r));
	float lin=.62+.55*(vn(p*.045+7.)-.5),mar=exp(-pow((y-lin)/.20,2.)),mar2=exp(-pow((y-lin-.62)/.13,2.))*.6,sotto=smoothstep(.15,-.25,y)*smoothstep(-5.,-2.,y);
	float den=0.,mu_=smoothstep(.42,.74,n1*.6+n2*.4);
	if(tipo==0)den=mu_*(.10+.85*mar)+.035+sotto*(.10+.65*mu_);
	else if(tipo==1)den=(mar*.75+mar2*.5)*smoothstep(.30,.68,n2*.55+n1*.45)+.022+sotto*.10;
	else if(tipo==2)den=(mar*.70+mar2*.50)*smoothstep(.56,.76,vn(p*.33+51.)*.65+n2*.35)*smoothstep(-.1,.35,y);
	else den=(mar2*.55+mar*.20)*smoothstep(.40,.75,n1)+.018;
	if(fissa>.5){den=2.;sab=1.;}
	float k=step(r,den*sab)*(1.-smoothstep(a*.75,a,d+r2*3.));
	if(tipo==1&&abs(COLOR.r-step(.66,fract(r2*7.3)))>.5)k=0.;
	if(k<.02){VERTEX=vec3(0.,-9999.,0.);col=vec3(0.);op=vec3(0.);}
	else{
		float f=fract(r2*13.7+r*5.1),g=fract(r2*31.3),m;vec3 s=vec3(1.);
		if(tipo==0){m=fissa>.5?mix(.035,.13,f*f):mix(.028,.12,f*f*f);s=vec3(mix(.8,1.25,g),mix(.55,1.05,fract(g*7.)),1.);
			col=g<.30?vec3(.20,.195,.19):(g<.55?vec3(.36,.31,.25):(g<.72?vec3(.11,.11,.115):(g<.88?vec3(.27,.20,.15):vec3(.55,.53,.49))));}
		else if(tipo==1){m=mix(.030,.075,f*f);col=g<.40?vec3(.66,.60,.52):(g<.62?vec3(.60,.42,.34):(g<.84?vec3(.44,.33,.24):vec3(.52,.44,.47)));}
		else if(tipo==2){m=mix(.40,1.25,f);col=g<.6?vec3(.050,.052,.020):(g<.85?vec3(.075,.045,.022):vec3(.055,.090,.022));}
		else{m=mix(.16,.62,f*f);s.y=1.1;col=mix(vec3(.24,.20,.165),vec3(.36,.33,.29),g);}
		vec3 v=mat3(MODEL_MATRIX)*(VERTEX*s)*m*alto;op=VERTEX;
		vec3 gn=normalize(vec3(alt(p-vec2(1.,0.))-alt(p+vec2(1.,0.)),2.,alt(p-vec2(0.,1.))-alt(p+vec2(0.,1.))));
		umido=fissa>.5?0.:1.-smoothstep(lin+.05,lin+.45,y);
		if(fissa>.5)col=mix(vec3(.125,.110,.095),vec3(.285,.245,.195),g);
		if(tipo==0)col*=.80+.4*vn(op.xz*5.+r*40.);
		else if(tipo==1)col*=mix(.60,1.12,COLOR.g)*mix(1.12,.84,COLOR.b);
		else if(tipo==2)col*=.7+.7*COLOR.g;
		VERTEX=(inverse(MODEL_MATRIX)*vec4(p.x+v.x,y+v.y*k-m*(tipo==0?.05:.012)+dot(v.xz,-gn.xz/max(gn.y,.3)),p.y+v.z,1.)).xyz;
	}
}
void fragment(){
	vec3 c=col;if(!FRONT_FACING){NORMAL=-NORMAL;c*=.55;}
	float sp=vn(op.xz*38.+op.y*21.);if(tipo==0)c*=.82+.36*sp;else if(tipo==3)c*=.72+.5*vn(vec2(op.x*9.,op.z*90.+op.y*70.));
	float u=max(umido,bagnato);c*=mix(1.,.62,u*(tipo==1?.4:1.));
	ALBEDO=c;ROUGHNESS=mix(tipo==1?.42:.86,tipo==2?.24:.30,u);SPECULAR=.45;AO=.8;AO_LIGHT_AFFECT=.4;if(tipo==2)BACKLIGHT=c*.8;
}
