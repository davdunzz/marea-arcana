shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,shadows_disabled;
// Pelo degli animali: ogni guscio (alfa = altezza) tiene solo i peli abbastanza lunghi. La tangente porta il verso in cui e' pettinato; UV e UV2.x sono la posizione a riposo.
uniform sampler3D grana : filter_linear_mipmap,repeat_enable;
uniform float fitto=3.2;
uniform float fine=30.;
global uniform vec4 vento;
global uniform float orologio;
global uniform float bagnato;
varying vec3 rp;varying float h;varying float lu;
void vertex(){h=COLOR.a*COLOR.a;lu=UV2.y;rp=vec3(UV,UV2.x);vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float m=sin(orologio*2.1+w.x*3.+w.z*2.+rp.y*4.)*.10*vento.z;vec3 d=normalize(mix(NORMAL,TANGENT,.42+.40*h)+BINORMAL*m*h);VERTEX+=d*lu*h;}
void fragment(){
	float di=length(VERTEX);float n=texture(grana,rp*fitto,-.6).r,c2=texture(grana,rp*fitto*.16+.3).r,c3=texture(grana,rp*fitto*.026+.7).r;
	float s=mix(.18,.93,pow(h,.80))+(c2-.5)*.22*h+smoothstep(fine*.6,fine,di)*.6*h;if(n<s)discard;
	vec3 c=COLOR.rgb*COLOR.rgb*mix(.26,1.18,h)*mix(.70,1.28,c2)*mix(.84,1.14,c3);c=mix(c,c*1.45+vec3(.006),smoothstep(.62,1.,h)*step(.5,fract(n*37.))*.6);
	float w=bagnato*.6;c*=1.-w*.4;ALBEDO=c;ROUGHNESS=mix(.78,.42,w);SPECULAR=.22;AO=mix(.35,1.,h);AO_LIGHT_AFFECT=.55;BACKLIGHT=c*.55*h;if(!FRONT_FACING)NORMAL=-NORMAL;NORMAL=normalize(mix(NORMAL,normalize(TANGENT),.25*h));
}
