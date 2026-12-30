shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Vestiti: stoffa scansionata tinta del colore di chi la porta. UV in metri; UV2 = distanza dall'orlo e cammino lungo l'orlo; colore: r vento, g ombra nelle pieghe, b usura.
uniform sampler2DArray strati_d : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform sampler2D fregio : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D fregio_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D pieghe_t : filter_linear_mipmap_anisotropic,repeat_enable;
uniform float pieghe=.7;          // quanto si vedono le grinze della stoffa (un metro di disegno)
uniform vec3 colore : source_color=vec3(.3,.25,.2);
uniform vec3 oro : source_color=vec3(.72,.52,.20);
uniform int strato=25;
uniform float trama=1.;          // quante volte piu' fitta della scansione
uniform float guadagno=4.6;      // riporta a uno la media della scansione
uniform float cuoio=0.;          // 1: il colore della scansione conta, la tinta appena
uniform float bordo=0.;          // larghezza del ricamo sull'orlo (metri)
uniform float orlo=1.;           // cucitura semplice
uniform float peluria=.5;
uniform float ruvido=1.;
uniform float metallo=0.;
uniform float mosso=1.;
uniform float rilievo_t=.8;
uniform float ombra_v=1.;        // 0: il vertice non porta l'ombra (cappelli)
global uniform vec4 vento;
global uniform float orologio;
global uniform float bagnato;
#include "res://shaders/strati_tab.gdshaderinc"
varying float alt_;
#include "res://shaders/ambiente.gdshaderinc"
void vertex(){
	alt_=VERTEX.y;float l=COLOR.r*mosso;
	if(l>.001){vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float t=orologio;float r=.55+.45*sin(t*.9+w.x*.35+w.z*.27);float o=sin(t*2.3+w.x*2.1+w.z*1.7+w.y*3.)*.5+sin(t*3.7+w.x*4.3-w.z*3.1+w.y*5.)*.25;vec3 d=vec3(vento.x,0.,vento.y)*(r*.6+o*.5)*.034*vento.z*l+NORMAL*o*.010*l;VERTEX+=(inverse(MODEL_MATRIX)*vec4(d,0.)).xyz;}
}
void fragment(){
	vec2 u=UV*SC[strato]*trama;float s=float(strato);vec4 d=texture(strati_d,vec3(u,s)),n=texture(strati_n,vec3(u,s));
	float m1=texture(rumore,UV*.55).r,m2=texture(rumore,UV*2.7+.3).r;
	vec3 c=mix(d.rgb*guadagno*colore,d.rgb*guadagno*mix(vec3(1.),colore*3.4,.55),cuoio);
	c*=mix(.74,1.16,m1)*mix(.90,1.08,m2);float ro=clamp(n.b*ruvido,.1,1.);vec2 nn=(n.xy*2.-1.)*rilievo_t;float me=metallo,ao=mix(1.,COLOR.g,ombra_v);
	if(pieghe>0.){vec2 of=fract(colore.rg*17.3+colore.b*5.1+vec2(oro.g,oro.r)*3.7);vec3 g1=texture(pieghe_t,UV*.93+of).rgb,g2=texture(pieghe_t,UV*vec2(-1.71,1.55)+of.yx+.37).rgb;nn+=((g1.xy-.5)*1.55+(g2.xy-.5)*vec2(-1.,1.)*.70)*pieghe;c*=mix(1.,mix(.70,1.08,smoothstep(.02,.55,g1.b*.7+g2.b*.3)),pieghe);}
	float db=UV2.x;float vic=1.-smoothstep(2.5,6.,length(VERTEX));
	if(bordo>0.&&db<bordo){vec2 q=vec2(UV2.y/bordo*.5,db/bordo);vec3 r=texture(fregio,q).rgb;float g=smoothstep(.25,.75,r.g);vec3 b0=mix(c,colore*d.rgb*guadagno,.5)*.50*(1.-.65*r.b);c=mix(b0,oro*(.16+1.02*r.r)*mix(.80,1.10,m2),g);me=g*.62;ro=mix(.90,.46,g);nn=nn*.35+(texture(fregio_n,q).xy*2.-1.)*vec2(1.,1.)*.85*mix(.35,1.,vic);}
	else if(orlo>.5&&db<.030){float t=smoothstep(.0014,.0,abs(db-.0125))*step(fract(UV2.y/.0085),.62)*vic;float g=smoothstep(.0035,.0,abs(db-.0145));c=mix(c,mix(c*.45,c*1.7+.02,.5+cuoio*.5),t*.75);c*=1.-g*.22;nn.y+=smoothstep(.004,.0,abs(db-.015))*.5*vic;}
	// l'orlo si consuma: piu' chiaro il cuoio, sfilacciata la lana
	float us=COLOR.b*ombra_v*smoothstep(.012,.0,db)*(.4+m2);c=mix(c,c*2.0+vec3(.02),clamp(us,0.,.7));
	// il cuoio lucido sui rilievi, la polvere e il fango in basso
	c=mix(c,c*1.28,COLOR.b*ombra_v*smoothstep(.80,1.,ao)*.5);float fa=ombra_v*smoothstep(.42,.02,alt_)*(.35+.9*m1);c=mix(c,vec3(.105,.080,.055)*(.6+.8*m2),clamp(fa*.52,0.,.62));ro=mix(ro,.96,clamp(fa*.6,0.,1.));
	float f=pow(1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.),3.);c+=(c*.9+vec3(.010))*f*peluria;
	c*=mix(.42,1.,ao);float w=bagnato*.5;c*=1.-w*.45;ro=mix(ro,.45,w);
	if(!FRONT_FACING){c*=.45;}
	ALBEDO=c;ROUGHNESS=ro;METALLIC=me;SPECULAR=mix(.28,.45,cuoio);NORMAL_MAP=vec3(nn*.5+.5,1.);NORMAL_MAP_DEPTH=1.;AO=ao;AO_LIGHT_AFFECT=.35;BACKLIGHT=colore*.04*(1.-cuoio);
	AMBIENTE
}
