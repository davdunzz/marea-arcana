shader_type spatial;
global uniform float notte;
varying vec3 wp;
float h(vec2 p){return fract(sin(dot(p,vec2(12.98,78.23)))*43758.5);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec3 c=floor(wp/vec3(3.,3.,3.));float a=step(.28,h(c.xz+c.y*3.1));ALBEDO=vec3(.05,.07,.09);ROUGHNESS=.12;SPECULAR=.7;EMISSION=vec3(1.,.56,.20)*a*smoothstep(.15,.7,notte)*(1.9+.25*sin(TIME*2.+c.x*9.));}
