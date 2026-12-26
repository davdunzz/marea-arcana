shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// barba a strati: in ogni guscio (rosso = altezza) resta solo il pelo abbastanza lungo; verde = quanto e' folta li'. I peli stanno in ciocche che scendono.
uniform sampler2D tex : filter_linear_mipmap,repeat_enable;
uniform vec3 colore : source_color=vec3(.3,.2,.12);
uniform float giu=.75;
void vertex(){float t=COLOR.r;vec3 g=normalize((inverse(MODEL_MATRIX)*vec4(0.,-1.,0.,0.)).xyz);VERTEX+=normalize(NORMAL*(1.-giu*.45*t)+g*giu*t)*COLOR.b*.064*t;}
void fragment(){
	float d=max(texture(tex,UV*5.6).r,texture(tex,UV*7.9+.37).r*.92);
	vec2 q=vec2(UV.x+sin(UV.y*3.1+UV.x*5.)*.05,UV.y);float s=texture(tex,q*vec2(8.,1.1)).r*.55+texture(tex,q*vec2(19.,2.3)+.21).r*.45;
	float a=d*.62+s*.50;if(a*mix(-.10,1.14,smoothstep(0.,1.,COLOR.g))<COLOR.r*.90+.07)discard;
	ALBEDO=colore*mix(.30,1.25,COLOR.r)*mix(.55,1.75,smoothstep(.06,.52,s))*(.75+.4*d);ROUGHNESS=.55;SPECULAR=.32;BACKLIGHT=colore*.12;if(!FRONT_FACING)NORMAL=-NORMAL;
}
