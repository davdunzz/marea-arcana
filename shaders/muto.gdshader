// il Mare Muto: acqua nera e ferma, uno specchio con pochi cerchi
shader_type spatial;
render_mode unshaded,cull_disabled,fog_disabled;
uniform sampler2D rumore : filter_linear_mipmap, repeat_enable;
uniform vec4 colore : source_color=vec4(.10,.16,.42,1.);
uniform float vivo=0.;
global uniform vec3 giocatore;
varying vec3 wp;
float h3(vec3 p){p=fract(p*vec3(443.897,441.423,437.195));p+=dot(p,p.yzx+19.19);return fract((p.x+p.y)*p.z);}
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec3 d=normalize(wp-(INV_VIEW_MATRIX*vec4(0.,0.,0.,1.)).xyz);float g=length(wp.xz-giocatore.xz);vec2 w=wp.xz*.045;float n1=texture(rumore,w+TIME*vec2(.006,.004)).r,n2=texture(rumore,w*2.3-TIME*vec2(.008,.005)).r;vec2 o=vec2(n1-.5,n2-.5)*.10;o+=normalize(wp.xz-giocatore.xz+vec2(1e-3))*sin(g*5.-TIME*5.)*.035*exp(-g*.55)*(1.+vivo);
	vec3 r=normalize(vec3(d.x+o.x,abs(d.y)+.02,d.z+o.y));vec3 q=r*90.;float s=h3(floor(q));vec3 c=mix(vec3(.004,.006,.016),colore.rgb*.45,pow(1.-clamp(r.y,0.,1.),5.));if(s>.988){vec3 f=fract(q)-.5;c+=mix(vec3(.6,.75,1.),vec3(1.,.8,.5),fract(s*77.))*smoothstep(.5,0.,length(f))*(.4+.4*sin(TIME*1.6+s*700.));}
	c+=colore.rgb*vivo*.6*smoothstep(.55,.8,n1*n2*2.2);ALBEDO=c;}
