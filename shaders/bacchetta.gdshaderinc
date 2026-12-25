// bacchette: colore nei vertici (radice), alfa = vene che si accendono, UV2 = metallo e ruvidezza
uniform vec3 lume:source_color=vec3(1.,.55,.2);
uniform float carica=.25;
uniform float fuoco=0.;            // quanto la magia corre verso la punta, da 0 a 1
uniform sampler2D grana:hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
varying float lungo;
void fragment(){
#ifdef VISTA
	ALPHA=1.;
#endif
	vec3 c=COLOR.rgb*COLOR.rgb;float l=COLOR.a;float me=UV2.x;
	vec3 n=texture(grana,vec2(UV.x*2.,UV.y*1.1)).xyz;NORMAL_MAP=n;NORMAL_MAP_DEPTH=mix(.85,.06,max(me,step(UV2.y,.25)));
	ALBEDO=c*(1.-l*.35);METALLIC=me;ROUGHNESS=UV2.y;SPECULAR=.5;
	float onda=exp(-pow((lungo-mix(-.05,.33,fuoco))*22.,2.))*step(.001,fuoco);
	float bordo=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),2.);EMISSION=(lume*(.22+carica*2.2)+c*.8)*l*l*(.55+bordo*1.3)*(1.+onda*5.)+lume*onda*.35;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);EMISSION+=lume*f*carica*.12;
}
