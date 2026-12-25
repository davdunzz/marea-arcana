shader_type spatial;
render_mode unshaded,cull_disabled;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform float attivo=0.;
uniform vec4 colore : source_color=vec4(.2,.7,.9,1.);
void fragment(){vec2 p=UV-.5;float r=length(p)*2.;float n=texture(rumore,p*.7+vec2(TIME*.03,TIME*.05)).r,n2=texture(rumore,p*1.6-vec2(TIME*.05,TIME*.02)+n*.2).r;float a=atan(p.y,p.x);float s=texture(rumore,vec2(a/6.283+r*.6-TIME*.05,r*.4-TIME*.1)).r;
	vec3 c=mix(vec3(.01,.05,.09),colore.rgb,smoothstep(.35,.9,n*.6+n2*.5));c+=colore.rgb*smoothstep(.5,.9,s)*attivo*2.;c+=vec3(.8,.95,1.)*pow(max(1.-abs(r-.96),0.),24.)*.5;ALBEDO=c*(1.+attivo*.8);}
