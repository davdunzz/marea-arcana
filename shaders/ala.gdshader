shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx,depth_draw_always,shadows_disabled;
// Ali d'insetto: velo ambrato con le nervature e un filo di iridescenza
varying vec3 rp;
vec2 h2(vec2 p){return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3))))*43758.5);}
void vertex(){rp=vec3(UV,UV2.x);}
void fragment(){
	vec2 p=vec2(length(rp.xy)*2.2,rp.z*4.6);vec2 i=floor(p),f=fract(p);float a=9.,b=9.;for(int x=-1;x<=1;x++)for(int y=-1;y<=1;y++){vec2 g=vec2(float(x),float(y));float d=length(g+h2(i+g)*.8+.1-f);if(d<a){b=a;a=d;}else b=min(b,d);}
	float v=smoothstep(.09,.02,b-a),fr=pow(1.-abs(dot(NORMAL,VIEW)),3.);vec3 ir=.5+.5*cos(6.28*(fr*1.6+rp.x*.35+vec3(0.,.33,.67)));
	ALBEDO=mix(vec3(.30,.20,.09),vec3(.035,.020,.010),v)+ir*fr*.25;ALPHA=clamp(.20+v*.65+fr*.45,0.,1.);ROUGHNESS=.12;SPECULAR=.7;BACKLIGHT=vec3(.35,.24,.10);
}
