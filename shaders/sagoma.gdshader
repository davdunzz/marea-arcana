shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx;
#include "flora.gdshaderinc"
// alberi lontani: otto fotografie, e fra una e l'altra si sfuma a retino
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nor : hint_normal, filter_linear_mipmap;
uniform int riga=0;
uniform int righe=13;
uniform float raggio=8.;
varying vec4 ist;varying vec2 u2;varying float va;varying vec3 dx_;varying vec3 dz_;
void vertex(){
	ist=INSTANCE_CUSTOM;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;float s=length(MODEL_MATRIX[1].xyz);
	vec3 d=occhio-b;dcam_=length(d);d.y=0.;d=normalize(d);vec3 r=vec3(d.z,0.,-d.x);
	mat3 rot=mat3(normalize(MODEL_MATRIX[0].xyz),vec3(0.,1.,0.),normalize(MODEL_MATRIX[2].xyz));
	vec3 l=transpose(rot)*d;va=atan(l.x,l.z)/6.2831853*8.+8.;dx_=r;dz_=d;
	vec3 w=b+r*VERTEX.x*s+vec3(0.,VERTEX.y*s,0.);w.xz+=vento.xy*VERTEX.y*VERTEX.y*.0006*vento.z*sin(orologio*.7+b.x*.05);
	u2=UV;VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;NORMAL=vec3(0.,1.,0.);
}
void fragment(){
	float q=retino(FRAGCOORD.xy+5.588238*floor(mod(TIME*24.,32.)));if(q>=smoothstep(vista.x-6.,vista.x+6.,dcam_))discard;
	float v=mod(floor(va+smoothstep(.30,.70,fract(q*7.13+.31))),8.);vec2 u=vec2((u2.x+v)/8.,(u2.y+float(riga))/float(righe));
	vec2 gx=vec2(dFdx(u2.x)/8.,dFdx(u2.y)/float(righe)),gy=vec2(dFdy(u2.x)/8.,dFdy(u2.y)/float(righe));
	vec4 t=textureGrad(tex,u,gx,gy);if(t.a<.40)discard;vec2 n=textureGrad(nor,u,gx,gy).rg*2.-1.;
	vec3 c=t.rgb;float fo=smoothstep(.0,.05,c.g-c.r*.80);c*=.78+.44*ist.x;c=mix(c,c*vec3(1.22,1.02,.62),ist.w*.4*fo);c*=mix(vec3(1.),vec3(1.10,1.,.86),fract(ist.x*5.7)*fo);
	if(ist.y>.01){float l=dot(c,vec3(.3,.6,.1))*3.1;vec3 au=mix(vec3(.62,.29,.035),vec3(.46,.085,.022),ist.x);au=mix(au,vec3(.66,.46,.06),step(.72,fract(ist.x*7.3)));c=mix(c,au*l,ist.y*fo);}
	vec3 wn=normalize(dx_*n.x+vec3(0.,n.y+.12,0.)+dz_*sqrt(max(1.-dot(n,n),0.)));
	if(ist.z>.01){float l=dot(t.rgb,vec3(.3,.5,.2));float ne=smoothstep(.34,.96,wn.y+(l-.10)*1.6);c=mix(c,vec3(.78,.83,.90)*(.74+.26*wn.y),ne*ist.z*.86);}
	ALBEDO=c;NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);ROUGHNESS=.75;SPECULAR=.12;BACKLIGHT=c*vec3(1.05,1.10,.55)*.45*fo;AO=.60+.40*(1.-u2.y);AO_LIGHT_AFFECT=.3;
}
