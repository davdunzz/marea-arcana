shader_type spatial;
render_mode unshaded,blend_add,depth_draw_never,cull_disabled,shadows_disabled,fog_disabled;
// Il velo di luce attorno ai lumi: un disegno solo per tutti. Lontano resta un punto che brilla, e non si somma in una macchia.
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform float forza=0.;uniform float foschia=0.;
varying flat vec3 tinta;varying flat float punto;
void vertex(){
	vec3 c=MODEL_MATRIX[3].xyz;float s=length(MODEL_MATRIX[0].xyz),d=distance(c,CAMERA_POSITION_WORLD),g=max(s,d*.020);
	float v=forza*INSTANCE_CUSTOM.a*(1.-smoothstep(260.,420.,d))*mix(.12,1.,smoothstep(2.,16.,d))*exp(-d*foschia);if(v<.003)g=0.;
	tinta=INSTANCE_CUSTOM.rgb*vec3(1.05,.84,.60)*v;punto=smoothstep(14.,60.,d);
	MODELVIEW_MATRIX=VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*g,INV_VIEW_MATRIX[1]*g,INV_VIEW_MATRIX[2]*g,vec4(c,1.));
}
void fragment(){
	vec4 v=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(profondita,SCREEN_UV).r,1.);
	float libero=clamp((-v.z/v.w+VERTEX.z)*.6+.5,0.,1.),r=min(length(UV-.5)*2.,1.),k=1.-r;
	ALBEDO=tinta*(k*k*sqrt(k)*mix(.22,.13,punto)+pow(k,14.)*mix(.5,2.4,punto))*libero;
}
