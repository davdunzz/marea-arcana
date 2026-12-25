// uccelli di carta e libri che volano: percorso e battito d'ali tutti nella scheda grafica
shader_type spatial;
render_mode cull_disabled,diffuse_burley;
uniform vec2 giro=vec2(1.,1.);        // semiassi dell'orbita
uniform float libro=0.;
varying vec3 tinta;
void vertex(){
	vec4 q=INSTANCE_CUSTOM;            // fase, raggio, saliscendi, velocita'
	float f=q.x*6.2831;float t=TIME*q.w+f;
	vec3 c=vec3(cos(t)*q.y*giro.x,sin(t*1.7+f*3.)*q.z,sin(t)*q.y*giro.y);
	vec3 d=normalize(vec3(-sin(t)*giro.x,cos(t*1.7+f*3.)*1.7*q.z/max(q.y,.1),cos(t)*giro.y)*sign(q.w));
	float pl=smoothstep(-.2,.5,sin(TIME*.9+f*5.));                       // ogni tanto plana
	float a=mix(.12,.30+.62*sin(TIME*(libro>.5?7.:11.)+f*7.),pl);          // angolo dell'ala: positivo in alto
	vec3 v=VERTEX;float r=abs(v.x);v.x=cos(a)*r*sign(VERTEX.x);v.y+=sin(a)*r;
	vec3 s=normalize(cross(vec3(0.,1.,0.),d));vec3 u=cross(d,s);
	VERTEX=c+s*v.x+u*v.y+d*v.z;NORMAL=u;tinta=COLOR.rgb;
}
void fragment(){
	vec3 n=cross(dFdx(VERTEX),dFdy(VERTEX));float ln=length(n);NORMAL=ln>1e-9?n/ln:vec3(0.,0.,1.);
	vec3 c=tinta;
	if(libro>.5&&FRONT_FACING)c=vec3(.80,.72,.55)*(.86+.14*step(.35,fract(UV.y*14.)));
	ALBEDO=c;ROUGHNESS=.9;SPECULAR=.1;BACKLIGHT=vec3(.12);
}
