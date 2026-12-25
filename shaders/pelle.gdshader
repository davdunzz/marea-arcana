shader_type spatial;
render_mode cull_back,specular_schlick_ggx;
// pelle: il colore fine e' nei vertici, il tono lo sceglie il personaggio; l'ombra vira al caldo come succede alla pelle vera
uniform vec3 tono : source_color=vec3(.85,.62,.48);
uniform float sudore=.0;
void fragment(){
	ALBEDO=tono*COLOR.rgb*1.46;ROUGHNESS=mix(.56,.30,sudore);SPECULAR=.32;
	float f=pow(1.-clamp(dot(NORMAL,VIEW),0.,1.),4.);ALBEDO+=tono*f*.10;
}
void light(){
	float d=dot(NORMAL,LIGHT);float w=clamp((d+.32)/1.32,0.,1.);vec3 t=mix(vec3(.62,.20,.12),vec3(1.),smoothstep(-.05,.62,d));
	DIFFUSE_LIGHT+=ATTENUATION*LIGHT_COLOR*w*w*mix(vec3(1.),t,.85)/PI*1.05;
	vec3 h=normalize(LIGHT+VIEW);float nh=clamp(dot(NORMAL,h),0.,1.);float a=ROUGHNESS*ROUGHNESS;float a2=a*a;float q=nh*nh*(a2-1.)+1.;float g=a2/(PI*q*q);
	SPECULAR_LIGHT+=ATTENUATION*LIGHT_COLOR*g*.045*clamp(d,0.,1.)*SPECULAR_AMOUNT;
}
