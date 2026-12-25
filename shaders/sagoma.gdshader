shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap;
#include "flora.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D nor : filter_linear_mipmap;
uniform int riga=0;
uniform int righe=13;
uniform float raggio=8.;
varying vec4 ist;varying vec2 u2;varying mat3 rot;
void vertex(){
	ist=INSTANCE_CUSTOM;vec3 b=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;float s=length(MODEL_MATRIX[1].xyz);
	vec3 d=occhio-b;dcam_=length(d);d.y=0.;d=normalize(d);vec3 r=vec3(d.z,0.,-d.x);
	rot=mat3(normalize(MODEL_MATRIX[0].xyz),vec3(0.,1.,0.),normalize(MODEL_MATRIX[2].xyz));
	vec3 l=transpose(rot)*d;float a=atan(l.x,l.z);float v=mod(floor(a/6.2831853*8.+.5)+8.,8.);
	vec3 w=b+r*VERTEX.x*s+vec3(0.,VERTEX.y*s,0.);w.xz+=vento.xy*VERTEX.y*VERTEX.y*.0006*vento.z*sin(orologio*.7+b.x*.05);
	u2=vec2((UV.x+v)/8.,(UV.y+float(riga))/float(righe));
	VERTEX=nascosto(dcam_)?vec3(0.):(inverse(MODEL_MATRIX)*vec4(w,1.)).xyz;NORMAL=vec3(0.,1.,0.);
}
void fragment(){
	if(retino(FRAGCOORD.xy)>=smoothstep(vista.x-6.,vista.x+6.,dcam_))discard;
	vec4 t=texture(tex,u2);if(t.a<.42)discard;vec4 n=texture(nor,u2);
	vec3 c=t.rgb;float fo=smoothstep(.02,.09,c.g-c.r*.82);c*=.8+.4*ist.x;c=mix(c,c*vec3(1.25,1.02,.55),ist.w*.4*fo);
	if(ist.y>.01){float l=dot(c,vec3(.3,.6,.1))*2.6;vec3 au=mix(vec3(.86,.42,.04),vec3(.74,.13,.02),ist.x);au=mix(au,vec3(.92,.66,.07),step(.72,fract(ist.x*7.3)));c=mix(c,au*l,ist.y*fo);}
	vec3 wn=normalize(rot*(n.xyz*2.-1.));if(ist.z>.01){float l=dot(t.rgb,vec3(.3,.5,.2));float ne=smoothstep(.34,.96,wn.y+(l-.16)*1.1);c=mix(c,vec3(.80,.86,.93)*(.74+.26*wn.y),ne*ist.z*.86);}
	ALBEDO=c;NORMAL=normalize((VIEW_MATRIX*vec4(wn,0.)).xyz);ROUGHNESS=.8;SPECULAR=.1;BACKLIGHT=c*.35;AO=.55+.45*UV.y*0.+.45*(1.-UV.y);AO_LIGHT_AFFECT=.3;
}
