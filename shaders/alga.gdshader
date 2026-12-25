shader_type spatial;
render_mode cull_disabled,diffuse_lambert_wrap,specular_disabled;
// alghe: un nastro alto 1 che ondeggia con la corrente
global uniform float orologio;
varying float h;varying float s_;
void vertex(){
	h=UV.y;vec3 b=MODEL_MATRIX[3].xyz;s_=fract(sin(dot(b.xz,vec2(12.98,78.23)))*43758.5);
	float k=h*h;vec3 v=vec3(sin(orologio*.9+b.x*.21+h*2.6+s_*6.)*.34+.12,0.,cos(orologio*.7+b.z*.19+h*2.1+s_*4.)*.28)*k;
	VERTEX+=(inverse(mat3(MODEL_MATRIX))*v)*length(MODEL_MATRIX[1].xyz)*.55;
}
void fragment(){
	vec3 a=mix(vec3(.045,.16,.075),vec3(.10,.30,.08),s_),b=mix(vec3(.24,.42,.10),vec3(.36,.30,.08),fract(s_*7.3));
	ALBEDO=mix(a*.5,b,h);ROUGHNESS=.7;BACKLIGHT=b*.5;
}
