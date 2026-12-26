shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
// Pelle cotta delle creature senza pelo (tools/hd/bestie.py): colore con la ruvidita' nell'alfa, rilievo, luce che passa nelle membrane.
uniform sampler2D tex : source_color,filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D ril : hint_normal,filter_linear_mipmap_anisotropic,repeat_disable;
uniform vec4 tinta : source_color=vec4(1.);
uniform float passa=0.;
uniform float luccica=.5;
global uniform float bagnato;
void fragment(){
	vec4 c=texture(tex,UV);ALBEDO=c.rgb*tinta.rgb*(1.-bagnato*.2);ROUGHNESS=clamp(c.a-bagnato*.18,.05,1.);SPECULAR=luccica;NORMAL_MAP=texture(ril,UV).rgb;NORMAL_MAP_DEPTH=1.15;
	float ro=max(c.r-max(c.g,c.b),0.);BACKLIGHT=c.rgb*(ro*9.*passa);
}
