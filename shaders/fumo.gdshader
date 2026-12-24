shader_type spatial;
render_mode blend_mix,cull_disabled,depth_draw_never,shadows_disabled,diffuse_lambert_wrap;
uniform sampler2D tex : source_color, filter_linear_mipmap;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform float luminoso=0.;
varying vec4 cu;
void vertex(){cu=INSTANCE_CUSTOM;mat4 m=mat4(normalize(INV_VIEW_MATRIX[0]),normalize(INV_VIEW_MATRIX[1]),normalize(INV_VIEW_MATRIX[2]),MODEL_MATRIX[3]);float a=cu.x;m=m*mat4(vec4(cos(a),-sin(a),0.,0.),vec4(sin(a),cos(a),0.,0.),vec4(0.,0.,1.,0.),vec4(0.,0.,0.,1.));m=m*mat4(vec4(length(MODEL_MATRIX[0].xyz),0.,0.,0.),vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),vec4(0.,0.,length(MODEL_MATRIX[2].xyz),0.),vec4(0.,0.,0.,1.));MODELVIEW_MATRIX=VIEW_MATRIX*m;NORMAL=vec3(0.,0.,1.);}
void fragment(){float f=clamp(cu.y,0.,.999)*63.;vec2 c=vec2(mod(floor(f),8.),floor(f/8.));vec4 t=texture(tex,(UV+c)/8.);
	float z=textureLod(profondita,SCREEN_UV,0.).r;vec4 u=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);float s=clamp((-u.z/u.w+VERTEX.z)/.9,0.,1.);
	ALBEDO=COLOR.rgb*(.6+t.r*.6);EMISSION=COLOR.rgb*luminoso;ROUGHNESS=1.;SPECULAR=0.;ALPHA=t.a*COLOR.a*s*clamp((-VERTEX.z-.4)*.8,0.,1.);}
