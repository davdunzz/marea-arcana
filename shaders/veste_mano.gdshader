shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/vista.gdshaderinc"
// la manica: velluto, bordo ricamato d'oro, fodera di raso. UV in metri: giro del bordo, distanza dal bordo
uniform vec3 colore:source_color=vec3(.075,.135,.30);
uniform vec3 fodera:source_color=vec3(.36,.10,.12);
uniform vec3 filo:source_color=vec3(.86,.62,.24);
uniform sampler2DArray strati_d:source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2DArray strati_n:filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rumore:filter_linear_mipmap,repeat_enable;
#include "res://shaders/strati_tab.gdshaderinc"
uniform sampler2D ricamo:filter_linear_mipmap_anisotropic,repeat_enable;
uniform vec3 spinta=vec3(0.);uniform float vento_m=0.;uniform vec3 magia:source_color=vec3(0.);uniform float bagnata=0.;uniform float brilla=0.;uniform float aurora=0.;
global uniform float orologio;
void vertex(){
	float l=COLOR.b;VERTEX+=spinta*l;float t=orologio;VERTEX+=NORMAL*l*vento_m*(.004*sin(t*5.1+VERTEX.x*31.+VERTEX.z*23.)+.0025*sin(t*8.7-VERTEX.y*47.));
	POSITION=vista((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz,PROJECTION_MATRIX);
}
void fragment(){
	vec3 uv=vec3(UV*SC[24]*1.5,24.);vec4 nn=texture(strati_n,uv);vec3 n=vec3(nn.xy,1.);float mu=texture(rumore,UV*3.1).r,mf=texture(rumore,UV*17.).r;vec3 t=texture(strati_d,uv).rgb*5.4*mix(.70,1.18,mu)*mix(.88,1.08,mf);float f=1.-clamp(dot(NORMAL,VIEW),0.,1.);
	if(FRONT_FACING){
		float o=COLOR.r;vec3 base=colore;if(aurora>.5){float a=f*2.6+UV.x*5.+UV.y*3.+orologio*.12;base=mix(colore,.5+.5*cos(6.2831853*(a*.35+vec3(.0,.33,.62))),.55)*.55;}vec3 c=base*t*1.15;float ru=.86;float me=0.;float b=(UV.y-.0048)/.0265;vec2 q=vec2(UV.x*9.4488,1.-b);vec4 r=texture(ricamo,q);float in_b=step(0.,b)*step(b,1.);float m=r.b*in_b;
		c=mix(c,base*t*.42,smoothstep(-.10,-.02,b)*(1.-smoothstep(1.02,1.10,b)));
		c=mix(c,filo*(.30+.72*r.a)*mix(.62,1.05,mu),m);ru=mix(ru,.40+.22*(1.-r.a)+.12*mf,m);me=m*.80;
		n=mix(n,vec3(r.rg,1.),m);NORMAL_MAP=n;NORMAL_MAP_DEPTH=mix(.85,1.1,m);
		ALBEDO=c*(1.-bagnata*.45)+base*pow(f,2.6)*.60*(1.-m)*o;ROUGHNESS=mix(ru,.35,bagnata);METALLIC=me;SPECULAR=mix(.18,.5,m);AO=o;AO_LIGHT_AFFECT=.35;EMISSION=magia*(m*.30+pow(f,3.)*.10)*o+filo*m*brilla*(.75+.35*sin(orologio*1.4-UV.x*22.));
	}else{
		float o=COLOR.g;ALBEDO=fodera*mix(vec3(.45),vec3(1.),o)*(.70+.4*mu);ROUGHNESS=.42;SPECULAR=.45;AO=o*o;AO_LIGHT_AFFECT=.6;NORMAL_MAP=n;NORMAL_MAP_DEPTH=.35;EMISSION=magia*.02*o;
	}
	ALPHA=1.;
}
