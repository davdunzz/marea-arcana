shader_type spatial;
render_mode blend_mix,depth_draw_never,cull_back,diffuse_burley,shadows_disabled;
// corde sottili: da lontano non scendono mai sotto il pixel, si fanno solo piu' trasparenti. Cosi' le sartie non diventano tratteggi
uniform vec4 colore : source_color=vec4(.2,.145,.085,1.);
varying float cop;
void vertex(){
	float r=max(UV.x,.001);vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;float d=distance(w,CAMERA_POSITION_WORLD);
	float rr=max(r,d*1.25/(abs(PROJECTION_MATRIX[1][1])*VIEWPORT_SIZE.y));cop=clamp(r/rr*1.15,.0,1.);VERTEX+=NORMAL*(rr-r);
}
void fragment(){ALBEDO=colore.rgb*(.80+.20*sin(UV.y*260.));ROUGHNESS=.9;SPECULAR=.2;ALPHA=cop;}
