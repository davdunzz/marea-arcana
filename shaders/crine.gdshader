shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Criniera e coda: nastri di crini. UV.y dalla radice alla punta, UV2.x seme della ciocca.
uniform sampler3D grana : filter_linear_mipmap,repeat_enable;
uniform float fine=30.;
global uniform vec4 vento;
global uniform float orologio;
global uniform float bagnato;
void vertex(){float v=UV.y;vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float a=sin(orologio*1.9+UV2.x*9.+w.z*1.5)+.5*sin(orologio*4.3+UV2.x*31.);VERTEX+=normalize((inverse(MODEL_MATRIX)*vec4(vento.x,0.,vento.y,0.)).xyz+vec3(1e-4))*a*v*v*.045*(.4+vento.z)*length(NORMAL)/max(length(MODEL_MATRIX[0].xyz),1e-3)*.44;}
void fragment(){
	float s=UV2.x,v=UV.y;float a=texture(grana,vec3(UV.x*.36+s*3.,v*.05+s*5.,s*7.)).r,b=texture(grana,vec3(UV.x*.12+s*5.,v*.03,s*3.+.4)).r;float e=abs(UV.x-.5)*2.;
	if(a*.75+b*.35<.20+.46*v*v*v+.34*e*e*e+.18*smoothstep(.88,1.,v))discard;
	vec3 c=COLOR.rgb*COLOR.rgb*mix(.45,1.45,a)*mix(.75,1.2,b)*mix(.62,1.12,smoothstep(0.,.35,v));ALBEDO=c*(1.-bagnato*.3);ROUGHNESS=.50-bagnato*.15;SPECULAR=.34;ANISOTROPY=.6;ANISOTROPY_FLOW=vec2(0.,1.);BACKLIGHT=c*.4;AO=mix(.55,1.,smoothstep(0.,.4,v));if(!FRONT_FACING)NORMAL=-NORMAL;NORMAL=normalize(NORMAL+(a-.5)*.9*TANGENT);
}
