// fuoco che resta arancione anche contro un cielo chiaro: copre un poco quello che ha dietro, invece di sommarsi soltanto
shader_type spatial;
render_mode blend_premul_alpha,unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
global uniform vec4 vento;          // w: quanto l'occhio e' piu' aperto di giorno (la notte): il fuoco e gli incantesimi tengono il loro colore
uniform float energia=1.15;
uniform float copre=.72;
uniform float morbido=.6;
uniform float vicino=0.; // si dirada entro questa distanza dalla camera
varying vec4 cu;
void vertex(){cu=INSTANCE_CUSTOM;mat4 m=mat4(normalize(INV_VIEW_MATRIX[0]),normalize(INV_VIEW_MATRIX[1]),normalize(INV_VIEW_MATRIX[2]),MODEL_MATRIX[3]);float a=cu.x;m=m*mat4(vec4(cos(a),-sin(a),0.,0.),vec4(sin(a),cos(a),0.,0.),vec4(0.,0.,1.,0.),vec4(0.,0.,0.,1.));m=m*mat4(vec4(length(MODEL_MATRIX[0].xyz),0.,0.,0.),vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),vec4(0.,0.,length(MODEL_MATRIX[2].xyz),0.),vec4(0.,0.,0.,1.));MODELVIEW_MATRIX=VIEW_MATRIX*m;}
void fragment(){
	float f=clamp(cu.y,0.,.999)*64.;vec2 c=vec2(mod(floor(f),8.),floor(f/8.));vec4 t1=texture(tex,(UV+c)/8.);f+=1.;c=vec2(mod(floor(f),8.),floor(f/8.));vec4 t2=texture(tex,(UV+c)/8.);vec4 t=mix(t1,t2,fract(f));
	float z=textureLod(profondita,SCREEN_UV,0.).r;vec4 u=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);float s=clamp((-u.z/u.w+VERTEX.z)/morbido,0.,1.);
	if(vicino>0.)s*=smoothstep(vicino*.18,vicino,-VERTEX.z);
	// il foglio ha solo la trasparenza: piu' e' fitto piu' scotta. Bordi rosso scuro, corpo del colore chiesto, cuore piu' chiaro
	float h=t.a;vec3 c3=mix(COLOR.rgb*vec3(.42,.30,.30),COLOR.rgb,smoothstep(.06,.42,h));c3=mix(c3,COLOR.rgb*1.2+vec3(.15,.26*COLOR.r,.04),smoothstep(.50,.95,h)*COLOR.a);
	float a=smoothstep(.02,.45,h)*COLOR.a*s;ALBEDO=c3*energia*(1.-vento.w)*a;ALPHA=a*copre;
}
