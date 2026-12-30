shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;      // le scogliere grandi sono gusci: viste da dietro devono esserci lo stesso
#include "flora.gdshaderinc"
// Rocce scansionate. Da vicino la pietra del terreno aggiunge la grana fine che una fotografia sola non puo' avere.
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
uniform sampler2D nor : hint_normal, filter_linear_mipmap_anisotropic;
uniform sampler2D orm : filter_linear_mipmap_anisotropic, hint_default_white;
uniform sampler2DArray strati_d : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 tinta : source_color=vec4(1.);
uniform float muschio=.5;
uniform float nevicata=0.;
uniform float grana=1.;      // quanta grana fine
uniform float passo_grana=.55;
global uniform float bagnato;
varying vec3 wn;varying vec3 wp;varying vec4 ist;
void vertex(){wn=(MODEL_MATRIX*vec4(NORMAL,0.)).xyz;wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;ist=INSTANCE_CUSTOM;dcam_=distance((MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz,occhio);if(nascosto(dcam_))VERTEX=vec3(0.);
	if(CAMERA_POSITION_WORLD.y<0.&&occhio.y>0.&&wp.y<-.05)VERTEX=(inverse(MODEL_MATRIX)*vec4(wp.x,-900.,wp.z,1.)).xyz;}      // lo specchio d'acqua guarda da sotto: per lui cio' che e' sommerso non c'e'
void fragment(){if(scarta(FRAGCOORD.xy))discard;
	vec3 c=texture(tex,UV).rgb*tinta.rgb*(.82+.34*ist.x);c=mix(c,dot(c,vec3(.33))*vec3(1.92,1.80,1.62),ist.y*.75);vec3 o=texture(orm,UV).rgb;vec3 n=normalize(wn);float l=dot(c,vec3(.33));vec3 nm=texture(nor,UV).xyz;
	float vic=(1.-smoothstep(9.,30.,distance(wp,CAMERA_POSITION_WORLD)))*grana;
	if(vic>.01){vec3 b=pow(abs(n),vec3(4.));b/=b.x+b.y+b.z;vec2 u=b.x>b.y&&b.x>b.z?wp.zy:(b.y>b.z?wp.xz:wp.xy);u*=passo_grana;
		vec4 d=texture(strati_d,vec3(u,10.));vec4 q=texture(strati_n,vec3(u,10.));c*=mix(1.,.52+dot(d.rgb,vec3(.33))*3.3,vic*.62);nm.xy=clamp(nm.xy+(q.xy-.5)*.75*vic,0.,1.);o.r*=mix(1.,.6+.4*d.a,vic*.6);}
	float ns=max(ist.z,nevicata);float m=smoothstep(.42,.86,n.y+(l-.12)*1.4+(o.r-.8)*-.4)*muschio*(1.-ns)*smoothstep(.6,3.,wp.y);c=mix(c,vec3(.052,.072,.016)*(.45+l*5.5),m*.85);
	c=mix(c,vec3(.80,.85,.92),smoothstep(.3,.62,n.y+(l-.15)*.8)*ns);
	float bg=1.-smoothstep(.15,1.1,wp.y);bg=max(bg,bagnato*.7*(1.-ns));c*=mix(1.,.48,bg);
	ALBEDO=c;NORMAL_MAP=nm;ROUGHNESS=mix(mix(o.g,.9,m),.24,bg*.85);SPECULAR=.42;AO=o.r;AO_LIGHT_AFFECT=.3;}
