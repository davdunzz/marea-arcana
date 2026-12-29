shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
#include "comune.gdshaderinc"
// quello che bolle nel calderone: gira, fa schiuma al bordo e le bolle ci scoppiano dentro
global uniform float orologio;
uniform vec3 tinta : source_color=vec3(.12,.72,.24);
uniform float raggio=.46;
uniform float luce=1.;
varying vec2 pp;
void vertex(){pp=VERTEX.xz/raggio;}
float giro(vec2 p,out float bo){
	float r=length(p),a=atan(p.y,p.x)+orologio*.55+log(r+.12)*2.6;vec2 q=vec2(cos(a),sin(a))*r;
	float n=fbm2(q*3.4+vec2(0.,orologio*.05)),v=1.-abs(fbm2(q*5.2+n*1.7+7.)-.47)*3.4;bo=0.;
	for(int i=0;i<7;i++){float f=float(i),t=orologio*(.55+.13*f)+f*3.7,k=fract(t);vec2 c=vec2(h21(vec2(f,floor(t))),h21(vec2(f+9.,floor(t))))*1.3-.65;float l=length(p-c),z=.05+.10*h21(vec2(f+3.,floor(t)));bo=max(bo,smoothstep(z*k,z*k-.025,l)*(1.-smoothstep(.82,1.,k))*(.35+.65*smoothstep(z*k*.55,z*k,l)));}
	return n*.55+clamp(v,0.,1.)*.45;}
void fragment(){
	float r=length(pp),bo,bx,by,e=.015;float n=giro(pp,bo),nx=giro(pp+vec2(e,0.),bx),ny=giro(pp+vec2(0.,e),by);
	float sc=smoothstep(.80,.97,r+(.5-vn(pp*9.+orologio*.2))*.16);
	vec3 c=mix(tinta*.10,tinta*1.15,smoothstep(.30,.78,n));c=mix(c,tinta*vec3(.75,1.,.7)+vec3(.10,.16,.05),bo*.75);c=mix(c,tinta*.45+vec3(.26,.32,.18),sc*.8);
	vec3 nw=normalize(vec3(-(nx-n+(bx-bo)*.5)*9.,1.,-(ny-n+(by-bo)*.5)*9.));NORMAL=normalize((VIEW_MATRIX*vec4(nw,0.)).xyz);
	ALBEDO=c;ROUGHNESS=mix(.10,.55,sc);SPECULAR=.6;EMISSION=c*c*2.2*luce*(1.-.6*sc)+c*.22*luce;
}
