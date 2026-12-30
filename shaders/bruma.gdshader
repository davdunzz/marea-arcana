shader_type fog;
// La bruma bassa: sta sull'acqua calma e nella palude, segue il terreno e la spinge il vento. Vive dentro la nebbia vera, quindi solo in ultra.
uniform sampler2D altezze : filter_linear, repeat_disable;
uniform sampler2D campi : filter_linear, repeat_disable, hint_default_white;
uniform sampler2D bioma : filter_linear, repeat_disable, hint_default_black;
uniform float meta=1024.;uniform float cella=2.;
uniform float forza=0.;
uniform vec3 tinta : source_color=vec3(.8);
global uniform vec4 vento;
float alt(vec2 p){return textureLod(altezze,(p+meta+cella*.5)/(2.*meta+cella),0.).r;}
float ch(vec3 p){p=fract(p*vec3(.1031,.1030,.0973));p+=dot(p,p.yxz+33.33);return fract((p.x+p.y)*p.z);}
float ru(vec3 p){vec3 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);
	return mix(mix(mix(ch(i),ch(i+vec3(1.,0.,0.)),f.x),mix(ch(i+vec3(0.,1.,0.)),ch(i+vec3(1.,1.,0.)),f.x),f.y),mix(mix(ch(i+vec3(0.,0.,1.)),ch(i+vec3(1.,0.,1.)),f.x),mix(ch(i+vec3(0.,1.,1.)),ch(i+vec3(1.,1.,1.)),f.x),f.y),f.z);}
void fog(){
	vec3 w=WORLD_POSITION;vec2 q=abs(w.xz);DENSITY=0.;ALBEDO=tinta;
	if(forza>.0005&&max(q.x,q.y)<meta-4.&&w.y<16.){
		vec2 mu=(w.xz+meta)/(2.*meta);float y=alt(w.xz);
		float calma=1.-smoothstep(.35,.70,textureLod(campi,mu,0.).g),acqua=smoothstep(1.3,-.5,y)*calma,palude=smoothstep(.35,.85,textureLod(bioma,mu,0.).g)*smoothstep(9.,3.,y);
		float dove=max(acqua,palude*.75);
		if(dove>.01){
			vec3 v=vec3(vento.x,0.,vento.y)*TIME*.55;float n=ru(w*vec3(.075,.16,.075)-v*.075)*.65+ru(w*vec3(.21,.38,.21)-v*.19)*.35;
			float h=w.y-max(y,0.),alto=mix(.7,4.2,n*n);
			DENSITY=forza*dove*exp(-max(h,0.)/alto)*smoothstep(-.8,.1,h)*smoothstep(.22,.72,n)*2.2;
		}
	}
}
