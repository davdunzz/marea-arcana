shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D rumore : filter_linear_mipmap,repeat_enable;
global uniform float orologio;
instance uniform float viva=1.;       // 0 = crosta spenta
varying vec3 w;
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){
	vec2 p=w.xz*.028;vec2 f=vec2(texture(rumore,p*.7+orologio*.004).r,texture(rumore,p*.7+vec2(.4)-orologio*.005).r)-.5;
	float a=texture(rumore,p+f*.55+orologio*vec2(.0035,.002)).r,b=texture(rumore,p*3.1+f*.9-orologio*vec2(.004,.006)).r;
	float cr=smoothstep(.34,.56,a*.70+b*.36);float ve=pow(1.-min(abs(a-.47)*6.5,1.),3.)*.85;float k=clamp((1.-cr)+ve,0.,1.);k=mix(ve*.42*smoothstep(.36,.60,b),k,viva);
	float sc=texture(rumore,p*7.3+f*.4).r;ALBEDO=vec3(.034,.029,.029)*(.30+1.1*b+.25*sc);ROUGHNESS=mix(.92,.45,k);
	EMISSION=mix(vec3(.30,.012,.0),mix(vec3(1.05,.13,.005),vec3(1.9,.62,.07),smoothstep(.78,1.,k)),smoothstep(.12,.75,k))*k*(.35+.85*viva)*(.70+.6*sc);NORMAL_MAP_DEPTH=0.;
}
