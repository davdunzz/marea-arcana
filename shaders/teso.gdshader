shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx;
// Quello che la gente tende da una casa all'altra: panni, bandierine, lumini. COLOR.a: quanto pende libero. UV2.x: 1 un lumino, UV2.y: quanto dondola la corda
global uniform vec4 vento;
global uniform float orologio;
global uniform float notte;
global uniform float bagnato;
varying float lume;varying vec3 wp;
void vertex(){
	lume=UV2.x;wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float k=COLOR.a;
	float o=.45+.40*sin(orologio*1.7+wp.x*.8+wp.z*.6)+.22*sin(orologio*3.3+wp.x*2.1-wp.z*1.7);
	vec2 s=vento.xy*vento.z*(k*k*.34*o+UV2.y*.07*sin(orologio*1.15+wp.x*.21+wp.z*.27));
	VERTEX.xz+=s;VERTEX.y+=dot(s,s)*k*.55-UV2.y*.03*sin(orologio*1.15+wp.x*.21+wp.z*.27);
}
void fragment(){
	vec3 c=COLOR.rgb;
	if(lume>.5){ALBEDO=c*.25;ROUGHNESS=.4;EMISSION=c*mix(.10,6.5,smoothstep(.15,.6,notte))*(1.-vento.w*.6);}
	else{
		float t=.93+.07*sin((wp.x+wp.z)*160.)*sin(wp.y*160.);c*=mix(1.,t,1.-smoothstep(3.,9.,length(VERTEX)));
		c*=mix(1.,.62,notte);ALBEDO=c*(1.-bagnato*.35);ROUGHNESS=mix(.88,.55,bagnato);SPECULAR=.22;BACKLIGHT=c*.45;if(!FRONT_FACING)NORMAL=-NORMAL;
	}
}
