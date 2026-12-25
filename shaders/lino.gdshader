shader_type spatial;
render_mode blend_mix,depth_draw_always,cull_disabled,diffuse_burley,specular_schlick_ggx;
#include "res://shaders/vista.gdshaderinc"
// polsino di lino: trama a croce e una fila di punti vicino al bordo
uniform vec3 colore:source_color=vec3(.90,.87,.79);uniform vec3 filo:source_color=vec3(.86,.62,.24);uniform vec3 magia:source_color=vec3(0.);uniform float brilla=0.;
void vertex(){POSITION=vista((MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz,PROJECTION_MATRIX);}
void fragment(){
	vec2 q=UV*vec2(1900.,1900.);float dv=length(fwidth(q));vec2 s=sin(q*3.14159);float tr=mix(s.x*s.y,0.,smoothstep(.8,2.2,dv));
	float p=smoothstep(.00042,.00022,abs(UV.y-.0030))*step(.35,fract(UV.x*520.));float o=COLOR.r;
	ALBEDO=mix(colore*(.95+.06*tr),filo,p*.8)*mix(vec3(.66,.58,.54),vec3(1.),o);ROUGHNESS=.9;SPECULAR=.2;AO=o;AO_LIGHT_AFFECT=.45;BACKLIGHT=vec3(.10,.09,.07);
	float f=1.-clamp(dot(NORMAL,VIEW),0.,1.);EMISSION=magia*pow(f,3.)*.10+filo*p*brilla*.6;ALPHA=1.;
}
