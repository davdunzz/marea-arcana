shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Interni della scuola coi materiali scansionati: uno strato dell'array per superficie, luce gia' cotta nei vertici (rgb candele e fuochi, a finestre).
uniform sampler2DArray strati_d : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2DArray strati_n : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
uniform int strato=0;            // che materiale e' (le misure stanno nella tabella)
uniform int foglio=-1;           // il suo posto nel foglio, se non e' lo stesso numero
uniform vec3 tinta=vec3(1.);
uniform float metri=2.;          // quanti metri vale un'unita' di UV
uniform bool gira=false;         // legno: la venatura corre lungo U
uniform bool tri=false;          // mobili senza coordinate: si usano le misure vere
uniform float rilievo=1.;
uniform float lucido=1.;
#include "res://shaders/luce_cotta.gdshaderinc"
#include "res://shaders/strati_tab.gdshaderinc"
varying vec3 wp;
void vertex(){LUCE_V vec2 q=UV;if(tri){vec3 a=abs(NORMAL);q=(a.y>.6?VERTEX.xz:(a.x>a.z?VERTEX.zy:VERTEX.xy))/metri;}UV=(gira?q.yx:q)*metri*SC[strato];wp=VERTEX;}
void fragment(){
	if(rotto(NORMAL))NORMAL=VIEW;
	vec2 u=UV;float s=float(foglio>=0?foglio:strato),di=length(VERTEX),ri=RI[strato]*.7*rilievo*(1.-smoothstep(5.,10.,di));vec2 dx=dFdx(UV),dy=dFdy(UV);
	if(RG[strato]>0.&&!tri)u.x+=float((uint(int(floor((UV.y-RO[strato])*RG[strato])))*2654435761u)>>16u)/65536.;      // file scorse a caso: lo stesso conto lo fa il forno
	if(ri>.0005&&!tri){vec3 v=vec3(dot(VIEW,TANGENT),dot(VIEW,BINORMAL),dot(VIEW,NORMAL));if(gira)v=v.yxz;float nz=max(abs(v.z),.2);int n=int(mix(16.,7.,nz));vec2 p=vec2(v.x,-v.y)/nz*ri/float(n);float h=0.,pa=1./float(n),z=1.,b=0.,bz=1.;u+=p*float(n)*.30;
		for(int i=0;i<16;i++){if(i>=n)break;h=textureGrad(strati_d,vec3(u,s),dx,dy).a;if(h>=z)break;b=h;bz=z;u-=p;z-=pa;}
		float a=h-z,c=bz-b;u+=p*clamp(a/max(a+c,.001),0.,1.);}
	vec4 d=textureGrad(strati_d,vec3(u,s),dx,dy),n=textureGrad(strati_n,vec3(u,s),dx,dy);
	float m1=texture(rumore,wp.xz*.09+wp.y*vec2(.07,.11)).r,m2=texture(rumore,vec2(wp.x+wp.z,wp.y)*.31).r;
	vec3 c=d.rgb*tinta*mix(.80,1.18,m1)*mix(.92,1.06,m2);vec2 nn=gira?n.yx:n.xy;
	float me=ME[strato];ALBEDO=c;ROUGHNESS=clamp(n.b*RU[strato]*lucido,.08,1.);METALLIC=me;SPECULAR=.42;NORMAL_MAP=vec3(nn,1.);NORMAL_MAP_DEPTH=1.;
	mat3 Mm=mat3(VIEW_MATRIX*MODEL_MATRIX);vec3 Nm=normalize(NORMAL*Mm),Vm=normalize(VIEW*Mm);vec2 nq=(nn*2.-1.)*1.;vec3 Pm=normalize((TANGENT*nq.x+BINORMAL*nq.y+NORMAL*sqrt(max(1.-dot(nq,nq),.05)))*Mm);vec3 Lq,Sq;LUCE(ROUGHNESS)IRRADIANCE=vec4(sano(Lq)*mix(.6,1.,n.a),1.);EMISSION=sano(Sq*n.a);ALBEDO=sano(ALBEDO);
}
