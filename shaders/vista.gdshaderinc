// la mano e la bacchetta hanno un obiettivo tutto loro: non cambiano con il campo visivo scelto e non entrano mai nei muri
uniform float ottica=2.1445;     // 1/tan(campo/2), campo di 50 gradi
vec4 vista(vec3 v,mat4 P){
	vec4 p=P*vec4(v,1.);p.x=v.x*ottica*abs(P[0][0]/P[1][1]);p.y=v.y*ottica*sign(P[1][1]);p.z=mix(p.w,p.z,.22);return p;
}
