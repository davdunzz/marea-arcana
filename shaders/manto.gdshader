shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
// La pelle sotto il pelo, e il pelo raso (cavallo, zampe): striature nel verso in cui e' pettinato. Alfa: quanto e' lucida; UV2.y: altezza del pelo.
uniform sampler3D grana : filter_linear_mipmap,repeat_enable;
uniform float fitto=3.2;
uniform float fine=30.;
global uniform float bagnato;
varying vec3 rp;varying vec3 vd;varying vec3 gt;
void vertex(){rp=vec3(UV,UV2.x);vd=CUSTOM0.xyz;gt=TANGENT;}
void fragment(){
	float g=COLOR.a*COLOR.a,di=length(VERTEX);vec3 p=rp*fitto*.85,k=vd*.010*fitto;float n=0.;for(int i=-2;i<=2;i++)n+=texture(grana,p+k*float(i)).r*.2;
	float c2=texture(grana,rp*fitto*.11).r,c3=texture(grana,rp*fitto*.026+.7).r;float vic=1.-smoothstep(2.5,11.,di);
	vec3 c=COLOR.rgb*COLOR.rgb*(1.+(n-.5)*1.1*vic)*mix(.86,1.12,c2)*mix(.84,1.14,c3);float sotto=smoothstep(.006,.03,UV2.y)*(1.-smoothstep(fine*.55,fine,di));c*=mix(1.,.36,sotto);
	ALBEDO=c*(1.-bagnato*.25);ROUGHNESS=clamp(mix(.86,.42,g)-bagnato*.2+(n-.5)*.35*vic,.2,1.);SPECULAR=mix(.18,.45,g);float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),3.);ALBEDO+=c*f*.6*(1.-g*.6);
	NORMAL=normalize(NORMAL+(n-.5)*.9*vic*normalize(cross(NORMAL,normalize(gt+vec3(1e-4)))));
}
