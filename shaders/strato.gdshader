shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// Un solo strato dell'array per superficie: porta i materiali scansionati sui modelli rimasti coi vecchi nomi (UV = metri / 'metri').
uniform sampler2DArray strati_d : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform int strato=0;
uniform vec3 tinta=vec3(1.);
uniform float metri=2.;
uniform bool gira=false;
uniform float rilievo=1.;
uniform float lucido=1.;
global uniform float bagnato;
#include "res://shaders/strati_tab.gdshaderinc"
varying vec3 wp;varying vec3 wn;
void vertex(){UV=(gira?UV.yx:UV)*metri*SC[strato];wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment(){
	vec2 u=UV;float s=float(strato),di=length(VERTEX),ri=RI[strato]*.7*rilievo*(1.-smoothstep(6.,13.,di));vec2 dx=dFdx(UV),dy=dFdy(UV);
	if(RG[strato]>0.)u.x+=fract(sin(floor((UV.y-RO[strato])*RG[strato])*12.9898)*43758.5453);
	if(ri>.0005&&FRONT_FACING){vec3 v=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL));if(gira)v=v.yxz;float nz=max(v.z,.2);int n=int(mix(16.,7.,nz));vec2 p=vec2(v.x,-v.y)/nz*ri/float(n);float h=0.,pa=1./float(n),z=1.,b=0.,bz=1.;u+=p*float(n)*.30;
		for(int i=0;i<16;i++){if(i>=n)break;h=textureGrad(strati_d,vec3(u,s),dx,dy).a;if(h>=z)break;b=h;bz=z;u-=p;z-=pa;}
		float a=h-z,c=bz-b;u+=p*clamp(a/max(a+c,.001),0.,1.);}
	vec4 d=textureGrad(strati_d,vec3(u,s),dx,dy),n=textureGrad(strati_n,vec3(u,s),dx,dy);
	float m1=texture(rumore,wp.xz*.043+wp.y*vec2(.031,.057)).r,m2=texture(rumore,vec2(wp.x+wp.z,wp.y*.35)*.21).r,m3=texture(rumore,(wp.xz+wp.y*.7)*.37).r;
	float me=ME[strato];vec3 c=d.rgb*tinta*mix(.80,1.16,m1)*mix(.90,1.06,m2);float ro=n.b*RU[strato]*lucido;vec2 nn=gira?n.yx:n.xy;
	float mu=MU[strato]*(.22+max(wn.y,0.)*.42);mu=smoothstep(.40,.78,mu*(.40+1.15*m3)+(1.-d.a)*.22*step(.02,mu)*(.3+m1)-.06);c=mix(c,mix(vec3(.040,.046,.018),vec3(.110,.112,.044),d.a*.6+m2*.5)*(.6+.7*m3),mu*.85);ro=mix(ro,.96,mu);
	float w=bagnato*(.55+.45*max(wn.y,0.))*(1.-me);c*=mix(1.,.58,w);ro=mix(ro,.30,w*.8);
	ALBEDO=c;ROUGHNESS=clamp(ro,.06,1.);METALLIC=me*(1.-smoothstep(.35,.75,d.r-d.b)*.8);NORMAL_MAP=vec3(nn,1.);NORMAL_MAP_DEPTH=1.;AO=n.a*mix(.55,1.,clamp(COLOR.r,0.,1.));AO_LIGHT_AFFECT=.35;SPECULAR=mix(.42,.5,me)*mix(.5,1.,n.a);
}
