// particelle e alone additivi
shader_type spatial;
render_mode blend_add,unshaded,cull_disabled,depth_draw_never,shadows_disabled,fog_disabled;
uniform sampler2D tex : source_color, hint_default_white, filter_linear_mipmap;
uniform sampler2D profondita : hint_depth_texture, repeat_disable, filter_nearest;
uniform int forma=0; // 0 alone, 1 anello, 2 texture, 3 scintilla, 4 foglio animato 8x8
global uniform vec4 vento;          // w: quanto l'occhio e' piu' aperto di giorno (la notte): il fuoco e gli incantesimi tengono il loro colore
uniform float energia=2.;
uniform float morbido=.5;
uniform bool cartello=true;
uniform vec4 tinta : source_color=vec4(1.);
uniform float taglio=0.; // aloni a pelo d'acqua: quanto sotto il centro finiscono di svanire, cosi' il mare non li taglia di netto
uniform float stira=0.; // >0: la particella si allunga lungo la sua strada, come una scintilla vera
varying vec4 cu;varying float giu;
void vertex(){cu=INSTANCE_CUSTOM;if(stira>0.){vec3 o=MODEL_MATRIX[3].xyz,ay=normalize(MODEL_MATRIX[1].xyz+vec3(1e-5)),ax=normalize(cross(ay,CAMERA_POSITION_WORLD-o)),az=cross(ax,ay);float sx=length(MODEL_MATRIX[0].xyz);MODELVIEW_MATRIX=VIEW_MATRIX*mat4(vec4(ax*sx,0.),vec4(ay*sx*stira,0.),vec4(az*sx,0.),vec4(o,1.));}else if(cartello){mat4 m=mat4(normalize(INV_VIEW_MATRIX[0]),normalize(INV_VIEW_MATRIX[1]),normalize(INV_VIEW_MATRIX[2]),MODEL_MATRIX[3]);float a=cu.x;m=m*mat4(vec4(cos(a),-sin(a),0.,0.),vec4(sin(a),cos(a),0.,0.),vec4(0.,0.,1.,0.),vec4(0.,0.,0.,1.));m=m*mat4(vec4(length(MODEL_MATRIX[0].xyz),0.,0.,0.),vec4(0.,length(MODEL_MATRIX[1].xyz),0.,0.),vec4(0.,0.,length(MODEL_MATRIX[2].xyz),0.),vec4(0.,0.,0.,1.));MODELVIEW_MATRIX=VIEW_MATRIX*m;}giu=taglio>0.?(INV_VIEW_MATRIX*(MODELVIEW_MATRIX*vec4(VERTEX,1.))).y-MODEL_MATRIX[3].y:0.;}
void fragment(){vec2 p=UV*2.-1.;float r=length(p),a=1.;
	if(forma==0){a=pow(max(1.-r,0.),2.2);}else if(forma==1){a=smoothstep(.16,0.,abs(r-.8))+.25*smoothstep(.8,0.,abs(r-.5));a*=step(r,1.);}else if(forma==2){a=texture(tex,UV).a;}
	else if(forma==3){a=pow(max(1.-r,0.),3.)+max(0.,.05/(abs(p.x*p.y)*22.+.05)-.12)*max(1.-r,0.);}
	else{float f=clamp(cu.y,0.,.999)*64.;vec2 c=vec2(mod(floor(f),8.),floor(f/8.));vec4 t1=texture(tex,(UV+c)/8.);f+=1.;c=vec2(mod(floor(f),8.),floor(f/8.));vec4 t2=texture(tex,(UV+c)/8.);vec4 t=mix(t1,t2,fract(f));a=t.a*dot(t.rgb,vec3(.4));}
	if(taglio>0.)a*=smoothstep(-taglio,-taglio*.1,giu);
	float z=textureLod(profondita,SCREEN_UV,0.).r;vec4 u=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,z,1.);float s=clamp((-u.z/u.w+VERTEX.z)/morbido,0.,1.);
	ALBEDO=COLOR.rgb*tinta.rgb*energia*(1.-vento.w);ALPHA=a*COLOR.a*s;}
