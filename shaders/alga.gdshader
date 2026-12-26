shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_schlick_ggx;
// alghe a ciuffi: nastri sottili che ondeggiano con la corrente. UV: di traverso e in altezza; colore: r caso, g quanto e' lungo il nastro
global uniform float orologio;
varying float h;varying float s_;varying float q_;
void vertex(){
	h=UV.y;q_=COLOR.r;vec3 b=MODEL_MATRIX[3].xyz;s_=fract(sin(dot(b.xz,vec2(12.98,78.23)))*43758.5);
	float k=h*h*COLOR.g;vec3 v=vec3(sin(orologio*.9+b.x*.21+h*2.6+s_*6.+q_*1.3)*.34+.12,0.,cos(orologio*.7+b.z*.19+h*2.1+s_*4.+q_*1.7)*.28)*k;
	VERTEX+=(inverse(mat3(MODEL_MATRIX))*v)*length(MODEL_MATRIX[1].xyz)*.55;
}
void fragment(){
	// bruna, verde oliva, qualcuna quasi rossa: la nervatura in mezzo, la punta piu' chiara e consumata
	float t=fract(s_*7.3+q_*.35);vec3 a=t<.45?vec3(.060,.072,.020):(t<.8?vec3(.040,.085,.026):vec3(.105,.045,.022)),b=a*vec3(2.5,2.3,1.9);
	float n=abs(UV.x*2.-1.);vec3 c=mix(a*.55,b,h*h)*mix(.72,1.05,smoothstep(.0,.22,n))*(.86+.20*sin(h*41.+q_*30.+n*3.));
	ALBEDO=c;ROUGHNESS=.45;SPECULAR=.35;BACKLIGHT=c*vec3(1.3,1.35,.6);AO=mix(.35,1.,h);AO_LIGHT_AFFECT=.6;
}
