// funzioni condivise
float h21(vec2 p){p=fract(p*vec2(123.34,456.21));p+=dot(p,p+45.32);return fract(p.x*p.y);}
float vn(vec2 p){vec2 i=floor(p),f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h21(i),h21(i+vec2(1,0)),f.x),mix(h21(i+vec2(0,1)),h21(i+vec2(1,1)),f.x),f.y);}
float fbm2(vec2 p){float s=0.,a=.5;for(int i=0;i<4;i++){s+=a*vn(p);p=p*2.03+17.1;a*=.5;}return s;}
// quanto l'erba e' secca in un punto: chiazze larghe, cime, bordi dei boschi
float secchezza(vec2 w,vec4 bio){return clamp(smoothstep(.48,.90,vn(w*.013+40.)*.62+vn(w*.047+3.)*.38)*(1.-bio.g*.9)+bio.b*.25,0.,1.);}
// colore del prato: lo stesso per terreno, erba e cespugli, cosi' si fondono. Verdi veri: oliva, mai fluorescenti
vec3 tinta_prato(vec2 w,vec4 bio){
	float a=vn(w*.012),b=vn(w*.05+9.);
	vec3 c=mix(vec3(.050,.074,.018),vec3(.078,.098,.026),smoothstep(.25,.8,a));
	c=mix(c,vec3(.040,.062,.020),b*.45);
	c=mix(c,vec3(.165,.140,.058),secchezza(w,bio)*.72);
	c=mix(c,mix(vec3(.190,.118,.034),vec3(.205,.078,.022),b),bio.r*.80);
	c=mix(c,vec3(.060,.066,.026),bio.g*.8);
	c=mix(c,vec3(.200,.195,.140),bio.b*.7);
	return c;
}
