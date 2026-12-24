// funzioni condivise
float h21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
float fbm2(vec2 p){float s=0.,a=.5;for(int i=0;i<4;i++){s+=a*vn(p);p=p*2.03+17.1;a*=.5;}return s;}
// colore del prato: lo stesso per terreno, erba e cespugli, cosi' si fondono
vec3 tinta_prato(vec2 w,vec4 bio){
	float a=vn(w*.012),b=vn(w*.05+9.);
	vec3 c=mix(vec3(.085,.195,.030),vec3(.155,.245,.040),smoothstep(.25,.8,a));
	c=mix(c,vec3(.055,.155,.040),b*.45);
	c=mix(c,mix(vec3(.36,.205,.045),vec3(.42,.12,.03),b),bio.r*.85);
	c=mix(c,vec3(.105,.125,.045),bio.g*.8);
	c=mix(c,vec3(.3,.33,.24),bio.b*.7);
	return c;
}
