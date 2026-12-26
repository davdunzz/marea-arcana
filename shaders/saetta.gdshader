// fulmini e scariche: un nastro sempre girato verso chi guarda, anima bianca e alone colorato
shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform vec4 tinta : source_color=vec4(.55,.66,1.,1.);
uniform float vita=1.;       // 1 acceso, 0 spento
uniform float energia=5.;
uniform float minimo=.0022;  // da lontano resta largo almeno cosi', in frazione della distanza
// il nodo sta nell'origine: VERTEX e' gia' nel mondo. NORMAL = verso del tratto, UV.x = lato, UV.y = mezza larghezza, COLOR.r = forza
void vertex(){
	vec3 v=CAMERA_POSITION_WORLD-VERTEX;float d=length(v);vec3 l=cross(NORMAL,v/max(d,.001));float n=length(l);l=n>.02?l/n:INV_VIEW_MATRIX[0].xyz;
	VERTEX+=l*(UV.x*2.-1.)*max(UV.y,d*minimo*(.45+.55*COLOR.r));NORMAL=vec3(0.,1.,0.);
}
void fragment(){
	float x=abs(UV.x*2.-1.),anima=smoothstep(.17,.06,x),alone=pow(max(1.-x,0.),2.6)*.20,stretto=pow(max(1.-x,0.),8.)*.42;
	ALBEDO=mix(tinta.rgb,vec3(1.),anima*.9)*energia;ALPHA=clamp((anima+alone+stretto)*COLOR.r*vita,0.,1.);
}
