shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// barba a strati: in ogni guscio (rosso = altezza) resta solo il pelo abbastanza lungo; verde = quanto e' folta li'
uniform sampler2D tex : filter_linear_mipmap,repeat_enable;
uniform vec3 colore : source_color=vec3(.3,.2,.12);
uniform float giu=.75;
void vertex(){float t=COLOR.r;vec3 g=normalize((inverse(MODEL_MATRIX)*vec4(0.,-1.,0.,0.)).xyz);VERTEX+=normalize(NORMAL*(1.-giu*.45*t)+g*giu*t)*COLOR.b*.064*t;}
void fragment(){
	float a=texture(tex,UV*3.2).r;if(a*mix(.25,1.12,COLOR.g)<COLOR.r*.92+.05)discard;
	ALBEDO=colore*mix(.58,1.25,COLOR.r)*(.8+.4*a);ROUGHNESS=.75;SPECULAR=.2;BACKLIGHT=colore*.12;if(!FRONT_FACING)NORMAL=-NORMAL;
}
